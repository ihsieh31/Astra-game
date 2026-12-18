extends SceneTree
## Run from the shipping entry. Only inset proxies inside original opaque,
## physical boxes qualify. Never infer art from a collision-only boundary.
const BUILDER := preload("res://district/static_occlusion.gd")
var errors: Array[String] = []
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await scene_changed
	var district := current_scene.get_node("HarborDistrict") as Node3D
	var walls := district.find_children("*","OccluderInstance3D",true,false)
	if not OS.get_cmdline_user_args().has("--wall-cores"):
		if root.use_occlusion_culling or not walls.is_empty():
			errors.append("default launch touched viewport or installed a wall core")
		print("WALL_CORES_DEFAULT count=",walls.size()," enabled=",root.use_occlusion_culling," failures=",errors)
		quit(0 if errors.is_empty() else 1)
		return
	if not root.use_occlusion_culling: errors.append("explicit trial flag did not activate the viewport")
	if walls.size() < 8: errors.append("missing principal blocks")
	for w: OccluderInstance3D in walls:
		if w.get_parent() != district or not w.occluder is BoxOccluder3D:
			errors.append("unexpected proxy or attachment")
			continue
		var matches := 0
		for c: CollisionShape3D in district.get_node("StreetCollision").get_children():
			if c.shape is BoxShape3D and c.transform.is_equal_approx(w.transform) and c.shape.size.is_equal_approx(w.occluder.size+Vector3.ONE*.25):
				matches += 1
		if matches!=1: errors.append("proxy does not fit its inset authoring volume: "+str(w.position))
	var scratch := Node3D.new()
	district.add_child(scratch)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	BUILDER.consider(scratch,Transform3D.IDENTITY,Vector3(5,4,8),mat)
	BUILDER.consider(scratch,Transform3D.IDENTITY,Vector3(5,4,8),ShaderMaterial.new())
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	BUILDER.consider(scratch,Transform3D.IDENTITY,Vector3(.3,4,8),mat)
	mat.grow = true
	BUILDER.consider(scratch,Transform3D.IDENTITY,Vector3(5,4,8),mat)
	if scratch.get_child_count() != 0: errors.append("accepted see-through, unknown shader, or thin wall")
	print("WALL_CORES count=", walls.size(), " failures=",errors)
	quit(0 if errors.is_empty() else 1)
