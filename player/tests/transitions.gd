extends SceneTree
## Key edges reach the real main scene. Distances are in metres per 60 Hz tick;
## these bounds cover pose discontinuities, not hardware animation quality.
var actor: CharacterBody3D
var rig: Node3D
var boots: Array[Node3D] = []
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(2); return
	await scene_changed
	await _ticks(30)
	actor = get_first_node_in_group("player") as CharacterBody3D
	if not actor:
		quit(3); return
	rig = actor.get("avatar")
	boots.assign([rig.find_child("BootL", true, false), rig.find_child("BootR", true, false)])
	var pelvis: Node3D = rig.find_child("Pelvis", true, false)
	var jacket: Node3D = rig.find_child("Jacket", true, false)
	var head: Node3D = rig.find_child("Head", true, false)
	_key(KEY_W, true)
	await _ticks(65)
	check(absf(actor.get_real_velocity().length()-2.05)<.03, "walking speed retained")
	_key(KEY_SHIFT, true)
	await _ticks(66)
	check(absf(actor.get_real_velocity().length()-5.25)<.03, "sprinting speed retained")
	var brake_from := actor.global_position
	_key(KEY_W, false)
	_key(KEY_SHIFT, false)
	var brake_lean := -INF
	for i in 42:
		await physics_frame
		brake_lean = maxf(brake_lean, jacket.rotation.x)
	var brake_distance := brake_from.distance_to(actor.global_position)
	check(brake_distance>.75 and brake_distance<.9, "physical stopping distance retained")
	check(brake_lean>.037, "shoulders visibly counter braking momentum")
	await _ticks(35)
	var rest_offset := absf(boots[0].position.z-boots[1].position.z)
	var parked := [boots[0].global_position, boots[1].global_position]
	await _ticks(25)
	var drift := maxf(boots[0].global_position.distance_to(parked[0]), boots[1].global_position.distance_to(parked[1]))
	check(rest_offset>.05 and rest_offset<.16 and drift<.004, "settled weight over asymmetric, stationary boots")
	_key(KEY_D, true)
	var head_lead := 0.0
	var turning_roll := 0.0
	var min_separation := INF
	var pivot_slip := 0.0
	var last_ground := [boots[0].global_position, boots[1].global_position]
	for i in 30:
		await physics_frame
		min_separation = minf(min_separation, boots[1].position.x - boots[0].position.x)
		if i < 12:
			var l: Vector3 = boots[0].global_position - last_ground[0]
			var r: Vector3 = boots[1].global_position - last_ground[1]
			pivot_slip += minf(Vector2(l.x,l.z).length(), Vector2(r.x,r.z).length())
		last_ground = [boots[0].global_position, boots[1].global_position]
		if i < 10:
			# Rightward input turns the character clockwise (negative Y).
			head_lead = maxf(head_lead, -wrapf(jacket.rotation.y + head.rotation.y, -PI, PI))
			turning_roll = maxf(turning_roll, -pelvis.rotation.z)
	check(head_lead>.045 and turning_roll>.008, "eyes and weight lead into the turn")
	check(pivot_slip < .105, "support passes between feet without skating through pivot")
	check(min_separation > .09, "feet keep distinct tracks through quarter turn")
	await _ticks(18)
	var spread := absf(boots[1].position.z-boots[0].position.z)
	_key(KEY_D, false)
	var hop := await _jump_trace()
	check(hop.height>.70 and hop.height<.85 and hop.landed, "jump apex and ground recovery retained")
	check(hop.takeoff<.095 and hop.touchdown<.095, "ankles stay continuous on takeoff and contact")
	check(hop.flex_tick>=2 and hop.flex_tick<=10 and hop.flex>.013, "landing pressure peaks after first contact and releases")
	var standing_hop := await _jump_trace()
	check(standing_hop.takeoff<.075 and standing_hop.touchdown<.095 and standing_hop.height>.70, "standing jump also settles smoothly")
	# Back on the open lane, retain sprint input through launch and reception.
	_key(KEY_W, true)
	_key(KEY_SHIFT, true)
	await _ticks(48)
	var running_hop := await _jump_trace()
	check(running_hop.takeoff<.12 and running_hop.touchdown<.115 and running_hop.landed, "full-stride jump keeps both motion boundaries continuous")
	_key(KEY_W, false)
	_key(KEY_SHIFT, false)
	print("WUGANG_TRANSITIONS checks=", checks, " failures=", failures, " clip=", {"brake_m": brake_distance, "brake_pitch": brake_lean, "rest_split_m": rest_offset, "rest_drift_m": drift, "head_lead_rad": head_lead, "turn_roll_rad": turning_roll, "pivot_lowest_boot_travel_m": pivot_slip, "prejump_spread_m": spread, "moving": hop, "standing": standing_hop, "sprinting": running_hop})
	quit(0 if failures.is_empty() else 1)

func _jump_trace() -> Dictionary:
	var pelvis: Node3D = rig.find_child("Pelvis", true, false)
	var last := [boots[0].position, boots[1].position]
	var floor_y := actor.global_position.y
	var was_grounded := actor.is_on_floor()
	var takeoff := 99.0
	var touchdown := 99.0
	var apex := 0.0
	var landed_at := -1
	var lowest_tick := 0
	var landing_height := 0.0
	var flex := 0.0
	_key(KEY_SPACE, true)
	for i in 90:
		if i==3: _key(KEY_SPACE, false)
		await physics_frame
		var grounded := actor.is_on_floor()
		var displacement := maxf(boots[0].position.distance_to(last[0]), boots[1].position.distance_to(last[1]))
		if was_grounded and not grounded:
			takeoff=displacement
		if grounded and not was_grounded:
			touchdown=displacement
			landed_at=i
			landing_height=pelvis.position.y
		if landed_at>=0 and i-landed_at<=12 and landing_height-pelvis.position.y>flex:
			flex=landing_height-pelvis.position.y
			lowest_tick=i-landed_at
		apex=maxf(apex, actor.global_position.y-floor_y)
		last=[boots[0].position, boots[1].position]
		was_grounded=grounded
	return {"height":apex, "takeoff":takeoff, "touchdown":touchdown, "landed":landed_at>=0 and actor.is_on_floor(), "flex_tick":lowest_tick, "flex":flex}

func _ticks(n: int) -> void:
	for i in n: await physics_frame

func _key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok: failures.append(label)
	print("TRANSITIONS ", "PASS " if ok else "FAIL ", label)
