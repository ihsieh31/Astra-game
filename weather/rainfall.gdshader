shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float intensity : hint_range(0.0, 1.0) = 0.71;
// Linear data atlas from the built static scene, not a colour texture.
uniform sampler2D roof_heights : filter_nearest, repeat_disable;
uniform vec4 atlas_bounds = vec4(-48.0, -152.0, 144.0, 204.0);
uniform float atlas_height = 20.0;
uniform vec3 cold : source_color = vec3(0.54, 0.68, 0.86);
uniform vec3 warm : source_color = vec3(0.90, 0.69, 0.48);

varying float transparency;
varying float illumination;

void vertex() {
	vec3 camera = CAMERA_POSITION_WORLD;
	float t = mod(TIME, 4320.0);
	vec4 random = INSTANCE_CUSTOM;
	vec2 span = vec2(29.0, 34.0);
	float air = 1.0 + random.w * 0.17;
	float height = mod(random.z * 13.5 - t * (17.0 + random.w * 4.0), 13.5) + 0.02;
	vec2 wind = vec2(0.124, -0.062);
	vec2 off = mod(random.xy * span - height * wind - camera.xz + span * 0.5, span) - span * 0.5;
	vec3 center = vec3(camera.x + off.x, height, camera.z + off.y);
	vec3 up = normalize(vec3(-wind.x, 1.0, -wind.y));
	vec3 toward = normalize((camera - center) + vec3(0.00001, 0.0, 0.0));
	vec3 basis = cross(up, toward);
	vec3 side = basis * inversesqrt(max(dot(basis, basis), 0.000001));
	float distance_a = distance(center, camera);
	float fall = (0.18 + random.w * 0.24) * air;
	float width = 0.007 + 0.010 * random.w;
	vec3 position_world = center + VERTEX.x * width * side + VERTEX.y * fall * up;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(position_world, 1.0)).xyz;
	float edge = pow(abs(off.x) / (span.x * 0.5), 6.0) + pow(abs(off.y) / (span.y * 0.5), 6.0);
	// Sample the actual roof above this drop, not the roof above the camera.
	// This keeps an open doorway visibly rainy while its interior remains dry.
	vec2 atlas_uv = (center.xz - atlas_bounds.xy) / atlas_bounds.zw;
	float roof = textureLod(roof_heights, atlas_uv, 0.0).r * atlas_height;
	float under_map = step(0.0,min(atlas_uv.x,atlas_uv.y)) * step(max(atlas_uv.x,atlas_uv.y),1.0);
	float clearance = center.y - 0.5 * fall - under_map * roof;
	float exposed = smoothstep(0.0, 0.25, clearance);
	// The port is never uniformly in a downpour. A soft band travels along
	// the channel rather than switching all drops on a timer.
	float band = sin(dot(center.xz,vec2(0.057,0.038))-t*0.14);
	float squall = mix(0.77,1.08,smoothstep(-0.85,0.8,band));
	float profile = smoothstep(0.03, 0.34, height) * (1.0 - smoothstep(10.0, 13.5, height));
	// Accent pools mimic droplets lit by alternating street fixtures; blue hue remains out of the pool.
	const float lamp_step = 15.4;
	float lamp_z = mod(center.z - 21.5 + lamp_step * 0.5, lamp_step) - lamp_step * 0.5;
	vec3 lamp_delta = vec3(abs(center.x) - 4.8, center.y - 4.8, lamp_z);
	float halo = exp(-0.061 * dot(lamp_delta, lamp_delta)) * smoothstep(-65.0,-57.0,center.z) * (1.0-smoothstep(22.0,26.0,center.z));
	illumination = 0.14 + halo * 0.69;
	float near_camera = smoothstep(1.05, 2.75, distance_a);
	transparency = intensity * (0.29 + 0.23 * halo) * exposed * squall * profile * (1.0 - clamp(edge, 0.0, 1.0)) * near_camera * (1.0 - smoothstep(12.0, 24.0, distance_a));
}

void fragment() {
	float cross_section = 1.0 - smoothstep(0.04, 0.49, abs(UV.x - 0.5));
	float taper = smoothstep(0.0, 0.64, UV.y) * (1.0 - smoothstep(0.83, 1.0, UV.y));
	ALBEDO = mix(cold, warm, illumination);
	ALPHA = cross_section * taper * transparency;
}
