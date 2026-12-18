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
func _snap(tag:String,camera:Camera3D)->void:
	paused=true
	RenderingServer.render_loop_enabled=true
	var totals:Array=[]
	for i in 6:
		await RenderingServer.frame_post_draw
		totals.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	var im:=root.get_texture().get_image()
	if not im or im.save_png(dest.path_join(tag+".png"))!=OK:failures.append(tag+" readback")
	samples.append({"view":tag,"position":str(actor.position),"camera":str(camera.global_position),"FOV":camera.fov,"calls_tris":totals,"stage":story.get("stage"),"grounded":actor.is_on_floor()})
	RenderingServer.render_loop_enabled=false
	paused=false

func run()->void:
	dest=OS.get_environment("WUGANG_MUSIC_VIEWS")
	if not OS.get_cmdline_user_args().has("--wugang-smoke") or not dest.is_absolute_path() or DisplayServer.get_name()=="headless":quit(2);return
	if DirAccess.make_dir_recursive_absolute(dest)!=OK:quit(2);return
	RenderingServer.render_loop_enabled=false
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	actor=get_first_node_in_group("player")
	retail=root.get_camera_3d()
	for n in current_scene.get_children():
		if n.has_signal("station_recorded"):story=n;break
	story.station_recorded.connect(func(i:int):events.append(i))
	await _ticks(20)
	await _walk(13.,false);await _walk(-2.8,true)
	_key(KEY_E,true);await _ticks(32);_key(KEY_E,false);await _ticks(5)
	await _walk(2.50,true);await _walk(-18.,false)
	_key(KEY_E,true);await _ticks(78);_key(KEY_E,false);await _ticks(7)
	await _walk(-46.,false);await _walk(-2.8,true)
	await _ticks(51)
	if events!=[0,1] or not story.get("near_station"):failures.append("WIND route did not arrive from spawn")
	await _snap("retail_wind",retail)
	await _walk(-50.1,false);await _walk(-5.86,true)
	Input.action_press("look_left",1.)
	await _ticks(35)
	Input.action_release("look_left")
	await _ticks(18)
	await _snap("retail_shop",retail)
	set_group(&"wugang_play_hud",&"visible",false)
	cam=Camera3D.new();cam.near=.035;current_scene.add_child(cam);cam.current=true
	for mode in ["wet","neutral"]:
		if mode=="neutral":
			var weather:=current_scene.get_node("Weather")
			weather.set_rain_intensity(0.)
			var e:=Environment.new()
			e.background_mode=Environment.BG_COLOR;e.background_color=Color("71818b")
			e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color=Color("ede6d9");e.ambient_light_energy=.58
			weather.get_node("BlueHour").environment=e
			for n in current_scene.find_children("*","Light3D",true,false):n.hide()
			var key:=DirectionalLight3D.new()
			key.rotation_degrees=Vector3(-39.,62.,0.);key.light_energy=.83
			current_scene.add_child(key)
		for f:Array in [
			["bays",Vector3(-1.93,1.69,-44.24),Vector3(-8.23,1.53,-49.48),51.],
			["record",Vector3(-6.47,1.11,-49.12),Vector3(-8.29,1.33,-50.20),47.],
			["service",Vector3(-6.46,.98,-45.88),Vector3(-8.18,1.22,-47.51),44.],
			["side",Vector3(-7.33,1.19,-46.71),Vector3(-8.45,1.36,-49.27),42.],
		]:
			cam.fov=f[3];cam.global_position=f[1];cam.look_at(f[2])
			await _snap(mode+"_"+f[0],cam)
	var out:=FileAccess.open(dest.path_join("views.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify({"shots":samples,"events":events,"failures":failures,"adapter":RenderingServer.get_video_adapter_name()},"  "))
	out.close()
	print("MUSIC_WINDOWS_VIEWS frames=",samples.size()," events=",events," failures=",failures)
	quit(0 if failures.is_empty() else 1)
