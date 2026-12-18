extends SceneTree
## Staged facing directions on the actual production ramp; a separate route
## walks to and from this ramp with normal keys and no teleports.
var actor: CharacterBody3D
var rig: Node3D
var boot: Node3D
var baseline := 0.0
var checks := 0
var failures: Array[String] = []
var capture_frames := false

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--wugang-smoke") or change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(2)
		return
	await scene_changed
	capture_frames = OS.get_environment("WUGANG_CAPTURE_DIR").is_absolute_path() and DisplayServer.get_name() != "headless"
	if capture_frames: RenderingServer.render_loop_enabled=false
	await _ticks(34)
	actor = get_first_node_in_group("player") as CharacterBody3D
	if actor == null:
		quit(2)
		return
	rig = actor.get("avatar")
	boot = rig.find_child("BootL", true, false)
	baseline = boot.rotation.z
	_check(absf(baseline-.022)<.002, "flat lanes retain nominal boot roll")
	var ramp := Vector3(14.8, .60, 33.7)
	await _park(ramp, -PI*.5)
	var axis_east := boot.rotation.z-baseline
	var east_normal := actor.get_floor_normal().rotated(Vector3.UP,PI*.5)
	var expected := atan2(-east_normal.x,east_normal.y)
	var y := actor.global_position.y
	var p0 := actor.global_position
	_check(actor.is_on_floor() and y>.28 and y<.50, "main scene physical return ramp under the actor")
	_check(expected>.06 and absf(axis_east-expected)<.012, "east-facing sole follows the raised outer edge")
	await _ticks(22)
	_check(actor.global_position.distance_to(p0)<.002, "sole tilt leaves capsule and standing position unchanged")
	if not await _capture("east"): return
	await _park(ramp, PI*.5)
	var axis_west := boot.rotation.z-baseline
	_check(axis_west<-.06 and absf(axis_east+axis_west)<.020, "turning west mirrors the sole against the same plane")
	if not await _capture("west"): return
	await _park(ramp, 0.)
	_check(absf(boot.rotation.z-baseline)<.004 and absf(boot.rotation.x)>.06, "facing along the incline keeps roll neutral and pitch aligned")
	await _park(ramp, -PI*.5)
	Input.action_press(&"jump")
	await _ticks(22)
	Input.action_release(&"jump")
	_check(not actor.is_on_floor() and absf(boot.rotation.z-baseline)<.031, "ankle sheds bench roll while airborne")
	await _ticks(50)
	_check(actor.is_on_floor() and absf(boot.rotation.z-baseline-axis_east)<.035, "landing restores ramp contact roll")
	print("WUGANG_CROSSFALL checks=",checks," failures=",JSON.stringify(failures)," east_rad=",axis_east," west_rad=",axis_west," ramp_y=",y)
	current_scene.queue_free()
	await _ticks(3)
	quit(0 if failures.is_empty() else 1)

func _park(point:Vector3, yaw:float) -> void:
	actor.global_position=point
	actor.call("clear_motion")
	actor.set("visual_yaw",yaw)
	await _ticks(44)

func _ticks(n:int) -> void:
	for i in n: await physics_frame

func _check(ok:bool, condition:String) -> void:
	checks += 1
	if not ok: failures.append(condition)

func _capture(label:String) -> bool:
	var dir := OS.get_environment("WUGANG_CAPTURE_DIR")
	if not capture_frames:
		return true
	var cam := Camera3D.new()
	current_scene.add_child(cam)
	cam.current=true
	cam.fov=49.
	cam.global_position=actor.global_position+Vector3(.74,.43,.86)
	cam.look_at(actor.global_position+Vector3(0,.21,0))
	for hud: Node in get_nodes_in_group("wugang_play_hud"):hud.set("visible",false)
	RenderingServer.render_loop_enabled=true
	for i in 3:await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	RenderingServer.render_loop_enabled=false
	var ok:=frame!=null and not frame.is_empty() and frame.save_png(dir.path_join("crossfall-"+label+".png"))==OK
	cam.queue_free()
	if not ok: quit(3)
	return ok
