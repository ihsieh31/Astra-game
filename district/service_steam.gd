extends RefCounted
## Small noninteractive local effect. Owns no simulation state or time tick.
const STEAM := preload("res://district/service_steam.gdshader")
const PUFFS := 16

static func place(host: Node3D, vent: Vector3, window_direction: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = STEAM
	material.set_shader_parameter("vent_world",host.to_global(vent))
	material.set_shader_parameter("window_axis",Vector3(window_direction,0.,0.))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = quad
	batch.instance_count = PUFFS
	batch.custom_aabb = AABB(vent-Vector3(.47,.17,.47),Vector3(.94,1.04,.94))
	for i in PUFFS:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.set_instance_custom_data(i,Color((float(i)+.5)/PUFFS,fposmod(float(i)*.618,1.),fposmod(float(i)*.414,1.),fposmod(float(i)*.271,1.)))
	var field := MultiMeshInstance3D.new()
	field.name = &"DinerVentSteam"
	field.multimesh = batch
	field.material_override = material
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(field)
	# Shader-positioned quads never act as a roof in the weather atlas.
	field.add_to_group(&"rain_bake_exclude")
