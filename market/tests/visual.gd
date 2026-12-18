extends SceneTree
## Actual integrated play camera, staged views (not a traversal test).
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var dest:=OS.get_environment("WUGANG_CAPTURE_DIR")
	if DisplayServer.get_name()=="headless" or not dest.is_absolute_path():quit(2);return
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:quit(2);return
	await scene_changed
	var actor:=get_first_node_in_group("player") as CharacterBody3D
	var shop:=get_first_node_in_group("night_tea") as Node3D
	if not actor or not shop:quit(2);return
	DirAccess.make_dir_recursive_absolute(dest)
	for s in [["front",Vector3(-13.5,.18,31.8),PI/2.,.04],["inside",Vector3(-20,.18,31.40),PI/2.,-.02],["tea",Vector3(-20.43,.18,32.18),1.77,-.09]]:
		actor.global_position=s[1];actor.velocity=Vector3.ZERO;actor.set("orbit_yaw",s[2]);actor.set("orbit_pitch",s[3])
		for i in 12:await physics_frame
		await RenderingServer.frame_post_draw
		var pic:=root.get_texture().get_image()
		if not pic or pic.is_empty() or pic.save_png(dest.path_join(s[0]+".png"))!=OK:quit(1);return
		print("MARKET_RENDER ",s[0]," ",pic.get_size()," draw=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if s[0]=="tea":
			var e:=InputEventKey.new();e.keycode=KEY_E;e.physical_keycode=KEY_E;e.pressed=true
			Input.parse_input_event(e);Input.flush_buffered_events()
			await physics_frame
			e=e.duplicate();e.pressed=false;Input.parse_input_event(e);Input.flush_buffered_events()
			Engine.time_scale=2.5
			for i in 44:await physics_frame
			Engine.time_scale=1.
			await RenderingServer.frame_post_draw
			var pouring:bool=(shop.get("stream") as Node3D).visible
			var mid:=root.get_texture().get_image()
			if not pouring or mid.save_png(dest.path_join("pour.png"))!=OK:printerr("Missing visible pour phase");quit(1);return
			print("MARKET_RENDER pour ",mid.get_size())
	quit()
