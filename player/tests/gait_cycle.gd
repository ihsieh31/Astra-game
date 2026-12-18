extends SceneTree
## Real main scene, key input and ordinary player camera. Flat starting lane only.
## Optional render: WUGANG_GAIT_FRAMES=/absolute/existing/dir with a native display.
## Time matches physics ticks; the contact proxy is for comparisons, not instrumentation.
var actor: CharacterBody3D
var rig: Node3D
var boots: Array[Node3D] = []
var shins: Array[Node3D] = []
var datum := 0.
var failures: Array[String] = []
var captures := ""
var checks := 0

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	captures = OS.get_environment("WUGANG_GAIT_FRAMES")
	if not captures.is_empty():
		if DisplayServer.get_name()=="headless" or not captures.is_absolute_path() or not DirAccess.dir_exists_absolute(captures):
			quit(2); return
		RenderingServer.render_loop_enabled=false
	if not OS.get_cmdline_user_args().has("--wugang-smoke") or change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(2); return
	await scene_changed
	await _ticks(35)
	actor = get_first_node_in_group("player") as CharacterBody3D
	if actor == null: quit(2); return
	rig = actor.get("avatar")
	for side in ["L","R"]:
		boots.append(rig.find_child("Boot"+side,true,false))
		shins.append(rig.find_child("Shin"+side,true,false))
	datum = _bottom(boots[0])
	_key(KEY_W,true)
	await _ticks(68)
	var walk := await _sample("walk")
	_key(KEY_SHIFT,true)
	await _ticks(64)
	var run := await _sample("run")
	_key(KEY_W,false)
	_key(KEY_SHIFT,false)
	_check(walk.min_speed>2.03 and walk.max_speed<2.07 and run.min_speed>5.23 and run.max_speed<5.27,
		"full game retains steady straight-line speeds")
	_check(walk.cadence>137. and walk.cadence<151.,"brisk walk measured from passing ankles")
	_check(run.cadence>181. and run.cadence<199.,"sprint measured from passing ankles")
	_check(walk.air<.01 and walk.overlap>.08,"brisk walk maintains support overlap")
	_check(run.air>.17 and run.air<.50 and run.overlap<.02,"run alternates planted support and suspension")
	_check(walk.high>.10 and walk.high<.15 and run.high>.35 and run.high<.45,"running heel visibly gathers higher than walking")
	_check(run.back_at_high>.20,"running heel peaks behind the hip before the shin unfolds")
	_check(walk.flat_pairs>=10 and run.flat_pairs>=10 and walk.stance_slide<.005 and run.stance_slide<.005,"level planted soles hold their spot")
	_check(walk.shin_scale<1.015 and run.shin_scale<1.015,"shins retain their measured length without stretching to reach the boot")
	print("WUGANG_GAIT checks=",checks," failures=",JSON.stringify(failures)," walk=",JSON.stringify(walk)," run=",JSON.stringify(run))
	quit(0 if failures.is_empty() else 1)

func _sample(label:String) -> Dictionary:
	const N := 184
	var both_air := 0
	var both_down := 0
	var high := 0.
	var at_high := 0.
	var slide := 0.
	var flat_pairs := 0
	var shin_scale := 0.
	var min_speed := INF
	var max_speed := 0.
	var passing: Array[int] = []
	var prevz := boots[0].position.z
	var last: Array[Vector3] = [boots[0].global_position,boots[1].global_position]
	var steady: Array[bool] = [false,false]
	for tick in N:
		await physics_frame
		var gaps: Array[float] = []
		for i in range(2):
			var b := boots[i]
			var gap := _bottom(b)-datum
			gaps.append(gap)
			if gap>high:
				high=gap
				at_high=b.position.z
			var level := absf(b.rotation.x)<.015 and absf(gap)<.009
			if level and steady[i]:
				flat_pairs+=1
				var d := b.global_position-last[i]
				slide=maxf(slide,Vector2(d.x,d.z).length())
			steady[i]=level
			last[i]=b.global_position
			shin_scale=maxf(shin_scale,shins[i].basis.y.length())
		if gaps.min()>.016: both_air+=1
		if gaps.max()<.016: both_down+=1
		if prevz>0. and boots[0].position.z<=0.: passing.append(tick)
		prevz=boots[0].position.z
		var speed := actor.get_real_velocity().length()
		min_speed=minf(min_speed,speed)
		max_speed=maxf(max_speed,speed)
		# Same production camera and key timings in old/new. No pose edits,
		# lens changes, teleportation, zoom, screenshot stand-in or HUD removal.
		if not captures.is_empty() and tick<50 and tick%4==0:
			# Request a rendering pass synchronously. Awaiting frame_post_draw
			# here would skip or repeat physics samples in the metrics above.
			RenderingServer.force_draw(false)
			var frame := root.get_texture().get_image()
			if frame==null or frame.is_empty() or frame.save_png(captures.path_join("%s-%02d.png"%[label,tick]))!=OK:
				failures.append("could not read back "+label)
	var cadence := 0.
	if passing.size()>1:
		cadence=7200.*(passing.size()-1)/float(passing.back()-passing.front())
	return {"cadence":cadence,"air":float(both_air)/N,"overlap":float(both_down)/N,"high":high,
		"back_at_high":at_high,"shin_scale":shin_scale,"min_speed":min_speed,"max_speed":max_speed,"stance_slide":slide,"flat_pairs":flat_pairs}

func _bottom(b:Node3D) -> float:
	var angle := b.rotation.x
	var c := cos(angle)
	var s := sin(angle)
	var support := sqrt(pow(.023*c,2.)+pow(.1515*s,2.))+.076*c-.069*s
	return b.global_position.y-support

func _key(code:Key, is_down:bool) -> void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=is_down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _ticks(n:int) -> void:
	for i in n: await physics_frame

func _check(value:bool,label:String) -> void:
	checks+=1
	if not value: failures.append(label)
