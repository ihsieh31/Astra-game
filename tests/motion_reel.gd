extends SceneTree
## Internal temporal review. Real input events reach the production controller.
## Use a native display, --fixed-fps 60 and -- --wugang-smoke. This is not FPS telemetry.
var frames := 0
var destination := ""
var actor: CharacterBody3D
var log_items: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	destination = OS.get_environment("WUGANG_REEL_DIR")
	if not destination.is_absolute_path() or DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		push_error("Expected absolute WUGANG_REEL_DIR, a display and --wugang-smoke.")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(destination)
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(3)
		return
	await scene_changed
	for i in 18:
		await physics_frame
	actor = get_first_node_in_group("player") as CharacterBody3D
	if not actor:
		quit(4)
		return
	_key(KEY_W, true)
	if not await _record("walk", 15): return
	_key(KEY_SHIFT, true)
	if not await _record("sprint", 15): return
	_key(KEY_SHIFT, false)
	_key(KEY_W, false)
	if not await _record("brake", 8): return
	_key(KEY_D, true)
	if not await _record("quarter_turn", 9): return
	_key(KEY_D, false)
	_key(KEY_SPACE, true)
	if not await _record("jump", 6): return
	_key(KEY_SPACE, false)
	if not await _record("land", 13): return
	var report := FileAccess.open(destination.path_join("motion.json"), FileAccess.WRITE)
	if not report:
		quit(5)
		return
	report.store_string(JSON.stringify({
		"adapter": RenderingServer.get_video_adapter_name(),
		"note": "66 frames sampled over a 60 Hz fixed-tick run; use recorded physics_step, not render FPS",
		"samples": log_items,
	}, "  "))
	report.close()
	print("WUGANG_MOTION_REEL ", frames, " frames")
	quit()

func _record(label: String, samples: int) -> bool:
	for i in samples:
		for j in 4:
			await physics_frame
		await RenderingServer.frame_post_draw
		var capture := root.get_texture().get_image()
		if not capture or capture.is_empty() or capture.save_png(destination.path_join("frame-%04d.png" % frames)) != OK:
			push_error("Motion capture failed after %d frames" % frames)
			quit(6)
			return false
		log_items.append({
			"frame": frames, "phase": label, "physics_step": Engine.get_physics_frames(),
			"position": [actor.position.x, actor.position.y, actor.position.z], "speed": actor.get_real_velocity().length(),
			"grounded": actor.is_on_floor(),
		})
		frames += 1
	return true

func _key(code: Key, down: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.keycode = code
	key.pressed = down
	Input.parse_input_event(key)
	Input.flush_buffered_events()
