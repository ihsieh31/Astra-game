extends SceneTree
## Matched captures use the *shipping* player, lights, fixed ticks and actual controls.
## The first frame is the unmodified orbit camera; other views are staged detail cameras.
var player: CharacterBody3D
var close_cam: Camera3D
var entry_cam: Camera3D
var output: String
var trace: Array = []
var counters:Dictionary = {}
func _initialize() -> void: call_deferred("run")
func key(code: Key, pressed: bool) -> void:
	var e:=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=pressed
	Input.parse_input_event(e);Input.flush_buffered_events()
func advance(ticks:int) -> void:
	for i in ticks:
		await physics_frame
		trace.append([player.position.x,player.position.y,player.position.z,player.is_on_floor()])
func frame(label:String, ofs:Vector3, aim:Vector3) -> void:
	paused=true
	if ofs!=Vector3.ZERO:
		close_cam.current=true
		close_cam.global_position=player.to_global(ofs)
		close_cam.look_at(player.to_global(aim))
	else: entry_cam.current=true
	RenderingServer.render_loop_enabled=true
	for i in 2: await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	if not pic or pic.save_png(output.path_join(label+".png"))!=OK: quit(4);return
	counters[label]={"calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
	RenderingServer.render_loop_enabled=false;paused=false
func run() -> void:
	output=OS.get_environment("WUGANG_SLEEVE_FRAMES")
	if DisplayServer.get_name()=="headless" or not output.is_absolute_path(): quit(2);return
	RenderingServer.render_loop_enabled=false
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	player=get_first_node_in_group("player")
	entry_cam=root.get_camera_3d()
	close_cam=Camera3D.new();close_cam.fov=38.;close_cam.near=.03
	current_scene.add_child(close_cam)
	# Opening street, with the same lighting and simulation ticks for both cuts.
	player.position=Vector3(.45,.12,16.)
	await advance(24)
	await frame("orbit",Vector3.ZERO,Vector3.ZERO)
	await frame("rear",Vector3(-.57,1.53,1.27),Vector3(0,1.13,0))
	await frame("front",Vector3(.6,1.24,-1.1),Vector3(0,1.14,-.02))
	key(KEY_W,true);key(KEY_SHIFT,true);await advance(42)
	await frame("run_retail",Vector3.ZERO,Vector3.ZERO)
	await frame("elbow",Vector3(-1.16,1.28,.43),Vector3(-.12,1.13,0))
	key(KEY_W,false);key(KEY_SHIFT,false);await advance(7)
	await frame("brake",Vector3(.57,1.27,.97),Vector3(0,1.11,0))
	var f:=FileAccess.open(output.path_join("position.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(trace));f.close()
	var triangles:=0;var surfaces:=0
	var avatar:Node3D=player.get("avatar")
	for inst:MeshInstance3D in avatar.find_children("*","MeshInstance3D",true,false):
		for j in inst.mesh.get_surface_count():
			var arr:=inst.mesh.surface_get_arrays(j)
			var ix:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
			triangles+=ix.size()/3 if not ix.is_empty() else arr[Mesh.ARRAY_VERTEX].size()/3
			surfaces+=1
	print("SLEEVE_BUDGET mesh_surfaces=",surfaces," mesh_triangles=",triangles," engine=",counters)
	print("SLEEVE_REEL_OK ",trace.size()," grounded/position records and 6 actual viewport shots")
	quit()
