extends SceneTree
## Structural check on the running district: render fixtures separately judge
## pixels. Run with --fixed-fps 60 --script res://district/tests/opening_geometry.gd.
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func _run() -> void:
	if change_scene_to_file("res://district/district.tscn") != OK:
		quit(2)
		return
	await scene_changed
	for i in 3:
		await physics_frame
	var district := current_scene as Node3D
	var paper: MultiMeshInstance3D
	for child: Node in district.get_children():
		if child is MultiMeshInstance3D and child.material_override and child.material_override.resource_name == "pleated oiled-paper shade":
			paper = child
			break
	_check(paper != null and paper.multimesh.instance_count == 3, "all three shades share the real mesh")
	if paper:
		var mesh := paper.multimesh.mesh as ArrayMesh
		var arrays := mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var face_ok := true
		var max_r := 0.
		for i in vertices.size():
			var radial := Vector3(vertices[i].x,0.,vertices[i].z)
			max_r = maxf(max_r,radial.length())
			face_ok = face_ok and vertices[i].is_finite() and normals[i].is_finite() and normals[i].dot(radial)>0.
		_check(face_ok, "all shade normals point out to lights")
		_check(max_r > .20 and max_r < .22 and mesh.get_aabb().size.y > .325, "full-size rounded belly and shoulder")
		_check(indices.size()/3 < 1500, "model keeps triangle budget")
	var space := district.get_world_3d().direct_space_state
	# Centre of the real counter bay at x=-8.08, z=17.72.
	# At shoulder height there is no original facade plane; players are
	# stopped by the hidden barrier, set behind the opening.
	_check(_hit_x(space,1.64,17.72)<-8.35, "deep counter recess with solid barrier behind jamb")
	_check(_hit_x(space,.57,17.72)>-8.16, "counter sill is solid at facade")
	_check(_hit_x(space,2.52,17.72)>-8.16, "structural lintel stays solid")
	print("OPENING_GEOMETRY checks=",checks," failures=",failures)
	quit(1 if not failures.is_empty() else 0)

func _hit_x(space: PhysicsDirectSpaceState3D, y: float, z: float) -> float:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(-6.5,y,z),Vector3(-11.,y,z),1)
	var hit := space.intersect_ray(ray)
	return float((hit["position"] as Vector3).x) if not hit.is_empty() else INF
