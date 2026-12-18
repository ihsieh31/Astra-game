extends SceneTree
## Device-independent mixer check; use the private PulseAudio null test sink in mix.sh.
## This is rendered 3D bus output, not a claim that physical speakers were heard.
var contacts := 0

func _initialize() -> void:
	call_deferred("_go")

func _go() -> void:
	if AudioServer.get_driver_name() == "Dummy":
		printerr("Real audio mixer driver needed; run foley/tests/mix.sh.")
		quit(2)
		return
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await scene_changed
	var mixer := get_first_node_in_group("boot_foley")
	if not mixer:
		mixer=load("res://foley/foley.tscn").instantiate()
		current_scene.add_child(mixer)
	var i := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(i, &"SoleInspection")
	var capture:= AudioEffectCapture.new()
	capture.buffer_length = 0.15
	AudioServer.add_bus_effect(i, capture)
	for voice in mixer.get_children():
		if voice is AudioStreamPlayer3D: voice.bus = &"SoleInspection"
	mixer.boot_contact.connect(func(_a,_b,_c,_d,_e,_f): contacts+=1)
	# Give physics and real mixer a chance to position the active gameplay camera.
	for _j in 30: await physics_frame
	capture.clear_buffer()
	var frames := 0
	var energy := 0.0
	var left := 0.0
	var right := 0.0
	var peak := 0.0
	Input.action_press("move_forward")
	for _k in 96:
		await physics_frame
		var available := capture.get_frames_available()
		if available == 0: continue
		var samples := capture.get_buffer(available)
		frames+=samples.size()
		for s in samples:
			energy+=s.length_squared()
			left=maxf(left,absf(s.x))
			right=maxf(right,absf(s.y))
			peak=maxf(peak,maxf(absf(s.x),absf(s.y)))
	Input.action_release("move_forward")
	var rms := sqrt(energy/(2.*maxi(1,frames)))
	var ok:=contacts>=3 and frames>1000 and left>.003 and right>.003 and peak<.99 and rms>.0006
	print("WUGANG_FOLEY_MIX ", JSON.stringify({"driver":AudioServer.get_driver_name(),"stereo_frames_sampled":frames,"contacts":contacts,"left_peak":left,"right_peak":right,"peak_dbfs":linear_to_db(peak),"rms_dbfs":linear_to_db(rms),"passed":ok}))
	for v in mixer.get_children():
		if v is AudioStreamPlayer3D:
			v.stop()
			v.bus=&"Master"
	current_scene.queue_free()
	await process_frame
	await create_timer(.32).timeout
	AudioServer.remove_bus(i)
	quit(0 if ok else 1)
