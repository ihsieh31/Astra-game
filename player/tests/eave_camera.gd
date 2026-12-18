extends SceneTree
## Launch the configured game normally; physical keys and actual pad motion
## drive the entire route, including the climb. Nothing warps the player/camera.
const BOX := AABB(Vector3(-.5,-.5,-.5),Vector3.ONE)
var actor: CharacterBody3D
var controls := {}
var bad: Array[String]=[]
var boxes: Array[Transform3D]=[]
var phase := "spawn"
var tick:=0
var hidden:=0
var blocked:=0
var all_five:=0
var grounded:=0
var draw_frames:=0
var draw_native:=false
var out:=""
var measure_only:=false
var trace: Array=[]
var stats: Dictionary={}
var last_arm:=3.51
var render_matches:=0

func _initialize()->void:call_deferred("_run")
func chk(ok:bool,why:String)->void:
	if not ok and not bad.has(why):bad.append(why)
func key(k:Key,on:bool)->void:
	if controls.get(k,false)==on:return
	controls[k]=on
	var e:=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=on
	Input.parse_input_event(e);Input.flush_buffered_events()
func look(ax:JoyAxis,v:float)->void:
	var e:=InputEventJoypadMotion.new();e.axis=ax;e.axis_value=v
	Input.parse_input_event(e);Input.flush_buffered_events()
func step(n:int)->void:
	for _i in n:
		await physics_frame
		tick+=1
		if actor.is_on_floor():grounded+=1
		sample()
func walk(goal:float,x:bool)->void:
	var minus:=KEY_A if x else KEY_W
	var plus:=KEY_D if x else KEY_S
	for _i in 420:
		var d:=goal-(actor.global_position.x if x else actor.global_position.z)
		if absf(d)<.12:break
		key(minus,d<0.);key(plus,d>0.);key(KEY_SHIFT,absf(d)>3.)
		await step(1)
	key(minus,false);key(plus,false);key(KEY_SHIFT,false);await step(12)
	chk(absf(goal-(actor.global_position.x if x else actor.global_position.z))<.35,"walk to "+str(goal))
func occluded(a:Vector3,b:Vector3)->bool:
	for inv in boxes:
		if BOX.intersects_segment(inv*a,inv*b)!=null:return true
	return false
func sample()->void:
	var c:=root.get_camera_3d();var p:Vector3=actor.pivot.global_position
	var ca:=c.global_position
	var hits:=int(occluded(p,ca))
	for uv:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		if occluded(p,c.project_position(root.get_visible_rect().size*uv,c.near)):hits+=1
	if hits>0:blocked+=1
	if hits==5:all_five+=1
	var visible:=0
	for at: Vector3 in [actor.avatar.head.global_position,actor.avatar.shoulder.global_position+Vector3.UP*.09,actor.avatar.torso.global_position]:
		if not c.is_position_behind(at) and root.get_visible_rect().has_point(c.unproject_position(at)) and not occluded(ca,at):visible+=1
	if visible==0:hidden+=1
	var arm:float=actor.camera_length
	var diff:=arm-last_arm;last_arm=arm
	if not stats.has(phase):stats[phase]={"min":arm,"max":arm,"in":0.,"out":0.,"blocked":0,"invisible":0,"n":0}
	var q:Dictionary=stats[phase]
	q["min"]=minf(q["min"],arm);q["max"]=maxf(q["max"],arm);q["in"]=minf(q["in"],diff);q["out"]=maxf(q["out"],diff)
	q["blocked"]+=int(hits>0);q["invisible"]+=int(visible==0);q["n"]+=1
	if not out.is_empty():
		var at:=actor.global_position
		trace.append([tick,phase,at.x,at.y,at.z,actor.orbit_yaw,actor.orbit_pitch,ca.x,ca.y,ca.z,arm,hits,visible,actor.is_on_floor(),c.fov,str(actor.avatar.head.global_position)])
func photo(label:String)->void:
	if not draw_native:return
	# Only selected pictures, from unchanged actual renderer/camera. Neither this
	# fixed-step replay nor selective presentation is a hardware frame benchmark.
	RenderingServer.force_draw(true,1./60.)
	var im:=root.get_texture().get_image()
	chk(im!=null and im.get_size()==Vector2i(640,360) and im.save_png(out.path_join(label+".png"))==OK,"native render "+label)
	draw_frames+=1
func cover(center:Vector3,size:Vector3,euler:=Vector3.ZERO)->void:
	boxes.append(Transform3D(Basis.from_euler(euler).scaled_local(size),center).affine_inverse())
