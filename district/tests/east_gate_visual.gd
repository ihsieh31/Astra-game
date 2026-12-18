extends SceneTree
## Native art-only readback of the open portal, using the game composition.
func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	var folder := OS.get_environment("WUGANG_GATE_CAPTURE")
	if DisplayServer.get_name()=="headless" or not folder.is_absolute_path():
		quit(2)
		return
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(2)
		return
	await scene_changed
	paused=true
	Engine.time_scale=0.0
	var camera:=Camera3D.new()
	current_scene.add_child(camera)
	camera.current=true
	for frame:Array in [
		["yard",Vector3(4.1,1.65,24.5),Vector3(7.8,1.72,28.9)],
		["portal",Vector3(19.24,1.67,30.1),Vector3(26.2,1.48,32.6)],
	]:
		camera.global_position=frame[1]
		camera.look_at(frame[2])
		for warmup in 3: await RenderingServer.frame_post_draw
		var screenshot:=root.get_texture().get_image()
		if screenshot.is_empty() or screenshot.save_png(folder.path_join(frame[0]+".png")) != OK:
			quit(3)
			return
		print("EAST GATE VIEW ",frame[0]," ", screenshot.get_size())
	quit(0)
