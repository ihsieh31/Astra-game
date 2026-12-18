extends SceneTree
## Actual opening spawn, physical input only, unchanged playing camera.
## Native runs render at labeled stops; --numbers-only also works headless.
## WUGANG_WALK_REEL=/abs/dir godot --fixed-fps 60 --resolution 960x540 \
##   --script res://district/tests/opening_walk_reel.gd -- --wugang-smoke
var actor: CharacterBody3D
var weather: Node
var dest := ""
var numeric := false
var physics_ticks := 0
var held: Dictionary = {}
var reports: Array[Dictionary] = []
var failure := ""
var submission_audit := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var flags := OS.get_cmdline_user_args()
	numeric = flags.has("--numbers-only")
	submission_audit = flags.has("--submission-audit")
	dest = OS.get_environment("WUGANG_WALK_REEL")
	if not flags.has("--wugang-smoke") or (not numeric and (not dest.is_absolute_path() or DisplayServer.get_name() == "headless")):
		quit(2)
		return
	if not numeric and DirAccess.make_dir_recursive_absolute(dest) != OK:
		quit(2)
		return
	if not numeric:
		RenderingServer.render_loop_enabled = false
	if change_scene_to_file("res://shell/main.tscn") != OK:
		quit(2)
		return
	await scene_changed
	actor = get_first_node_in_group("player")
	weather = current_scene.get_node("Weather")
	await _advance(28)
	await _sample("spawn")
	# Approach via the curb gap, not through the noodle cart.
	if (await _axis(-4.05,true)) and (await _axis(16.4,false)) and (await _axis(-6.32,true)):
		await _sample("canopy")
		if _shelter() < .45:
			failure = "canopy endpoint is not sheltered"
	if failure.is_empty() and (await _axis(.06,true)):
		await _sample("cleared_canopy")
		if _shelter() > .20:
			failure = "open street reports overhead shelter"
	if failure.is_empty():
		_key(KEY_W,true)
		await _advance(29)
		await _sample("walk")
		_key(KEY_SHIFT,true)
		await _advance(45)
		await _sample("sprint")
		_key(KEY_SHIFT,false)
		_key(KEY_W,false)
		await _advance(12)
		await _sample("brake")
		if await _axis(26.0,false,true):
			await _sample("after_pivot")
	if failure.is_empty() and (await _axis(14.8,true,true)) and (await _axis(33.7,false,true)):
		await _sample("slope")
		if not (.28 < actor.position.y and actor.position.y < .50):
			failure = "unexpected middle ramp height"
	if failure.is_empty() and (await _axis(40.4,false)):
		await _sample("overlook")
		if not (.77 < actor.position.y and actor.position.y < .86):
			failure = "unexpected lookout height"
	for k: int in held.keys():
		_key(k,false)
	if not numeric:
		var file := FileAccess.open(dest.path_join("route.json"),FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify({"failure": failure,"adapter":RenderingServer.get_video_adapter_name(),"ticks":physics_ticks,"checkpoints":reports},"  ")+"\n")
			file.close()
	print("OPENING_WALK_REEL checkpoints=",reports," ticks=",physics_ticks," failure=",failure)
	quit(0 if failure.is_empty() else 1)

func _axis(goal: float, is_x: bool, can_run: bool = false) -> bool:
	var neg := KEY_A if is_x else KEY_W
	var pos := KEY_D if is_x else KEY_S
	for i in 740:
		var gap := goal - (actor.position.x if is_x else actor.position.z)
		if absf(gap) < .18:
			break
		_key(neg,gap<0.)
		_key(pos,gap>0.)
		_key(KEY_SHIFT,can_run and absf(gap)>3.5)
		await _advance(1)
	_key(neg,false)
	_key(pos,false)
	_key(KEY_SHIFT,false)
	await _advance(19)
	if absf(goal-(actor.position.x if is_x else actor.position.z)) > .42:
		failure = "blocked approaching %.2f on %s at %s" % [goal,"x" if is_x else "z",str(actor.position)]
		return false
	return failure.is_empty()

func _shelter() -> float:
	return weather.call("shelter_at",actor.global_position + Vector3.UP*1.58)

func _sample(label: String) -> void:
	var p := actor.global_position
	if not actor.is_on_floor() and failure.is_empty():
		failure = "unexpected airborne state at "+label
	reports.append({"name":label,"tick":physics_ticks,"p":[p.x,p.y,p.z],"grounded":actor.is_on_floor(),"shelter":_shelter()})
	if numeric:
		return
	paused = true
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	if submission_audit:
		# The first draw after a step is not necessarily a warm culling frame.
		# Equal fixed-clock frame counts keep both variants' visual phase equal.
		for i in 5: await RenderingServer.frame_post_draw
		reports.back()["draws"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		reports.back()["primitives"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var image := root.get_texture().get_image()
	if not image or image.save_png(dest.path_join(label+".png")) != OK:
		failure = "render missing for "+label
	RenderingServer.render_loop_enabled = false
	paused = false

func _advance(n: int) -> void:
	for i in n:
		await physics_frame
		physics_ticks+=1

func _key(code: Key, pressed: bool) -> void:
	if held.get(code,false) == pressed:
		return
	held[code] = pressed
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()
