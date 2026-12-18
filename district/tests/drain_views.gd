extends SceneTree
## Retail title, ordinary keyboard movement and follow camera. Clearly separate QA close-ups.
var actor:CharacterBody3D
var cam:Camera3D
var retail:Camera3D
var story:Node
var dest:String
var held:={}
var samples:Array=[]
var events:Array[int]=[]
var failures:=PackedStringArray()
var only_route:=false
func _initialize()->void:call_deferred("run")
func _ticks(n:int)->void:
	for i in n:await physics_frame;await process_frame
func _key(k:Key,on:bool)->void:
	if held.get(k,false)==on:return
	held[k]=on;var e:=InputEventKey.new()
	e.keycode=k;e.physical_keycode=k;e.pressed=on
	Input.parse_input_event(e);Input.flush_buffered_events()
func _walk(goal:float,axis:bool,precision:=.36)->void:
	var lo:=KEY_A if axis else KEY_W;var hi:=KEY_D if axis else KEY_S
	for i in 900:
		var gap:=goal-(actor.position.x if axis else actor.position.z)
		if absf(gap)<precision:break
		_key(lo,gap<0.);_key(hi,gap>0.);_key(KEY_SHIFT,absf(gap)>3.);await _ticks(1)
	_key(lo,false);_key(hi,false);_key(KEY_SHIFT,false);await _ticks(18)
	if absf(goal-(actor.position.x if axis else actor.position.z))>.72:failures.append("blocked approaching "+str(goal))
func snap(tag:String,camera:Camera3D)->void:
	if only_route:return
	paused=true;RenderingServer.render_loop_enabled=true
	for i in 4:await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	if not im or im.save_png(dest.path_join(tag+".png"))!=OK:failures.append(tag)
	samples.append({"view":tag,"position":str(actor.position),"camera":str(camera.global_position),"FOV":camera.fov,"calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"stage":story.stage,"grounded":actor.is_on_floor()})
	RenderingServer.render_loop_enabled=false;paused=false
func run()->void:
	dest=OS.get_environment("WUGANG_DRAIN_VIEWS")
	only_route=OS.get_cmdline_user_args().has("--numbers-only")
	if not dest.is_absolute_path() or (DisplayServer.get_name()=="headless" and not only_route) or DirAccess.make_dir_recursive_absolute(dest)!=OK:quit(2);return
	RenderingServer.render_loop_enabled=false;change_scene_to_file("res://shell/main.tscn");await scene_changed
	for i in 120:
		if root.gui_get_focus_owner() is Button:break
		await _ticks(1)
	if not paused or current_scene.entered:failures.append("not retail title")
	_key(KEY_ENTER,true);await _ticks(2);_key(KEY_ENTER,false)
	for i in 300:
		if current_scene.entered and not paused:break
		await _ticks(1)
	if not current_scene.entered:push_error("retail start failed");quit(1);return
	actor=get_first_node_in_group("player");retail=root.get_camera_3d()
	for n in current_scene.get_children():
		if n.has_signal("station_recorded"):story=n;break
	story.station_recorded.connect(func(i:int):events.append(i))
	await _ticks(22);await snap("00_retail_spawn",retail)
	await _walk(18.,false);await _walk(-5.38,true);await snap("01_retail_curb",retail)
	await _walk(-6.35,true);await _walk(16.3,false);await snap("02_retail_walkup",retail)
	await _walk(-2.8,true);await _walk(13.,false)
	_key(KEY_E,true);await _ticks(35);_key(KEY_E,false);await _ticks(15)
	if events!=[0] or not actor.is_on_floor():failures.append("retail punch milestone")
	await snap("03_retail_press",retail)
	# The actual press housing occupies this lateral at z=13. Exit on the road first.
	await _walk(20.1,false,.045);await _walk(-5.28,true,.045);await _walk(18.,false,.045);await _ticks(75)
	await snap("04_retail_stance",retail)
	set_group(&"wugang_play_hud",&"visible",false)
	cam=Camera3D.new();cam.near=.02;current_scene.add_child(cam);cam.current=true
	var l:Node3D=actor.find_child("BootL",true,false);var r:Node3D=actor.find_child("BootR",true,false)
	var boot:Node3D=l if absf(l.global_position.x+5.348)<absf(r.global_position.x+5.348) else r
	print("DRAIN_STANCE boot=",boot.name," position=",boot.global_position)
	if absf(boot.global_position.x+5.348)>.15 or absf(boot.global_position.z-18.)>.45:failures.append("boot outside physical casting")
	var toe:=boot.global_position+Vector3(0.,-.074,0.)
	cam.fov=43.;cam.global_position=toe+Vector3(.57,.14,-.31);cam.look_at(toe);await snap("05_stance_close",cam)
	# Walk the actor out of the scene detail view, don't teleport for any acceptance frame.
	cam.current=false;retail.current=true;await _walk(-2.8,true);await _walk(13.,false);cam.current=true
	var weather:=current_scene.get_node("Weather")
	for mode in ["wet","neutral","neutral_rain"]:
		if mode=="neutral":
			weather.set_rain_intensity(0.)
			var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("71818b")
			e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("ede6d9");e.ambient_light_energy=.58
			weather.get_node("BlueHour").environment=e
			for n in current_scene.find_children("*","Light3D",true,false):n.hide()
			var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-39.,-68.,0.);key.light_energy=.83;key.shadow_enabled=true;current_scene.add_child(key)
		elif mode=="neutral_rain":
			weather.set_rain_intensity(.78);weather.get_node("RainStreaks").hide();weather.get_node("WetRoadImpacts").hide()
		for f:Array in [["sidewalk",Vector3(-3.6,1.58,20.38),Vector3(-5.7,.12,16.7),55.],["channel",Vector3(-5.13,.82,19.63),Vector3(-5.38,.0,17.82),55.],["inlet",Vector3(-4.97,.49,18.89),Vector3(-5.34,-.016,18.0),45.],["inverse",Vector3(-5.79,.34,17.30),Vector3(-5.34,-.04,18.04),48.]]:
			cam.fov=f[3];cam.global_position=f[1];cam.look_at(f[2]);await snap(mode+"_"+f[0],cam)
	var file:=FileAccess.open(dest.path_join("views.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"shots":samples,"events":events,"failures":failures,"adapter":RenderingServer.get_video_adapter_name()},"  "));file.close()
	print("DRAIN_NATIVE frames=",samples.size()," events=",events," failures=",failures)
	if only_route:
		var voice:AudioStreamPlayer=story.get("voice")
		voice.stop();voice.stream=null
		# Fixed-fps physics can outrun the asynchronous audio callback. Wait only on
		# teardown of the numeric path; no wall clock is used to score route or GPU.
		for i in 8:
			OS.delay_msec(20);await process_frame
		current_scene.free();await process_frame
	quit(0 if failures.is_empty() else 1)
