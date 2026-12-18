extends SceneTree
## Loading the shipped scene tests the imported mesh and the draw-call bound.
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))!=OK:
		quit(2);return
	await scene_changed
	for _i in 5: await physics_frame
	var actor := get_first_node_in_group("player")
	var head: Node3D=actor.find_child("Head",true,false)
	var sculpt: MeshInstance3D=head.find_child("Duty07_Face",true,false) if head else null
	if not sculpt:
		printerr("SCULPT FAIL: actual gameplay head node missing")
		quit(1);return
	var mesh := sculpt.mesh
	ok(mesh.get_surface_count()==2, "two surfaces including eye moisture")
	var bounds:=mesh.get_aabb()
	ok(bounds.size.x>.179 and bounds.size.x<.24 and bounds.size.y>.24 and bounds.size.y<.30, "plausible local head and neck dimensions")
	var triangles:=0
	for i in mesh.get_surface_count():
		var arr:=mesh.surface_get_arrays(i)
		var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var ns:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
		var cs:PackedColorArray=arr[Mesh.ARRAY_COLOR]
		var ix:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
		triangles+=ix.size()/3
		ok(verts.size()==ns.size() and ns.size()==cs.size(),"smooth normals and authored pigmentation "+str(i))
		var bad:=0
		for k in range(0,ix.size(),3):
			var a:=ix[k]
			var b:=ix[k+1]
			var c:=ix[k+2]
			var face := (verts[b]-verts[a]).cross(verts[c]-verts[a])
			if face.length_squared()<1e-17: continue
			if face.dot(ns[a]+ns[b]+ns[c])>1e-10: bad+=1
		ok(bad==0, "clockwise exterior triangle winding "+str(i)+" reversed="+str(bad))
	ok(triangles>26000 and triangles<40000,"bounded base complexity")
	# Drive the actual player through the real starting street. Head yaw must
	# follow the shoulder cycle, but the mesh must remain seated on its joint.
	var start: Vector3=actor.global_position
	var min_yaw:=INF
	var max_yaw:=-INF
	var joint_error:=0.
	Input.action_press("move_forward")
	for tick in range(84):
		if tick==42:Input.action_press("sprint")
		await physics_frame
		min_yaw=minf(min_yaw,head.rotation.y)
		max_yaw=maxf(max_yaw,head.rotation.y)
		joint_error=maxf(joint_error,sculpt.global_position.distance_to(head.global_position))
	Input.action_release("move_forward");Input.action_release("sprint")
	ok(actor.global_position.distance_to(start)>2.5, "walk-to-sprint through the starting street")
	ok(max_yaw-min_yaw>.018 and joint_error<.0001, "sculpt follows animated neck without slipping")
	print("WUGANG_SCULPT triangles=",triangles," surfaces=",mesh.get_surface_count()," bounds=",bounds," failures=",failures)
	current_scene.queue_free()
	for _i in 5:await process_frame
	quit(0 if failures.is_empty() else 1)

func ok(test: bool,label: String) -> void:
	if not test: failures.append(label)
	print("SCULPT ", "PASS " if test else "FAIL ",label)
