extends SceneTree
## Runs from the unchanged spawn through normal keys. Fixed cameras are separate,
## labeled QA cuts; the gameplay sample uses the player's own camera.
var actor: CharacterBody3D
var unit: Node3D
var story: Node
var cam: Camera3D
var retail: Camera3D
var dest := ""
var samples: Array = []
var events: Array[int] = []
var failures := PackedStringArray()
var pressed := {}
var terminal: Node3D
var completes := 0
var baseline := false
var retail_menu := false
func _initialize() -> void: call_deferred("run")
func _ticks(n:int) -> void:
	for i in n:
		await physics_frame
		await process_frame
func _key(code:Key,down:bool) -> void:
	if pressed.get(code,false)==down:return
	pressed[code]=down
	var e:=InputEventKey.new()
	e.physical_keycode=code
	if retail_menu:e.keycode=code
	e.pressed=down
	Input.parse_input_event(e); Input.flush_buffered_events()
func _walk(goal:float,axis:bool) -> void:
	var lo:=KEY_A if axis else KEY_W
	var hi:=KEY_D if axis else KEY_S
	for i in 900:
		var gap:=goal-(actor.position.x if axis else actor.position.z)
		if absf(gap)<.36:break
		_key(lo,gap<0.);_key(hi,gap>0.);_key(KEY_SHIFT,absf(gap)>3.)
		await _ticks(1)
	_key(lo,false);_key(hi,false);_key(KEY_SHIFT,false)
	await _ticks(18)
	if absf((actor.position.x if axis else actor.position.z)-goal)>.72:failures.append("blocked near "+str(goal)+" actual "+str(actor.position))
