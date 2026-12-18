extends SceneTree
## Native captures of actual shipping avatar at the dockside shop, staged camera,
## no changes to scene lighting, animation, material, or imported game geometry.
func _initialize() -> void:
	call_deferred("_capture")
func _capture() -> void:
	if DisplayServer.get_name() == "headless": quit(2); return
	var output := OS.get_environment("WUGANG_PORTRAITS")
	if not output.is_absolute_path(): quit(2); return
	DirAccess.make_dir_recursive_absolute(output)
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK: quit(2); return
	await scene_changed
	var player := get_first_node_in_group("player") as CharacterBody3D
	player.global_position = Vector3(3.4,.14,-15)
	for i in 10: await physics_frame
	var head := player.find_child("Head",true,false) as Node3D
	if not head: quit(2); return
	var camera := Camera3D.new()
	camera.near = .025
	root.add_child(camera)
	camera.current = true
	for shot in [["front",Vector3(.19,.02,-.52),32.0,.17],["profile",Vector3(-.38,.0,-.26),34.0,.16],["medium",Vector3(.63,.02,-1.45),39.0,-.015]]:
		var center := head.to_global(Vector3(0,shot[3],0))
		camera.fov = shot[2]
		camera.global_position = center+shot[1]
		camera.look_at(center, Vector3.UP)
		for i in 5: await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		if not im or im.is_empty() or im.save_png(output.path_join(shot[0]+".png"))!=OK: quit(1);return
		print("Rendered portrait ",shot[0]," ",im.get_size())
	quit()
