extends SceneTree
## Native follow-camera / portrait pair for the café sidewalk. The observer is
## staged beside the road; the crossing resident moves on its actual retail route.
var walk_cam:Camera3D
var detail:Camera3D
var output:String
var resident:CharacterBody3D
func _initialize()->void:call_deferred("_run")
func _run()->void:
	output=OS.get_environment("WUGANG_CROSSING_REEL")
	if DisplayServer.get_name()=="headless" or not output.is_absolute_path() or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		quit(2);return
	DirAccess.make_dir_recursive_absolute(output)
	RenderingServer.render_loop_enabled=false
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:quit(2);return
	await scene_changed
	var p:=get_first_node_in_group("player") as CharacterBody3D
	resident=get_first_node_in_group("night_neighbors") as CharacterBody3D
	if not p or not resident or resident.name!="Lin_MarketClosing":quit(3);return
	walk_cam=root.get_camera_3d()
	detail=Camera3D.new();detail.fov=40.;current_scene.add_child(detail)
	p.global_position=Vector3(4.55,.15,12.85);p.orbit_yaw=-1.52;p.orbit_pitch=-.11
	for i in 106:await physics_frame
	await _capture("support")
	for i in 20:await physics_frame
	await _capture("pass")
	for i in 18:await physics_frame
	await _capture("push")
	quit()
func _capture(mark:String)->void:
	paused=true
	for j in 2:
		if j==0:walk_cam.current=true
		else:
			detail.current=true
			detail.global_position=resident.to_global(Vector3(-1.98,1.10,-2.43))
			detail.look_at(resident.to_global(Vector3(.01,1.00,0)))
		RenderingServer.render_loop_enabled=true
		for draw in 2:await RenderingServer.frame_post_draw
		var frame:=root.get_texture().get_image()
		var label:=mark+("_retail" if j==0 else "_detail")
		if not frame or frame.save_png(output.path_join(label+".png"))!=OK:quit(4);return
		print("CROSSING_REEL ",label," position=",resident.global_position," calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," adapter=",RenderingServer.get_video_adapter_name())
		RenderingServer.render_loop_enabled=false
	paused=false