func verify_rendered()->void:
	var missing:=boxes.duplicate()
	var district:=current_scene.get_node("HarborDistrict")
	for node in district.get_children():
		var originals:Array=[]
		if node is MultiMeshInstance3D and node.multimesh.mesh is BoxMesh:
			for k in node.multimesh.instance_count: originals.append(node.global_transform*node.multimesh.get_instance_transform(k))
		elif node is MeshInstance3D and node.mesh is BoxMesh:originals.append(node.global_transform)
		for t:Transform3D in originals:
			for j in range(missing.size()-1,-1,-1):
				var b:Transform3D=missing[j].affine_inverse()
				if t.origin.distance_to(b.origin)<.001 and t.basis.x.distance_to(b.basis.x)<.001 and t.basis.y.distance_to(b.basis.y)<.001 and t.basis.z.distance_to(b.basis.z)<.001:
					missing.remove_at(j);render_matches+=1
	chk(missing.is_empty(),"four probes match the mounted visible pitched boxes")
# An independent convex-distance reference. In particular a ray outside a
# rounded corner must not hit the larger, *square* inflated bounding box.
func _dist_sq(p:Vector3,h:Vector3)->float:
	return p.distance_squared_to(p.clamp(-h,h))
func _sphere_oracle(p:Vector3,q:Vector3,h:Vector3,r:float)->float:
	if _dist_sq(p,h)<=r*r:return 0.
	var lo:=0.;var hi:=1.
	for _i in 42:
		var a:=(2.*lo+hi)/3.;var b:=(lo+2.*hi)/3.
		if _dist_sq(p.lerp(q,a),h)<_dist_sq(p.lerp(q,b),h):hi=b
		else:lo=a
	var closest:=(hi+lo)*.5
	if _dist_sq(p.lerp(q,closest),h)>r*r:return 1.
	lo=0.;hi=closest
	for _i in 40:
		var t:=(lo+hi)*.5
		if _dist_sq(p.lerp(q,t),h)>r*r:lo=t
		else:hi=t
	return hi
func prove_rounded_corners()->void:
	var shape_script:Script=load("res://player/camera_cover.gd")
	var cover_test: Node3D=shape_script.new()
	root.add_child(cover_test)
	var h:=Vector3(.67,.075,.93)
	var pose:=Transform3D(Basis.from_euler(Vector3(.18,.47,-.16)),Vector3(2.7,1.73,-.43))
	cover_test.call("add_panel",pose.origin,2.*h,pose.basis.get_euler())
	var rng:=RandomNumberGenerator.new();rng.seed=287136
	var hits:=0;var misses:=0
	for i in 142:
		var a:=Vector3(rng.randf_range(-1.35,1.35),rng.randf_range(-.49,.49),rng.randf_range(-1.6,1.6))
		var b:=Vector3(rng.randf_range(-1.35,1.35),rng.randf_range(-.49,.49),rng.randf_range(-1.6,1.6))
		var r:=rng.randf_range(.065,.224)
		if i==0: # clips the expanded *box* corner but not the rounded one
			a=Vector3(h.x+.16,h.y+.16,-1.5);b=Vector3(a.x,a.y,1.5);r=.20
		var expected:=_sphere_oracle(a,b,h,r)
		var actual:float=cover_test.call("sweep",pose*a,pose*b,r)
		if expected<1.:hits+=1
		else:misses+=1
		chk(absf(expected-actual)<.0003,"rounded-box independent chord "+str(i))
	chk(hits>30 and misses>30,"sphere chords cover hits and misses")
	cover_test.free()
