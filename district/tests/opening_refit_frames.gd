extends SceneTree
## Same-camera comparison of the real opening district, not a new demo scene.
## WUGANG_REFIT_FRAMES=/absolute/path godot --resolution 960x540 \
##   --fixed-fps 60 --script res://district/tests/opening_refit_frames.gd -- --wugang-smoke
const VIEWS := [
	["crossing",Vector3(-1.35,1.58,24.36),Vector3(-1.65,.22,20.0)],
	["diner",Vector3(-4.35,1.73,19.94),Vector3(-7.89,1.88,17.27)],
	["service_window",Vector3(-6.98,1.49,18.48),Vector3(-8.30,1.66,17.67)],
	["shade",Vector3(-4.99,1.69,18.45),Vector3(-5.73,2.28,17.50)],
]
var evidence: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var out := OS.get_environment("WUGANG_REFIT_FRAMES")
	if DisplayServer.get_name() == "headless" or not out.is_absolute_path() or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		push_error("Provide a display, an absolute WUGANG_REFIT_FRAMES path and --wugang-smoke.")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(out) != OK or change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
		quit(2)
		return
	await scene_changed
	var lens := Camera3D.new()
	current_scene.add_child(lens)
	lens.fov = 53.
	lens.current = true
	for mode: String in ["wet", "neutral"]:
		if mode == "neutral":
			_set_neutral_inspection()
		for shot: Array in VIEWS:
			lens.global_position = shot[1]
			lens.look_at(shot[2],Vector3.UP)
			await process_frame
			await RenderingServer.frame_post_draw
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
	print("OPENING_REFIT_CAPTURE ", evidence.size(), " ", RenderingServer.get_video_adapter_name())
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
