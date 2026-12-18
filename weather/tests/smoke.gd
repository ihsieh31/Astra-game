extends SceneTree
## Run through the Godot CLI after importing the project:
##   godot --headless --path . --script res://weather/tests/smoke.gd
## Under a real display the same test verifies rain changes framebuffer pixels.

const SCENE := preload("res://weather/weather.tscn")
var _failures := 0

func _initialize() -> void:
	_check.call_deferred()

func _require(passed: bool, reason: String) -> void:
	if not passed:
		_failures += 1
		push_error(reason)

func _check() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var weather := SCENE.instantiate()
	world.add_child(weather)
	var environment: Environment = weather.get_node("BlueHour").environment
	var key: DirectionalLight3D = weather.get_node("OvercastKey")
	var rain: MultiMeshInstance3D = weather.get_node("RainStreaks")
	var rings: MultiMeshInstance3D = weather.get_node("WetRoadImpacts")
	var ambience: AudioStreamPlayer = weather.get_node("HarborRainLoop")
	_require(environment.sky != null and environment.fog_enabled, "missing analytical sky or atmospheric fog")
	_require(key.shadow_enabled, "missing shadowed overcast key")
	_require(rain.multimesh.instance_count == 2200 and rings.multimesh.instance_count == 1350, "unexpected instancing budget")
	_require(rain.multimesh.use_custom_data and rings.multimesh.use_custom_data, "missing drop dispersion data")
	_require(ambience.stream.loop and absf(ambience.stream.get_length() - 16.0) < 0.005, "ambience should be a 16 s loop")

	weather.set_rain_intensity(-1.0)
	_require(not rain.visible and not rings.visible, "zero rainfall still drawing")
	_require(is_zero_approx(weather.rain_intensity), "negative rainfall not clamped")
	var light_ambience := ambience.volume_db
	weather.set_rain_intensity(2.0)
	_require(rain.visible and rings.visible, "nonzero rainfall not drawing")
	_require(is_equal_approx(weather.rain_intensity, 1.0), "rainfall above one not clamped")
	_require(ambience.volume_db > light_ambience, "rain mixer does not track intensity")

	if DisplayServer.get_name() != "headless":
		await _check_rendered(world, weather)
	ambience.stop()
	ambience.stream = null
	world.queue_free()
	await process_frame
	await process_frame
	if _failures == 0:
		print("WUGANG_WEATHER_OK")
	quit(1 if _failures else 0)

func _check_rendered(world: Node3D, weather: Node3D) -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.55, 14.0)
	camera.rotation_degrees.x = -8.2
	camera.current = true
	world.add_child(camera)
	var asphalt := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(16.0, 180.0)
	var road := StandardMaterial3D.new()
	road.albedo_color = Color(0.11, 0.14, 0.18)
	road.roughness = 0.47
	plane.material = road
	asphalt.mesh = plane
	world.add_child(asphalt)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var wet := root.get_texture().get_image()
	weather.set_rain_intensity(0.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var dry := root.get_texture().get_image()
	if wet.is_empty() or dry.is_empty() or wet.get_size() != dry.get_size():
		_require(false, "cannot read the two weather framebuffers")
		return
	wet.convert(Image.FORMAT_RGBA8)
	dry.convert(Image.FORMAT_RGBA8)
	var a := wet.get_data()
	var b := dry.get_data()
	var altered := 0
	for i in range(0, a.size(), 4):
		if absi(a[i + 2] - b[i + 2]) > 4:
			altered += 1
	var proportion := float(altered) / float(wet.get_width() * wet.get_height())
	print("WUGANG_WEATHER_FRAMEBUFFER_CHANGED %.4f%%" % (100.0 * proportion))
	_require(proportion > 0.00035, "rain/street impacts did not appear in the render")
	_require(proportion < 0.12, "precipitation overwhelms the rendered scene")
