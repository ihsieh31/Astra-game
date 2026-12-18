extends SceneTree
## Same-camera comparison of the real opening district, not a new demo scene.
## WUGANG_HARDWARE_FRAMES=/absolute/path godot --resolution 960x540 \
##   --fixed-fps 60 --script res://district/tests/cafe_views.gd -- --wugang-smoke
const VIEWS := [
	["passing",Vector3(2.63,1.72,7.44),Vector3(7.91,2.31,.34)],
	["counter",Vector3(6.05,1.60,-3.00),Vector3(8.49,1.35,-2.91)],
	["tables",Vector3(5.21,2.98,3.08),Vector3(8.0,4.15,.13)],
]
var evidence: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var out := OS.get_environment("WUGANG_HARDWARE_FRAMES")
	if DisplayServer.get_name() == "headless" or not out.is_absolute_path() or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		push_error("Provide a display, an absolute WUGANG_HARDWARE_FRAMES path and --wugang-smoke.")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(out) != OK or change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
		quit(2)
		return
	await scene_changed
	for i in 5: await physics_frame
	paused=true
	var lens := Camera3D.new()
	current_scene.add_child(lens)
	lens.fov = 57.
	lens.current = true
	for mode: String in ["wet", "neutral"]:
		if mode == "neutral":
			_set_neutral_inspection()
		for shot: Array in VIEWS:
			lens.global_position = shot[1]
			lens.look_at(shot[2],Vector3.UP)
			await process_frame
			for i in 3: await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			var name := mode + "_" + str(shot[0])
			if not frame or frame.is_empty() or frame.save_png(out.path_join(name+".png")) != OK:
				quit(1)
				return
			evidence.append({"shot":name,"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)})
	var file := FileAccess.open(out.path_join("render.json"),FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_string(JSON.stringify(evidence,"  ")+"\n")
	file.close()
	print("HARDWARE_CAPTURE ", evidence.size(), " ", RenderingServer.get_video_adapter_name())
	quit(0)

func _set_neutral_inspection() -> void:
	# Debug inspection light, not a new game preset or part of the release art.
	var storm := current_scene.get_node_or_null("Weather")
	if storm:
		storm.set_rain_intensity(0.)
	for n: Node in current_scene.find_children("*","Light3D",true,false):
		(n as Light3D).hide()
	var env_node := current_scene.find_children("*","WorldEnvironment",true,false)[0] as WorldEnvironment
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("55595d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e0e2e5")
	env.ambient_light_energy = .58
	env_node.environment = env
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-43.,29.,0.)
	key.light_energy = .75
	key.shadow_enabled = true
	current_scene.add_child(key)
