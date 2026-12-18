extends SceneTree
## Matched, native A/B views at human eye height on the actual eastern apron,
## Saltflower landing, and player-mounted camera. These positions are staged
## for composition; roundtrip.gd remains the test of actual input/collision.
var folder:String
var rig:Camera3D
func _initialize()->void: call_deferred("_run")
func _run()->void:
	folder=OS.get_environment("WUGANG_CAPTURE_DIR")
	if not folder.is_absolute_path() or DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--wugang-smoke"): quit(2);return
	if DirAccess.make_dir_recursive_absolute(folder)!=OK or change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:quit(2);return
	await scene_changed
	var actor:=get_first_node_in_group("player") as CharacterBody3D
	if not actor:quit(2);return
	actor.global_position=Vector3(63.0,.12,35.45)
	actor.call("clear_motion");actor.set("orbit_yaw",-PI*.51);actor.set("orbit_pitch",.025)
	for _i in 10:await physics_frame
	for hud:Node in get_nodes_in_group(&"wugang_play_hud"):hud.set("visible",false)
	if not await shot("apron_player"):return
	rig=Camera3D.new();current_scene.add_child(rig);rig.current=true
	for view:Array in [
		["apron_eye",Vector3(64.9,1.67,35.5),Vector3(107.9,3.4,22.0),63.0],
		["apron_north",Vector3(64.8,1.67,26.9),Vector3(107.9,3.5,-18.0),60.0],
		["island_eye",Vector3(71.0,1.67,-132.9),Vector3(99.5,3.3,-45.0),60.0],
	]:
		rig.fov=view[3];rig.global_position=view[1];rig.look_at(view[2])
		if not await shot(view[0]):return
	print("BANK_VIEWS PASS ",RenderingServer.get_current_rendering_method()," / ",RenderingServer.get_video_adapter_name())
	quit()
func shot(tag:String)->bool:
	for i in 4:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img==null or img.is_empty() or img.save_png(folder.path_join(tag+".png"))!=OK:quit(2);return false
	print("BANK_VIEW ",tag," ",img.get_size()," draws=",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," primitives=",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	return true
