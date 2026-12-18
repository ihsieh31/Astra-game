extends SceneTree
## Approaching the dinner alcove by physical keys uses the retail camera.
## Neutral and wet details use separately named fixed inspection cameras.
const CENTER := Vector3(-8.08,0.,15.90725)
var frames:={}
var dest:=""
func _initialize()->void:call_deferred("_run")
func _run()->void:
	dest=OS.get_environment("WUGANG_DINER_FRAMES")
	if not dest.is_absolute_path() or DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		quit(2);return
	if DirAccess.make_dir_recursive_absolute(dest)!=OK:quit(2);return
	RenderingServer.render_loop_enabled=false
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	var actor:=get_first_node_in_group("player") as CharacterBody3D
	for i in 28:await physics_frame
	_key(KEY_A,true)
	for i in 113:await physics_frame
	_key(KEY_A,false);_key(KEY_W,true)
	for i in 100:await physics_frame
	_key(KEY_W,false);_key(KEY_A,true)
	for i in 57:await physics_frame
	_key(KEY_A,false)
	Input.action_press("look_left",1.)
	for i in 35:await physics_frame
	Input.action_release("look_left")
	for i in 16:await physics_frame
	var retail:=root.get_camera_3d()
	paused=true
	if not await _snap("retail",retail):quit(1);return
	var camera:=Camera3D.new()
	camera.fov=45.;camera.near=.035
	current_scene.add_child(camera)
	camera.current=true
	set_group(&"wugang_play_hud",&"visible",false)
	for mode in ["wet","neutral"]:
		if mode=="neutral":
			var weather:=current_scene.get_node("Weather")
			weather.set_rain_intensity(0.)
			var env:=Environment.new()
			env.background_mode=Environment.BG_COLOR;env.background_color=Color("6f7b7e")
			env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color=Color("e9e6d9");env.ambient_light_energy=.49
			weather.get_node("BlueHour").environment=env
			for n in current_scene.find_children("*","Light3D",true,false):n.hide()
			var key:=DirectionalLight3D.new()
			key.rotation_degrees=Vector3(-34.,57.,0.);key.light_energy=.80
			current_scene.add_child(key)
		for f:Array in [["wide",Vector3(3.28,1.89,1.35),Vector3(-.43,1.25,.15),45.],
						["layered",Vector3(.63,1.61,-.92),Vector3(-1.44,1.41,-.015),48.],
						["sill",Vector3(.05,1.32,.83),Vector3(-1.29,1.20,.29),43.]]:
			camera.fov=f[3]
			camera.global_position=CENTER+Vector3(f[1])
			camera.look_at(CENTER+Vector3(f[2]))
			if not await _snap(mode+"_"+f[0],camera):quit(1);return
	var f:=FileAccess.open(dest.path_join("views.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify({"position":_vec(actor.position),"yaw":actor.get("orbit_yaw"),"ground":actor.is_on_floor(),"views":frames,"adapter":RenderingServer.get_video_adapter_name()}, "  "))
	f.close()
	print("DINER_CASEMENT_VIEWS ",frames.size()," at ",actor.position," yaw ",actor.get("orbit_yaw"))
	quit()
func _vec(v:Vector3)->Array[float]:return [v.x,v.y,v.z]
func _snap(key:String,camera:Camera3D)->bool:
	RenderingServer.render_loop_enabled=true
	var history:Array=[]
	for i in 6:
		await RenderingServer.frame_post_draw
		history.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	var pixels:=root.get_texture().get_image()
	if pixels==null or pixels.is_empty() or pixels.save_png(dest.path_join(key+".png"))!=OK:return false
	frames[key]={"samples":history,"fov":camera.fov,"camera":_vec(camera.global_position)}
	RenderingServer.render_loop_enabled=false
	return true
func _key(key:Key,on:bool)->void:
	var ev:=InputEventKey.new();ev.physical_keycode=key;ev.pressed=on
	Input.parse_input_event(ev);Input.flush_buffered_events()
