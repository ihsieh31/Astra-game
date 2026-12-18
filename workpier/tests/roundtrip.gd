extends SceneTree
## Exercise shipping through the production entry, keys and physical body only.
## World transforms are observations, never set by this fixture.
const Tally = preload("res://workpier/east_tally.gd")
var actor:CharacterBody3D
var pier:Tally
var active_keys:Dictionary={}
var checks:=0
var failures:=PackedStringArray()
var ticks:=0
var grounded:=0
var receipts:Array[int]=[]
var legs:=0

func _initialize()->void:call_deferred("_run")
func test(ok:bool,tag:String)->void:
	checks+=1
	if not ok:failures.append(tag)
func _key(code:int,on:bool)->void:
	if active_keys.get(code,false)==on:return
	active_keys[code]=on
	var ev:=InputEventKey.new();ev.physical_keycode=code;ev.pressed=on
	Input.parse_input_event(ev);Input.flush_buffered_events()
func sample()->void:
	await physics_frame
	ticks+=1
	if actor.is_on_floor():grounded+=1
func press()->void:
	_key(KEY_E,true);await sample();await sample();_key(KEY_E,false);await sample()
func axis(goal:float,is_x:bool)->bool:
	var neg:=KEY_A if is_x else KEY_W;var pos:=KEY_D if is_x else KEY_S
	for _i in 820:
		var at:=actor.global_position.x if is_x else actor.global_position.z;var gap:=goal-at
		if absf(gap)<.15:break
		_key(neg,gap<0.);_key(pos,gap>0.);_key(KEY_SHIFT,absf(gap)>2.5);await sample()
	_key(neg,false);_key(pos,false);_key(KEY_SHIFT,false)
	for _i in 20:await sample()
	var here:=actor.global_position.x if is_x else actor.global_position.z
	var ok:=absf(here-goal)<.40;legs+=1;test(ok,"blocked at %s (towards %.3f)"%[actor.global_position,goal]);return ok
func done()->void:
	for code:int in active_keys.keys():_key(code,false)
	print("PIER_RESULT checks=%d failures=%s legs=%d grounded=%d/%d receipts=%s"%[checks,str(Array(failures)),legs,grounded,ticks,receipts])
	quit(0 if failures.is_empty() else 1)
func _record(_bay:int,n:int)->void:receipts.append(n)

func _run()->void:
	if not OS.get_cmdline_user_args().has("--wugang-smoke") or change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:quit(2);return
	await scene_changed
	for _i in 24:await physics_frame
	actor=get_first_node_in_group("player") as CharacterBody3D
	pier=get_first_node_in_group("east_tally") as Tally
	if not pier or not actor:quit(2);return
	test(actor.is_on_floor() and actor.global_position.distance_to(Vector3(0,0,20))<.28,"real spawn")
	if OS.get_cmdline_user_args().has("--workpier-reload"):
		test(pier.completed==2,"durable two completed receipts")
		test(pier.mode==Tally.Mode.READY and pier.target_bay==1 and is_equal_approx(pier.cart.position.x,Tally.X_SCALE),"next waybill B on empty-queue restart")
		test(pier.crate.visible and pier.cargo_icons[1].visible and not pier.cargo_icons[0].visible,"net basket physically restocked on restart")
		done();return
	test(pier.completed==0 and pier.mode==Tally.Mode.READY,"disposable fresh store required")
	pier.consigned.connect(_record)
	await press()
	test(pier.mode==Tally.Mode.READY and not pier.panel.visible,"off-site E does nothing")
	for pt:Array in [[26.,false],[20.,true],[32.5,false],[pier.position.x+Tally.X_SCALE,true]]:
		if not await axis(pt[0],pt[1]):done();return
	for bay:int in [0,1]:
		if bay!=0 and not await axis(pier.position.x+Tally.X_SCALE,true):done();return
		test(pier.panel.visible and "讀取磅單" in pier.panel.text,"scale prompt %d"%bay)
		test(pier.cargo_icons[bay].visible and not pier.cargo_icons[1-bay].visible,"cargo appearance %d"%bay)
		await press()
		test(pier.mode==Tally.Mode.INSPECTED and pier.target_bay==bay,"read waybill %d"%bay)
		test(("A 冷藏" if bay==0 else "B 網具") in pier.ticket.text,"physical ticket")
		if not await axis(pier.position.x+Tally.BAYS[1-bay],true):done();return
		await press()
		test(pier.mode==Tally.Mode.INSPECTED and not pier.notice.is_empty() and pier.completed==bay,"wrong gate rejects %d"%bay)
		if not await axis(pier.position.x+Tally.BAYS[bay],true):done();return
		await press()
		test(pier.mode==Tally.Mode.TRANSPORT,"correct bay dispatch")
		test(pier.motor.playing and pier.motor.get_parent()==pier.cart and pier.motor.stream.get_length()>1.9,"spatial drive follows active carriage")
		await press()
		for _i in 75:await sample()
		test(pier.cart.position.x>Tally.X_SCALE+.3 and pier.cart.position.x<Tally.BAYS[bay]-.10,"car in motion")
		var travel:=0
		while pier.mode==Tally.Mode.TRANSPORT and travel<360:await sample();travel+=1
		test(pier.mode==Tally.Mode.UNLOAD and absf(pier.cart.position.x-Tally.BAYS[bay])<.03 and pier.completed==bay,"aligned bay before receipt")
		for _i in 40:await sample()
		test(pier.crate.visible and pier.crate.position.z<-.55 and pier.crate.position.z> -2.58,"load transfers onto transverse rollers")
		for _i in 55:await sample()
		test(pier.mode==Tally.Mode.RETURN and not pier.crate.visible and pier.completed==bay+1 and receipts.size()==bay+1,"one durable receipt per crate")
		await press()
		for _i in 165:await sample()
		test(pier.mode==Tally.Mode.READY and is_equal_approx(pier.cart.position.x,Tally.X_SCALE),"automatic empty return and restock")
		test(not pier.motor.playing,"no idle motor after trolley homes")
	if not await axis(65.9,true):done();return
	_key(KEY_D,true)
	for _i in 55:await sample()
	_key(KEY_D,false)
	for _i in 20:await sample()
	test(actor.global_position.x>65.7 and actor.global_position.x<66.55 and actor.is_on_floor(),"far edge rail holds player")
	for pt:Array in [[20.,true],[26.,false],[0.,true],[20.,false]]:
		if not await axis(pt[0],pt[1]):done();return
	test(actor.global_position.distance_to(Vector3(0,0,20))<.42,"round-trip true spawn")
	test(grounded>=ticks-3,"ground contact "+str(grounded)+"/"+str(ticks))
	test(receipts==[1,2] and not pier.panel.visible,"two receipts; dock UI dismissed")
	done()
