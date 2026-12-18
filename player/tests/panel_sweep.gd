extends SceneTree
## Capture the mounted courier as the camera pulls away and swings behind the coat.
## Compare two identical checkouts/poses (before LOD and after) rather than
## comparing neighboring frames with different camera transforms.
func _initialize()->void: call_deferred("_run")

func _run()->void:
	var output:=OS.get_environment("WUGANG_PANEL_SWEEP")
	if DisplayServer.get_name()=="headless" or not output.is_absolute_path(): quit(2); return
	DirAccess.make_dir_recursive_absolute(output)
	RenderingServer.render_loop_enabled=false
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	var p:=get_first_node_in_group("player") as CharacterBody3D
	p.global_position=Vector3(2.7,.12,-15.0)
	for i in 24: await physics_frame
	paused=true
	var cam:=root.get_camera_3d()
	var target:=p.to_global(Vector3(0,1.25,0))
	print("SWEEP retail fov=",cam.fov," camera_to_target_m=",cam.global_position.distance_to(target),
		" window=",root.size," fov_mode=",cam.keep_aspect," viewport_lod=",root.mesh_lod_threshold)
	var camera:=Camera3D.new()
	camera.fov=cam.fov
	camera.near=.03
	current_scene.add_child(camera)
	camera.current=true
	var rows:Array=[]
	for i in 34:
		var radius:=.55+.1*i
		var yaw:=deg_to_rad(lerpf(140.,35.,float(i)/33.))
		camera.global_position=target+Vector3(sin(yaw),.12,cos(yaw)).normalized()*radius
		camera.look_at(target)
		RenderingServer.render_loop_enabled=true
		for draw in 2: await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		var label:="%02d"%i
		if not shot or shot.save_png(output.path_join(label+".png"))!=OK: quit(4);return
		rows.append({"frame":label,"distance_m":radius,"yaw_deg":rad_to_deg(yaw),"fov":camera.fov,
			"calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
		RenderingServer.render_loop_enabled=false
	var out:=FileAccess.open(output.path_join("render.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify(rows));out.close()
	print("WUGANG_PANEL_SWEEP frames=",rows.size());quit()
