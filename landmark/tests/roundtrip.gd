extends SceneTree
## Actual physical key journey from unmodified spawn along the shoulder, through
## existing quay, into the chart gallery, against a public guard, and back.
var actor: CharacterBody3D
var held:Dictionary={}
var ticks:=0
var ground:=0
var failures:=PackedStringArray()
var passed:=0

func _initialize()->void:call_deferred("_run")

func _run()->void:
	if not OS.get_cmdline_user_args().has("--wugang-smoke") or change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:
		quit(2);return
	await scene_changed
	for i:int in 35:await physics_frame
	actor=get_first_node_in_group("player") as CharacterBody3D
	var hall:=get_first_node_in_group("tide_recording_house")
	if not actor or not hall:printerr("Expected actual mounted hall and player");quit(2);return
	_check(actor.global_position.distance_to(Vector3(0,0,20))<.3,"start from normal spawn")
	_check(int(hall.get_meta("landmark_source_parts",0))>300,"instrument hall geometry exists")
	for target:Vector2 in [Vector2(-2.52,20),Vector2(-2.52,-69.3),Vector2(-31.40,-69.3),Vector2(-31.40,-81.04)]:
		if not await _toward(target):_end();return
	_check(actor.global_position.y>.085,"on raised reading room slab")
	var save:=actor.global_position
	_key(KEY_W,true)
	for i:int in 96:await _sample()
	_key(KEY_W,false)
	for i:int in 20:await _sample()
	_check(actor.global_position.z<save.z-.20 and actor.global_position.z>-82.16,"physical chart wall stops approach")
	for target:Vector2 in [Vector2(-31.4,-69.3),Vector2(-31.4,-69.1)]:
		if not await _toward(target):_end();return
	_key(KEY_S,true)
	for i:int in 108:await _sample()
	_key(KEY_S,false)
	for i:int in 20:await _sample()
	_check(actor.global_position.z< -68.50 and actor.global_position.z> -69.0,"south guard holds at water edge")
	for target:Vector2 in [Vector2(-31.4,-69.28),Vector2(-2.52,-69.28),Vector2(-2.52,20),Vector2(0,20)]:
		if not await _toward(target):_end();return
	_check(ground>ticks*.98,"continuous grounded route")
	_end()

func _toward(v:Vector2)->bool:
	var dp:=v-Vector2(actor.global_position.x,actor.global_position.z)
	var x:=absf(dp.x)>absf(dp.y)
	var neg:=KEY_A if x else KEY_W;var pos:=KEY_D if x else KEY_S
	for i:int in 1550:
		var here:=actor.global_position.x if x else actor.global_position.z
		var goal:=v.x if x else v.y;var delta:=goal-here
		if absf(delta)<.13:break
		_key(neg,delta<0.);_key(pos,delta>0.);_key(KEY_SHIFT,absf(delta)>2.2)
		await _sample()
	_key(neg,false);_key(pos,false);_key(KEY_SHIFT,false)
	for i:int in 16:await _sample()
	var ok:=Vector2(actor.global_position.x,actor.global_position.z).distance_to(v)<.36
	_check(ok,"reached "+str(v)+" at "+str(actor.global_position))
	return ok

func _sample()->void:
	await physics_frame;ticks+=1
	if actor.is_on_floor():ground+=1

func _key(code:int,on:bool)->void:
	if bool(held.get(code,false))==on:return
	held[code]=on
	var e:=InputEventKey.new();e.physical_keycode=code;e.pressed=on;Input.parse_input_event(e);Input.flush_buffered_events()

func _check(ok:bool,msg:String)->void:
	if ok:passed+=1;print("ok ",msg)
	else:failures.append(msg)

func _end()->void:
	for f:String in failures:printerr("FAIL ",f)
	print("LANDMARK WALK ",passed," checks, ",ground,"/",ticks," grounded")
	quit(0 if failures.is_empty() else 1)
