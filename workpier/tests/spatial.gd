extends SceneTree
## Staged acoustics only. Use the project's one-use, loopback-only, pulse-null runner.
## Route, travel, cargo, and persistence are independently exercised in roundtrip.gd.
const Tally=preload("res://workpier/east_tally.gd")
var pier:Tally
var actor:CharacterBody3D
var capture:AudioEffectCapture
var faults:Array[String]=[]
var metrics:Dictionary={}
func _initialize()->void:call_deferred("_run")
func _run()->void:
	if AudioServer.get_driver_name()=="Dummy" or not OS.get_cmdline_user_args().has("--wugang-smoke"):quit(2);return
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:quit(2);return
	await scene_changed
	actor=get_first_node_in_group("player")
	pier=get_first_node_in_group("east_tally")
	if not actor or not pier:quit(2);return
	var i:=AudioServer.bus_count;AudioServer.add_bus();AudioServer.set_bus_name(i,&"EastTallyQA")
	capture=AudioEffectCapture.new();capture.buffer_length=.7;AudioServer.add_bus_effect(i,capture)
	pier.motor.bus=&"EastTallyQA";pier.stamp.bus=&"EastTallyQA"
	pose(41.75);for _n in 16:await physics_frame
	await readout("idle",24)
	await press()
	await readout("stamp",40)
	pose(52.75);for _n in 12:await physics_frame
	await press()
	await readout("traction",116)
	for _n in 420:await physics_frame
	if pier.mode!=Tally.Mode.READY:faults.append("not rehomed")
	await readout("rehomed",28)
	if metrics.idle.peak>.00005 or metrics.rehomed.peak>.00005:faults.append("unexpected idle sound")
	for name:String in ["stamp","traction"]:
		if metrics[name].samples<100 or metrics[name].peak<.0007:faults.append(name+" inaudible on isolated native bus")
	print("PIER_AUDIO driver=",AudioServer.get_driver_name()," failures=",faults," levels=",JSON.stringify(metrics))
	quit(0 if faults.is_empty() else 1)
func pose(x:float)->void:
	actor.global_position=Vector3(x,.09,32.45);actor.velocity=Vector3.ZERO
func press()->void:
	Input.action_press(&"interact");await physics_frame;await physics_frame;Input.action_release(&"interact");await physics_frame
func readout(key:String,duration:int)->void:
	capture.clear_buffer();var frames:=0;var peak:=0.;var energy:=0.
	for _n in duration:
		await physics_frame
		var count:=capture.get_frames_available()
		if count<=0:continue
		for item:Vector2 in capture.get_buffer(count):
			peak=maxf(peak,maxf(absf(item.x),absf(item.y)));energy+=item.length_squared()
		frames+=count
	metrics[key]={"samples":frames,"peak":peak,"rms":sqrt(energy/maxf(frames*2.,1.))}
