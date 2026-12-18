extends SceneTree
## A real route from the shipping spawn, with no teleports. Button tests pass
## through InputMap too; the only calls into the shop are signal connections.
var actor: CharacterBody3D
var shop: Node3D
var starts:=0
var serves:=0
var fails:=PackedStringArray()
var checks:=0
var key_state:={}
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	if not OS.get_cmdline_user_args().has("--wugang-smoke") or change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:
		quit(2);return
	await scene_changed
	await _frames(28)
	actor=get_first_node_in_group("player") as CharacterBody3D
	shop=get_first_node_in_group("night_tea") as Node3D
	if not actor or not shop:
		printerr("MARKET missing module");quit(2);return
	shop.connect("infusion_started",func(): starts+=1)
	shop.connect("cup_collected",func(_n): serves+=1)
	_key(KEY_E,true);await _frames(3);_key(KEY_E,false)
	_check(starts==0,"out-of-range E produces no tea")
	await _axis(31.8,false)
	await _axis(-16.0,true)
	_check(not bool(shop.get("in_reach")),"outdoor player cannot reach bar")
	await _axis(-20.1,true)
	_check(bool(shop.get("in_reach")) and actor.is_on_floor(),"physically through east opening and grounded inside")
	var ray:=PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP,actor.global_position-Vector3.UP,1,[actor.get_rid()])
	var hit:=actor.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var body:CollisionObject3D=hit.collider
		var owner:=body.shape_owner_get_owner(body.shape_find_owner(hit.shape))
		_check(owner.get_meta("foley_surface",&"")==&"paving","shop floor provides explicit foley")
	else:_check(false,"floor ray got no hit")
	_key(KEY_E,true);await _frames(5)
	_check(starts==1 and int(shop.get("phase"))==1,"physical E begins infusion")
	await _frames(98)
	_check((shop.get("stream") as Node3D).visible,"tilted kettle pours at mid-cycle")
	await _frames(112)
	_check(int(shop.get("phase"))==2 and serves==0,"holding brew cannot consume a freshly poured cup")
	_key(KEY_E,false);await _frames(4)
	_pad(true);await _frames(4);_pad(false);await _frames(4)
	_check(serves==1 and int(shop.get("phase"))==0,"controller X collects tea slip")
	_check((shop.get("message") as Label3D).text.contains("昨夜末班船"),"receipt shows first original vignette")
	_key(KEY_A,true);await _frames(94);_key(KEY_A,false);await _frames(12)
	_check(actor.global_position.x> -20.78 and actor.global_position.x< -20.4,"solid counter stops player")
	await _axis(-15.5,true)
	_check(not bool(shop.get("in_reach")),"left the interior")
	await _axis(0.,true);await _axis(20.,false)
	_check(actor.global_position.distance_to(Vector3(0,0,20))<.55,"physically returned to original spawn")
	print("MARKET_WALK checks=",checks," failures=",JSON.stringify(fails)," starts=",starts," serves=",serves," at=",actor.global_position)
	current_scene.queue_free()
	for i in 25:await process_frame;OS.delay_msec(8)
	quit(0 if fails.is_empty() else 1)
func _axis(goal:float,x_axis:bool) -> void:
	var neg:=KEY_A if x_axis else KEY_W
	var pos:=KEY_D if x_axis else KEY_S
	for i in 1500:
		var gap:=goal-(actor.global_position.x if x_axis else actor.global_position.z)
		if absf(gap)<.15:break
		_key(neg,gap<0.);_key(pos,gap>0.);_key(KEY_SHIFT,absf(gap)>3.)
		await physics_frame
	_key(neg,false);_key(pos,false);_key(KEY_SHIFT,false);await _frames(12)
	var at:=actor.global_position.x if x_axis else actor.global_position.z
	_check(absf(goal-at)<.39,"axis goal %.2f actual %.2f"%[goal,at])
func _frames(n:int)->void:
	for i in n:await physics_frame
func _key(code:Key,on:bool)->void:
	if bool(key_state.get(code,false))==on:return
	key_state[code]=on
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=on
	Input.parse_input_event(e);Input.flush_buffered_events()
func _pad(on:bool)->void:
	var e:=InputEventJoypadButton.new();e.button_index=JOY_BUTTON_X;e.pressed=on
	Input.parse_input_event(e);Input.flush_buffered_events()
func _check(ok:bool,msg:String)->void:
	checks+=1
	if not ok: fails.append(msg);printerr("MARKET FAIL ",msg)
