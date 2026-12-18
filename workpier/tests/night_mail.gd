extends "res://crossing/tests/roundtrip.gd"
## Hand-carried mail spans two independent jobs and three real launches. All
## locomotion, collection and filing here are ordinary keyboard/gamepad inputs.
const Tally=preload("res://workpier/east_tally.gd")
var pier:Tally
var seen:Array[StringName]=[]
func _tap()->void:
	_key(KEY_E,true);await frames(4);_key(KEY_E,false);await frames(4)
func _mail_walk()->void:
	for pt:Array in [[26.,false],[20.,true],[32.5,false],[48.,true],[35.2,false]]:
		await axis(pt[0],pt[1])
		if not failures.is_empty():return
	check(actor.is_on_floor() and pier.panel.visible and "夜航信箱" in pier.panel.text,"walk up to physical harbor mailbox")
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	if not args.has("--wugang-smoke") or change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:quit(2);return
	await scene_changed;await frames(30)
	actor=get_first_node_in_group(&"player") as CharacterBody3D
	crossing=get_first_node_in_group(&"saltflower_crossing") as Node3D
	pier=get_first_node_in_group(&"east_tally") as Tally
	if not actor or not crossing or not pier:quit(2);return
	var baseline:=pier.completed
	var earned_freight:=0
	crossing.dispatch_changed.connect(func(s:StringName):seen.append(s))
	if args.has("--dispatch-empty"):
		check(crossing.dispatch_status()==&"locked" and not crossing.art.report.visible and not FileAccess.file_exists(crossing.KEEP),"no report or mail before optics")
		await _mail_walk();await _tap()
		check(pier.mail_state==&"locked" and "等候" in pier.panel.text and seen.is_empty() and not FileAccess.file_exists(crossing.KEEP),"empty box never claims or awards a missing report")
	elif args.has("--dispatch-carry"):
		check(crossing.dispatch_status()==&"offered" and crossing.art.report.visible and pier.mail_state==&"offered","old restored world still offers an uncollected physical report")
		# Regression guard: opening/filing from anywhere without actually
		# collecting the offered paper is impossible even via public contract.
		check(not crossing.file_dispatch() and seen.is_empty(),"uncollected report cannot be filed")
		await axis(-69.1,false);await axis(23.03,true);await frames(8)
		if not failures.is_empty():finish();return
		await _sail(true)
		if not failures.is_empty():finish();return
		await axis(71.,true);await axis(83.3,true);await axis(-138.24,false)
		if not failures.is_empty():finish();return
		check("領航燈回報" in crossing.lines.text,"fresh input offered at calibrated instrument")
		await _tap();await _tap()
		check(crossing.dispatch_status()==&"carried" and not crossing.art.report.visible and seen==[&"carried"] and pier.mail_state==&"carried","paper removed from clip exactly once and job accepted")
		await axis(-133.,false);await axis(64.03,true);await _sail(false)
		if not failures.is_empty():finish();return
		check("藍色信箱" in crossing.note,"moored tender directs carrier to East Tally")
		await axis(17.5,true);await axis(0.,true)
		await _mail_walk()
		check(pier.mail_state==&"carried" and "投遞" in pier.panel.text and absf(pier.mail_flag.rotation.x)<.01,"entire optional ship-to-pier journey walkable; arrival alone keeps report")
	elif args.has("--dispatch-file"):
		check(crossing.dispatch_status()==&"carried" and not crossing.art.report.visible and "航燈回報" in crossing.note,"a new launch restores unfiled copy, not a second offer")
		await _tap()
		check(pier.mail_state==&"carried" and seen.is_empty(),"remote E cannot file mail")
		# Dispatch a real freight job, beat it to the mailbox, then file while
		# its unload stamp is already sounding. The two physical emitters
		# must overlap without sharing pitch, source coordinates or receipts.
		for pt:Array in [[26.,false],[20.,true],[32.5,false],[41.75,true]]:await axis(pt[0],pt[1])
		await _tap()
		var bay:int=pier.target_bay
		await axis(pier.position.x+Tally.BAYS[bay],true);await _tap()
		check(pier.mode==Tally.Mode.TRANSPORT,"ordinary waybill starts its own freight trip")
		if not failures.is_empty():finish();return
		for i in 280:
			var delta:=Vector2(48.-actor.global_position.x,35.2-actor.global_position.z)
			_key(KEY_A,delta.x < -.18);_key(KEY_D,delta.x>.18)
			_key(KEY_W,delta.y < -.18);_key(KEY_S,delta.y>.18)
			_key(KEY_SHIFT,delta.length()>1.25)
			await physics_frame
			if delta.length()<.34:break
		for key in [KEY_A,KEY_D,KEY_W,KEY_S,KEY_SHIFT]:_key(key,false)
		await frames(8)
		check("投遞" in pier.panel.text and pier.completed==baseline,"courier reaches actual mail slot before unloading")
		if not failures.is_empty():finish();return
		for i in 380:
			if pier.mode==Tally.Mode.RETURN:break
			await physics_frame
		earned_freight=1
		var source:=pier.stamp.position;var pitch:=pier.stamp.pitch_scale
		check(pier.stamp.playing and is_equal_approx(pitch,.79) and not pier.mail_click.playing and pier.completed==baseline+1,"unload emits separate cargo receipt and stamp before filing")
		await _tap()
		check(pier.mail_click!=pier.stamp and pier.mail_click.playing and pier.stamp.playing and pier.stamp.position==source and is_equal_approx(pier.stamp.pitch_scale,pitch) and pier.mail_click.position.distance_to(source)>5.,"both sources play at their distinct positions; filing does not move or retune freight")
		await _tap()
		for i in 185:await physics_frame
		check(crossing.dispatch_status()==&"filed" and seen==[&"filed"],"mailbox writes one receipt; double tap ignored")
		check(pier.mail_window.text=="已收件" and pier.mail_flag.rotation.x< -1. and "明晨" in pier.panel.text,"receipt, lowered semaphore and diegetic outcome agree")
	elif args.has("--dispatch-reload"):
		check(crossing.dispatch_status()==&"filed" and crossing.stage==3 and not crossing.art.report.visible,"completed joint shift restores without reopening optics or pickup")
		check(pier.mail_state==&"filed" and pier.mail_window.text=="已收件" and pier.mail_flag.rotation.x< -1.,"fresh process retains physical harbor acknowledgement")
		check(not crossing.file_dispatch() and seen.is_empty(),"post-restart repeated handoff is a no-op")
	else:quit(2);return
	check(pier.completed==baseline+earned_freight and pier.mode==Tally.Mode.READY,"mail does not mutate the independent cargo queue")
	finish()

func finish()->void:
	print("DISPATCH_RESULT checks=%d failures=%s transitions=%s"%[checks,JSON.stringify(failures),seen])
	current_scene.queue_free()
	call_deferred("_shutdown")
