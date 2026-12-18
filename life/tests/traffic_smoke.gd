extends SceneTree
const SCRIPT:=preload("res://life/traffic.gd")
const SCENE:=preload("res://life/life.tscn")
var failures:Array[String]=[]
var n:=0

func _initialize() -> void:
	call_deferred("_run")
func check(ok:bool,label:String) -> void:
	n+=1
	if not ok:
		failures.append(label);printerr("LIFE FAIL ",label)
	else: print("LIFE PASS ",label)
func _run() -> void:
	var life:=SCENE.instantiate()
	root.add_child(life)
	life.set_physics_process(false)
	var dt:=1.0/60.0
	var far:=Vector3(1000,0,1000)
	var nseg:={}
	var max_foot_x:=0.0;var min_foot_z:=100.0;var max_foot_z:=-100.0
	var max_speed:=0.0;var dock_frames:=0;var docks:=false
	var old_speed:=0.0;var max_decel:=0.0
	var min_turn_speed:=20.0
	var length:=0.0
	for i in 7200:
		life._advance(dt,far,Vector3.ZERO)
		max_speed=maxf(max_speed,life.speed)
		max_decel=maxf(max_decel,(old_speed-life.speed)/dt)
		old_speed=life.speed
		var pose:=SCRIPT.pose_at(life.cursor)
		var bbx:=absf(cos(pose.z))*SCRIPT.HALF_WIDTH+absf(sin(pose.z))*SCRIPT.HALF_LENGTH
		var bbz:=absf(sin(pose.z))*SCRIPT.HALF_WIDTH+absf(cos(pose.z))*SCRIPT.HALF_LENGTH
		max_foot_x=maxf(max_foot_x,absf(pose.x)+bbx)
		min_foot_z=minf(min_foot_z,pose.y-bbz)
		max_foot_z=maxf(max_foot_z,pose.y+bbz)
		if pose.y<SCRIPT.NORTH:
			nseg["n"]=true
			min_turn_speed=minf(min_turn_speed,life.speed)
		elif pose.y>SCRIPT.SOUTH:nseg["s"]=true
		elif pose.x<0:nseg["w"]=true
		else:nseg["e"]=true
		if life.dock_left>0.12 and life.speed<0.01:
			dock_frames+=1
			if dock_frames>110: docks=true
		else:dock_frames=0
		length=life.distance_travelled
	check(nseg.size()==4,"both lanes and both turning arcs reached")
	check(max_foot_x<=3.35 and min_foot_z>=-59.0 and max_foot_z<=16.0,"full vehicle envelope within designated street")
	check(length>SCRIPT.LOOP*1.30,"closed route repeats without teleporting")
	check(absf(max_speed-SCRIPT.CRUISE)<0.02 and min_turn_speed<1.28,"cruise and bend speeds differ")
	check(docks,"loading pause held with zero wheel speed")
	check(max_decel<=SCRIPT.BRAKE+0.02,"ordinary stops observe deceleration limit")
	check(life.body.collision_layer==1 and life.body.get_child(0) is CollisionShape3D,"solid physical footprint")
	# Direct approach with a stationary actor crossing the northbound lane.
	life.cursor=14.0;life.speed=SCRIPT.CRUISE;life.next_stop=70.0;life.dock_left=0;life.yield_hold=0
	var ped:=Vector3(-SCRIPT.R,0.1,-13.0)
	var worst:=0.0;old_speed=life.speed
	for i in 400:
		life._advance(dt,ped,Vector3.ZERO)
		worst=maxf(worst,(old_speed-life.speed)/dt);old_speed=life.speed
	var stopped:float=life.cursor
	check(life.yielding and life.speed==0.0,"detects stopped pedestrian and holds")
	check(life.body.position.z-ped.z>1.45 and not SCRIPT._inside_footprint(stopped,ped,0.36),"stops before pedestrian envelope")
	check(worst<=SCRIPT.BRAKE+0.02,"approach stops without snapping velocity")
	for i in 60:life._advance(dt,ped,Vector3.ZERO)
	check(absf(stopped-life.cursor)<0.001,"no creeping while blocked")
	for i in 290:life._advance(dt,far,Vector3.ZERO)
	check(life.cursor>stopped+2.5 and life.speed>SCRIPT.CRUISE-0.16,"resumes after clearance and delay")
	# Across the lane: the current position is safe, the predicted trajectory is not.
	life.cursor=20.0;life.speed=2.1
	ped=Vector3(0.68,0.0,-13.5)
	check(life._needs_yield(ped,Vector3(-2,0,0)) and not life._needs_yield(ped,Vector3.ZERO),"anticipates lateral pedestrian crossing")
	check(not life._needs_yield(Vector3(0,0,-14),Vector3(0,0,-5.2)),"center sprint remains clear of opposing lane")
	life.cursor=16;life.speed=SCRIPT.CRUISE
	ped=life.body.position
	var pp:=SCRIPT.pose_at(life.cursor)
	ped=Vector3(pp.x,0,pp.y)
	life._advance(dt,ped,Vector3.ZERO)
	check(life.speed==0 and absf(life.cursor-16.0)<0.001,"zero motion when an actor appears inside guarded footprint")
	check(absf(SCRIPT.R) > SCRIPT.HALF_WIDTH+0.35 and 2.50-absf(SCRIPT.R)>SCRIPT.HALF_WIDTH+0.35,"center and both shop-side walking strips clear solid porter footprint")
	# A northbound pedestrian owns the shared geometric crossing at the north U-turn.
	# This fixture starts both actors before the conflict; instantaneous player
	# teleports into body geometry are deliberately not claimed as such a pass.
	life.cursor=SCRIPT.STRAIGHT-4.0;life.speed=SCRIPT.CRUISE;life.next_stop=80;life.dock_left=0;life.yield_hold=0
	var crossed_clean:=true;var did_yield:=false
	ped=Vector3(0,0,SCRIPT.NORTH+9.0)
	for k in 220:
		var run_v:=Vector3(0,0,-5.25)
		ped+=run_v*dt
		life._advance(dt,ped,run_v)
		did_yield=did_yield or life.yielding
		if SCRIPT._inside_footprint(life.cursor,ped,0.31): crossed_clean=false
	check(crossed_clean and did_yield,"north bend gives a sprinting median pedestrian priority")
	check(life.art.get_node("TwinBeamPool") is SpotLight3D,"warm light pool present")
	check(life.art.get_node("ScreenWiper") is Node3D and life.art.wheels.size()==4,"animated four wheels and wiper")
	print("LIFE_RESULT checks=",n," failures=",failures," max_body_x=",max_foot_x," z_bounds=",min_foot_z,",",max_foot_z," max_decel=",max_decel," distance=",length)
	life.free();quit(0 if failures.is_empty() else 1)
