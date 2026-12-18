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
var rack: Node3D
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
	var eye := Vector3(-.70,1.52,2.83)
	var aim := Vector3(0.,1.04,.062)
	var fov:=44.
	if pose==2:
		eye=Vector3(.61,1.96,1.11);aim=Vector3(-.008,1.805,.032);fov=39.
	elif pose==3:
		eye=Vector3(.25,1.04,.982);aim=Vector3(-.05,1.407,.041);fov=36.
	elif pose==4:
		eye=Vector3(.69,2.20,.77);aim=Vector3(.17,1.998,-.014);fov=38.
	paused=true
	if pose==0: retail.current=true
	else:
		cam.global_position=unit.to_global(eye)
		cam.look_at(unit.to_global(aim));cam.fov=fov;cam.current=true
	RenderingServer.render_loop_enabled=true
	for i in 2:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if not img or img.save_png(dest.path_join(label+".png"))!=OK:failures.append(label+" readback")
	samples.append({"shot":label,"p":str(actor.position),"state":story.get("stage"),"capture":story.get("holding"),"angles":str(rack.get("angles")) if rack else null,
		"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
	RenderingServer.render_loop_enabled=false;retail.current=true;paused=false
func _bind()->void:
	actor=get_first_node_in_group("player")
	retail=root.get_camera_3d()
	for child in current_scene.get_children():
		if child.has_signal("station_recorded"):story=child;break
	unit=story.get("instruments")[2]
	rack=null if baseline else unit.get("wind_rack")
	cam=Camera3D.new();cam.near=.024;current_scene.add_child(cam)

func run() -> void:
	dest=OS.get_environment("WUGANG_WIND_VIEWS")
	baseline=OS.has_environment("WUGANG_WIND_BASELINE")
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
	_key(KEY_E,true);await _ticks(78);_key(KEY_E,false);await _ticks(7)
	if events!=[0,1] or story.get("stage")!=2:failures.append("WATER not reached and recorded exactly once")
	await _walk(-46.,false);await _walk(-2.80,true)
	if not story.get("near_station") or not actor.is_on_floor():failures.append("WIND blocked")
	await _ticks(51)
	await _capture("01_gameplay",0);await _capture("02_frame",1);await _capture("03_hangers",2);await _capture("04_mouths",3)
	_key(KEY_E,true);await _ticks(48)
	var pause_q:=str(rack.get("angles")) if rack else ""
	if story.get("stage")!=2 or story.get("holding")<.40 or (rack and rack.get("capture")<.40):failures.append("no intermediate sample")
	await _capture("05_holding",3)
	_key(KEY_E,false);await _ticks(6)
	if rack and (rack.get("capture")>0. or rack.get("release_left")<=0.):failures.append("no elastic release")
	await _capture("06_release",3)
	await _ticks(43)
	if events!=[0,1] or story.get("stage")!=2:failures.append("short sample committed")
	_key(KEY_E,true);await _ticks(94)
	if events!=[0,1,2] or story.get("stage")!=3:failures.append("third stage not unique")
	if rack and (rack.get("capture")!=0. or rack.get("release_left")<=0.):failures.append("no natural decay after commit")
	await _capture("07_archived",1);await _capture("08_telltale",4)
	await _ticks(46);_key(KEY_E,false);await _ticks(7)
	if rack and rack.get("release_left")>0.:failures.append("decay never resolved")
	await _capture("09_return",3)
	var cfg:=ConfigFile.new()
	if cfg.load("user://night_tide_passport.cfg")!=OK or cfg.get_value("route","completed_stations",-1)!=3:failures.append("no checkpoint")
	if reload_current_scene()!=OK:failures.append("could not reload main")
	else:
		await scene_changed
		_bind()
		if story.get("stage")!=3 or (rack and (rack.get("capture")>0. or rack.get("release_left")>0.)):failures.append("reload lost or replayed wind")
		await _ticks(18)
		await _walk(-2.80,true);await _walk(-46.,false);await _walk(-65.,false);await _walk(2.30,true)
		if not story.get("near_station") or story.get("stage")!=3 or not actor.is_on_floor():failures.append("last station blocked after reload "+str(actor.position))
	if not dest.is_empty():
		var f:=FileAccess.open(dest.path_join("samples.json"),FileAccess.WRITE)
		f.store_string(JSON.stringify(samples,"  "))
	print("WIND_ENTRY_RESULT events=",events," reloaded_stage=",story.get("stage")," measured_hold=",pause_q," failures=",failures)
	story.get("voice").stop()
	current_scene.free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
