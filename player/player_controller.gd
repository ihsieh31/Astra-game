extends CharacterBody3D
## Kinematic body owns collisions; gait and camera are presentation layers.
const Avatar = preload("res://player/courier.gd")
const WALK := 2.05
const RUN := 5.25
const GRAVITY := 19.4
const JUMP_SPEED := 5.35
const COYOTE := 0.085
const BUFFER := 0.13
const LOOK_SENS := 0.0027
const PAD_LOOK_YAW := 2.65
const PAD_LOOK_PITCH := 1.75
const BOOM := 3.55
const FOOT_MASK := 1
const CoverArm := preload("res://player/cover_arm.gd")

@onready var visual: Node3D = $Visual
@onready var pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D

var avatar: Node3D
var orbit_yaw := 0.0
var orbit_pitch := -0.12
var camera_length := BOOM
var camera_height := 1.49
var pace := WALK
var aim_scale := 1.0
var invert_y := false
var fixed_fov := false
var _carried := false
var horizontal := Vector3.ZERO
var coyote_left := 0.0
var buffer_left := 0.0
var landing := 0.0
var jump_age := 0.0
var visual_yaw := 0.0
var turning := 0.0
var turn_rate := 0.0
var collision_probe := SphereShape3D.new()
var query := PhysicsShapeQueryParameters3D.new()
var _optics := CoverArm.new()
var _world_arm := BOOM
var _intent := Vector3.ZERO

