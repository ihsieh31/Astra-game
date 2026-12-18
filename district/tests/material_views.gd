extends SceneTree
## Art QA: staged native rendering of actual shipping materials and lighting.
## Captures are inspection positions, not claims about attainable player eyes.
## WUGANG_MATERIAL_FRAMES=/absolute/path godot --path . --audio-driver Dummy \
##   --fixed-fps 60 --script res://district/tests/material_views.gd -- --wugang-smoke
const VIEWS := [
	["road", Vector3(-2.95, 1.48, 9.8), Vector3(-1.55, 0.0, 5.8)],
	["tiles", Vector3(-4.85, 4.62, -14.2), Vector3(-8.0, 4.33, -12.6)],
	["street", Vector3(1.25, 1.72, 17.9), Vector3(-0.8, 1.3, -10.)],
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var out := OS.get_environment("WUGANG_MATERIAL_FRAMES")
	if DisplayServer.get_name() == "headless" or not out.is_absolute_path() or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		printerr("Provide an absolute WUGANG_MATERIAL_FRAMES, real display and --wugang-smoke.")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(out) != OK or change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
		quit(2)
		return
	await scene_changed
	for i in 5: await process_frame
	var lens := Camera3D.new()
	current_scene.add_child(lens)
	lens.fov = 51.
	lens.current = true
	for shot: Array in VIEWS:
		lens.global_position = shot[1]
		lens.look_at(shot[2],Vector3.UP)
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if not image or image.is_empty():
			quit(1)
			return
		if image.save_png(out.path_join(str(shot[0])+".png")) != OK:
			quit(2)
			return
		var levels: Array[float] = []
		for x in range(image.get_width()/4, image.get_width()*3/4,7):
			for y in range(image.get_height()/4, image.get_height()*3/4,7):
				levels.append(image.get_pixel(x,y).get_luminance())
		levels.sort()
		var low := levels[floori(levels.size()*.02)]
		var high := levels[floori(levels.size()*.98)]
		print("MATERIAL_VIEW ",shot[0]," ",image.get_size()," p02 ",low," p98 ",high)
		if high-low < .007:
			printerr("Material view unexpectedly flat")
			quit(1)
			return
	print("MATERIAL_VIEWS_OK ",RenderingServer.get_video_adapter_name())
	quit(0)
