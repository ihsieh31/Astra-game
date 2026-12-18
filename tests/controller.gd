extends SceneTree
## Synthetic joypad events via Godot's real InputMap and gameplay pipeline.
## Neither a physical-controller nor a platform compatibility test.
var checks: int = 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(2)
		return
	await scene_changed
	await _ticks(8)
	_check(paused, "launch paused menu")
	var focused := root.gui_get_focus_owner()
	_button(JOY_BUTTON_DPAD_DOWN, true)
	await _ticks(2)
	_button(JOY_BUTTON_DPAD_DOWN, false)
	_check(root.gui_get_focus_owner() != focused, "D-pad moves menu focus down")
	_button(JOY_BUTTON_DPAD_UP, true)
	await _ticks(2)
	_button(JOY_BUTTON_DPAD_UP, false)
	_check(root.gui_get_focus_owner() == focused, "D-pad moves menu focus up")
	var shell: Node = current_scene
	_check(get_nodes_in_group("player").is_empty(), "gamepad title is ready before player creation")
	_button(JOY_BUTTON_A, true)
	await _ticks(2)
	_button(JOY_BUTTON_A, false)
	for i in 120:
		if not paused: break
		await process_frame
	var actor: CharacterBody3D = get_first_node_in_group("player")
	if not is_instance_valid(actor):
		quit(3)
		return
	await _ticks(20)
	_check(not paused and bool(shell.get("entered")), "south face button confirms title")
	var origin := actor.global_position
	_axis(JOY_AXIS_LEFT_Y, -0.09)
	await _ticks(17)
	_check(actor.global_position.distance_to(origin) < 0.025, "left stick deadzone")
	_axis(JOY_AXIS_LEFT_Y, -0.65)
	await _ticks(50)
	var pace := actor.get_real_velocity().length()
	_check(pace > 0.82 and pace < 1.65 and actor.global_position.z < origin.z - 0.36, "left stick walks at analog pace")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.95)
	await _ticks(40)
	_check(actor.get_real_velocity().length() > pace * 2.1, "left trigger sprints")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0)
	_axis(JOY_AXIS_LEFT_Y, 0)
	await _ticks(38)
	var before := float(actor.get("orbit_yaw"))
	_axis(JOY_AXIS_RIGHT_X, 0.07)
	await _ticks(19)
	_check(is_equal_approx(float(actor.get("orbit_yaw")), before), "right stick deadzone")
	_axis(JOY_AXIS_RIGHT_X, 0.87)
	await _ticks(20)
	var after := float(actor.get("orbit_yaw"))
	_check(angle_difference(before, after) < -0.32, "right stick changes gameplay camera")
	_axis(JOY_AXIS_RIGHT_X, 0)
	_button(JOY_BUTTON_X, true)
	await _ticks(2)
	_check(Input.is_action_pressed("interact"), "west face button maps to story interaction")
	_button(JOY_BUTTON_X, false)
	_button(JOY_BUTTON_A, true)
	await _ticks(6)
	_button(JOY_BUTTON_A, false)
	_check(not actor.is_on_floor() and actor.velocity.y > 0, "south face button jumps")
	_button(JOY_BUTTON_START, true)
	await _ticks(4)
	_button(JOY_BUTTON_START, false)
	_check(paused, "Start pauses")
	_button(JOY_BUTTON_START, true)
	await _ticks(4)
	_button(JOY_BUTTON_START, false)
	_check(not paused, "Start resumes")
	print("WUGANG_QA ", JSON.stringify({"session":"controller", "checks":checks, "passed":failures.is_empty(), "failures":failures}))
	current_scene.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _ticks(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func _axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _button(button: JoyButton, value: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _check(ok: bool, name: String) -> void:
	checks += 1
	print("QA ", "PASS" if ok else "FAIL", " | ", name)
	if not ok:
		failures.append(name)