func _ready() -> void:
	avatar = Avatar.new()
	visual.add_child(avatar)
	collision_probe.radius = 0.21
	query.shape = collision_probe
	query.collision_mask = FOOT_MASK
	query.exclude = [get_rid()]
	query.margin = 0.012
	query.collide_with_bodies = true
	_optics.configure(self, collision_probe, query.margin, BOOM)
	visual_yaw = rotation.y
	orbit_yaw = rotation.y
	_update_camera(0.0)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_look(event.relative * LOOK_SENS)
	elif event.is_action_pressed("pause_game"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func apply_comfort(sensitivity: float, inverse: bool, lock_fov: bool) -> void:
	aim_scale = clampf(sensitivity, 0.45, 1.75)
	invert_y = inverse
	fixed_fov = lock_fov

# A moving platform owns the world position only during the ride. Input,
# camera obstruction sweeps and the idle pose stay with the player controller.
func set_carried(active: bool) -> void:
	if _carried == active:
		return
	_carried = active
	clear_motion()

func is_carried() -> bool:
	return _carried

func clear_motion() -> void:
	_intent = Vector3.ZERO
	velocity = Vector3.ZERO
	horizontal = Vector3.ZERO
	coyote_left = 0.0
	buffer_left = 0.0
	jump_age = 0.0
	landing = 0.0
	turning = 0.0
	turn_rate = 0.0
	pace = WALK
	if is_instance_valid(avatar):
		avatar.release_plants()

func _apply_look(amount: Vector2) -> void:
	orbit_yaw = wrapf(orbit_yaw - amount.x * aim_scale, -PI, PI)
	orbit_pitch = clampf(orbit_pitch - amount.y * aim_scale * (-1.0 if invert_y else 1.0), -0.70, 0.52)

func _physics_process(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	# A quadratic response is slow around center and smooth at the rim.
	stick *= stick.length()
	_apply_look(stick * Vector2(PAD_LOOK_YAW, PAD_LOOK_PITCH) * delta)
	if _carried:
		avatar.animate_motion(delta, 0.0, 0.0, 0.0, true, 0.0, 0.0, Callable())
		_update_camera(delta)
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var wish := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, orbit_yaw)
	var grounded := is_on_floor()
	coyote_left = COYOTE if grounded else maxf(0.0, coyote_left - delta)
	buffer_left = BUFFER if Input.is_action_just_pressed("jump") else maxf(0.0, buffer_left - delta)
	pace = move_toward(pace, RUN if Input.is_action_pressed("sprint") else WALK, 8.6 * delta)
	var desired := wish * pace
	_intent = desired
	var accel := 11.5 if grounded else 4.1
	if grounded and (input.length_squared() < 0.001 or horizontal.dot(desired) < -0.1):
		accel = 16.0
	horizontal = horizontal.move_toward(desired, accel * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if buffer_left > 0.0 and coyote_left > 0.0:
		velocity.y = JUMP_SPEED
		coyote_left = 0.0
		buffer_left = 0.0
		jump_age = 0.0
	else:
		velocity.y = -0.12 if grounded else velocity.y - GRAVITY * delta
	var impact_speed := velocity.y
	move_and_slide()
	var actual := get_real_velocity()
	horizontal = Vector3(velocity.x, 0.0, velocity.z)
	var planar := Vector3(actual.x, 0.0, actual.z)
	var speed := planar.length()
	if not grounded and is_on_floor():
		landing = clampf(-impact_speed / 11.0, 0.0, 1.0)
	else:
		landing = move_toward(landing, 0.0, delta * 3.9)
	if is_on_floor():
		jump_age = 0.0
	else:
		jump_age += delta
	if speed > 0.15:
		var target := atan2(-planar.x, -planar.z)
		var residual := angle_difference(visual_yaw, target)
		# Turn the hips into the new line of travel with rotational inertia.
		# Cap the final step at the target so the pose never wobbles past it.
		turn_rate = move_toward(turn_rate, clampf(residual*12.0, -9.2, 9.2), delta*46.0)
		var step := signf(residual)*clampf(signf(residual)*turn_rate*delta, 0.0, absf(residual))
		visual_yaw = wrapf(visual_yaw + step, -PI, PI)
		turning = lerpf(turning, clampf(residual, -1.0, 1.0), 1.0 - exp(-delta * 13.0))
	else:
		turn_rate = move_toward(turn_rate, 0.0, delta*46.0)
		turning *= exp(-delta * 11.0)
	visual.rotation.y = visual_yaw - rotation.y
	avatar.animate_motion(delta, speed, turning, landing, is_on_floor(), jump_age, velocity.y, _surface_sample)
	_update_camera(delta)

func _surface_sample(local: Vector3) -> Vector2:
	if not is_on_floor():
		return Vector2(0.0, INF)
	var point := global_position + Vector3(local.x, 0.0, local.z).rotated(Vector3.UP, visual_yaw)
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.26, point - Vector3.UP * 0.24, FOOT_MASK, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return Vector2(0.0, INF)
	var contact: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var local_normal := normal.rotated(Vector3.UP, -visual_yaw)
	var crossfall := atan2(-local_normal.x, local_normal.y) if normal.y > .72 else INF
	return Vector2(clampf(contact.y - global_position.y, -0.20, 0.22), crossfall)

func _update_camera(delta: float) -> void:
	var weight := 1.0 - exp(-delta * 11.0) if delta > 0.0 else 1.0
	camera_height = lerpf(camera_height, 1.49 - (0.0 if fixed_fov else landing * 0.055), weight)
	pivot.position.y = camera_height
	var orient := Basis(Vector3.UP, orbit_yaw) * Basis(Vector3.RIGHT, orbit_pitch)
	if not is_on_floor() and not _carried and jump_age > 0.0:
		pivot.position.y = _optics.air_pivot(global_position, camera_height, orbit_pitch)
	var offset := orient * Vector3(0.51, 0.0, BOOM)
	# Sphere sweep protects the near plane at corners. Inward response is immediate;
	# extending again is damped so close walls don't produce jolts.
	query.transform = Transform3D(Basis.IDENTITY, pivot.global_position)
	query.motion = offset
	var clearance := get_world_3d().direct_space_state.cast_motion(query)
	var safe := BOOM
	if not clearance.is_empty():
		safe = maxf(0.0, BOOM * clearance[0] - 0.04)
	_world_arm = minf(safe, lerpf(_world_arm, safe, weight))
	var optical := _optics.solve(pivot.global_position, orbit_yaw, orbit_pitch, offset,
		horizontal, _intent, delta, _carried)
	camera_length = minf(_world_arm,optical)
	camera.global_position = pivot.global_position + offset * (camera_length / BOOM)
	camera.global_basis = orient
	var target_fov := 63.0 if fixed_fov else 63.0 + 5.0 * smoothstep(2.0, RUN, horizontal.length())
	camera.fov = lerpf(camera.fov, target_fov, weight)
