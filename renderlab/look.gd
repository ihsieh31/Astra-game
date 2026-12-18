extends RefCounted
## Optional desktop look. The caller decides when to select this profile. Keep
## Compatibility's art intentionally untouched, including on a failed fallback.
static func supported() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus" and RenderingServer.get_rendering_device() != null

static func apply(scene: Node) -> bool:
	if not supported() or not is_instance_valid(scene):
		return false
	var worlds := scene.find_children("*", "WorldEnvironment", true, false)
	if worlds.size() != 1:
		return false
	var sky: WorldEnvironment = worlds[0]
	if not sky.environment:
		return false
	if sky.has_meta(&"wugang_harbor_look"):
		return true
	var e := sky.environment.duplicate() as Environment
	if not e:
		return false
	# Short distance contact darkening anchors curb reveals and raincoat trim;
	# keep distant facades legible rather than compensating with more dark fog.
	e.ssao_enabled = true
	e.ssao_radius = 0.65
	e.ssao_intensity = 1.28
	e.ssao_power = 1.32
	e.ssao_sharpness = 0.86
	e.ssao_detail = 0.45
	e.ssao_light_affect = 0.10
	e.glow_enabled = true
	e.glow_strength = 0.70
	e.glow_intensity = 0.32
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.28
	e.glow_hdr_scale = 1.30
	# SSR is limited to pixels actually on screen; material roughness remains
	# authoritative. The standard sky reflection fills rays with no hit.
	e.ssr_enabled = true
	e.ssr_max_steps = 32
	e.ssr_fade_in = 0.15
	e.ssr_fade_out = 1.7
	e.ssr_depth_tolerance = 0.17
	sky.environment = e
	sky.set_meta(&"wugang_harbor_look", true)
	return true
