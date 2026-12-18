extends SceneTree
## Real opening camera approached by keyboard/joy input; staged camera is
## used only on the separately named wet/neutral material inspection views.
const AT := Vector3(-6.87,.087,19.48)
func _initialize() -> void: call_deferred("_run")
func _key(k:Key,on:bool) -> void:
	var ev:=InputEventKey.new(); ev.physical_keycode=k;ev.pressed=on
	Input.parse_input_event(ev);Input.flush_buffered_events()
func _snap(dir:String,key:String,stats:Dictionary)->bool:
	RenderingServer.render_loop_enabled=true
	for i in 2:await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	if im==null or im.is_empty() or im.save_png(dir.path_join(key+".png"))!=OK:return false
	stats[key]=[RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
	RenderingServer.render_loop_enabled=false
	return true
func _run()->void:
	var dir:=OS.get_environment("WUGANG_CART_FRAMES")
	if not dir.is_absolute_path() or DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		quit(2);return
	if DirAccess.make_dir_recursive_absolute(dir)!=OK:
		quit(2);return
	RenderingServer.render_loop_enabled=false
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	for i in 28:await physics_frame
	_key(KEY_S,true)
	for i in 69:await physics_frame
	_key(KEY_S,false);_key(KEY_A,true)
	for i in 125:await physics_frame
	_key(KEY_A,false)
	Input.action_press("look_left",1.)
	for i in 25:await physics_frame
	Input.action_release("look_left")
	for i in 18:await physics_frame
	paused=true
	var actor:=get_first_node_in_group("player") as CharacterBody3D
	var only_full:=OS.get_cmdline_user_args().has("--full-only")
	var result:Dictionary={"player":str(actor.position),"yaw":actor.get("orbit_yaw"),"adapter":RenderingServer.get_video_adapter_name()}
	if not only_full and not await _snap(dir,"approach",result):quit(1);return
	var camera:=Camera3D.new();camera.fov=45.;camera.near=.035;current_scene.add_child(camera);camera.current=true
	for mode in ["wet","neutral"]:
		if mode=="neutral":
			current_scene.get_node("Weather").set_rain_intensity(0.)
			for light in current_scene.find_children("*","Light3D",true,false):light.hide()
			var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("6f7981");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("e8e6df");env.ambient_light_energy=.59
			var world:=current_scene.find_children("*","WorldEnvironment",true,false)[0] as WorldEnvironment;world.environment=env
			var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-43.,31.,0.);key.light_energy=.86;key.shadow_enabled=true;current_scene.add_child(key)
		for s:Array in [["full",Vector3(3.25,1.67,2.00),Vector3(0,1.00,0)],["service",Vector3(2.46,1.53,1.58),Vector3(.05,1.00,.03)],["wheels",Vector3(1.78,.51,-1.04),Vector3(.04,.48,-.05)],["counter",Vector3(1.21,1.49,-.75),Vector3(.0,.99,.02)]]:
			if only_full and s[0]!="full":continue
			camera.global_position=AT+Vector3(s[1]);camera.look_at(AT+Vector3(s[2]))
			if not await _snap(dir,mode+"_"+s[0],result):quit(1);return
	var f:=FileAccess.open(dir.path_join("full-stats.json" if only_full else "stats.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(result,"  "));f.close()
	print("NOODLE_CART_VIEWS ",result);quit(0)
