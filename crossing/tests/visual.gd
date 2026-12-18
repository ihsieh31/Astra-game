extends SceneTree
## Internal staged camera inspection. Never a substitute for the keyboard test.
var actor:CharacterBody3D
var ferry:Node3D
var output: String
func _initialize()->void:call_deferred("_run")
func _run()->void:
	output=OS.get_environment("WUGANG_CAPTURE_DIR")
	if not output.is_absolute_path() or DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		quit(2);return
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:quit(2);return
	await scene_changed
	await frames(5)
	actor=get_first_node_in_group("player") as CharacterBody3D
	ferry=get_first_node_in_group("saltflower_crossing") as Node3D
	if not ferry or ferry.story.stage!=4 or ferry.stage!=3:printerr("Visual requires isolated completed passport and optic saves");quit(2);return
	await stage(Vector3(17.7,.16,-68.95),-1.67,-.065)
	await capture("east-berth")
	await stage(ferry.START+Vector3.UP*.17,-.76,-.105)
	var e:=InputEventKey.new();e.keycode=KEY_E;e.physical_keycode=KEY_E;e.pressed=true;Input.parse_input_event(e);Input.flush_buffered_events()
	await frames(2);e=InputEventKey.new();e.keycode=KEY_E;e.physical_keycode=KEY_E;e.pressed=false;Input.parse_input_event(e);Input.flush_buffered_events()
	if not ferry.sailing:printerr("Actual sailing input did not depart");quit(3);return
	Engine.time_scale=6.
	while ferry.elapsed<ferry.SECONDS*.52:await physics_frame
	Engine.time_scale=1.
	await capture("passage")
	Engine.time_scale=6.
	while ferry.sailing:await physics_frame
	Engine.time_scale=1.
	await stage(Vector3(72.7,.14,-131.7),-.79,-.015)
	await capture("range-station")
	await stage(Vector3(83.25,.12,-137.81),.04,-.10)
	await capture("prism")
	print("CROSSING_VISUAL_PASS ",DisplayServer.get_name()," ",RenderingServer.get_video_adapter_name());quit()
func frames(n:int)->void:
	for i in n:await physics_frame
func stage(p:Vector3,yaw:float,pitch:float)->void:
	actor.global_position=p;actor.clear_motion();actor.orbit_yaw=yaw;actor.orbit_pitch=pitch
	await frames(9)
func capture(tag:String)->void:
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img==null or img.is_empty() or img.save_png(output.path_join(tag+".png"))!=OK:quit(3);return
	print("SAVED ",tag," ",img.get_size())
