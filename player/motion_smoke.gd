extends SceneTree
## godot --headless --fixed-fps 60 --path . --script res://player/motion_smoke.gd
## Use the normal player scene and actual collision physics. Exits 1 on any failure.
var failures: Array[String] = []

func require(outcome: bool, label: String) -> void:
	if not outcome:
		failures.append(label)
		push_error(label)

func _initialize() -> void:
	call_deferred("check")
func check() -> void:
	var player = preload("res://player/player.tscn").instantiate()
	var floor := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100,1,100)
	collision.shape = box
	floor.add_child(collision)
	floor.position.y = -0.5
	root.add_child(floor)
	player.position.y = 0.15
	root.add_child(player)
	current_scene = floor
	for i in range(25): await physics_frame
	require(player.is_on_floor(), "player is grounded")
	Input.action_press("move_forward")
	for i in range(60): await physics_frame
	require(player.position.z < -1.7, "camera-relative forward walk travels expected distance")
	require(player.get_real_velocity().length() > 1.5, "walking speed")
	Input.action_press("sprint")
	for i in range(60): await physics_frame
	require(player.get_real_velocity().length() > 4.8, "sprint speed")
	Input.action_press("jump")
	# Buffered input needs a new edge on a physics frame.
	for i in range(6): await physics_frame
	require(player.position.y > 0.2, "jump leaves ground")
	Input.action_release("jump")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	for i in range(70): await physics_frame
	require(player.is_on_floor(), "player is grounded")
	var wall := StaticBody3D.new()
	var wall_collision := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(9,6,0.25)
	wall_collision.shape = wall_box
	wall.add_child(wall_collision)
	wall.position = player.position + Vector3(0,1.5,1.2)
	root.add_child(wall)
	for i in range(6): await physics_frame
	require(player.camera_length < 1.2, "camera moves inward before the wall")
	wall.queue_free()
	for i in range(40): await physics_frame
	require(player.camera_length > 3.4, "camera recovers after wall disappears")
	var jacket: Node3D = player.avatar.shoulder
	var loft := jacket.get_child(0) as MeshInstance3D
	var arrays := loft.mesh.surface_get_arrays(0)
	var found := false
	for idx in range(arrays[Mesh.ARRAY_VERTEX].size()):
		var point: Vector3 = arrays[Mesh.ARRAY_VERTEX][idx]
		if point.x > 0.20 and absf(point.z) < 0.025:
			found = true
			require(arrays[Mesh.ARRAY_NORMAL][idx].x > 0.0, "procedural jacket outward normals")
	require(found, "procedural jacket sample region exists")
	if failures.is_empty():
		print("MOTION_SMOKE_OK")
	quit(0 if failures.is_empty() else 1)
