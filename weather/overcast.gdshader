shader_type sky;

uniform vec3 zenith : source_color = vec3(0.025, 0.055, 0.108);
uniform vec3 horizon : source_color = vec3(0.175, 0.217, 0.273);

float random_cell(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(random_cell(cell), random_cell(cell + vec2(1.0, 0.0)), f.x), mix(random_cell(cell + vec2(0.0, 1.0)), random_cell(cell + 1.0), f.x), f.y);
}

float clouds(vec2 p) {
	mat2 octave = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float v = 0.55 * value_noise(p);
	p = octave * p * 2.13 + 7.14;
	v += 0.27 * value_noise(p);
	p = octave * p * 2.05 + 12.71;
	v += 0.13 * value_noise(p);
	p = octave * p * 2.07 + 1.17;
	return v + 0.05 * value_noise(p);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float altitude = max(d.y, 0.0);
	float front = dot(d, normalize(vec3(-0.56, 0.13, -0.82))) * 0.5 + 0.5;
	vec3 c = mix(horizon * mix(0.63, 1.24, front * front), zenith, pow(altitude, 0.48));
	vec2 cp = d.xz / (0.28 + altitude);
	float storm = clouds(cp * vec2(1.65, 2.9) + vec2(19.7, 3.8));
	float wisps = clouds(cp * 6.9 - vec2(3.3, 9.5));
	float sheet = smoothstep(0.22, 0.67, storm * 0.91 + wisps * 0.09);
	float scatter = smoothstep(-0.014, 0.115, altitude);
	float broad_glow = pow(max(0.0, dot(d, normalize(vec3(-0.48, 0.39, -0.76)))), 12.0);
	float raised_deck = smoothstep(0.29, 0.65, clouds(cp * 1.96 + vec2(-14.31, 5.84)));
	c = mix(c, c * (0.15 + 0.52 * sheet * raised_deck), sheet * scatter * 0.91);
	c += vec3(0.045, 0.065, 0.11) * broad_glow * (1.0 - 0.86 * sheet);
	// Distant port lighting diffuses through the lowest cloud deck rather than forming a sun disk.
	float port = pow(max(0.0, dot(d, normalize(vec3(-0.15, 0.035, -0.99)))), 7.0);
	float horizon_band = exp(-altitude * 8.3);
	c += vec3(0.15, 0.092, 0.060) * horizon_band * port * (0.51 + 0.49 * sheet);
	COLOR = c;
}
