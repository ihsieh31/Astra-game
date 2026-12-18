shader_type spatial;
render_mode depth_draw_never, cull_disabled, blend_mix;

#include "res://weather/street_water.gdshaderinc"

uniform float intensity : hint_range(0.0, 1.0) = 0.71;
uniform float road_y = 0.013;
uniform float road_end = 46.7;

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
	float x = (random.x - 0.5) * 9.68 + offsets.x * 0.54;
	float z = mix(-69.0, road_end - 1.0, random.y) + offsets.y * 2.0;
	vec3 center = vec3(x, road_y, z);
	float size = mix(0.055, 0.185, random.w);
	vec3 offset = vec3(VERTEX.x, 0.0, VERTEX.y) * size * 2.0;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(center + offset, 1.0)).xyz;
	float range = distance(CAMERA_POSITION_WORLD, center);
	vec2 p = center.xz;
	float tooth = noise2(p*2.17);
	float patch = 1.-smoothstep(-.012,.012,repair_boundary(p,tooth,noise2(p*11.9)));
	float pool = street_pool(p,noise2(p*vec2(.45,.31)),tooth,patch,intensity);
	visibility = (1.0 - smoothstep(8.0, 16.0, range)) * pool * intensity;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float radius = 0.13 + age * (0.69 + variation * 0.12);
	float band = max(.65*fwidth(r),0.067 * (1.0 - age * 0.5));
	float ring = 1.0 - smoothstep(band * 0.28, band, abs(r - radius));
	float echo = 1.0 - smoothstep(0.015, 0.042, abs(r - max(radius - 0.21, 0.0)));
	float envelope = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.3, 1.0, age));
	float impact = (1.0 - smoothstep(0.06, 0.24, r)) * (1.0 - smoothstep(0.0, 0.21, age));
	// Small moving facets break up the reflection of the local fixture.
	// The surface normal is explicitly up on both sides of the rotated quad.
	vec2 slope = p/max(.01,r) * (.11*sin((r-radius)*29.)+.055);
	NORMAL = normalize(mat3(VIEW_MATRIX)*vec3(slope.x,1.,-slope.y));
	ALBEDO = vec3(.06,.075,.09);
	SPECULAR = .46;
	ROUGHNESS = .26;
	ALPHA = visibility*((ring+echo*.24)*envelope*.55 + impact*.45);
}
