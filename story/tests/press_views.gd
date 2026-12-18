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
func _walk(goal:float,x:bool) -> void:
	var k := KEY_A if x else KEY_W
	_key(k,true)
	for i in 420:
		await _ticks(1)
		if (actor.position.x if x else actor.position.z)<goal+.12:break
	_key(k,false)
	await _ticks(18)
	if absf((actor.position.x if x else actor.position.z)-goal)>.42: failures.append("blocked on approach")
func _capture(label:String, pose:int) -> void:
	if dest.is_empty():return
	var eye := Vector3(.66,1.45,1.49)
	var aim := Vector3(.01,1.17,.06)
	var fov:=34.
	if pose==2:
		eye=Vector3(.53,1.24,.76);aim=Vector3(.033,1.105,.25);fov=32.
	if pose==3:
		eye=Vector3(-.62,1.74,2.43);aim=Vector3(0,.81,0);fov=43.
	paused=true
	if pose==0: retail.current=true
	else:
		cam.global_position=unit.to_global(eye)
		cam.look_at(unit.to_global(aim));cam.fov=fov;cam.current=true
	RenderingServer.render_loop_enabled=true
	for i in 2:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if not img or img.save_png(dest.path_join(label+".png"))!=OK:failures.append(label+" readback")
	samples.append({"shot":label,"p":str(actor.position),"state":story.get("stage"),"capture":story.get("holding")})
	RenderingServer.render_loop_enabled=false;retail.current=true;paused=false
func run() -> void:
	dest=OS.get_environment("WUGANG_PRESS_VIEWS")
	if not OS.get_cmdline_user_args().has("--wugang-smoke") or (not dest.is_empty() and (not dest.is_absolute_path() or DisplayServer.get_name()=="headless")):quit(2);return
	if not dest.is_empty(): DirAccess.make_dir_recursive_absolute(dest);RenderingServer.render_loop_enabled=false
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	actor=get_first_node_in_group("player"); retail=root.get_camera_3d()
	for child in current_scene.get_children():
		if child.has_signal("station_recorded"):story=child;break
	if not story: quit(2);return
	unit=story.get("instruments")[0]
	cam=Camera3D.new();cam.near=.025;current_scene.add_child(cam)
	if story.get("stage")!=0:quit(3);return
	story.station_recorded.connect(func(i:int):events.append(i))
	await _ticks(20)
	await _walk(13.,false); await _walk(-2.80,true)
	if not story.get("near_station") or not actor.is_on_floor():failures.append("can't use")
	await _capture("01_play",0);await _capture("02_elevation",3);await _capture("03_ready",1);await _capture("04_throat",2)
	_key(KEY_E,true);await _ticks(9);_key(KEY_E,false);await _ticks(20)
	if story.get("stage")!=0:failures.append("early event")
	_key(KEY_E,true);await _ticks(21);await _capture("05_work",2)
	await _ticks(7);await _capture("06_strike",2)
	await _ticks(22);_key(KEY_E,false);await _ticks(4)
	await _capture("07_stamped",2)
	if events!=[0] or story.get("stage")!=1:failures.append("duplicate or absent event")
	var cfg:=ConfigFile.new()
	if cfg.load("user://night_tide_passport.cfg")!=OK or cfg.get_value("route","completed_stations",-1)!=1:failures.append("no checkpoint")
	if reload_current_scene()!=OK:failures.append("could not reload main")
	else:
		await scene_changed
		for child in current_scene.get_children():
			if child.has_signal("station_recorded"):story=child;break
		var restored=story.get("instruments")[0].press
		if story.get("stage")!=1 or not restored.punched or restored.plug.visible or restored.drive!=0. or restored.return_clock!=0.:
			failures.append("reload lost punch or replayed a committed stroke")
	if not dest.is_empty():
		var f:=FileAccess.open(dest.path_join("samples.json"),FileAccess.WRITE)
		f.store_string(JSON.stringify(samples,"  "))
	print("PRESS_ENTRY_RESULT events=",events," loaded_stage=",story.get("stage")," failures=",failures)
	current_scene.free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