func _run()->void:
	out=OS.get_environment("WUGANG_CAMERA_PROOF")
	chk(out.is_empty() or out.is_absolute_path(),"proof path must be absolute")
	draw_native=DisplayServer.get_name()!="headless" and not out.is_empty()
	measure_only=OS.get_cmdline_user_args().has("--observe-old-camera")
	# Measured original art, not the collision shapes used by the new solver.
	cover(Vector3(-6.79,2.77,15),Vector3(2.58,.14,9.55*.94),Vector3(0,0,-.16))
	cover(Vector3(-5.5,2.77-2.58*.08-.105,15.),Vector3(.092,.245,9.55*.94))
	cover(Vector3(11.4,3.48,41.92),Vector3(10.21,.145,3.18),Vector3(.071,0.,0.))
	cover(Vector3(11.44,3.34,40.34),Vector3(10.24,.21,.10))
	chk(change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))==OK,"retail scene")
	await scene_changed
	chk(paused and get_nodes_in_group("player").is_empty(),"cold title")
	key(KEY_ENTER,true);await process_frame;key(KEY_ENTER,false)
	for i in 250:
		if not paused and get_first_node_in_group("player"):break
		await process_frame
	actor=get_first_node_in_group("player") as CharacterBody3D
	if not actor or paused:printerr("EAVE_CAMERA_FAIL unable to enter");quit(2);return
	if draw_native:
		verify_rendered()
		RenderingServer.render_loop_enabled=false
	last_arm=actor.camera_length
	await step(20);photo("00_spawn")
	phase="crosswalk_down";look(JOY_AXIS_RIGHT_Y,1.);await step(24);look(JOY_AXIS_RIGHT_Y,0.);await step(5);photo("01_clear_orbit")
	phase="crosswalk_move";key(KEY_W,true);await step(36);key(KEY_W,false);await step(14);photo("02_clear_walk")
	phase="crosswalk_level";look(JOY_AXIS_RIGHT_Y,-1.);await step(20);look(JOY_AXIS_RIGHT_Y,0.);await step(30)
	phase="approach";await walk(15.,false);await walk(-6.55,true);photo("03_door")
	phase="raise";look(JOY_AXIS_RIGHT_Y,1.)
	for k in 4:await step(6);photo("04_pitch_"+str(k))
	look(JOY_AXIS_RIGHT_Y,0.);await step(8);photo("05_under")
	chk(actor.orbit_pitch<-.68,"right stick reached the legal steep orbit")
	phase="release";key(KEY_D,true)
	for k in 7:await step(7);photo("06_egress_"+str(k))
	key(KEY_D,false);await step(32);photo("07_clear")
	chk(actor.global_position.x>-5.1,"normal strafe passed the eave")
	phase="parallel";key(KEY_W,true);await step(32);key(KEY_W,false);await step(12);key(KEY_S,true);await step(32);key(KEY_S,false);await step(12);photo("08_parallel")
	phase="away";key(KEY_D,true);await step(15);key(KEY_D,false);await step(15);photo("09_away")
	phase="stop_outside";await walk(-4.92,true);await step(40)
	phase="reverse";key(KEY_A,true);await step(23);key(KEY_A,false);key(KEY_D,true);await step(29);key(KEY_D,false);await step(40);photo("10_reversal")
	phase="restore";await walk(-4.92,true);await step(45)
	phase="return";key(KEY_A,true)
	for k in 7:await step(7);photo("11_reentry_"+str(k))
	key(KEY_A,false);await step(18);photo("12_under")
	phase="jump";key(KEY_SPACE,true);await step(3);key(KEY_SPACE,false);await step(13);photo("13_jump");await step(52)
	phase="level";look(JOY_AXIS_RIGHT_Y,-1.);await step(20);look(JOY_AXIS_RIGHT_Y,0.);await step(40);photo("14_level")
	phase="ramp";await walk(0.,true);await walk(27.,false);await walk(8.,true);await walk(40.,false);await step(15);photo("15_ramp")
	chk(actor.is_on_floor() and actor.global_position.y>.75,"genuine climb to raised deck")
	phase="overlook";look(JOY_AXIS_RIGHT_Y,1.);await step(20);look(JOY_AXIS_RIGHT_Y,0.)
	look(JOY_AXIS_RIGHT_X,.78);await step(48);look(JOY_AXIS_RIGHT_X,0.);await step(16);photo("16_overlook")
	key(KEY_ESCAPE,true);await process_frame;key(KEY_ESCAPE,false);chk(paused,"actual pause");photo("17_pause")
	key(KEY_ENTER,true);await process_frame;key(KEY_ENTER,false);chk(not paused,"resume")
	if not measure_only:
		prove_rounded_corners()
		chk(blocked==0 and hidden==0,"roof does not occlude near plane, pivot or entire avatar")
		chk(stats["jump"]["min"]>.60,"roof jump minimum clearance")
		for s in ["crosswalk_move","crosswalk_down","crosswalk_level","away"]:chk(stats[s]["min"]>3.505,"clear unaltered "+s)
		chk(stats["parallel"]["min"]>3.45,"heading along eave stays clear")
		chk(stats["stop_outside"]["min"]>3.48,"no zoom when approach stops outside eave")
		for s in ["raise","return","reverse","overlook"]:chk(stats[s]["in"]>-.20,"no abrupt inward step "+s)
		chk(stats["release"]["out"]<.13 and stats["away"]["min"]>3.505,"settles back to unobstructed distance")
		var cover_node:=current_scene.get_node_or_null("HarborDistrict/CameraCover")
		chk(cover_node!=null and not cover_node is CollisionObject3D and not cover_node is VisualInstance3D and cover_node.get_child_count()==0 and cover_node.call("panel_count")==24,"twenty-four optical-only data panels")
		var ds:=actor.get_world_3d().direct_space_state
		var from:=Vector3(-6.79,2.15,15.);var to:=Vector3(-6.79,3.05,15.)
		chk(ds.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,0xffffffff,[actor.get_rid()])).is_empty() and actor.collision_mask==1 and actor.query.collision_mask==1,"same art remains absent from all gameplay physics layers")
	var result:={"ticks":tick,"grounded":grounded,"crossings":blocked,"all_five":all_five,"hidden":hidden,"stats":stats,"photos":draw_frames,"rendered_reference_matches":render_matches,"failures":bad}
	if not out.is_empty():
		var f:=FileAccess.open(out.path_join("trace.json"),FileAccess.WRITE)
		chk(f!=null,"write proof")
		if f:f.store_string(JSON.stringify({"result":result,"trace":trace}))
	print("EAVE_CAMERA_RESULT ticks=",tick," crossings=",blocked," hidden=",hidden," failures=",bad)
	quit(0 if bad.is_empty() else 1)
