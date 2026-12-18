extends SceneTree
## Fixed poses stage acoustical tests only; tea action/menu use real input.
var world: Node
var actor: CharacterBody3D
var module: Node
var active_cues: Array[StringName] = []
var failures: Array[String] = []
var checks := 0
var source_at_strike: Dictionary = {}
var capture: AudioEffectCapture
var bus_index := -1
var reports := {}
var accepted_pour := false
var synthetic_driver := false

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:
		quit(2); return
	await scene_changed
	await _ticks(5)
	world = current_scene
	if not OS.get_cmdline_user_args().has("--wugang-smoke"):
		_check(paused and get_first_node_in_group("harbor_voices") == null, "retail title stays silent without mounting a soundscape")
		await _tap(KEY_ENTER)
		for i in 120:
			if not paused: break
			await process_frame
		_check(not paused, "actual title confirmation entered harbor")
		await _ticks(4)
	actor = get_first_node_in_group("player") as CharacterBody3D
	module = get_first_node_in_group("harbor_voices")
	if not actor or not module or module.get_child_count()!=5:
		printerr("Missing integrated soundscape or five physical voices");quit(2);return
	synthetic_driver = AudioServer.get_driver_name()=="Dummy"
	module.connect("sounded", _hear)
	_check(module.can_process()==not paused, "scene respects launcher pause")
	if not synthetic_driver:
		bus_index=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus_index,&"HarborSourceInspection")
		capture=AudioEffectCapture.new()
		capture.buffer_length=.5
		AudioServer.add_bus_effect(bus_index,capture)
		for voice in module.get_children(): voice.bus=&"HarborSourceInspection"
	await _segment("spawn",50)
	_check(active_cues.is_empty(),"no remote action at spawn")
	var shop:=get_first_node_in_group("night_tea") as Node3D
	_pose(shop.to_global(Vector3(-.25,.16,.24)), PI/2.)
	await _ticks(20)
	_check(bool(shop.get("in_reach")),"staged inside real service range")
	await _tap(KEY_E)
	_check(int(shop.get("phase"))==1 and active_cues.is_empty(),"press starts infusion but not early or continuous water")
	await _segment("pour",192)
	_check(accepted_pour and active_cues==[&"tea_pour"],"one pour synchronous with visible ribbon")
	await _ticks(14)
	await _tap(KEY_E)
	await _segment("ceramic",32)
	_check(active_cues.count(&"cup_lift")==1,"one cup lifted through interaction")
	_check(source_at_strike.get(&"tea_pour",Vector3.ZERO).distance_to(shop.to_global(Vector3(-.24,1.31,-1.29)))<.08,"cup sound in actual fixture")
	var hall:=get_first_node_in_group("tide_recording_house") as Node3D
	active_cues.clear()
	_pose(hall.to_global(Vector3(2.3,.22,-.15)), .0)
	await _segment("drums",90)
	_check(active_cues==[&"clock_train"],"one mechanical double tooth in gallery, no shore wash")
	var pause_before := active_cues.size()
	if not OS.get_cmdline_user_args().has("--wugang-smoke"):
		await _tap(KEY_ESCAPE)
		_check(paused and not module.can_process(), "Escape suspends the real soundscape")
		await _ticks(146)
		_check(active_cues.size()==pause_before, "no escapement retriggers while paused")
		await _tap(KEY_ESCAPE)
		_check(not paused and module.can_process(), "Escape resumes same scene")
	else:
		paused=true
		await _segment("paused",55)
		_check(not module.can_process() and active_cues.size()==pause_before, "no soundscape advance during scene pause")
		paused=false
	_pose(hall.to_global(Vector3(6.95,.19,-1.22)), PI)
	active_cues.clear()
	await _segment("glazing",124)
	_check(active_cues.is_empty(), "no gear accents beyond hall glazing despite short distance")
	for i in 2:
		var pos := Vector3(18.92,.18,-69.2) if i==0 else Vector3(68.7,.18,-132.98)
		_pose(pos, 0.)
		active_cues.clear()
		if i==0:
			# First wave is already ringing against the near timber pile before Esc.
			await _segment("wharf0",98)
			var voice:=module.get_node("QuayPile") as AudioStreamPlayer3D
			if capture: _check(voice.playing,"actual 3D wash already emitting")
			var clock_before:float=(module.get("wash_wait") as Array)[0]
			var retail:=not OS.get_cmdline_user_args().has("--wugang-smoke")
			if retail: await _tap(KEY_ESCAPE)
			else: paused=true
			await _segment("pause_wash",53)
			_check(paused and absf(clock_before-float((module.get("wash_wait") as Array)[0]))<.055,"in-flight wave cadence held by pause")
			if capture: _check(voice.stream_paused,"native playing voice suspended")
			if retail: await _tap(KEY_ESCAPE)
			else: paused=false
			await _segment("resumed_wash",35)
			_check(not paused and active_cues.count(&"pile_wash")==1,"unpause preserves same wash, no doubled accent")
		else: await _segment("wharf1",269)
		_check(active_cues==[&"pile_wash"],"one brief timber wash on approach to berth "+str(i))
		var expect := Vector3(20.65,-.54,-69.88) if i==0 else Vector3(66.32,-.54,-132.22)
		_check(source_at_strike.get(&"pile_wash",Vector3.ZERO).distance_to(expect)<.01,"actual waterline pile "+str(i))
	_pose(Vector3(0,.2,20),0.)
	active_cues.clear()
	await _segment("away",70)
	_check(active_cues.is_empty(),"neither berth follows the player")
	if capture:
		for label in ["pour","ceramic","drums","wharf0","wharf1","resumed_wash"]:
			var m: Dictionary = reports[label]
			_check(m.frames>1000 and m.rms>.00008 and m.peak>.00065 and m.peak<.8 and m.left>0. and m.right>0.,label+" real stereo mix measured without clipping")
		for label in ["spawn","glazing","away","pause_wash"]:
			_check(float(reports[label].second_peak)<.00001,label+" settled silence")
		_check(int(reports.pause_wash.frames)>1000, "pause silence sampled after real playback")
		# Same listener faces north at both landings. Piles are on opposite sides.
		var west: Dictionary=reports.wharf0;var east: Dictionary=reports.wharf1
		_check(west.right>west.left*1.05 and east.left>east.right*1.05,"stereo sides reverse across distinct physical gangways")
		for v in module.get_children():
			v.stop();v.bus=&"Master"
	print("WUGANG_SOUNDSCAPE checks=",checks," failures=",JSON.stringify(failures)," driver=",AudioServer.get_driver_name()," segments=",JSON.stringify(reports))
	current_scene.queue_free()
	await process_frame
	if capture:
		await create_timer(.33).timeout
		AudioServer.remove_bus(bus_index)
	quit(0 if failures.is_empty() else 1)

