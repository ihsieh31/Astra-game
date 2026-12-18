extends SceneTree
const STORE := preload("res://shell/preferences.gd")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var action := OS.get_cmdline_user_args()
	if action.has("--load-comfort"):
		# Enter a new process with the preceding run's actual saved profile.
		var values: Dictionary = STORE.read()
		check(values.invert_y and values.fixed_fov and values.volume < .86, "new process loads applied options")
		finish("preferences_reload")
		return
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(2)
		return
	await scene_changed
	await tick(10)
	var shell: Node = current_scene
	var title := current_scene.get("title") as CanvasLayer
	var toggle := title.find_child("InvertY", true, false) as CheckButton
	var fixed := title.find_child("FixedFov", true, false) as CheckButton
	var slider := title.find_child("MasterVolume", true, false) as HSlider
	var save := title.find_child("SavePreferences", true, false) as Button
	var prefs := title.find_child("PreferencesPanel", true, false) as Control
	var open := title.find_child("PreferencesButton", true, false) as Button
	check(not prefs.visible and not FileAccess.file_exists(STORE.PATH), "clean start has implicit defaults")
	await press(JOY_BUTTON_DPAD_DOWN)
	check(root.gui_get_focus_owner() == open, "settings reachable from pause with D-pad")
	await press(JOY_BUTTON_A)
	check(prefs.visible and root.gui_get_focus_owner() == slider, "settings panel focuses volume")
	await press(JOY_BUTTON_DPAD_LEFT)
	check(slider.value < .86, "D-pad decreases volume draft")
	await press(JOY_BUTTON_START)
	check(not prefs.visible and paused and not FileAccess.file_exists(STORE.PATH), "cancel closes options without applying")
	await press(JOY_BUTTON_A)
	check(is_equal_approx(slider.value, .86), "reopen discards cancelled volume draft")
	await press(JOY_BUTTON_DPAD_LEFT)
	# Focus controls explicitly here; the prior checks already exercise menu navigation.
	toggle.grab_focus()
	await press(JOY_BUTTON_A)
	fixed.grab_focus()
	await press(JOY_BUTTON_A)
	save.grab_focus()
	await press(JOY_BUTTON_A)
	check(not prefs.visible and paused, "save returns to paused menu")
	var values: Dictionary = STORE.read()
	check(values.invert_y and values.fixed_fov and values.volume < .86, "save writes all committed options")
	check(is_equal_approx(AudioServer.get_bus_volume_db(0), linear_to_db(values.volume)), "bus reflects saved volume")
	check(get_nodes_in_group("player").is_empty(), "title saved preferences without creating a player")
	await press(JOY_BUTTON_DPAD_UP)
	await press(JOY_BUTTON_A)
	for i in 120:
		if not paused: break
		await process_frame
	check(not paused and bool(shell.get("entered")), "return from preferences can enter play")
	var player := get_first_node_in_group("player") as CharacterBody3D
	if not player:
		check(false, "one physical player created after Enter")
		finish("preferences")
		return
	check(player.get("invert_y") and player.get("fixed_fov"), "pending settings reach actual player and camera")
	var before := float(player.get("orbit_pitch"))
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_RIGHT_Y
	stick.axis_value = .85
	Input.parse_input_event(stick)
	Input.flush_buffered_events()
	await tick(18)
	check(float(player.get("orbit_pitch")) > before + .16, "inverted pitch from real gamepad event path")
	stick = InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_RIGHT_Y
	stick.axis_value = 0.0
	Input.parse_input_event(stick)
	Input.flush_buffered_events()
	var malformed: Dictionary = STORE.normalize({"volume": -14.0, "sensitivity": NAN, "invert_y": "yes", "fixed_fov": true})
	check(is_zero_approx(malformed.volume) and malformed.sensitivity == 1.0 and not malformed.invert_y and malformed.fixed_fov, "sanitizes sparse/malformed local data")
	current_scene.queue_free()
	await process_frame
	await process_frame
	finish("preferences")

func tick(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func press(code: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await tick(2)

func check(ok: bool, title: String) -> void:
	checks += 1
	print("QA ", "PASS" if ok else "FAIL", " | ", title)
	if not ok:
		failures.append(title)

func finish(session: String) -> void:
	print("WUGANG_QA ", JSON.stringify({"session":session, "checks":checks, "passed":failures.is_empty(), "failures":failures}))
	quit(0 if failures.is_empty() else 1)
