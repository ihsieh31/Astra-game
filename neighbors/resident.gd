extends CharacterBody3D
const WARDROBE := preload("res://neighbors/wardrobe.gd")
const RADIUS:=.235
const SKIN:=.90
var spec:Dictionary
var stops:Array[Vector2]=[]
var target:=1
var direction:=1
var visited:int=0
var wait_left:=0.
var blocked_for:=0.
var yield_left:=0.
var gait_speed:=0.
var traveled:=0.
var time_alive:=0.
var yielding:=false
var blocked_static:=false
var coat:Node3D
var missing_ground:=0.

func configure(info:Dictionary)->void:
	spec=info.duplicate(true)
	for mark:Vector2 in spec.points:stops.append(mark)
	position=Vector3(stops[0].x,.13,stops[0].y)
	wait_left=.50+float(spec.style)*.63
	var aim:Vector2=(stops[1]-stops[0]).normalized()
	rotation.y=atan2(-aim.x,-aim.y)

func _ready()->void:
	if stops.size()<2:
		set_physics_process(false)
		push_error("Resident needs two valid waypoints.")
		return
	collision_layer=1
	collision_mask=3
	floor_snap_length=.18
	safe_margin=.012
	add_to_group("night_neighbors")
	var collider:=CollisionShape3D.new();var capsule:=CapsuleShape3D.new()
	capsule.radius=RADIUS;capsule.height=1.66
	collider.shape=capsule;collider.position.y=.839
	add_child(collider)
	coat=WARDROBE.new();coat.name="Wardrobe";add_child(coat);coat.prepare(spec.style)

func _physics_process(dt:float)->void:
	time_alive+=dt
	var planar:=Vector2(global_position.x,global_position.z)
	var error:=stops[target]-planar
	var remaining:=error.length()
	var wish:=error/maxf(remaining,.00001)
	if remaining<.055 and wait_left<=0.0:
		wait_left=float(spec.wait[target]);visited+=1
		if target==0:direction=1
		elif target==stops.size()-1:direction=-1
		target+=direction
		error=stops[target]-planar;remaining=error.length();wish=error/maxf(remaining,.00001)
	var intended:=Vector3(wish.x,0.,wish.y)
	var ahead:=_neighbor_near(intended)
	if ahead:yield_left=.56
	else:yield_left=maxf(0,yield_left-dt)
	yielding=yield_left>0.0
	var idle:=wait_left>0.
	wait_left=maxf(0.,wait_left-dt)
	var wanted_yaw:=atan2(-wish.x,-wish.y)
	if not idle and not yielding:
		rotation.y=rotate_toward(rotation.y,wanted_yaw,dt*3.18)
	var turn_limit:=smoothstep(.38,.96,cos(angle_difference(rotation.y,wanted_yaw)))
	var desired:=minf(float(spec.pace),sqrt(maxf(0,2.7*(remaining-.008))))*turn_limit
	if idle or yielding:desired=0.
	if not idle and not yielding and _geometry_blocks(intended):
		blocked_for+=dt
		blocked_static=true
		desired=0.
		# A stopped crowd or a newly positioned prop closes a sidewalk; do not
		# visibly grind against it. Head back to the previous available waypoint.
		if blocked_for>2.6:
			var previous:=clampi(target-direction,0,stops.size()-1)
			if previous!=target:
				target=previous;direction=-direction;wait_left=.55
			blocked_for=0.
	else:
		blocked_for=0.
		blocked_static=false
	gait_speed=move_toward(gait_speed,desired,dt*(2.7 if desired<gait_speed else 1.05))
	var before:=global_position
	velocity.x=wish.x*gait_speed;velocity.z=wish.y*gait_speed
	velocity.y=-.15 if is_on_floor() else maxf(-5.0,velocity.y-11.5*dt)
	move_and_slide()
	var dist:=Vector2(global_position.x-before.x,global_position.z-before.z).length()
	traveled+=dist
	coat.pose(dt,dist,dist/maxf(.0001,dt),time_alive,spec.length)
	missing_ground=0. if is_on_floor() else missing_ground+dt

func _neighbor_near(facing:Vector3)->bool:
	var player:=get_tree().get_first_node_in_group("player") as Node3D
	if player:
		var speed:=Vector3.ZERO
		if player is CharacterBody3D:speed=(player as CharacterBody3D).get_real_velocity()
		for t:float in [0.0,.22,.43]:
			var separation:Vector3=player.global_position+speed*t-global_position
			if absf(separation.y)>.98:continue
			separation.y=0.
			var longitudinal:=separation.dot(facing)
			var cross_lane:float=(separation-facing*longitudinal).length()
			if longitudinal>-.24 and longitudinal<1.42+gait_speed*.25 and cross_lane<SKIN:return true
	return false

func _geometry_blocks(dir:Vector3)->bool:
	var origin:=global_position+Vector3.UP*.49
	# Compact waist-level fan catches obstacles at either shoulder without
	# treating the paving underneath the capsule as a wall.
	var side:=Vector3(dir.z,0,-dir.x)
	for s:float in [-.17,.17]:
		var a:=origin+side*s
		var ray:=PhysicsRayQueryParameters3D.create(a,a+dir*(.70+(.25 if blocked_static else gait_speed*.22)),1,[get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return true
	return false
