extends SceneTree
## Actual gameplay camera first; staged profile/three-quarter closeups in wet
## and neutral light follow. Numbers are draw diagnostics, not GPU timing.
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var out:=OS.get_environment("WUGANG_SCOOTER_FRAMES")
	if not OS.get_cmdline_user_args().has("--wugang-smoke") or DisplayServer.get_name()=="headless" or not out.is_absolute_path():
		quit(2);return
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		quit(2);return
	RenderingServer.render_loop_enabled=false
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK: quit(2);return
	await scene_changed
	var actor:=get_first_node_in_group("player") as CharacterBody3D
	# Bring the shipping follow-camera along the real opening street with W.
	var key:=InputEventKey.new();key.physical_keycode=KEY_W;key.pressed=true;Input.parse_input_event(key);Input.flush_buffered_events()
	for i in 226:await physics_frame
	key=key.duplicate();key.pressed=false;Input.parse_input_event(key);Input.flush_buffered_events()
	for i in 16:await physics_frame
	paused=true
	var rows:Dictionary={}
	if not await snap(out,"following",rows):quit(1);return
	var lens:=Camera3D.new();lens.fov=45.;current_scene.add_child(lens);lens.current=true
	var p:=Vector3(4.83,.029,11.8)
	for mode:String in ["rain","neutral"]:
		if mode=="neutral":
			current_scene.get_node("Weather").set_rain_intensity(0.)
			for n:Node in current_scene.find_children("*","Light3D",true,false): (n as Light3D).hide()
			var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("778188");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("e0e1da");env.ambient_light_energy=.65
			var world:=current_scene.find_children("*","WorldEnvironment",true,false)[0] as WorldEnvironment;world.environment=env
			var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-42,26,0);sun.light_energy=.85;sun.shadow_enabled=true;current_scene.add_child(sun)
		for shot:Array in [["wheel_side",Vector3(-2.48,.78,.24),Vector3(0,.64,.035)],["nose",Vector3(-1.58,1.1,-1.85),Vector3(0,.62,-.11)],["tail",Vector3(-1.37,1.09,1.64),Vector3(0,.62,.28)]]:
			lens.global_position=p+Vector3(shot[1]);lens.look_at(p+Vector3(shot[2]))
			if not await snap(out,mode+"_"+str(shot[0]),rows):quit(1);return
	var f:=FileAccess.open(out.path_join("stats.json"),FileAccess.WRITE);f.store_string(JSON.stringify(rows,"  "));f.close()
	print("SCOOTER_VIEWS frames=",rows.size()," actual_player=",actor.position," adapter=",RenderingServer.get_video_adapter_name());quit(0)
func snap(out:String,label:String,rows:Dictionary)->bool:
	RenderingServer.render_loop_enabled=true
	for i in 2:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if not image or image.save_png(out.path_join(label+".png"))!=OK:return false
	rows[label]={"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"triangles":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
	RenderingServer.render_loop_enabled=false
	return true
