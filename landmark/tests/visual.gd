extends SceneTree
## Staged viewpoints using the real gameplay camera in the real assembled game,
## not a substitute camera rig or a Godot dummy renderer.
const SHOTS=[
	["west-quay",Vector3(-21.6,.08,-69.26),.99,.152],
	["under-eave",Vector3(-29.02,.115,-70.32),.565,.165],
	["record-room",Vector3(-31.64,.126,-78.95),.03,.026],
	["east-glass",Vector3(-25.55,.12,-74.39),1.35,.065],
]
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var out:=OS.get_environment("WUGANG_CAPTURE_DIR")
	if DisplayServer.get_name()=="headless" or not out.is_absolute_path() or not OS.get_cmdline_user_args().has("--wugang-smoke"):
		quit(2);return
	DirAccess.make_dir_recursive_absolute(out)
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")));await scene_changed
	if not get_first_node_in_group("tide_recording_house"):quit(2);return
	for i:int in 6:await process_frame
	var a:=get_first_node_in_group("player") as CharacterBody3D
	for v:Array in SHOTS:
		a.global_position=v[1];a.call("clear_motion");a.set("orbit_yaw",v[2]);a.set("visual_yaw",v[2]);a.set("orbit_pitch",v[3])
		for i:int in 22:await physics_frame
		await RenderingServer.frame_post_draw
		var im:=root.get_texture().get_image()
		if im.is_empty() or im.get_width()<480 or im.save_png(out.path_join(str(v[0])+".png"))!=OK:quit(2);return
		print("LANDMARK RENDER ",v[0]," ",im.get_size()," ",RenderingServer.get_video_adapter_name())
	quit(0)
