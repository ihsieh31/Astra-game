extends SceneTree
## Internal graphical QA: invoke with X11/Wayland, not --headless.
func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Graphical driver required for capture.")
		quit(2)
		return
	var entry := load("res://shell/main.tscn") as PackedScene
	if not entry or not change_scene_to_packed(entry) == OK:
		quit(3)
		return
	await scene_changed
	for i in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if not image or image.is_empty():
		quit(4)
		return
	var path := ProjectSettings.globalize_path("res://artifacts/spawn-qa.png")
	var status := image.save_png(path)
	print("WUGANG_CAPTURE_STATUS=", status, " ", image.get_size())
	quit(0 if status == OK else 5)
