extends SceneTree
## Drives the shipping avatar through real keys; no imposed prop rotations.
var passed:=0
var failures:Array[String]=[]
func check(test:bool,label:String)->void:
	passed+=1
	if not test: failures.append(label)
	print("GARMENT ", "PASS " if test else "FAIL ",label)
func _initialize()->void: call_deferred("run")
func run()->void:
	if DisplayServer.get_name()!="headless": RenderingServer.render_loop_enabled=false
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	for i in 24: await physics_frame
	var actor:=get_first_node_in_group("player") as CharacterBody3D
	var rig:Node3D=actor.get("avatar")
	var bag:Node3D=rig.get("dispatch_bag")
	var rest:Transform3D=rig.get("bag_rest")
	var anchor:Vector3=rig.SUSPEND
	var peak:=0.; var anchor_error:=0.; var max_step:=0.; var walk_peak:=0.; var brake_peak:=-INF
	var embedded:=true
	var min_clearance:=INF
	var peak_tick:=0
	var capture_path:=OS.get_environment("WUGANG_GARMENT_PEAK")
	var at_tick:=int(OS.get_environment("WUGANG_GARMENT_TICK"))
	var last:=Vector2.ZERO; var brake_pos:=Vector3.ZERO; var stop_m:=0.; var high_idle:=0.
	var begin:=actor.global_position
	for i in 260:
		match i:
			0: Input.action_press("move_forward")
			36: Input.action_press("sprint")
			100:
				brake_pos=actor.global_position
				Input.action_release("move_forward");Input.action_release("sprint")
			152: stop_m=actor.global_position.distance_to(brake_pos)
			157: Input.action_press("jump")
			160: Input.action_release("jump")
		await physics_frame
		var angle:Vector2=rig.get("bag_angle")
		if angle.length()>peak: peak=angle.length();peak_tick=i
		for endpoint:Vector3 in rig.STRAP_ENDS:
			# Actual shoulder-local strip endpoints remain inside this smaller
			# proxy *within* the gusset at lug heights, not merely its AABB.
			var q:=bag.transform.affine_inverse()*endpoint
			var clear:=minf(minf(.120-absf(q.x),.028-absf(q.z)),minf(q.y+.105,.108-q.y))
			min_clearance=minf(min_clearance,clear)
			embedded=embedded and clear>0.
		if not capture_path.is_empty() and i==at_tick and DisplayServer.get_name()!="headless":
			paused=true
			var cam:=Camera3D.new();cam.fov=33.;cam.near=.025;current_scene.add_child(cam);cam.current=true
			var center:=bag.global_position
			cam.global_position=center+Vector3(.29,.15,.76);cam.look_at(center+Vector3.UP*.11)
			RenderingServer.render_loop_enabled=true
			for f in 2: await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(capture_path)==OK)
			RenderingServer.render_loop_enabled=false;paused=false
		if i<36: walk_peak=maxf(walk_peak,angle.length())
		if i>=100 and i<119: brake_peak=maxf(brake_peak,angle.x)
		if i>242: high_idle=maxf(high_idle,angle.length())
		anchor_error=maxf(anchor_error,(bag.transform*anchor).distance_to(rest*anchor))
		max_step=maxf(max_step,(angle-last).length());last=angle
	check(actor.global_position.distance_to(begin)>4., "entry, stride and sprint on real pavement")
	check(walk_peak>.035 and peak>.085,"suspended cargo reacts to locomotion")
	check(peak<.32 and max_step<.055, "swing and step impulse bounded")
	check(brake_peak>.035,"momentum shifts forward after braking")
	check(stop_m>.75 and stop_m<.9,"same physical stop distance")
	check(high_idle<.012, "load settles after landing")
	check(anchor_error<.00001, "virtual strap attachment stays fixed")
	check(embedded,"both actual strap endpoints stay inside gusset at every tick")
	check(bag.get_parent()==rig.shoulder and bag.find_children("*","CollisionShape3D",true,false).is_empty(),"cosmetic-only suspension")
	var before:=actor.global_position
	actor.global_position+=Vector3(12.,0.,0.)
	await physics_frame;await physics_frame
	var after_angle:Vector2=rig.get("bag_angle")
	check(after_angle.length()<.015 and actor.global_position.distance_to(before)>10.,"discontinuous warp does not throw bag")
	check(rig.shell.roughness_texture!=null and rig.shell.normal_enabled and rig.shell.roughness_texture.get_width()==256,"wax saturation and yarn normals mounted")
	print("GARMENT RESULT checks=",passed," failures=",failures," peak=",peak," peak_tick=",peak_tick," min_endpoint_clearance=",min_clearance," walk_peak=",walk_peak," step=",max_step," brake=",brake_peak," anchor_error=",anchor_error," settled=",high_idle," stop_m=",stop_m)
	quit(0 if failures.is_empty() else 1)
