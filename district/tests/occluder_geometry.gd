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
	_check_glazed_shop(district,walls,"SouthBaySound","SeatedShopfrontGlazing",.901)
	_check_glazed_shop(district,walls,"FourWindsPrep","SeatedFrontGlass",.961)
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


## An old full collision core would pass the authoring-volume
## match above but falsely hide the stocked window. Exercise actual bay
## sight lines, with that former collider as a negative control.
func _check_glazed_shop(district:Node3D,walls:Array[Node],node_name:String,glass_name:String,recess:float)->void:
	var store:=district.get_node_or_null(node_name) as Node3D
	if store == null:
		errors.append("glazed shop missing from the wall-core test: "+node_name)
		return
	var glass := store.get_node_or_null(glass_name) as MeshInstance3D
	if glass == null or glass.mesh == null:
		errors.append("missing installed glazing: "+node_name)
		return
	var bounds := glass.mesh.get_aabb()
	var rays: Array[Array] = []
	for i in 4:
		var z := bounds.position.z + bounds.size.z*(float(i)+.5)/4.
		rays.append([glass.to_global(Vector3(.21,1.70,z)), glass.to_global(Vector3(-recess,1.70,z))])
	var old_case_exercised := false
	for c: CollisionShape3D in district.get_node("StreetCollision").get_children():
		if not c.shape is BoxShape3D or not is_equal_approx(c.position.z,store.position.z):
			continue
		if c.shape.size.z < bounds.size.z or c.shape.size.y <= 2.51:
			continue
		old_case_exercised = old_case_exercised or _crosses_window(c.global_transform,c.shape.size-Vector3.ONE*.25,rays)
	if not old_case_exercised:
		errors.append("sightlines would not catch the old full-building core: "+node_name)
	for w: OccluderInstance3D in walls:
		if w.occluder is BoxOccluder3D and _crosses_window(w.global_transform,w.occluder.size,rays):
			errors.append("wall core intrudes into a glazed shop sightline: "+node_name+" at "+str(w.position))

func _crosses_window(xform: Transform3D, extent: Vector3, rays: Array[Array]) -> bool:
	var inv := xform.affine_inverse()
	var core := AABB(-extent*.5,extent)
	for ray in rays:
		if core.intersects_segment(inv*Vector3(ray[0]),inv*Vector3(ray[1])) != null:
			return true
	return false
