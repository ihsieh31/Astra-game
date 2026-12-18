extends SceneTree
## Real *application/render-loop* timing at fixed camera angles in the running
## game. Distinct post-draw timestamps exclude setup, readbacks and PNG writes.
const LOOK := preload("res://renderlab/look.gd")
const SHOTS := [
	["arcade",Vector3(0,0.16,19),0.06,-0.075],
	["landing",Vector3(0,0.16,-58),0.03,-0.045],
]
var out := ""
var frames := 24
var warm := 8
var method := ""
var requested := ""
var apply_look := false
var evidence: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = OS.get_environment("WUGANG_LAB_OUT")
	requested = OS.get_environment("WUGANG_EXPECT_RENDERER")
	if not out.is_absolute_path() or requested not in ["forward_plus","gl_compatibility"] or not args.has("--wugang-smoke"):
		fail("Pass an absolute WUGANG_LAB_OUT, exact WUGANG_EXPECT_RENDERER and -- --wugang-smoke.")
		return
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--fixed-fps") or arg == "--write-movie":
			fail("A fixed simulation clock/movie capture cannot qualify this wall-clock run.")
			return
	method = RenderingServer.get_current_rendering_method()
	if method != requested or DisplayServer.get_name() == "headless" or (requested == "forward_plus" and not LOOK.supported()):
		fail("Requested renderer did not start: actual=" + method)
		return
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		fail("Output directory unavailable.")
		return
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
		fail("Failed to start shipping main scene.")
		return
	await scene_changed
	var use_look := args.has("--harbor-look")
	var worlds := current_scene.find_children("*","WorldEnvironment",true,false)
	if worlds.size() != 1:
		fail("Expected one authored game environment")
		return
	var env_node := worlds[0] as WorldEnvironment
	# Observe the shipping entry point before ever calling the idempotence probe.
	# A lab-only installation would conceal an unhooked desktop launch option.
	apply_look = env_node.has_meta(&"wugang_harbor_look")
	if apply_look != use_look:
		fail("The shipping entry scene did not honor the requested look")
		return
	var e := env_node.environment
	if not e:
		fail("Missing world Environment")
		return
	if use_look and (not apply_look or not e.ssao_enabled or not e.ssr_enabled or not e.glow_enabled or not LOOK.apply(current_scene) or env_node.environment != e):
		fail("Requested look could not be installed")
		return
	var subject := get_first_node_in_group("player") as CharacterBody3D
	if not subject:
		fail("No player in main scene")
		return
	var n := OS.get_environment("WUGANG_LAB_FRAMES")
	if n.is_valid_int():
		frames = clampi(int(n), 10, 600)
	var start := Time.get_ticks_usec()
	for shot in SHOTS:
		subject.global_position = shot[1]
		subject.velocity = Vector3.ZERO
		subject.set("orbit_yaw",shot[2])
		subject.set("orbit_pitch",shot[3])
		var warm_start := Time.get_ticks_usec()
		for i in warm:
			await RenderingServer.frame_post_draw
		var warm_ms := (Time.get_ticks_usec()-warm_start)/1000.0
		var ms := PackedFloat64Array()
		var t0 := Time.get_ticks_usec()
		for i in frames:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			ms.append((now-t0)/1000.0)
			t0=now
		var draws := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var tris := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var read_start := Time.get_ticks_usec()
		var frame := root.get_texture().get_image()
		var read_ms := (Time.get_ticks_usec()-read_start)/1000.0
		if not frame or frame.is_empty() or frame.get_width() < 320 or frame.get_height() < 180:
			fail("No eligible native viewport.")
			return
		var luma := PackedFloat32Array()
		for y in range(frame.get_height()/5, int(frame.get_height()*0.88), 5):
			for x in range(frame.get_width()/5, int(frame.get_width()*0.92), 5):
				luma.append(frame.get_pixel(x,y).get_luminance())
		luma.sort()
		var p01 := luma[floori(luma.size()*0.01)]
		var p99 := luma[floori(luma.size()*0.99)]
		if p99-p01 < 0.05 or frame.save_png(out.path_join(str(shot[0])+".png")) != OK:
			fail("Blank image or PNG write failed.")
			return
		var row := {"shot":shot[0],"width":frame.get_width(),"height":frame.get_height(),
			"warmup_frames":warm,"warmup_wall_ms":warm_ms,"readback_wall_ms":read_ms,"n":ms.size(),"p50_ms":_q(ms,.5),"p95_ms":_q(ms,.95),"max_ms":_q(ms,1.0),
			"draw_calls_last_frame":draws,"primitives_last_frame":tris,"luma_p01":p01,"luma_p99":p99,"wall_ms":Array(ms)}
		evidence.append(row)
		print("WUGANG_RENDERLAB_SHOT ",shot[0]," ",ms.size()," render-loop intervals, p50=",row.p50_ms," p95=",row.p95_ms)
	var result := {"godot":Engine.get_version_info().string,"renderer":method,
		"driver":RenderingServer.get_current_rendering_driver_name(),"adapter":RenderingServer.get_video_adapter_name(),
		"adapter_type":RenderingServer.get_video_adapter_type(),"display":DisplayServer.get_name(),"look":apply_look,
		"profile_flags":{"ssao":e.ssao_enabled,"ssr":e.ssr_enabled,"glow":e.glow_enabled},
		"elapsed_including_readbacks_ms":(Time.get_ticks_usec()-start)/1000.0,"shots":evidence}
	var f := FileAccess.open(out.path_join("measurement.json"),FileAccess.WRITE)
	if not f:
		fail("Cannot write evidence.")
		return
	f.store_string(JSON.stringify(result,"  ")+"\n")
	f.close()
	print("WUGANG_RENDERLAB_OK ",method," look=",apply_look," adapter=",result.adapter)
	quit(0)

func _q(values: PackedFloat64Array, fraction: float) -> float:
	var ordered := values.duplicate()
	ordered.sort()
	return ordered[maxi(0, ceili(ordered.size()*fraction)-1)]

func fail(reason: String) -> void:
	printerr("WUGANG_RENDERLAB_FAIL ",reason)
	quit(2)
