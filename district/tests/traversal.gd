extends SceneTree
## Run: godot --headless --path . --script res://district/tests/traversal.gd

var fails: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var district := preload("res://district/district.tscn").instantiate() as Node3D
	root.add_child(district)
	await physics_frame
	await physics_frame
	var space := district.get_world_3d().direct_space_state
	for center_x: float in [-4.,0.,4.]:
		for z_meter: int in range(-83, 26):
			var hit := _ray(space,Vector3(center_x,1.,z_meter),Vector3(center_x,-.38,z_meter))
			if hit.is_empty() or absf((hit["position"] as Vector3).y) > .10:
				fails.append("route floor missing/blocked at %.2f,%d" % [center_x,z_meter])
		if not _ray(space,Vector3(center_x,.94,25.),Vector3(center_x,.94,-82.)).is_empty():
			fails.append("upper-body route crosses geometry at %.2f" % center_x)
	for side: float in [-1.,1.]:
		for index: int in range(6):
			var z := 15.-float(index)*13. + (0. if side<0. else -2.4)
			var hit := _ray(space,Vector3(side*7.,1.35,z),Vector3(side*10.9,1.35,z))
			if hit.is_empty():
				fails.append("missing façade collision at %.2f,%d" % [side,index])
		if _ray(space,Vector3(side*6.45,.95,-83.4), Vector3(side*6.45,.95,-86.)).is_empty():
			fails.append("missing dock seawall %.2f" % side)
	# Only the intended harbor gate opens in the long east retaining wall.
	for gate_z:float in [28.7,32.5,37.7]:
		var blocked := not _ray(space,Vector3(24.20,.91,gate_z),Vector3(26.20,.91,gate_z)).is_empty()
		if blocked == is_equal_approx(gate_z,32.5):
			fails.append("incorrect east gate or guard at %.2f" % gate_z)
	var mesh_count := 0
	var lights := 0
	var signs := 0
	for node in district.get_children():
		if node is GeometryInstance3D and not node is Label3D:
			mesh_count += 1
		elif node is Light3D:
			lights += 1
		elif node is Label3D:
			signs += 1
	var primitives := int(district.get("geometry_primitives"))
	if primitives < 2200 or mesh_count > 700 or lights < 10 or signs < 29:
		fails.append("district art or batching degraded: %d primitives, %d mesh batches, %d lights, %d signs" % [primitives,mesh_count,lights,signs])
	if fails.is_empty():
		print("DISTRICT TRAVERSAL PASS: 327 height checks, 3 clear routes, 12 solid façades, 2 pier rails, 3 east gate checks; %d primitives in %d mesh submissions, %d localized lights and %d signs." % [primitives,mesh_count,lights,signs])
		quit()
	else:
		for failure in fails:
			printerr(failure)
		quit(1)

func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1))
