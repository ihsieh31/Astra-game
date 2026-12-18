extends SceneTree
## Runs the shipping scene and freezes only the smoke's phase, not its visual
## algorithm. Compare ON/OFF in the same rainy/neutral scene.
var out := ""
var field: MultiMeshInstance3D
var lens: Camera3D
var rows: Array[Dictionary] = []
var images: Dictionary[String,Image] = {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	out = OS.get_environment("WUGANG_DINER_STEAM_FRAMES")
	if not out.is_absolute_path() or DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		quit(2); return
	if DirAccess.make_dir_recursive_absolute(out)!=OK or change_scene_to_file("res://shell/main.tscn")!=OK:
		quit(2); return
	await scene_changed
	field = current_scene.find_child("DinerVentSteam",true,false) as MultiMeshInstance3D
	if not field:
		quit(1); return
	lens = Camera3D.new()
	lens.fov=52.
	lens.near=.045
	current_scene.add_child(lens)
	lens.current=true
	# Keep night rain for the first six comparisons. The camera at the
	# cooking window is under the canopy, allowing a stationary control.
	lens.global_position=Vector3(-6.98,1.49,18.48)
	lens.look_at(Vector3(-8.30,1.66,17.67),Vector3.UP)
	for i in 3:
		await RenderingServer.frame_post_draw
	if not await _capture("rain_close_off",-1.,false): return
	if not await _capture("rain_close_a",.18,true): return
	if not await _capture("rain_close_b",.53,true): return
	if not await _capture("rain_close_c",.84,true): return
	lens.global_position=Vector3(-4.55,1.69,19.08)
	lens.look_at(Vector3(-7.89,1.63,17.32),Vector3.UP)
	if not await _capture("rain_walk_a",.18,true): return
	if not await _capture("rain_walk_b",.53,true): return
	current_scene.get_node("Weather").set_rain_intensity(0.)
	lens.global_position=Vector3(-6.98,1.49,18.48)
	lens.look_at(Vector3(-8.30,1.66,17.67),Vector3.UP)
	if not await _capture("dry_close_a",.18,true): return
	if not await _capture("dry_close_b",.53,true): return
	var vent_roi := Rect2(.48,.29,.60-.48,.67-.29)
	var presence := _compare("rain_close_off","rain_close_a",vent_roi)
	var curl := _compare("rain_close_a","rain_close_b",vent_roi)
	var dry := _compare("rain_close_a","dry_close_a",vent_roi)
	var control := _compare("rain_close_off","rain_close_a",Rect2(.07,.34,.18,.33))
	var gates := {"visible":presence>.035, "moves":curl>.014, "independent_of_rain":dry<.005, "static_control":control<.004}
	var report := FileAccess.open(out.path_join("render.json"),FileAccess.WRITE)
	if not report:
		quit(2); return
	report.store_string(JSON.stringify({"adapter":RenderingServer.get_video_adapter_name(), "renderer":RenderingServer.get_current_rendering_method(), "rows":rows,"local_pixel_fractions":[presence,curl,dry,control],"gates":gates},"  ")+"\n")
	report.close()
	print("DINER_STEAM_RENDER ",rows.size()," frames ",gates)
	quit(1 if gates.values().has(false) else 0)

func _capture(which: String, t: float, enabled: bool) -> bool:
	field.visible=enabled
	(field.material_override as ShaderMaterial).set_shader_parameter("sample_time",t)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if not image or image.is_empty() or image.save_png(out.path_join(which+".png"))!=OK:
		quit(1);return false
	images[which]=image
	rows.append({"frame":which,"phase":t,"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)})
	return true


func _compare(a: String,b: String,uv: Rect2) -> float:
	var u := images[a]
	var v := images[b]
	var size := Vector2(u.get_size())
	var total := 0
	var changes := 0
	for y in range(floori(uv.position.y*size.y),floori(uv.end.y*size.y),3):
		for x in range(floori(uv.position.x*size.x),floori(uv.end.x*size.x),3):
			var q := u.get_pixel(x,y)
			var p := v.get_pixel(x,y)
			var delta := maxf(absf(q.r-p.r),maxf(absf(q.g-p.g),absf(q.b-p.b)))
			changes += int(delta>(8./255.))
			total+=1
	return float(changes)/maxi(total,1)
