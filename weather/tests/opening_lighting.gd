extends "res://district/tests/opening_walk_reel.gd"
## Native entry through the title. Reuse the opening walk's key/axis helpers.
## --compare-only also captures a prior checkout without the fixture names.
var results := {}
var compare_only := false
var lens: Camera3D
var frame_size := Vector2i.ZERO
var out_path := ""
var problems: Array[String] = []

func _run() -> void:
	var flags := OS.get_cmdline_user_args()
	compare_only = flags.has("--compare-only")
	out_path = OS.get_environment("WUGANG_LIGHTING")
	var method := RenderingServer.get_current_rendering_method()
	if DisplayServer.get_name() == "headless" or not out_path.is_absolute_path() or flags.has("--wugang-smoke") or method != OS.get_environment("WUGANG_EXPECT_RENDERER"):
		printerr("Need a native display, WUGANG_LIGHTING, WUGANG_EXPECT_RENDERER and the normal title.")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(out_path) != OK:
		quit(2)
		return
	RenderingServer.render_loop_enabled = false
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
		quit(2)
		return
	await scene_changed
	var harbor := flags.has("--harbor-look") and method == "forward_plus"
	if not paused or not root.gui_get_focus_owner() is Button:
		printerr("Missing focused start button")
		quit(1)
		return
	results = {"adapter":RenderingServer.get_video_adapter_name(), "renderer":method, "harbor":harbor, "compare_only":compare_only, "frames":{}}
	await _draw("title")
	for down in [true,false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_ENTER
		key.keycode = KEY_ENTER
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await _advance(2)
	for i in 120:
		if not paused: break
		await process_frame
	if paused:
		printerr("Enter did not start the game")
		quit(1)
		return
	actor = get_first_node_in_group("player")
	weather = current_scene.get_node_or_null("Weather")
	lens = root.get_camera_3d()
	if not actor or not weather or not actor.is_ancestor_of(lens):
		printerr("Missing mounted gameplay camera or Weather")
		quit(1)
		return
	var sky: WorldEnvironment = weather.get_node("BlueHour")
	var env := sky.environment
	if sky.has_meta(&"wugang_harbor_look") != harbor or env.ssr_enabled != harbor or env.ssao_enabled != harbor or env.glow_enabled != harbor:
		problems.append("unexpected profile")
	await _advance(24)
	await _stop("spawn")
	if await _axis(-4.05,true) and await _axis(16.4,false) and await _axis(-6.32,true):
		await _stop("canopy")
	if failure.is_empty() and await _axis(-5.49,true):
		await _stop("threshold")
	if failure.is_empty() and await _axis(.06,true):
		await _stop("cleared_canopy")
	if failure.is_empty():
		_key(KEY_W,true)
		_key(KEY_SHIFT,true)
		await _advance(68)
		await _stop("running")
		_key(KEY_SHIFT,false)
		_key(KEY_W,false)
		await _advance(20)
	if failure.is_empty() and await _axis(-22.,false,true) and await _axis(-58.,false,true):
		await _stop("quay")
	if failure.is_empty() and await _axis(-71.,false,true):
		await _stop("pier")
	if not failure.is_empty():
		problems.append(failure)
	results["problems"] = problems
	var file := FileAccess.open(out_path.path_join("lighting.json"),FileAccess.WRITE)
	if not file:
		quit(2)
		return
	file.store_string(JSON.stringify(results,"  ")+"\n")
	file.close()
	print("OPENING_LIGHTING ",method," harbor=",harbor," failures=",problems)
	quit(0 if problems.is_empty() else 1)

func _draw(label: String) -> Image:
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	if not frame or frame.is_empty() or frame.save_png(out_path.path_join(label+".png")) != OK:
		printerr("Missing capture ",label)
		quit(2)
		return null
	frame_size = frame.get_size()
	if label == "title":
		results.frames[label] = {"tick":physics_ticks,"title_only":get_nodes_in_group("player").is_empty(),"size":str(frame.get_size())}
	else:
		results.frames[label] = {"tick":physics_ticks,"p":str(actor.global_position),"camera":str(lens.global_transform),"fov":lens.fov,"shelter":_shelter(),"size":str(frame.get_size())}
	print("LIGHTING_FRAME ",label," ",results.frames[label])
	return frame

func _stop(label: String) -> void:
	paused = true
	Engine.time_scale = 0.
	await _draw(label)
	if not compare_only:
		if label == "spawn":
			await _reflection()
		if label == "canopy":
			await _lanterns()
	Engine.time_scale = 1.
	paused = false

# Reflect the real lamp across the road plane, then project it with the
# current gameplay lens. Compare only this light's specular component.
func _reflection() -> void:
	var lamp := current_scene.get_node_or_null("HarborDistrict/CafeCounter") as OmniLight3D
	if not lamp or not lamp.shadow_enabled:
		problems.append("missing shadowed cafe bulb")
		return
	var film: float = weather.rain_intensity
	var specular := lamp.light_specular
	var streaks := weather.get_node("RainStreaks") as MultiMeshInstance3D
	var impacts := weather.get_node("WetRoadImpacts") as MultiMeshInstance3D
	var streaks_visible := streaks.visible
	var impacts_visible := impacts.visible
	var reflected := lamp.global_position
	reflected.y = -reflected.y
	# Camera unproject_position uses canvas-scaled coordinates; tests read
	# real framebuffer texels. Project directly into the captured resolution.
	var v := lens.get_camera_transform().affine_inverse() * reflected
	var clip := lens.get_camera_projection() * Vector4(v.x,v.y,v.z,1.)
	if clip.w <= 0.:
		problems.append("counter reflection behind camera")
		return
	var ndc := Vector2(clip.x,clip.y) / clip.w
	var center := Vector2i((ndc * Vector2(.5,-.5) + Vector2(.5,.5)) * Vector2(frame_size))
	var radius := roundi(frame_size.y * .058)
	var bounds := Rect2i(center-Vector2i.ONE*radius, Vector2i.ONE*(2*radius))
	if not Rect2i(Vector2i.ZERO,frame_size).encloses(bounds):
		problems.append("counter reflection outside camera at %s in %s" % [center,frame_size])
		return
	var delta := {}
	for mode in ["wet","dry"]:
		weather.set_rain_intensity(film if mode == "wet" else 0.)
		streaks.hide()
		impacts.hide()
		var lit := await _draw(mode)
		lamp.light_specular = 0.
		var matte := await _draw(mode+"_no_counter_specular")
		lamp.light_specular = specular
		delta[mode] = _changed(lit,matte,bounds)
	weather.set_rain_intensity(film)
	streaks.visible = streaks_visible
	impacts.visible = impacts_visible
	results["counter_reflection"] = {"projected":str(center),"radius":radius,"delta":delta}
	if delta.wet < .025 or delta.wet < 2.*delta.dry:
		problems.append("missing or equally strong dry counter reflection")
	print("COUNTER_REFLECTION ",results.counter_reflection)

func _lanterns() -> void:
	var lights := current_scene.find_children("DinerLantern*","SpotLight3D",true,false)
	if lights.size() != 3:
		problems.append("missing lanterns")
		return
	var lit := await _draw("lanterns")
	for light: SpotLight3D in lights:
		light.hide()
	var unlit := await _draw("lanterns_off")
	for light: SpotLight3D in lights:
		light.show()
		light.shadow_enabled = false
	var no_shadow := await _draw("lanterns_no_shadow")
	for light: SpotLight3D in lights:
		light.shadow_enabled = true
	# Sample clothing and the ground at foot level on the same camera.
	var coat := _region(.415,.51,.043,.14)
	var paving := _region(.34,.79,.16,.14)
	var cloth_delta := _changed(lit,unlit,coat)
	var paving_delta := _changed(lit,unlit,paving)
	var shadow_delta := _changed(no_shadow,lit,paving)
	results["lanterns"] = {"coat":cloth_delta,"paving":paving_delta,"shadow":shadow_delta}
	if cloth_delta < .05 or paving_delta < .1 or shadow_delta < .01:
		problems.append("lanterns did not illuminate the jacket and cast a shadow onto the sidewalk")
	print("LANTERN_RESPONSE ",results.lanterns)

func _region(x: float,y: float,w: float,h: float) -> Rect2i:
	return Rect2i(Vector2(x,y)*Vector2(frame_size),Vector2(w,h)*Vector2(frame_size))

func _changed(a: Image,b: Image,roi: Rect2i) -> float:
	var changed := 0
	for y in range(roi.position.y,roi.end.y):
		for x in range(roi.position.x,roi.end.x):
			if a.get_pixel(x,y).r - b.get_pixel(x,y).r > 8./255.:
				changed += 1
	return float(changed)/float(roi.get_area())
