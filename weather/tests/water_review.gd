extends SceneTree
## Native, fixed-simulation-time art inspection on actual gameplay scene.
var folder := ""
var rig: Camera3D
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	folder = OS.get_environment("WUGANG_CAPTURE_DIR")
	if not folder.is_absolute_path() or DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(folder) != OK or change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(2)
		return
	await scene_changed
	# Hide only airborne/road precipitation, not the sea response under test.
	var weather := current_scene.get_node("Weather")
	weather.get_node("RainStreaks").hide()
	weather.get_node("WetRoadImpacts").hide()
	rig = Camera3D.new()
	current_scene.add_child(rig)
	rig.current = true
	for hud: Node in get_nodes_in_group(&"wugang_play_hud"): hud.set("visible", false)
	for row: Array in [
		["basin", Vector3(49.8, 2.12, 38.4), Vector3(56.1, -.45, 48.1), 64.0],
		["ferry", Vector3(4.5, 2.28, -83.8), Vector3(-9.5, .25, -106.5), 63.0],
		["close", Vector3(44.4, 1.31, 39.6), Vector3(45.8, -1.17, 46.0), 61.0],
	]:
		rig.global_position = row[1]
		rig.look_at(row[2])
		rig.fov = row[3]
		for _i in 4: await RenderingServer.frame_post_draw
		if not _capture(str(row[0])): return
		if row[0] == "close":
			for _i in 18: await RenderingServer.frame_post_draw
			if not _capture("close_motion"): return
			weather.call("set_rain_intensity", 0.0)
			for _i in 3: await RenderingServer.frame_post_draw
			if not _capture("close_dry"): return
	print("WATER_REVIEW PASS ", RenderingServer.get_current_rendering_method(), " / ", RenderingServer.get_video_adapter_name())
	quit()
func _capture(tag: String) -> bool:
	var frame := root.get_texture().get_image()
	if frame == null or frame.is_empty() or frame.save_png(folder.path_join(tag + ".png")) != OK:
		printerr("WATER_REVIEW capture failed ",tag)
		quit(1)
		return false
	print("WATER_REVIEW ",tag," ",frame.get_size()," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	return true
