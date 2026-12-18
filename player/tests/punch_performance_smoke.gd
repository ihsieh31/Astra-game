extends SceneTree
## Shipping scene, real physical W/A/D/E. Additional facing controls are
## explicitly positioned QA poses and do not count as an unassisted approach.
var actor: CharacterBody3D
var rig: Node3D
var story: Node
var unit: Node3D
var press: Node3D
var orbit: Camera3D
var camera: Camera3D
var out := ""
var samples: Array = []
var records: Array[int] = []
var failures := PackedStringArray()
var pressed := {}
var baseline := false
var gaps: Array[float] = []
var completed_gaps: Array[float] = []
var consecutive := 0
var run_longest := 0
var hardware_errors: Array[float] = []
var head_aim := Vector2.ZERO
func _initialize() -> void:call_deferred("run")
func _ticks(n:int) -> void:
	for i in n:
		await physics_frame
		await process_frame
		if not baseline:
			var motion = rig.get("punch_performance")
			if motion.hand_weight>=.99 and motion._engaged and motion.working_hand>=0:
				var gap:float=motion.grip_gap(rig.get("hands")[motion.working_hand].transform)
				if gap<.025:consecutive+=1
				else:consecutive=0
				run_longest=maxi(consecutive,run_longest)
				if press.get("station_state")==1:gaps.append(gap)
				else:completed_gaps.append(gap)
				var hand:Node3D=rig.get("hands")[motion.working_hand]
				var glove:=hand.to_global(Vector3.DOWN*motion.PALM)
				var spindle:Transform3D=press.call("grip_frame")
				var local_grip:=spindle.affine_inverse()*glove
				var radial_gap:=absf(Vector2(local_grip.x,local_grip.y).length()-motion.PAD)
				hardware_errors.append(maxf(radial_gap,absf(local_grip.z)))
			else:consecutive=0
func _key(code:Key,down:bool) -> void:
	if pressed.get(code,false)==down:return
	pressed[code]=down
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=down
	Input.parse_input_event(event);Input.flush_buffered_events()
func _walk(key:Key,goal:float,on_x:bool) -> void:
	_key(key,true)
	var before:=actor.position.x if on_x else actor.position.z
	for i in 300:
		await _ticks(1)
		var p:=actor.position.x if on_x else actor.position.z
		if (p>=goal-.10 if goal>before else p<=goal+.10):break
	_key(key,false)
	await _ticks(17)
	var p:=actor.position.x if on_x else actor.position.z
	if absf(p-goal)>.24:failures.append("approach missed %.2f, at %.3f" % [goal,p])
func _assert(ok:bool,message:String)->void:
	if not ok:failures.append(message)
func _load_refs() -> void:
	actor=get_first_node_in_group("player")
	rig=actor.get("avatar")
	orbit=root.get_camera_3d()
	for n in current_scene.get_children():
		if n.has_signal("station_recorded"):story=n;break
	unit=story.get("instruments")[0];press=unit.get("press")
	camera=Camera3D.new();camera.near=.025;current_scene.add_child(camera)
func _capture(label:String, mode:int) -> void:
	var left:Node3D=rig.get("boots")[0]
	var right:Node3D=rig.get("boots")[1]
	var head:Node3D=rig.get("head")
	var torso:Node3D=rig.get("torso")
	var pair:Array=rig.get("hands")
	samples.append({"shot":label,"player":str(actor.position),"torso":str(torso.transform),"foot_l":str(left.transform),"foot_r":str(right.transform),"head":str(head.rotation),"wrist_l":str(pair[0].position),"wrist_r":str(pair[1].position),"state":story.get("stage"),"capture":story.get("holding"),"drive":press.get("drive")})
	if out.is_empty():return
	var aim :=Vector3(.02,.87,.68)
	var eye :=Vector3(1.72,1.54,2.21)
	var fov:=43.
	if mode==2:
		aim=Vector3(.24,1.31,.52);eye=Vector3(1.41,1.57,.78);fov=36.
	if mode==3:
		aim=Vector3(0.,1.53,.60);eye=Vector3(.91,1.69,1.81);fov=32.
	paused=true
	if mode==0:orbit.current=true
	else:
		camera.global_position=unit.to_global(eye);camera.look_at(unit.to_global(aim));camera.fov=fov;camera.current=true
	RenderingServer.render_loop_enabled=true
	for i in 2:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	_assert(img!=null and img.save_png(out.path_join(label+".png"))==OK,"no frame readback "+label)
	RenderingServer.render_loop_enabled=false;orbit.current=true;paused=false
