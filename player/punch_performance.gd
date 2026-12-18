extends RefCounted
## Presentation only. The press/route still owns input, range, timing and saves.
## The machine supplies its moving handle, not an approximate landmark position.
const Press = preload("res://story/punch_press.gd")
const ATTENTION := 2.05
const MAX_YAW := 1.24
const PALM := .041
const PAD := .041
var press: Press
var aim := Vector2.ZERO
var hand_weight := 0.
var working_hand := -1
var _target_wrist := Vector3.ZERO
var _palm := Vector3.ZERO
var _frame: Transform3D
var _engaged := false
var _tracking := false
var _settle := 0.

func step(rig: Node3D, dt: float, speed: float, grounded: bool, upper: float, lower: float) -> void:
	if not is_instance_valid(press):
		press = rig.get_tree().get_first_node_in_group(Press.PUNCH_STATION_GROUP) as Press
	_engaged = false
	var look := Vector2.ZERO
	if is_instance_valid(press) and grounded and press.station_state == 1 and rig.global_position.distance_squared_to(press.global_position) < ATTENTION * ATTENTION:
		var goal: Vector3 = press.grip_frame().origin
		var neck := rig.get("head") as Node3D
		var parent := neck.get_parent_node_3d()
		var v := parent.to_local(goal) - neck.position - Vector3.UP * .14
		var yaw := atan2(-v.x, -v.z)
		var interest := (1. - smoothstep(.65, 1.35, absf(yaw))) * (1. - smoothstep(.34, .90, speed))
		look = Vector2(clampf(yaw,-MAX_YAW,MAX_YAW), clampf(atan2(v.y,Vector2(v.x,v.z).length()),-.40,.27)) * interest
	if is_instance_valid(press) and grounded and speed < .28 and rig.global_position.distance_squared_to(press.global_position) < 1.65:
		var working := press.station_state == 1 and press.target > .025
		# Carry the contact only through impact and initial rebound, never reacquire
		# from a completed/loaded card, and let ordinary locomotion take priority.
		var follows_spring := press.station_state == 2 and _tracking and press.return_clock > Press.RETURN - .083
		if working or follows_spring:
			_frame = press.grip_frame()
			if working_hand == -1:
				working_hand = _choose(rig, upper + lower)
			if working_hand >= 0 and _can_hold(rig, working_hand, _frame, upper + lower):
				_engaged = true
				_settle += dt
				look = _contact_look(rig)
	aim = aim.move_toward(look, dt * (4.6 if _engaged else 3.1)).lerp(look, 1. - exp(-dt * 6.0))
	var neck := rig.get("head") as Node3D
	neck.rotation.x += aim.y
	neck.rotation.y += aim.x
	var goal_weight := smoothstep(.015,.175,_settle) if _engaged else 0.
	hand_weight = move_toward(hand_weight, goal_weight, dt * (8.8 if _engaged else 6.7))
	_tracking = _engaged
	if not _engaged:
		_settle = 0.
		if is_zero_approx(hand_weight):working_hand = -1

func _contact_look(rig: Node3D) -> Vector2:
	var neck := rig.get("head") as Node3D
	var v := neck.get_parent_node_3d().to_local(_frame.origin) - neck.position - Vector3.UP * .14
	return Vector2(clampf(atan2(-v.x,-v.z),-MAX_YAW,MAX_YAW),clampf(atan2(v.y,Vector2(v.x,v.z).length()),-.52,.24))

func _socket(rig: Node3D, side: int) -> Vector3:
	# Reuse the jacket's actual joint origin in the courier rig, including breathing.
	var torso := rig.get("torso") as Node3D
	var jacket := rig.get("shoulder") as Node3D
	return torso.transform * (jacket.transform * Vector3(-.193 if side == 0 else .193,.437,.003))

func _can_hold(rig: Node3D, side: int, frame: Transform3D, limit: float) -> bool:
	var point := rig.to_local(frame.origin)
	var base := _socket(rig,side)
	var dz := point.z - base.z
	# Stay in front of both the body and the machine; no reaching through either.
	return dz < -.12 and absf(atan2(point.x,-point.z)) < 1.12 and base.distance_to(point) < limit+.009 and (press.to_local(rig.global_position).z > .50)

func _choose(rig: Node3D, limit: float) -> int:
	var winner := -1
	var score := INF
	var a := press.grip_frame(0.)
	var b := press.grip_frame(1.)
	var mid := press.grip_frame(.65)
	for i in 2:
		if not (_can_hold(rig,i,a,limit) and _can_hold(rig,i,mid,limit) and _can_hold(rig,i,b,limit)):continue
		var socket := _socket(rig,i)
		var total := socket.distance_to(rig.to_local(a.origin)) + socket.distance_to(rig.to_local(b.origin))
		if total < score:
			score = total
			winner = i
	return winner

func wrist(rig: Node3D, side: int, socket: Vector3, fallback: Vector3, pole: Vector3, upper: float, lower: float, solve: Callable) -> Vector3:
	if side != working_hand or hand_weight <= 0.:return fallback
	if _engaged:
		var center := rig.to_local(_frame.origin)
		var axis := (rig.global_basis.inverse() * _frame.basis.z).normalized()
		# Set the palm against the outside cylinder, not at its centre. The
		# rig's palm lies -Y from the wrist. Iterate the two-bone solve twice
		# to account for the true elbow axis without stretching either length.
		var toward := socket - center
		var radial := (toward - axis * axis.dot(toward)).normalized()
		if radial.length_squared() < .5:radial = (rig.global_basis.inverse() * -_frame.basis.y).normalized()
		_palm = center + radial * PAD
		var aim_wrist := _palm + toward.normalized() * PALM
		for i in 3:
			var elbow: Vector3 = solve.call(socket, aim_wrist, upper, lower, pole)
			aim_wrist = _palm + (elbow - aim_wrist).normalized() * PALM
		_target_wrist = socket + (aim_wrist-socket).limit_length(upper + lower - .006)
	return socket + (fallback.lerp(_target_wrist, hand_weight)-socket).limit_length(upper + lower - .006)

func grip_gap(hand: Transform3D) -> float:
	# Runtime-independent QA readout of the palm pad mismatch in metres.
	return (hand * (Vector3.DOWN * PALM)).distance_to(_palm) if _engaged else INF
