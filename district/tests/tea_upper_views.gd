extends SceneTree
## Compare actual game frames at matched player, eye-level and inspection
## positions. Neutral inspection changes light only, not the architecture.
var out: String
var rows: Dictionary = {}

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	out=OS.get_environment("WUGANG_TEA_VIEWS")
	if not out.is_absolute_path() or DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		quit(2);return
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		quit(2);return
	RenderingServer.render_loop_enabled=false
	if change_scene_to_file("res://shell/main.tscn")!=OK:
		quit(2);return
	await scene_changed
	var subject := get_first_node_in_group("player") as CharacterBody3D
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_W
	key.pressed=true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	for i in 425:
		await physics_frame
	key=key.duplicate()
	key.pressed=false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	for i in 8:
		await physics_frame
	paused=true
	if not await _frame("following"):return
	var cam := Camera3D.new()
	cam.fov=54.
	current_scene.add_child(cam)
	cam.current=true
	cam.global_position=Vector3(-1.77,1.73,6.72)
	cam.look_at(Vector3(-8.90,3.54,2.02),Vector3.UP)
	if not await _frame("wet_street"):return
	cam.global_position=Vector3(-6.42,4.21,5.26)
	cam.look_at(Vector3(-9.05,4.48,2.9),Vector3.UP)
	if not await _frame("wet_close"):return
	cam.global_position=Vector3(-7.06,1.62,2.56)
	cam.look_at(Vector3(-9.36,1.49,.72),Vector3.UP)
	if not await _frame("wet_display"):return
	var sky := current_scene.find_children("*","WorldEnvironment",true,false)[0] as WorldEnvironment
	var daylight:=Environment.new()
	daylight.background_mode=Environment.BG_COLOR
	daylight.background_color=Color("7a8388")
	daylight.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	daylight.ambient_light_energy=.61
	daylight.ambient_light_color=Color("eeece0")
	sky.environment=daylight
	current_scene.get_node("Weather").set_rain_intensity(0.)
	for n in current_scene.find_children("*","Light3D",true,false):
		(n as Light3D).hide()
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-43.,29.,-3.)
	sun.light_energy=.86
	sun.shadow_enabled=true
	current_scene.add_child(sun)
	if not await _frame("neutral_display"):return
	cam.global_position=Vector3(-6.42,4.21,5.26)
	cam.look_at(Vector3(-9.05,4.48,2.9),Vector3.UP)
	if not await _frame("neutral_close"):return
	cam.global_position=Vector3(-1.77,1.73,6.72)
	cam.look_at(Vector3(-8.90,3.54,2.02),Vector3.UP)
	if not await _frame("neutral_street"):return
	var f:=FileAccess.open(out.path_join("view.json"),FileAccess.WRITE)
	if not f:quit(2);return
	f.store_string(JSON.stringify({"frames":rows,"actor_pos":[subject.position.x,subject.position.y,subject.position.z],"driver":RenderingServer.get_video_adapter_name()},"  ")+"\n")
	f.close()
	print("TEA_UPPER_VIEWS frames=",rows.size()," checkpoint=",subject.position)
	quit(0)

func _frame(label:String)->bool:
	RenderingServer.render_loop_enabled=true
	for i in 2:
		await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	if not pic or pic.is_empty() or pic.save_png(out.path_join(label+".png"))!=OK:
		quit(1);return false
	rows[label]={"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}
	RenderingServer.render_loop_enabled=false
	return true
