extends SceneTree
## Camera at pedestrian height outside the actual diner. Hide only the broad
## atmospheric rain layers in isolated comparisons so each changed pixel can
## be tied to the eave. Include a stock-rain view afterwards for context.
var out := ""
var weather: Node
var effect: MultiMeshInstance3D
var images: Dictionary[String,Image] = {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	out = OS.get_environment("WUGANG_RUNOFF_FRAMES")
	if not out.is_absolute_path() or DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		quit(2);return
	if DirAccess.make_dir_recursive_absolute(out)!=OK or change_scene_to_file("res://shell/main.tscn")!=OK:
		quit(2);return
	await scene_changed
	weather = current_scene.get_node("Weather")
	effect = current_scene.find_child("DinerEaveRunoff",true,false) as MultiMeshInstance3D
	if not effect:
		quit(1);return
	var fixture_steam := current_scene.find_child("DinerVentSteam",true,false) as MultiMeshInstance3D
	if fixture_steam:
		fixture_steam.hide()
	var lens := Camera3D.new()
	lens.fov=61.
	lens.near=.05
	current_scene.add_child(lens)
	lens.current=true
	lens.global_position=Vector3(-3.15,1.25,18.80)
	lens.look_at(Vector3(-5.66,1.24,17.27),Vector3.UP)
	for i in 3:
		await RenderingServer.frame_post_draw
	if not await _readback("dry_a",0.,.18,true,true):return
	if not await _readback("dry_b",0.,.54,true,true):return
	if not await _readback("rain_control_a",.71,.18,false,true):return
	if not await _readback("rain_control_b",.71,.54,false,true):return
	if not await _readback("rain_a",.71,.18,true,true):return
	if not await _readback("rain_b",.71,.54,true,true):return
	if fixture_steam:
		fixture_steam.show()
	if not await _readback("context",.71,.54,true,false):return
	# Keep assertions deliberately low resolution independent: drips and
	# road-scale ripples should be sparse, never a screen-wide curtain.
	var width: int=images["dry_a"].get_width()
	var height: int=images["dry_a"].get_height()
	var impact_band:=Rect2i(0,int(height*.82),width,height-int(height*.82))
	var upper:=Rect2i(0,0,width,impact_band.position.y)
	var wet := _changes("rain_control_a","rain_a",upper,11.)
	var splash := _changes("rain_control_b","rain_b",impact_band,9.)
	var moved := _changes("rain_a","rain_b",upper,12.)
	var dry := _changes("dry_a","dry_b",upper,11.)
	var passed := wet>30 and splash>30 and moved>45 and dry<8
	print("DINER_RUNOFF_RENDER wet=",wet," splash=",splash," motion=",moved," dry=",dry," passed=",passed)
	quit(0 if passed else 1)

func _readback(which:String,amount:float,phase:float,visible:bool,isolate:bool) -> bool:
	weather.set_rain_intensity(amount)
	if isolate:
		weather.get_node("RainStreaks").hide()
		weather.get_node("WetRoadImpacts").hide()
	effect.visible=visible
	(effect.material_override as ShaderMaterial).set_shader_parameter("sample_time",phase)
	await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	if not picture or picture.is_empty() or picture.save_png(out.path_join(which+".png"))!=OK:
		quit(1);return false
	images[which]=picture
	return true

func _changes(a:String,b:String,roi:Rect2i,threshold:float) -> int:
	var u:=images[a]
	var v:=images[b]
	var total:=0
	for y in range(roi.position.y,roi.end.y):
		for x in range(roi.position.x,roi.end.x):
			var q:=u.get_pixel(x,y)
			var p:=v.get_pixel(x,y)
			var delta:=maxf(absf(q.r-p.r),maxf(absf(q.g-p.g),absf(q.b-p.b)))
			total+=int(delta>threshold/255.)
	return total
