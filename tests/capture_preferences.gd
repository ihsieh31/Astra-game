extends SceneTree
## Graphical-only checks for the actual title + comfort panel layout.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless" or change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(2)
		return
	await scene_changed
	for i in 6:
		await process_frame
	if not await save("title"):
		quit(3)
		return
	var title: CanvasLayer = current_scene.get("title")
	var button := title.find_child("PreferencesButton", true, false) as Button
	button.grab_focus()
	for state in [true,false]:
		var a := InputEventJoypadButton.new()
		a.button_index = JOY_BUTTON_A
		a.pressed = state
		Input.parse_input_event(a)
		Input.flush_buffered_events()
		await process_frame
	if not await save("comfort"):
		quit(4)
		return
	quit(0)

func save(label: String) -> bool:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if not image or image.is_empty():
		return false
	var path := ProjectSettings.globalize_path("res://artifacts/qa-" + label + ".png")
	if image.save_png(path) != OK:
		return false
	print("Captured ", label, " at ", image.get_size())
	return true
