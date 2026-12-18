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
	var steam := district.get_node_or_null("DinerVentSteam") as MultiMeshInstance3D
	_check(steam != null and steam.multimesh.instance_count == 16 and steam.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "one small non-shadowing vent plume batch")
	if steam:
		var m := steam.material_override as ShaderMaterial
		var vent: Vector3 = m.get_shader_parameter("vent_world")
		var bounds := steam.multimesh.custom_aabb
		_check(vent.y > 1.36 and vent.y < 1.39 and absf(vent.z-17.36)<.14 and vent.x < -8.5, "condensation origin on the cooking lid")
		_check(bounds.has_point(steam.to_local(vent)) and bounds.has_point(steam.to_local(vent)+Vector3(0,.79,0)) and steam.is_in_group("rain_bake_exclude"), "bounds contain plume without adding false roof")
	var runoff := district.get_node_or_null("DinerEaveRunoff") as MultiMeshInstance3D
	_check(runoff != null and runoff.multimesh.instance_count == 22 and runoff.is_in_group("rain_bake_exclude"), "sparse eave falls and splashes in one non-roof batch")
	if runoff:
		var r := runoff.material_override as ShaderMaterial
		var edge: Vector3 = r.get_shader_parameter("edge_world")
		var ground: float = r.get_shader_parameter("ground_y")
		var box := runoff.multimesh.custom_aabb
		_check(absf(edge.x+5.451)<.015 and edge.y>2.3 and edge.y<2.37 and ground>0. and ground<.03 and box.has_point(Vector3(edge.x,ground,edge.z)), "rain starts at lip and reaches exposed paving")
	var tea_materials := {}
	for n in district.get_children():
		if (n is MeshInstance3D or n is MultiMeshInstance3D) and n.material_override:
			tea_materials[n.material_override.resource_name]=true
	_check(tea_materials.has("brushed ochre lime exterior") and tea_materials.has("tea blue green oil paint") and tea_materials.has("tea thin evening muslin"), "tea floor has the original lime, chased frame and separate muslin materials")
	_check(absf(_hit_x(space,4.44,2.0)+8.87)<.045, "recessed tea visuals leave the upper building collider at the original facade")
	_check(tea_materials.has("tea charcoal ceramics") and tea_materials.has("tea harvest celadon") and tea_materials.has("tea ink cedar display"), "tea room contains two pottery finishes and cedar rather than glass cards")
	_check(absf(_hit_x(space,1.22,.2)+8.87)<.045, "opened tea display visuals do not let the player enter the window collider")
	var paving_modes := {}
	for n in district.get_children():
		if not (n is MeshInstance3D or n is MultiMeshInstance3D):
			continue
		var surface := n.material_override as ShaderMaterial
		if surface and surface.shader and surface.shader.resource_path=="res://district/laid_stone.gdshader":
			if surface.get_shader_parameter("roof_heights") is Texture2D:
				paving_modes[surface.get_shader_parameter("curb")]=true
	_check(paving_modes.has(true) and paving_modes.has(false), "actual street uses separate curb and paving finishes with the live roof texture")
	print("OPENING_GEOMETRY checks=",checks," failures=",failures)
	quit(1 if not failures.is_empty() else 0)

func _hit_x(space: PhysicsDirectSpaceState3D, y: float, z: float) -> float:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(-6.5,y,z),Vector3(-11.,y,z),1)
	var hit := space.intersect_ray(ray)
	return float((hit["position"] as Vector3).x) if not hit.is_empty() else INF
