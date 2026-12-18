extends SceneTree
## Actual entry and optics. Isolate material wetness while holding camera,
## lighting and other weather draw layers constant.
var out: String
var weather: Node
var lens: Camera3D
var images: Dictionary = {}
var rows: Dictionary = {}

func _initialize()->void: call_deferred("_run")

func _run()->void:
	out=OS.get_environment("WUGANG_PAVING_VIEWS")
	if not out.is_absolute_path() or DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		quit(2);return
	if DirAccess.make_dir_recursive_absolute(out)!=OK or change_scene_to_file("res://shell/main.tscn")!=OK:
		quit(2);return
	await scene_changed
	var player:=get_first_node_in_group("player") as CharacterBody3D
	weather=current_scene.get_node("Weather")
	lens=Camera3D.new()
	lens.fov=59.
	current_scene.add_child(lens)
	RenderingServer.render_loop_enabled=false
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_W
	key.pressed=true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	for i in 207: await physics_frame
	key=key.duplicate()
	key.pressed=false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	for i in 12: await physics_frame
	paused=true
	if not await _capture("follow"):return
	lens.current=true
	lens.global_position=Vector3(4.72,1.59,16.93)
	lens.look_at(Vector3(6.57,.24,13.40),Vector3.UP)
	if not await _capture("rain_eye"):return
	lens.global_position=Vector3(5.34,1.17,15.13)
	lens.look_at(Vector3(6.84,.26,13.87),Vector3.UP)
	for state in [["dry",0.],["wet",.78]]:
		weather.set_rain_intensity(float(state[1]))
		weather.get_node("RainStreaks").hide()
		weather.get_node("WetRoadImpacts").hide()
		var runoff:=current_scene.find_child("DinerEaveRunoff",true,false)
		if runoff:runoff.hide()
		if not await _capture(str(state[0])):return
	var world:=current_scene.find_children("*","WorldEnvironment",true,false)[0] as WorldEnvironment
	var neutral:=Environment.new()
	neutral.background_mode=Environment.BG_COLOR
	neutral.background_color=Color("778089")
	neutral.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	neutral.ambient_light_color=Color("e8e6db")
	neutral.ambient_light_energy=.63
	world.environment=neutral
	weather.set_rain_intensity(0.)
	for n in current_scene.find_children("*","Light3D",true,false):(n as Light3D).hide()
	var day:=DirectionalLight3D.new()
	day.rotation_degrees=Vector3(-44.,31.,-3.)
	day.light_energy=.82
	day.shadow_enabled=true
	current_scene.add_child(day)
	if not await _capture("neutral"):return
	var f:=FileAccess.open(out.path_join("render.json"),FileAccess.WRITE)
	if not f:quit(2);return
	f.store_string(JSON.stringify({"frames":rows,"player_position":[player.position.x,player.position.y,player.position.z],"changed_paving_fraction":_diff(Rect2(.23,.57,.56,.38))},"  ")+"\n")
	f.close()
	var delta:=_diff(Rect2(.23,.57,.56,.38))
	print("PAVING_NATIVE player=",player.position," wet_delta=",delta)
	quit(1 if OS.get_cmdline_user_args().has("--assert-paving") and delta<.09 else 0)

func _capture(label:String)->bool:
	RenderingServer.render_loop_enabled=true
	for i in 2:await RenderingServer.frame_post_draw
	var picture:=root.get_texture().get_image()
	if not picture or picture.save_png(out.path_join(label+".png"))!=OK:quit(1);return false
	images[label]=picture
	rows[label]={"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)}
	RenderingServer.render_loop_enabled=false
	return true

func _diff(roi:Rect2)->float:
	var a:Image=images["dry"]
	var b:Image=images["wet"]
	var total:=0
	var changed:=0
	for y in range(int(roi.position.y*a.get_height()),int(roi.end.y*a.get_height()),2):
		for x in range(int(roi.position.x*a.get_width()),int(roi.end.x*a.get_width()),2):
			var u:=a.get_pixel(x,y)
			var v:=b.get_pixel(x,y)
			if maxf(absf(u.r-v.r),maxf(absf(u.g-v.g),absf(u.b-v.b)))>5./255.:changed+=1
			total+=1
	return float(changed)/maxi(total,1)
