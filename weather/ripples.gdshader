shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;

uniform float intensity : hint_range(0.0, 1.0) = 0.71;
uniform float road_y = 0.013;
uniform float road_end = 46.7;
uniform vec3 glint : source_color = vec3(0.49, 0.67, 0.81);

varying float age;
varying float visibility;
varying float variation;

float scalar_hash(float f) {
	return fract(sin(f * 79.1531 + 17.17) * 19917.6193);
}

void vertex() {
	vec4 random = INSTANCE_CUSTOM;
	float ticker = TIME * (1.13 + random.w * 0.69) + random.z * 3.0;
	float trial = floor(ticker) + random.x * 11.743 + random.y * 7.165;
	vec2 offsets = vec2(scalar_hash(trial), scalar_hash(trial + 31.871)) - 0.5;
	float active_time = 0.33 + random.w * 0.31;
	age = fract(ticker) / active_time;
	variation = random.w;
	float x = (random.x - 0.5) * 7.36 + offsets.x * 0.54;
	float z = mix(-69.0, road_end - 1.0, random.y) + offsets.y * 2.0;
	vec3 center = vec3(x, road_y, z);
	float size = mix(0.11, 0.37, random.w);
	vec3 offset = vec3(VERTEX.x, 0.0, VERTEX.y) * size * 2.0;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(center + offset, 1.0)).xyz;
	float range = distance(CAMERA_POSITION_WORLD, center);
	float soak = 0.55 + 0.45 * sin(z * 0.47 + x) * sin(x * 1.28 + 2.7);
	visibility = (1.0 - smoothstep(10.0, 22.0, range)) * smoothstep(0.18, 0.80, soak) * intensity;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float radius = 0.13 + age * (0.69 + variation * 0.12);
	float band = 0.06 * (1.0 - age * 0.5);
	float ring = 1.0 - smoothstep(band * 0.28, band, abs(r - radius));
	float echo = 1.0 - smoothstep(0.015, 0.042, abs(r - max(radius - 0.21, 0.0)));
	float bright_arc = 0.21 + 0.79 * smoothstep(-0.35, 0.75, normalize(p + vec2(0.00001)).y);
	float envelope = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.3, 1.0, age));
	float impact = (1.0 - smoothstep(0.06, 0.24, r)) * (1.0 - smoothstep(0.0, 0.21, age));
	ALBEDO = glint;
	ALPHA = (ring + echo * 0.32) * bright_arc * envelope * visibility * 0.32 + impact * visibility * 0.17;
}
