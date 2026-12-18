extends SceneTree
## Integration: real roof map and actor-mounted spatial mixing. On a native
## display also compare frozen on/off/on-or-off frames of the shipping scene.
var failures := 0
var checks := 0
func _initialize() -> void: call_deferred("_run")
func check(ok:bool, label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error("WUGANG_SHELTER "+label)
func _run() -> void:
	var graphical := DisplayServer.get_name() != "headless"
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		quit(2); return
	await scene_changed
	for i in 3: await process_frame
	var weather := current_scene.get_node("Weather")
	var player:CharacterBody3D=get_first_node_in_group("player")
	var mixer:AudioStreamPlayer=weather.get_node("HarborRainLoop")
	for case:Array in [
		["market road",Vector2(0,20),false],["awning",Vector2(-7,15),true],
		["tea interior",Vector2(-20,31.8),true],["tea forecourt",Vector2(-15,31.8),false],
		["tide hall",Vector2(-33,-78),true],["observatory apron",Vector2(-33,-70),false],
		["ferry hall",Vector2(0,-77),true],["overlook roof",Vector2(11.4,41.9),true],
		["open channel",Vector2(43,-100),false],["outside atlas",Vector2(-500,-500),false],
		["tally shed",Vector2(50.0,30.6),true],["open tally apron",Vector2(50.0,35.8),false]]:
		var h:float=weather.roof_height_at(case[1])
		print("ROOF ",case[0],": ",h)
		check((h>=2.)==case[2],case[0])
	check(weather.shelter_at(Vector3(-20,1.65,31.8))>.95,"tea interior acoustic shelter")
	check(weather.shelter_at(Vector3(-20,5,31.8))<.01,"above tea roof exposed")
	# Avoid disabling the native render loop or burning 360 draw frames
	# on the acoustic settle trace. Headless exercises the same simulation.
	if graphical:
		await shots(weather)
	else:
		await acoustic_trace(player, mixer)
	print("WUGANG_SHELTER %d checks %d failures" % [checks,failures])
	quit(1 if failures else 0)

func acoustic_trace(player: CharacterBody3D, mixer: AudioStreamPlayer) -> void:
	var outside:float=mixer.volume_db
	player.global_position=Vector3(-20,.15,31.8)
	for i in 180: await physics_frame
	check(mixer.volume_db < outside-6.0,"actor under roof muffles rain")
	player.global_position=Vector3(-15,.15,31.8)
	var last:=mixer.volume_db
	for i in 3: await physics_frame
	check(absf(mixer.volume_db-last)<1.8,"no hard cut at threshold")
	for i in 180: await physics_frame
	check(absf(mixer.volume_db-outside)<.5,"exit restores original gain")

func changed(a:Image,b:Image) -> int:
	var aa:=a.get_data()
	var bb:=b.get_data()
	var n:=0
	for i in range(0,aa.size(),4):
		if maxi(absi(aa[i]-bb[i]),maxi(absi(aa[i+1]-bb[i+1]),absi(aa[i+2]-bb[i+2])))>3: n+=1
	return n

func shots(weather:Node3D) -> void:
	var path:=OS.get_environment("WUGANG_SHELTER_CAPTURES")
	if not path.is_empty(): DirAccess.make_dir_recursive_absolute(path)
	paused=true
	Engine.time_scale=0.0
	var cam:=Camera3D.new()
	current_scene.add_child(cam)
	cam.current=true
	var rain:MultiMeshInstance3D=weather.get_node("RainStreaks")
	var rings:MultiMeshInstance3D=weather.get_node("WetRoadImpacts")
	rings.hide()
	var views := [
		["inside-tea",Vector3(-18.25,1.58,31.8),Vector3(-22.4,1.45,31.4),false],
		["through-tea-door",Vector3(-20.3,1.64,31.8),Vector3(-12.2,1.53,31.8),true],
		["open-courtyard",Vector3(-24,1.90,27.0),Vector3(-16,1.85,32.1),true],
		["open-quay",Vector3(-26.1,1.85,-69.9),Vector3(-36.,2.1,-77.6),true],
		["inside-register",Vector3(-30.6,1.61,-76.5),Vector3(-35.7,1.37,-79.3),false]]
	if OS.get_cmdline_user_args().has("--pier-views"):
		views = [
			["tally-shelter",Vector3(50.0,1.58,30.6),Vector3(54.0,1.55,26.95),false],
			["tally-apron",Vector3(50.0,1.58,35.8),Vector3(58.2,1.21,37.3),true],
		]
	for shot:Array in views:
		cam.position=shot[1]; cam.look_at(shot[2])
		rain.hide()
		for i in 4: await RenderingServer.frame_post_draw
		var dry:=root.get_texture().get_image()
		for i in 2: await RenderingServer.frame_post_draw
		var dry2:=root.get_texture().get_image()
		rain.show()
		for i in 2: await RenderingServer.frame_post_draw
		var wet:=root.get_texture().get_image()
		dry.convert(Image.FORMAT_RGBA8);dry2.convert(Image.FORMAT_RGBA8);wet.convert(Image.FORMAT_RGBA8)
		var control:=changed(dry,dry2)
		# The recording hall has actual glazed roof ribbons: seeing
		# drops through them is correct. Its walls, drum and floor
		# form an opaque foreground below the top 36% of this fixed view.
		var effect:=changed(dry2,wet)
		if shot[0]=="inside-register" or shot[0]=="tally-shelter":
			var tally: bool = shot[0]=="tally-shelter"
			# The tally shed is open-sided above the back panels. Its low
			# foreground still contains a sizable sheltered rail and deck,
			# while its gaps show the actual exposed rain behind them.
			if tally:
				check(effect>control+18,"exposed glimpses stay rainy from the covered tally rail")
			var y0:=ceili((.62 if tally else .36)*wet.get_height())
			var opaque:=Rect2i(0,y0,wet.get_width(),wet.get_height()-y0)
			print("ROOF_NON_OPAQUE ",shot[0]," full-frame changes=",effect)
			control=changed(dry.get_region(opaque),dry2.get_region(opaque))
			effect=changed(dry2.get_region(opaque),wet.get_region(opaque))
		print("ROOF_FRAME ",shot[0]," changed pixels=",effect," control=",control)
		check(control<8,"controlled static baseline "+shot[0])
		check(effect>control+18 if shot[3] else effect<=control+8, "camera-local occlusion "+shot[0])
		if not path.is_empty():
			wet.save_png(path.path_join(shot[0]+"-wet.png"));dry2.save_png(path.path_join(shot[0]+"-dry.png"))
