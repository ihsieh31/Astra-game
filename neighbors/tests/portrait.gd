extends SceneTree
## Inspection poses for the actual integrated world. Not a gameplay performance benchmark.
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var dir:=OS.get_environment("WUGANG_NEIGHBORS_CAPTURES")
	if dir.is_empty() or not dir.is_absolute_path() or DisplayServer.get_name()=="headless":quit(2);return
	DirAccess.make_dir_recursive_absolute(dir)
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:quit(2);return
	await scene_changed
	if get_nodes_in_group("night_neighbors").size()!=3:quit(3);return
	var cam:=Camera3D.new();current_scene.add_child(cam);cam.fov=41;cam.current=true
	var crowd:=get_nodes_in_group("night_neighbors")
	for i in crowd.size():
		var body:=crowd[i] as Node3D
		var only:=OS.get_environment("WUGANG_NEIGHBOR_NAME")
		if not only.is_empty() and str(body.name)!=only:continue
		var fwd:Vector3=-body.global_basis.z
		var off:Vector3=Vector3(-signf(body.global_position.x)*1.55,1.17,0)+fwd*2.72
		var focus:Vector3=body.global_position+Vector3.UP*.99
		cam.global_position=body.global_position+off
		cam.look_at(focus)
		for j in 3:await process_frame
		await RenderingServer.frame_post_draw
		var frame:=root.get_texture().get_image()
		if not frame or frame.is_empty() or frame.save_png(dir.path_join(str(body.name)+".png"))!=OK:quit(4);return
		print("NEIGHBOR PORTRAIT ",body.name," ",frame.get_size()," ",RenderingServer.get_video_adapter_name())
	quit()
