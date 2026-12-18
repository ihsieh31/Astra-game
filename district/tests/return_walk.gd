extends SceneTree
## Actual entry point with a real player walking on physical keys. No teleport,
## passive ray-only traversal, jump, or direct player transform manipulation.
## Use --fixed-fps 60 --script res://district/tests/return_walk.gd -- --wugang-smoke
var actor: CharacterBody3D
var failures := PackedStringArray()
var samples := 0
var ticks := 0
var grounded_ticks := 0
var peak := -10.
var samples_at := PackedFloat32Array()
var active_keys: Dictionary = {}

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--wugang-smoke") or change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:
		quit(2);return
	await scene_changed
	for i:int in 30: await physics_frame
	actor = get_first_node_in_group("player") as CharacterBody3D
	if not actor: quit(2);return
	if not actor.is_on_floor() or actor.global_position.distance_to(Vector3(0,0,20))>.25:
		printerr("RETURN WALK FAIL: not at real spawn");quit(1);return
	var checkpoints := [Vector2(0,26.),Vector2(14.8,26.),Vector2(14.8,33.7),Vector2(14.8,40.4),Vector2(8.,40.4),Vector2(8.,33.7),Vector2(8.,26.),Vector2(0.,26.),Vector2(0.,20.)]
	for i:int in checkpoints.size():
		var before:=actor.global_position
		var target:Vector2=checkpoints[i]
		var along_x:=absf(target.x-before.x)>absf(target.y-before.z)
		if not await _axis(target.x if along_x else target.y,along_x): break
		var near:=Vector2(actor.global_position.x,actor.global_position.z)
		if near.distance_to(target)>.62: failures.append("missed actual check point %d" % i)
		samples_at.append(actor.global_position.y)
		if i==2 or i==5:
			if not (.28<actor.global_position.y and actor.global_position.y<.50):
				failures.append("missing intermediate slope at %d: %.3f"%[i,actor.global_position.y])
		if i==3 or i==4:
			if not (.77<actor.global_position.y and actor.global_position.y<.86): failures.append("missing raised outlook at %d"%i)
		samples+=1
	if grounded_ticks<ticks-8: failures.append("lost ground through ramps %d/%d"%[grounded_ticks,ticks])
	if samples!=checkpoints.size(): failures.append("incomplete route")
	for code:int in active_keys.keys(): _key(code,false)
	if failures.is_empty():
		print("RETURN WALK PASS | %d check points | %.3f m peak | grounded %d/%d frames | ramp/landing heights %s"%[samples,peak,grounded_ticks,ticks,str(samples_at)])
	else:
		for x in failures:printerr("RETURN WALK FAIL: ",x)
	current_scene.queue_free()
	await process_frame
	await process_frame
	OS.delay_msec(240)
	quit(0 if failures.is_empty() else 1)

func _axis(goal:float,is_x:bool)->bool:
	var neg:=KEY_A if is_x else KEY_W
	var pos:=KEY_D if is_x else KEY_S
	for i:int in 650:
		var here:=actor.global_position.x if is_x else actor.global_position.z
		var gap:=goal-here
		if absf(gap)<.22:break
		_key(neg,gap<0.);_key(pos,gap>0.)
		_key(KEY_SHIFT,absf(gap)>3.)
		await _sample()
	_key(neg,false);_key(pos,false);_key(KEY_SHIFT,false)
	for i:int in 22:await _sample()
	var end:=actor.global_position.x if is_x else actor.global_position.z
	if absf(end-goal)>.45:
		failures.append("blocked going to %f actual %s"%[goal,str(actor.global_position)])
		return false
	return true

func _sample()->void:
	await physics_frame
	ticks+=1
	if actor.is_on_floor(): grounded_ticks+=1
	peak=maxf(peak,actor.global_position.y)

func _key(code:int,on:bool)->void:
	if bool(active_keys.get(code,false))==on:return
	active_keys[code]=on
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=on
	Input.parse_input_event(event)
	Input.flush_buffered_events()
