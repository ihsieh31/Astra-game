extends SceneTree
## Optional *renderer* smoke, not part of the headless physics gate. Uses actual
## gameplay camera at explicitly staged inspection points, not player-route proof.
## WUGANG_CAPTURE_DIR=/absolute/path godot --path . --audio-driver Dummy \
##   --resolution 960x540 --fixed-fps 60 --script res://tests/visual_capture.gd -- --wugang-smoke

const SHOTS := [
	["arrival", Vector3(0.0, 0.16, 20.0), 0.0, -0.12],
	["shop_elevation", Vector3(-2.7, 0.16, -4.0), 0.69, 0.07],
	["courier", Vector3(2.0, 0.16, -16.0), -2.45, -0.09],
	["quay", Vector3(-0.9, 0.16, -57.5), -0.11, -0.03],
]
var evidence: Array = []
var output := ""

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	output = OS.get_environment("WUGANG_CAPTURE_DIR")
	if output.is_empty() or not output.is_absolute_path():
		printerr("Set WUGANG_CAPTURE_DIR to an absolute private output directory.")
		quit(2)
		return
	if DisplayServer.get_name() == "headless":
		printerr("A real rendering display is required: no headless or invented screenshots.")
		quit(2)
		return
	if not OS.get_cmdline_user_args().has("--wugang-smoke"):
		printerr("Pass -- --wugang-smoke to start the game past title.")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		printerr("Could not create output directory.")
		quit(2)
		return
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
		quit(2)
		return
	await scene_changed
	for _i in 5: await process_frame
	var subject := get_first_node_in_group("player") as CharacterBody3D
	if not is_instance_valid(subject): quit(2); return
	for s: Array in SHOTS:
		subject.global_position = s[1]
		subject.velocity = Vector3.ZERO
		subject.set("orbit_yaw", s[2])
		subject.set("orbit_pitch", s[3])
		for _i in 18: await physics_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if not frame or frame.is_empty() or frame.get_width() < 320 or frame.get_height() < 180:
			printerr("EMPTY_FRAME ", s[0]); quit(1); return
		# Read coarse interior pixels (avoids UI text and borders). A sanity
		# gate only; details/aliasing, camera and animation need human viewing.
		var samples: Array[float] = []
		for y: int in range(floori(frame.get_height()*0.22), floori(frame.get_height()*0.86),9):
			for x: int in range(floori(frame.get_width()*0.17), floori(frame.get_width()*0.93),9):
				samples.append(frame.get_pixel(x,y).get_luminance())
		samples.sort()
		var p01 := samples[floori(samples.size()*0.01)]
		var p99 := samples[floori(samples.size()*0.99)]
		if p99-p01 < 0.045:
			printerr("FLAT_FRAME ", s[0]," p01=",p01," p99=",p99)
			quit(1); return
		var dest := output.path_join(str(s[0]) + ".png")
		if frame.save_png(dest) != OK: quit(2); return
		var row := {"shot":s[0],"width":frame.get_width(),"height":frame.get_height(),"luma_p01":p01,"luma_p99":p99,"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"triangles":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"renderer":RenderingServer.get_current_rendering_method(),"adapter":RenderingServer.get_video_adapter_name()}
		evidence.append(row)
		print("WUGANG_RENDER ",JSON.stringify(row))
	var fp := FileAccess.open(output.path_join("render-measurements.json"),FileAccess.WRITE)
	if not fp: quit(2); return
	fp.store_string(JSON.stringify(evidence,"  ")+"\n")
	fp.close()
	quit(0)
