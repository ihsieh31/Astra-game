extends SceneTree
## Runs from the unchanged spawn through normal keys. Fixed cameras are separate,
## labeled QA cuts; the gameplay sample uses the player's own camera.
var actor: CharacterBody3D
var unit: Node3D
var story: Node
var cam: Camera3D
var retail: Camera3D
var dest := ""
var samples: Array = []
var events: Array[int] = []
var failures := PackedStringArray()
var pressed := {}
var gauge: Node3D
var baseline := false
func _initialize() -> void: call_deferred("run")
func _ticks(n:int) -> void:
	for i in n:
		await physics_frame
		await process_frame
func _key(code:Key,down:bool) -> void:
	if pressed.get(code,false)==down:return
	pressed[code]=down
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e); Input.flush_buffered_events()
func _walk(goal:float,axis:bool) -> void:
	var lo:=KEY_A if axis else KEY_W
	var hi:=KEY_D if axis else KEY_S
	for i in 900:
		var gap:=goal-(actor.position.x if axis else actor.position.z)
		if absf(gap)<.36:break
		_key(lo,gap<0.);_key(hi,gap>0.);_key(KEY_SHIFT,absf(gap)>3.)
		await _ticks(1)
	_key(lo,false);_key(hi,false);_key(KEY_SHIFT,false)
	await _ticks(18)
	if absf((actor.position.x if axis else actor.position.z)-goal)>.72:failures.append("blocked near "+str(goal)+" actual "+str(actor.position))
func _capture(label:String, pose:int) -> void:
	if dest.is_empty():return
	var eye := Vector3(.83,1.48,2.51)
	var aim := Vector3(0.,.878,.097)
	var fov:=42.
	if pose==2:
		eye=Vector3(.197,1.50,.885);aim=Vector3(.057,1.445,.206);fov=37.
	if pose==3:
		eye=Vector3(.61,1.12,1.22);aim=Vector3(.015,.80,.131);fov=42.
	paused=true
	if pose==0: retail.current=true
	else:
		cam.global_position=unit.to_global(eye)
		cam.look_at(unit.to_global(aim));cam.fov=fov;cam.current=true
	RenderingServer.render_loop_enabled=true
	for i in 2:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if not img or img.save_png(dest.path_join(label+".png"))!=OK:failures.append(label+" readback")
	samples.append({"shot":label,"p":str(actor.position),"state":story.get("stage"),"capture":story.get("holding"),"reading_m":gauge.get("reading_m") if gauge else null,
		"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
	RenderingServer.render_loop_enabled=false;retail.current=true;paused=false
func _bind()->void:
	actor=get_first_node_in_group("player")
	retail=root.get_camera_3d()
	for child in current_scene.get_children():
		if child.has_signal("station_recorded"):story=child;break
	unit=story.get("instruments")[1]
	gauge=null if baseline else unit.get("tide_gauge")
	cam=Camera3D.new();cam.near=.024;current_scene.add_child(cam)

func run() -> void:
	dest=OS.get_environment("WUGANG_TIDE_VIEWS")
	baseline=OS.has_environment("WUGANG_TIDE_BASELINE")
	if not OS.get_cmdline_user_args().has("--wugang-smoke") or (not dest.is_empty() and (not dest.is_absolute_path() or DisplayServer.get_name()=="headless")):quit(2);return
	if not dest.is_empty():DirAccess.make_dir_recursive_absolute(dest);RenderingServer.render_loop_enabled=false
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	_bind()
	if story.get("stage")!=0:quit(3);return
	story.station_recorded.connect(func(i:int):events.append(i))
	await _ticks(20)
	await _walk(13.,false);await _walk(-2.8,true)
	_key(KEY_E,true);await _ticks(32);_key(KEY_E,false);await _ticks(5)
	if events!=[0] or story.get("stage")!=1:failures.append("first stamp not unique")
	await _walk(2.50,true);await _walk(-18.,false)
	if not story.get("near_station") or not actor.is_on_floor():failures.append("WATER blocked")
	await _capture("01_gameplay",0);await _capture("02_elevation",1);await _capture("03_park",2);await _capture("04_fittings",3)
	_key(KEY_E,true);await _ticks(34)
	var half:float=gauge.get("reading_m") if gauge else 0.
	if story.get("stage")!=1 or story.get("holding")<.3 or (gauge and (half<.85 or half>2.2)):failures.append("invalid intermediate reading")
	await _capture("05_sampling",2)
	_key(KEY_E,false);await _ticks(23)
	if gauge and gauge.get("reading_m")!=0.:failures.append("abort failed to return")
	await _capture("06_cancelled",2)
	_key(KEY_E,true);await _ticks(77)
	if events!=[0,1] or story.get("stage")!=2:failures.append("second stamp not unique")
	await _capture("07_archived",2);await _capture("08_archived_elevation",1);await _capture("09_archived_fittings",3)
	if gauge and (not is_equal_approx(gauge.get("reading_m"),3.4) or gauge.is_processing()):failures.append("result did not latch")
	await _ticks(20);_key(KEY_E,false);await _ticks(2)
	var cfg:=ConfigFile.new()
	if cfg.load("user://night_tide_passport.cfg")!=OK or cfg.get_value("route","completed_stations",-1)!=2:failures.append("no checkpoint")
	if reload_current_scene()!=OK:failures.append("could not reload main")
	else:
		await scene_changed
		_bind()
		if story.get("stage")!=2 or (gauge and (not is_equal_approx(gauge.get("reading_m"),3.4) or gauge.is_processing())):failures.append("reload lost or replayed simulated record")
		await _ticks(15)
		await _walk(2.50,true);await _walk(-46.,false);await _walk(-2.80,true)
		if not story.get("near_station") or story.get("stage")!=2 or not actor.is_on_floor():failures.append("next station blocked after reload "+str(actor.position))
	if not dest.is_empty():
		var f:=FileAccess.open(dest.path_join("samples.json"),FileAccess.WRITE)
		f.store_string(JSON.stringify(samples,"  "))
	print("TIDE_ENTRY_RESULT events=",events," reloaded_stage=",story.get("stage")," intermediate_m=",half," failures=",failures)
	story.get("voice").stop()
	current_scene.free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
