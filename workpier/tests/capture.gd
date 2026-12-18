extends SceneTree
## Staged, real-render art review. The independent roundtrip.gd exercises walking.
var folder:String
var cam:Camera3D
var pier:Node3D
var actor:CharacterBody3D
func _initialize()->void:call_deferred("_run")
func _run()->void:
	folder=OS.get_environment("WUGANG_CAPTURE_DIR")
	if not folder.is_absolute_path() or DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		quit(2);return
	if DirAccess.make_dir_recursive_absolute(folder)!=OK or change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:quit(2);return
	await scene_changed
	actor=get_first_node_in_group("player");pier=get_first_node_in_group("east_tally")
	cam=Camera3D.new();cam.fov=61.;current_scene.add_child(cam);cam.current=true
	for _i in 3:await physics_frame
	# Gameplay interaction driven via InputMap, with staged camera and actor.
	# Authenticated X11 runner uses a fresh data directory; actual acceptance
	# persists two jobs from a fully walked route in a different fixture.
	actor.global_position=Vector3(41.75,.09,32.45)
	for _i in 4:await physics_frame
	await press()
	if pier.get("mode")!=1:quit(3);return
	actor.global_position=Vector3(52.75,.09,32.45)
	for _i in 4:await physics_frame
	await press()
	if pier.get("mode")!=2:quit(3);return
	# Stage in-transit silhouette. By using a clock-based fixed simulation rate
	# this angle remains consistent even on a slow compatibility device.
	for _i in 79:await physics_frame
	paused=true
	# Individual environmental captures have no overlays. The final in-play
	# composition uses the HUD and the real player-mounted camera.
	for hud:Node in get_nodes_in_group(&"wugang_play_hud"):hud.set("visible",false)
	for v:Array in [
		["01-entry",Vector3(20.1,1.65,32.43),Vector3(29.7,2.31,32.15),63.],
		["02-working-quay",Vector3(40.2,2.0,37.95),Vector3(52.5,1.35,30.0),65.],
		["03-conveyor",Vector3(47.75,1.83,33.08),Vector3(46.54,1.18,29.37),62.],
		["04-ice-carrier",Vector3(49.0,1.70,37.04),Vector3(54.15,.07,41.47),63.],
		["06-basin",Vector3(48.,1.27,45.8),Vector3(54.1,.29,39.67),65.],
	]:
		cam.fov=v[3];cam.global_position=v[1];cam.look_at(v[2]);await shot(v[0])
	for hud:Node in get_nodes_in_group(&"wugang_play_hud"):hud.set("visible",true)
	cam.current=false
	var player_camera:=actor.find_children("*","Camera3D",true,false)[0] as Camera3D
	player_camera.current=true
	await shot("05-play")
	print("PIER_RENDER adapter=",RenderingServer.get_video_adapter_name()," backend=",RenderingServer.get_current_rendering_method()," mode=",pier.get("mode")," cart=",pier.get("cart").position)
	quit(0)
func press()->void:
	Input.action_press(&"interact");await physics_frame;await physics_frame
	Input.action_release(&"interact");await physics_frame
func shot(tag:String)->void:
	for _i in 3:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image.is_empty() or image.save_png(folder.path_join(tag+".png"))!=OK:
		printerr("PIER_RENDER could not write ",tag);quit(4);return
	print("PIER_RENDER ",tag," ",image.get_size())
