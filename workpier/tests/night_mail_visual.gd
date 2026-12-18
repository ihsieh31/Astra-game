extends SceneTree
## Two staged cameras on the actual mounted game, loading an offered, carried
## or filed checkpoint produced by night_mail.gd. Separate from the walk proof.
var directory:String
var camera:Camera3D
var phase:String
func _initialize()->void:call_deferred("_run")
func _run()->void:
	directory=OS.get_environment("WUGANG_CAPTURE_DIR")
	if DisplayServer.get_name()=="headless" or not directory.is_absolute_path() or not OS.get_cmdline_user_args().has("--wugang-smoke"):quit(2);return
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))!=OK:quit(2);return
	await scene_changed
	for i in 12:await physics_frame
	var crossing:Node=get_first_node_in_group(&"saltflower_crossing")
	var pier:Node3D=get_first_node_in_group(&"east_tally")
	var player:CharacterBody3D=get_first_node_in_group(&"player")
	phase=String(crossing.dispatch_status())
	if phase not in ["offered","carried","filed"] or pier.get("mail_state")!=StringName(phase):quit(2);return
	player.global_position=Vector3(48.,.10,35.2);player.call("clear_motion")
	for i in 12:await physics_frame
	camera=Camera3D.new();current_scene.add_child(camera);camera.current=true
	paused=true
	for layer:Node in get_nodes_in_group(&"wugang_play_hud"):layer.set("visible",false)
	# The pawn must not occlude the staged eye. We do not change the scene's
	# light, the source art, the weather, or the player used in the actual walk.
	player.hide()
	await _shot("instrument",Vector3(84.15,1.69,-137.77),Vector3(83.5,1.04,-139.41),53.)
	await _shot("outbox",Vector3(46.88,1.45,34.67),Vector3(48.02,1.00,36.41),48.)
	for layer:Node in get_nodes_in_group(&"wugang_play_hud"):layer.set("visible",true)
	await _shot("outbox-hud",Vector3(46.88,1.45,34.67),Vector3(48.02,1.00,36.41),48.)
	print("DISPATCH_VISUAL phase=",phase," report=",crossing.art.report.visible," display=",RenderingServer.get_video_adapter_name())
	quit()
func _shot(tag:String,from:Vector3,to:Vector3,fov:float)->void:
	camera.fov=fov;camera.global_position=from;camera.look_at(to)
	for i in 3:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img.is_empty() or img.save_png(directory.path_join(phase+"-"+tag+".png"))!=OK:quit(3)
