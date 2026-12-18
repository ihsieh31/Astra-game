extends RefCounted
## Place small falling drops and matching contact ripples at the actual edge.
const MATERIAL := preload("res://district/awning_runoff.gdshader")
const SOURCES := [0.031,0.104,0.167,0.248,0.351,0.417,0.609,0.702,0.758,0.876,0.951]

static func place(host: Node3D, edge: Vector3, span: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = MATERIAL
	mat.set_shader_parameter("edge_world",host.to_global(edge))
	mat.set_shader_parameter("ground_y",host.to_global(Vector3(0.,.014,0.)).y)
	mat.set_shader_parameter("half_span",span*.5)
	var unit := QuadMesh.new()
	unit.size = Vector2.ONE
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = unit
	batch.instance_count = SOURCES.size()*2
	batch.custom_aabb = AABB(Vector3(edge.x-.24,-.10,edge.z-span*.5-.25),Vector3(.55,edge.y+.40,span+.5))
	for i in SOURCES.size():
		for splash in 2:
			var j := 2*i+splash
			batch.set_instance_transform(j,Transform3D.IDENTITY)
			batch.set_instance_custom_data(j,Color(fposmod(float(i)*.618,1.),SOURCES[i],fposmod(float(i)*.277+.12,1.),float(splash)))
	var node := MultiMeshInstance3D.new()
	node.name = &"DinerEaveRunoff"
	node.multimesh = batch
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	node.add_to_group(&"rain_bake_exclude")
