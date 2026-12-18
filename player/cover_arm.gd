extends RefCounted
## Thin overhead panels can enter the shoulder-to-eye segment sideways in a
## single tick. The ordinary world/body camera sweep is separate and unchanged.
const Cover := preload("res://player/camera_cover.gd")
# Metres/second of voluntary radial movement; current cover is always a hard
# ceiling. A sudden player mouse turn cannot be made safe by delaying aim.
const IN_SPEED := 10.6
const OUT_SPEED := 6.25
const SKIN := .04
const LEAD_TICK := .06
const LEAD_COUNT := 7
var _cover: Cover
var _radius: float
var _boom: float
var _cover_arm: float
var _cover_velocity := 0.0
var _prior_orbit := Vector2.ZERO

func configure(actor: CharacterBody3D, shape: SphereShape3D, margin: float, length: float) -> void:
	_boom = length
	_cover_arm = _boom - SKIN
	_radius = shape.radius + margin
	_cover = actor.get_tree().get_first_node_in_group(Cover.GROUP) as Cover

func air_pivot(at: Vector3, height: float, pitch: float) -> float:
	if not is_instance_valid(_cover): return height
	# A sweep started inside a roof cannot report its original entry face.
	# Keep the pivot below the roof through a jump, without moving the body.
	var extra := maxf(0.,-sin(pitch)) * .82
	var low := at + Vector3.UP*.12
	var rise := height - .12 + extra
	var vertical := _cover_sweep(low,Vector3.UP*rise)
	return maxf(.12, .12 + rise*vertical - extra - .045) if vertical < 1.0 else height

func solve(pos: Vector3, orbit_yaw: float, orbit_pitch: float, offset: Vector3,
		horizontal: Vector3, intent: Vector3, delta: float, carried: bool) -> float:
	var wanted := _boom - SKIN
	var current_safe := wanted
	if is_instance_valid(_cover) and _cover.near_panel(pos):
		current_safe = _cover_limit(pos,offset)
		wanted = current_safe
		var last_rate := Vector2.ZERO
		if delta > 0.0:
			last_rate = Vector2(angle_difference(_prior_orbit.x,orbit_yaw),orbit_pitch-_prior_orbit.y) / delta
			last_rate = last_rate.clamp(Vector2(-2.8,-1.9),Vector2(2.8,1.9))
		var moving := not carried and (horizontal.length_squared()>.005 or intent.length_squared()>.005)
		if moving or last_rate.length_squared()>.005:
			# Anticipate the moving spring arm before it grazes a thin edge at
			# a tangent. Only optical cover is predicted. Actual world solids
			# keep their original contact semantics, aim rotates immediately.
			for i in range(1,LEAD_COUNT+1):
				var horizon := float(i)*LEAD_TICK
				# A lens currently farther than d + v*t cannot reach future safe
				# distance d by time t. Leave one sample interval as lead-in.
				var allowed_travel := IN_SPEED * (horizon-LEAD_TICK)
				if allowed_travel >= wanted: break
				var walk_ahead := horizontal * minf(horizon,.08) + intent * maxf(0.,horizon-.08) if moving else Vector3.ZERO
				var yaw_ahead := orbit_yaw + last_rate.x*horizon
				var pitch_ahead := clampf(orbit_pitch + last_rate.y*horizon,-.70,.52)
				var future := offset
				if last_rate.length_squared()>.005:
					future = Basis(Vector3.UP,yaw_ahead) * Basis(Vector3.RIGHT,pitch_ahead) * Vector3(.51,0,_boom)
				var later := _cover_limit(pos+walk_ahead,future)
				wanted = minf(wanted,later+allowed_travel)
	_prior_orbit = Vector2(orbit_yaw,orbit_pitch)
	# Critically damped distance, with a hard inward safety clamp. A
	# newly clear ray never releases the previous stored spring momentum.
	if delta > 0.0 and (not is_equal_approx(_cover_arm,wanted) or absf(_cover_velocity)>.001):
		var omega := 85.0 if wanted < _cover_arm else 11.5
		var dist := _cover_arm-wanted
		var k := _cover_velocity + omega*dist
		var decay := exp(-omega*delta)
		var next := wanted + (dist+k*delta)*decay
		var velocity_next := (_cover_velocity-omega*k*delta)*decay
		var speed_cap := IN_SPEED if wanted < _cover_arm else OUT_SPEED
		var step := clampf(next-_cover_arm,-speed_cap*delta,speed_cap*delta)
		if not is_equal_approx(step,next-_cover_arm):
			next = _cover_arm + step
			velocity_next = step/delta
		if (next-wanted)*dist <= 0.0:
			_cover_arm = wanted
			_cover_velocity = 0.0
		elif next >= current_safe:
			_cover_arm = current_safe
			_cover_velocity = 0.0
		else:
			_cover_arm = next
			_cover_velocity = velocity_next
	else:
		_cover_arm = minf(wanted,current_safe)
		_cover_velocity = 0.0
	return _cover_arm

func _cover_sweep(start: Vector3, motion: Vector3) -> float:
	return _cover.sweep(start,start+motion,_radius)

func _cover_limit(start: Vector3, motion: Vector3) -> float:
	return maxf(0.,_boom*_cover_sweep(start,motion)-SKIN)