func _check(ok:bool,msg:String)->void:
	checks+=1
	if not ok: failures.append(msg);printerr("Soundscape failed: ",msg)
func _ticks(n:int)->void:
	for _i in n: await physics_frame
func _tap(k:Key)->void:
	var e:=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=true
	Input.parse_input_event(e);Input.flush_buffered_events()
	await _ticks(2)
	e=e.duplicate();e.pressed=false;Input.parse_input_event(e);Input.flush_buffered_events()
	await _ticks(2)
func _pose(p:Vector3, yaw:float)->void:
	actor.global_position=p;actor.velocity=Vector3.ZERO;actor.set("orbit_yaw",yaw);actor.set("orbit_pitch",-.08)
func _hear(cue:StringName, v:AudioStreamPlayer3D)->void:
	active_cues.append(cue);source_at_strike[cue]=v.global_position
	if cue==&"tea_pour":
		accepted_pour=(get_first_node_in_group("night_tea").get("stream") as Node3D).is_visible_in_tree()
func _segment(label:String,n:int)->void:
	if capture: capture.clear_buffer()
	var frames:=0;var energy:=Vector2.ZERO;var peak:=0.;var second_peak:=0.
	for i in n:
		await physics_frame
		if not capture: continue
		var count:=capture.get_frames_available()
		if count==0: continue
		for s:Vector2 in capture.get_buffer(count):
			var amp:=maxf(absf(s.x),absf(s.y))
			energy+=s*s;peak=maxf(peak,amp)
			if i>n/2:second_peak=maxf(second_peak,amp)
		frames+=count
	if capture: reports[label]={"frames":frames,"rms":sqrt((energy.x+energy.y)/(2.*maxi(1,frames))),"peak":peak,"second_peak":second_peak,"left":energy.x,"right":energy.y}
