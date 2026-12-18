extends SceneTree
## Godot generates fresh editor node IDs when converting a GLB into a PackedScene.
## Make just the current static, self-contained head scene reproducible. No node
## references, animations, meshes, material parameters or image pixels are replaced.
func _init() -> void:
	var src := "res://player/sculpt/courier_head.glb"
	var config := ConfigFile.new()
	if config.load(src + ".import") != OK:
		_stop("Missing GLB import configuration")
		return
	var scene := ResourceLoader.load(src) as PackedScene
	if not scene:
		_stop("Could not load the imported courier mesh")
		return
	var state := scene.get_state()
	var bundle: Dictionary = scene.get("_bundled")
	if state.get_node_count() != 2 or not bundle.get("id_paths", []).is_empty() or state.get_connection_count() != 0 or bundle.has("base_scene"):
		_stop("Courier mesh hierarchy changed: review the offline ID-normalization step")
		return
	var before := _snapshot(scene)
	if before.is_empty():
		_stop("Could not snapshot the two-surface static mesh")
		return
	var ids := PackedInt32Array()
	for i in state.get_node_count():
		var node_type := state.get_node_type(i)
		if node_type not in [&"Node3D", &"MeshInstance3D"] or state.get_node_instance(i):
			_stop("Courier mesh is no longer a static pair of nodes")
			return
		ids.append(i + 1)
	bundle["node_ids"] = ids
	scene.set("_bundled", bundle)
	var dst: String = config.get_value("remap","path","")
	if not dst.begins_with("res://.godot/imported/courier_head.glb-") or not dst.ends_with(".scn"):
		_stop("Unexpected imported cache location")
		return
	var error := ResourceSaver.save(scene, dst, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		_stop("Could not save normalized cache: %s" % error_string(error))
		return
	var check := ResourceLoader.load(dst, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
	if not check or _snapshot(check) != before:
		_stop("Reopened head changed scene transforms, names, vertices, indices, colors, normals or material properties")
		return
	quit(0)

func _snapshot(scene: PackedScene) -> Array:
	var root := scene.instantiate() as Node3D
	if not root:
		return []
	var mesh_node := root.find_child("Duty07_Face",true,false) as MeshInstance3D
	if not mesh_node or not mesh_node.mesh or mesh_node.mesh.get_surface_count()!=2:
		root.free()
		return []
	var mesh := mesh_node.mesh
	var saved := [root.name, mesh_node.name, root.transform, mesh_node.transform, mesh.get_aabb()]
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as StandardMaterial3D
		if not mat:
			root.free()
			return []
		var properties := {}
		for p: Dictionary in mat.get_property_list():
			if int(p.usage) & PROPERTY_USAGE_STORAGE and p.name not in [&"resource_path",&"resource_scene_unique_id"]:
				var value: Variant = mat.get(p.name)
				if value is Object: # This original GLB uses vertex paint, not external textures.
					root.free()
					return []
				properties[p.name] = value
		saved.append([mesh.surface_get_arrays(i), mesh.surface_get_format(i), mesh.surface_get_primitive_type(i), properties])
	root.free()
	return saved

func _stop(reason: String) -> void:
	push_error(reason)
	quit(1)