func _capture(label:String, pose:int) -> void:
	if dest.is_empty():return
	var eye := Vector3(1.10,1.60,2.54)
	var aim := Vector3(0.,1.102,.015)
	var fov:=44.
	if pose==2:
		eye=Vector3(.27,1.12,.912);aim=Vector3(-.038,.879,.260);fov=37.
	elif pose==3:
		eye=Vector3(.31,1.97,.771);aim=Vector3(0.,1.875,.159);fov=44.
	elif pose==4:
		eye=Vector3(.26,1.96,-.77);aim=Vector3(0.,1.867,-.166);fov=42.
	elif pose==5:
		eye=Vector3(1.13,2.13,4.92);aim=Vector3(0.,1.14,.01);fov=38.
	elif pose==6:
		eye=Vector3(-1.32,2.31,7.62);aim=Vector3(0.,1.18,.01);fov=38.
	paused=true
	if pose==0: retail.current=true
	else:
		cam.global_position=unit.to_global(eye)
		cam.look_at(unit.to_global(aim));cam.fov=fov;cam.current=true
	RenderingServer.render_loop_enabled=true
	# The shell is frozen but the local camera selector still follows the
	# chosen view. Preserve initial transition samples and report the final
	# frame, after command-queue/culling changes have had time to settle.
	var history:Array[Vector2i]=[]
	for i in 6:
		await RenderingServer.frame_post_draw
		history.append(Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
	var img:=root.get_texture().get_image()
	if not img or img.save_png(dest.path_join(label+".png"))!=OK:failures.append(label+" readback")
	samples.append({"shot":label,"p":str(actor.position),"state":story.get("stage"),"capture":story.get("holding"),"drive":terminal.get("drive") if terminal else null,"beam_on":unit.get("arm").visible,"angle":_angle(),"level":_level(),"distance":root.get_camera_3d().global_position.distance_to(unit.to_global(Vector3(0,1.1,0))),
		"draws":history[-1].x,"primitives":history[-1].y,"pass_history":str(history)})
	RenderingServer.render_loop_enabled=false;retail.current=true;paused=false
func _bind()->void:
	actor=get_first_node_in_group("player")
	retail=root.get_camera_3d()
	for child in current_scene.get_children():
		if child.has_signal("station_recorded"):story=child;break
	unit=story.get("instruments")[3]
	terminal=null if baseline else unit.get("signal_terminal")
	cam=Camera3D.new();cam.near=.024;current_scene.add_child(cam)

func run() -> void:
	dest=OS.get_environment("WUGANG_SIGNAL_VIEWS")
	baseline=OS.has_environment("WUGANG_SIGNAL_BASELINE")
	retail_menu=OS.get_cmdline_user_args().has("--signal-lod-retail")
	if (not OS.get_cmdline_user_args().has("--wugang-smoke") and not retail_menu) or (not dest.is_empty() and (not dest.is_absolute_path() or DisplayServer.get_name()=="headless")):quit(2);return
	if not dest.is_empty():DirAccess.make_dir_recursive_absolute(dest);RenderingServer.render_loop_enabled=false
	if change_scene_to_file("res://shell/main.tscn")!=OK:quit(2);return
	await scene_changed
	if retail_menu and not await _start_from_menu(true):
		quit(1);return
	_bind()
	if story.get("stage")!=0:quit(3);return
	story.station_recorded.connect(func(i:int):events.append(i))
	await _ticks(20)
	await _walk(13.,false);await _walk(-2.8,true)
	_key(KEY_E,true);await _ticks(32);_key(KEY_E,false);await _ticks(5)
	if events!=[0] or story.get("stage")!=1:failures.append("first stamp not unique")
	await _walk(2.50,true);await _walk(-18.,false)
	_key(KEY_E,true);await _ticks(78);_key(KEY_E,false);await _ticks(7)
	if events!=[0,1] or story.get("stage")!=2:failures.append("WATER not reached and recorded exactly once")
	await _walk(-46.,false);await _walk(-2.80,true)
	_key(KEY_E,true);await _ticks(95);_key(KEY_E,false);await _ticks(7)
	if events!=[0,1,2] or story.get("stage")!=3:failures.append("WIND not uniquely recorded")
	await _walk(-65.,false);await _walk(2.30,true)
	if not story.get("near_station") or not actor.is_on_floor():failures.append("LIGHT inaccessible")
	story.voyage_complete.connect(func():completes+=1)
	await _capture("01_gameplay",0);await _capture("02_cabinet",1);await _capture("03_gears_ready",2);await _capture("04_optic_ready",3)
	_key(KEY_E,true);await _ticks(48)
	var partial:float=terminal.get("drive") if terminal else 0.
	if story.get("stage")!=3 or unit.get("arm").visible:failures.append("early signal")
	if terminal and (partial<.42 or partial>.85):failures.append("no intermediate mechanical hold")
	await _capture("05_charge_gears",2);await _capture("06_charge_optic",3)
	_key(KEY_E,false);await _ticks(25)
	if events!=[0,1,2] or unit.get("arm").visible or (terminal and terminal.get("drive")!=0.):failures.append("false recording or stuck return")
	await _capture("07_cancelled",2)
	_key(KEY_E,true);await _ticks(81)
	if events!=[0,1,2,3] or story.get("stage")!=4 or completes!=1 or not unit.get("arm").visible:failures.append("final call is not unique/visible")
	var recent:AudioStream=story.get("voice").stream
	if not recent or recent.resource_path!="res://story/audio/reply.wav":failures.append("original horn not selected")
	await _capture("08_live_projection",4)
	var a:=_angle()
	await _ticks(29)
	var sweep:=angle_difference(a,_angle())
	if sweep<.31 or sweep>.55:failures.append("real light no longer sweeps at original rate")
	await _capture("09_live_sweep",3);await _capture("10_live_cabinet",1)
	await _capture("11_mid_detail",5);await _capture("12_far_detail",6)
	_key(KEY_E,false);await _ticks(7)
	var f:=ConfigFile.new()
	if f.load("user://night_tide_passport.cfg")!=OK or f.get_value("route","completed_stations",-1)!=4:failures.append("route not saved")
	if reload_current_scene()!=OK:failures.append("could not reload main")
	else:
		await scene_changed
		if retail_menu and not await _start_from_menu():
			quit(1);return
		_bind()
		story.station_recorded.connect(func(i:int):events.append(i))
		story.voyage_complete.connect(func():completes+=1)
		if story.get("stage")!=4 or not unit.get("arm").visible or (terminal and terminal.get("drive")!=1.):failures.append("reload lost live lamp")
		await _ticks(68)
		if events!=[0,1,2,3] or completes!=1 or story.get("voice").playing:failures.append("restoring save replayed completion")
	if retail_menu:
		_key(KEY_ESCAPE,true);await _ticks(2);_key(KEY_ESCAPE,false);await _ticks(3)
		if not paused:failures.append("retail Escape didn't pause")
		await _capture_menu("13_pause")
		_key(KEY_ESCAPE,true);await _ticks(2);_key(KEY_ESCAPE,false);await _ticks(3)
		if paused:failures.append("retail Escape didn't resume")
		await _capture_menu("14_resume")
	if not dest.is_empty():
		var file:=FileAccess.open(dest.path_join("samples.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(samples,"  "))
	print("SIGNAL_ENTRY_RESULT events=",events," reloaded_stage=",story.get("stage")," completes=",completes," charge=",partial," swept_rad=",sweep," retail_return_escape=",retail_menu," failures=",failures)
	story.get("voice").stop()
	current_scene.free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

func _angle()->float:
	return terminal.get("rotor").rotation.y if terminal else unit.get("arm").rotation.y

func _start_from_menu(first:=false)->bool:
	# An early title need not have mounted the level/player yet. Interact
	# with the actual focused GUI only; bind scene references after Return.
	for i in 180:
		if paused and root.gui_get_focus_owner() is Button:break
		await _ticks(1)
	if not paused or not root.gui_get_focus_owner() is Button:
		push_error("retail title wasn't active");return false
	if first:await _capture_menu("00_title")
	_key(KEY_ENTER,true);await _ticks(2);_key(KEY_ENTER,false)
	for i in 300:
		if not paused and bool(current_scene.get("entered")) and get_first_node_in_group("player") is CharacterBody3D:
			await _ticks(6)
			return true
		await _ticks(1)
	push_error("retail Return did not mount the player");return false

func _level()->String:
	if terminal==null:return "original"
	var selector:=terminal.get_node_or_null("SignalDistanceSelector")
	return ("distance" if selector.get("low") else "detail") if selector else "frozen"

func _capture_menu(label:String)->void:
	if dest.is_empty():return
	RenderingServer.render_loop_enabled=true
	for i in 3:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if not img or img.save_png(dest.path_join(label+".png"))!=OK:failures.append("no menu original "+label)
	RenderingServer.render_loop_enabled=false
