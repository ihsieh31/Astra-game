extends SceneTree
## The new storefront has real depth, with the original solid street boundary.
func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	if change_scene_to_file("res://shell/main.tscn") != OK:
		quit(2);return
	await scene_changed
	for i in 4: await physics_frame
	var scene := current_scene as Node3D
	var shop := scene.find_child("TurnwindHardware",true,false) as Node3D
	var failures: PackedStringArray = []
	var space := scene.get_world_3d().direct_space_state
	for z:float in [-2.95,-.40,2.15]:
		for y:float in [.3,1.31,2.10]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(7.35,y,z),Vector3(9.15,y,z),1))
			if hit.is_empty() or absf(float(hit.position.x)-7.93)>.02:
				failures.append("solid boundary shifted at y=%.2f z=%.2f"%[y,z])
	if not shop:
		failures.append("shop missing from main scene")
	else:
		for finish:String in ["lined","zinc","green","stone","oak","brick_faces","lamp"]:
			var part := shop.get_node_or_null(finish) as MeshInstance3D
			if not part or not part.mesh or part.mesh.get_faces().size()<12:
				failures.append("missing modeled finish "+finish)
		var lining := shop.get_node("lined") as MeshInstance3D
		var zinc := shop.get_node("zinc") as MeshInstance3D
		if lining.get_aabb().end.x<.94 or lining.get_aabb().position.x>.06:
			failures.append("missing recessed window returns")
		if zinc.get_aabb().end.x<.66:
			failures.append("props reverted to pane silhouettes")
	print("HARDWARE_GEOMETRY_RESULT failures=",failures)
	quit(0 if failures.is_empty() else 1)
