extends SceneTree
## Locked eye-height review cameras in the actual main scene, not marketing renders.
## Default clock is frozen before loading to keep water/rain and emissives matched between runs.
const VIEWS := [
	["entry-drain", Vector3(3.25,1.58,7.35), Vector3(0.9,.63,3.22)],
	["chart-gallery", Vector3(2.30,1.57,.65), Vector3(-.5,1.32,-4.1)],
	["east-lites", Vector3(7.94,1.63,2.08), Vector3(6.03,2.15,-1.62)],
	["plinth",Vector3(-2.62,.99,5.39),Vector3(-4.46,.73,3.1)]
]
func _initialize()->void: call_deferred("_run")
func _run()->void:
	var out:=OS.get_environment("WUGANG_FINISH_DIR")
	if DisplayServer.get_name()=="headless" or not out.is_absolute_path():
		quit(2);return
	Engine.time_scale=0.
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await scene_changed
	var house:=get_first_node_in_group("tide_recording_house") as Node3D
	if not house: quit(2);return
	paused=true
	var cam:=Camera3D.new()
	current_scene.add_child(cam);cam.current=true;cam.fov=64.
	for s:Array in VIEWS:
		cam.global_position=house.to_global(s[1])
		cam.look_at(house.to_global(s[2]))
		for i:int in 3: await RenderingServer.frame_post_draw
		var im:=root.get_texture().get_image()
		if im.is_empty() or im.save_png(out.path_join(s[0]+".png"))!=OK:
			quit(2);return
		print("FINISH_SHOT ",s[0]," ",im.get_size()," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if OS.get_environment("WUGANG_FINISH_PROBE")=="1" and s[0] in ["entry-drain","chart-gallery"]:
			var slab:MeshInstance3D=house.get_node("deck")
			var mat:=slab.mesh.surface_get_material(0) as ShaderMaterial
			mat.set_shader_parameter("retained_water",0.)
			for i:int in 3: await RenderingServer.frame_post_draw
			var dry:=root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8);dry.convert(Image.FORMAT_RGB8)
			var a:=im.get_data();var b:=dry.get_data()
			var total:=0;var changed:=0
			for j:int in range(im.get_width()*int(ceil(im.get_height()*.80))*3,a.size(),3):
				total+=1
				if maxi(absi(a[j]-b[j]),maxi(absi(a[j+1]-b[j+1]),absi(a[j+2]-b[j+2])))>2: changed+=1
			print("PONDING_AB ",s[0]," ",changed,"/",total)
			if (s[0]=="chart-gallery" and changed>8) or (s[0]=="entry-drain" and changed<total*.12): quit(3);return
			mat.set_shader_parameter("retained_water",1.)
	print("FINISH_OK ",RenderingServer.get_video_adapter_name())
	quit(0)