func _controls() -> void:
	# Matched settled positions. Verify both hands can be selected, no reach
	# through the back of the body, and an aborted hold remains a blank card.
	var motion=rig.get("punch_performance")
	for stance in [[.30, .80, .0],[-.04,.77,.36],[.49,.81,-.44],[.31,.79,PI],[0.,1.72,.0]]:
		actor.global_position=unit.to_global(Vector3(stance[0],-.007,stance[1]))
		actor.set("visual_yaw",PI/2.+stance[2]);actor.call("clear_motion")
		await _ticks(26)
		_key(KEY_E,true);await _ticks(17)
		var accepted:bool=motion.working_hand>=0 and motion.hand_weight>.55
		if absf(stance[2])>2. or stance[1]>1.:
			_assert(not accepted,"reach from behind or outside anatomical limit")
		else:
			_assert(accepted,"no useful contact for usable heading "+str(stance))
		print("PUNCH_FACING stance=",stance," accepted=",accepted," hand=",motion.working_hand," blend=",motion.hand_weight)
		_key(KEY_E,false);await _ticks(19)
		_assert(story.get("stage")==0 and motion.hand_weight==0. and press.get("plug").visible,"facing cancel changed route or left hand engaged")
func run() -> void:
	out=OS.get_environment("WUGANG_PUNCH_MOTION")
	baseline=OS.has_environment("WUGANG_PUNCH_BASELINE")
	if not OS.get_cmdline_user_args().has("--wugang-smoke") or (not out.is_empty() and (not out.is_absolute_path() or DisplayServer.get_name()=="headless")):quit(2);return
	if not out.is_empty():DirAccess.make_dir_recursive_absolute(out);RenderingServer.render_loop_enabled=false
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	_load_refs()
	if story.get("stage")!=0:quit(3);return
	story.station_recorded.connect(func(i:int):records.append(i))
	await _ticks(20)
	await _walk(KEY_W,13.,false)
	await _walk(KEY_A,-2.8,true)
	await _capture("01_far_play",0)
	_key(KEY_E,true);await _ticks(14)
	_assert(baseline or rig.get("punch_performance").working_hand<0,"grasp from route-only distance")
	_assert(story.get("holding")>.3,"old distance no longer accepts input")
	await _capture("02_far_hold",1)
	_key(KEY_E,false);await _ticks(17)
	await _walk(KEY_A,-3.63,true)
	await _capture("03_glance",3)
	if not baseline:head_aim=rig.get("punch_performance").aim
	_key(KEY_E,true);await _ticks(15)
	await _capture("04_approach_hand",1)
	await _ticks(10);await _capture("05_contact",2)
	await _capture("06_contact_whole",1)
	await _ticks(6);await _capture("07_release",2)
	await _ticks(15);_key(KEY_E,false);await _ticks(12)
	await _capture("08_rest",1)
	_assert(records==[0] and story.get("stage")==1,"only one punch should persist")
	if not baseline:
		_assert(run_longest>=7 and gaps.size()>=7,"no sustained true contact: "+str(gaps))
		_assert(not hardware_errors.is_empty() and hardware_errors.max()<.015,"palm misses live handle at stroke: "+str(hardware_errors))
		_assert(head_aim.length()>.16 and absf(head_aim.x)<1.28,"neck did not preorient within its comfort cone")
		_assert(rig.get("punch_performance").hand_weight==0.,"no return to gait")
	var cfg:=ConfigFile.new()
	_assert(cfg.load("user://night_tide_passport.cfg")==OK and cfg.get_value("route","completed_stations",-1)==1,"no stamp checkpoint")
	if reload_current_scene()!=OK:failures.append("cannot reload main")
	else:
		await scene_changed
		_load_refs()
		_assert(story.get("stage")==1 and press.get("punched") and press.get("return_clock")==0.,"reload lost or replayed punch")
		if not baseline:
			_assert(rig.get("punch_performance").hand_weight==0.,"reload replayed arm")
			story.call("begin_new_shift")
			await _controls()
			# Release for movement even with E still held. Motion is visual and
			# does not change the original route's distance/hold ownership.
			actor.global_position=unit.to_global(Vector3(.30,-.007,.80))
			actor.set("visual_yaw",PI/2.);actor.call("clear_motion")
			await _ticks(26)
			_key(KEY_E,true);await _ticks(13)
			var work=rig.get("punch_performance")
			_assert(work.hand_weight>.3,"walk-away fixture never reached")
			_key(KEY_D,true);await _ticks(11)
			_assert(work.hand_weight<.08,"walk-away retained contact")
			_key(KEY_E,false);_key(KEY_D,false);await _ticks(17)
			_assert(story.get("stage")==0,"walk-away accidentally completed")
	if not out.is_empty():
		var f:=FileAccess.open(out.path_join("samples.json"),FileAccess.WRITE)
		f.store_string(JSON.stringify(samples,"  "))
	print("COURIER_PUNCH_SMOKE records=",records," contact_ticks=",run_longest," max_palm_error_m=",gaps.max()," max_spring_error_m=",completed_gaps.max()," max_live_grip_error_m=",hardware_errors.max()," preorient_rad=",head_aim," failures=",failures)
	current_scene.free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
