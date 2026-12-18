extends SceneTree
## Three-quarter art inspection at the shipping game's exact street.
## WUGANG_PORTER_PNG must be an absolute pathname.
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var output:=OS.get_environment("WUGANG_PORTER_PNG")
	if DisplayServer.get_name()=="headless" or not output.is_absolute_path():
		quit(2);return
	var entry:=load(str(ProjectSettings.get_setting("application/run/main_scene"))) as PackedScene
	change_scene_to_packed(entry)
	await scene_changed
	var life:=current_scene.find_child("HarborLife",true,false)
	if not life or not is_instance_valid(life.body):
		push_error("Porter not mounted in actual scene");quit(3);return
	var cam:=Camera3D.new()
	cam.fov=38.0
	current_scene.add_child(cam)
	cam.make_current()
	for i in 18:
		var p:Vector3=life.body.global_position
		cam.global_position=p+Vector3(2.25,1.36,-3.2)
		cam.look_at(p+Vector3(0,0.79,0),Vector3.UP)
		await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	var err:=im.save_png(output)
	print("PORTER_CAPTURE ",RenderingServer.get_video_adapter_name()," ",im.get_size()," status=",err)
	quit(0 if err==OK else 1)
