extends RefCounted
## Only inset occluders inside large, genuinely rendered opaque walls. The
## collision-only helper is deliberately never eligible (doors and windows).
const TILE := preload("res://district/tiles.gdshader")
const INSET_PER_FACE := 0.125

static func consider(host: Node3D, tr: Transform3D, size: Vector3, surface: Material) -> void:
	if size.x < 1.8 or size.z < 2.0 or size.y < 1.8:
		return
	if surface is StandardMaterial3D:
		# A CPU proxy must not represent dissolving, displaced or one-sided
		# artwork; bail out if authors customize the default opaque finish.
		if (surface.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
				or surface.cull_mode != BaseMaterial3D.CULL_BACK
				or surface.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED
				or surface.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED
				or surface.proximity_fade_enabled or surface.no_depth_test
				or surface.grow or surface.heightmap_enabled or surface.next_pass):
			return
	elif not (surface is ShaderMaterial and surface.shader == TILE):
		return
	var occ := OccluderInstance3D.new()
	var shape := BoxOccluder3D.new()
	shape.size = size - Vector3.ONE * (2.0 * INSET_PER_FACE)
	occ.occluder = shape
	occ.transform = tr
	host.add_child(occ)
