extends Node3D
## A harbour porter takes insulated boxes along a two-lane return loop.
## Neg-Z is the vehicle's bow; y=0 is wheel contact. Units metres, seconds.
const CART_ART := preload("res://life/porter.gd")
## Narrow central service carriageway leaves the shop-side walking strips open.
## At x=±1.34 the 1.01m solid body clears the center and both 2.5m shoulders.
const R := 1.34
const NORTH := -52.0
const SOUTH := 10.0
const STRAIGHT := SOUTH - NORTH
const TURN := PI*R
const LOOP := 2.0*(STRAIGHT+TURN)
const CRUISE := 2.20
const BEND := 1.12
const BRAKE := 2.70
const ACCEL := 0.68
const HALF_WIDTH := 0.62
const HALF_LENGTH := 1.08
const START := 41.0

var cursor := START
var speed := 0.0
var wheel_radians := 0.0
var yield_hold := 0.0
var body: AnimatableBody3D
var art: Node3D
var distance_travelled := 0.0
var yielding := false
var dock_left := 0.0
var next_stop := 0.0
var elapsed := 0.0

func _ready() -> void:
	body = AnimatableBody3D.new()
	body.name = "ElectricPorter"
	body.collision_layer = 1
	body.collision_mask = 0
	body.sync_to_physics = false
	add_child(body)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.01, 1.12, 1.97)
	cs.shape = shape
	cs.position.y = 0.66
	body.add_child(cs)
	art = CART_ART.new()
	body.add_child(art)
	_apply_pose()
	next_stop = 55.0

## x,z and heading about y; continuous exact tangents at joins.
static func pose_at(metres: float) -> Vector3:
	var s := fposmod(metres,LOOP)
	if s < STRAIGHT:
		return Vector3(-R, SOUTH-s, 0.0)
	s -= STRAIGHT
	if s < TURN:
		var theta := s/R
		return Vector3(-R*cos(theta),NORTH-R*sin(theta),-theta)
	s -= TURN
	if s < STRAIGHT:
		return Vector3(R,NORTH+s,-PI)
	s -= STRAIGHT
	var theta := s/R
	return Vector3(R*cos(theta),SOUTH+R*sin(theta),-PI-theta)

static func _bend_at(s: float) -> bool:
	s = fposmod(s,LOOP)
	return (s >= STRAIGHT and s < STRAIGHT+TURN) or s >= 2.0*STRAIGHT+TURN

func _physics_process(dt: float) -> void:
	var target := get_tree().get_first_node_in_group("player") as Node3D
	var p := Vector3(1000,0,1000)
	var v := Vector3.ZERO
	if target:
		p = to_local(target.global_position)
		if target is CharacterBody3D:
			v = global_basis.inverse() * (target as CharacterBody3D).get_real_velocity()
	_advance(dt, p, v)

func _advance(dt: float, p: Vector3, v: Vector3) -> void:
	elapsed += dt
	var desired := BEND if _bend_at(cursor) or _bend_at(cursor+1.20) else CRUISE
	var until_dock := fposmod(next_stop-cursor,LOOP)
	if until_dock < 5.0:
		desired = minf(desired,sqrt(2.0*1.30*maxf(0.0,until_dock-0.02)))
	if until_dock <= 0.045 and dock_left <= 0.0:
		dock_left = 3.4
		next_stop = fposmod(next_stop+LOOP*0.5,LOOP)
	if dock_left > 0.0:
		dock_left = maxf(0.0,dock_left-dt)
		desired = 0.0
	if _needs_yield(p,v):
		yield_hold = 0.70
	else:
		yield_hold = maxf(0.0,yield_hold-dt)
	yielding = yield_hold > 0.0
	if yielding: desired = 0.0
	var was := speed
	speed = move_toward(speed,desired,(ACCEL if speed < desired else BRAKE)*dt)
	var step := (was+speed)*0.5*dt
	# Last-step guard for a teleport, a sudden turn, or newly loaded actor.
	# Do not move a stopped cart into somebody even within normal braking distance.
	if step > 0.0 and absf(p.y) < 2.5 and _inside_footprint(cursor+step,p,0.49):
		speed = 0.0
		step = 0.0
	cursor = fposmod(cursor+step,LOOP)
	distance_travelled += step
	wheel_radians = fposmod(wheel_radians+step/0.232,TAU)
	_apply_pose()
	art.animate(wheel_radians, _bend_at(cursor), yielding or dock_left>0 or was>speed+0.006, elapsed, speed)

func _needs_yield(p: Vector3, v: Vector3) -> bool:
	if absf(p.y)>2.5: return false
	# Distinct predictions for a stopped pedestrian and their possible crossing.
	# Cap planar intent, not actor position; maintain a buffer beyond brake distance.
	v.y=0
	v=v.limit_length(5.5)
	var horizon := 2.0
	for i in 11:
		var t := horizon*i/10.0
		var s := cursor + maxf(speed,0.8)*t
		if _inside_footprint(s,p,0.62) or _inside_footprint(s,p+v*t,0.62):
			return true
	return false

static func _inside_footprint(s: float, p: Vector3, skin: float) -> bool:
	var pose := pose_at(s)
	var off := Vector3(p.x-pose.x,0,p.z-pose.y).rotated(Vector3.UP,-pose.z)
	return absf(off.x)<HALF_WIDTH+skin and absf(off.z)<HALF_LENGTH+skin

func _apply_pose() -> void:
	var pose := pose_at(cursor)
	body.position = Vector3(pose.x,0.0,pose.y)
	body.rotation.y = pose.z
