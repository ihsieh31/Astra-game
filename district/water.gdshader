shader_type spatial;

// Three docks share this material. World-space waves and droplets cross mesh
// edges without a UV seam; only the optical surface changes, not the tide height.
varying vec3 world;
global uniform float harbor_rain_amount;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 hash2(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.xx + v.yz) * v.zy);
}

// Differentiated waves give a coherent slope instead of animating the
// colour and normals independently. Filter amplitudes before subpixel ripples
// can alias on the horizon. Lengths, depths and falloff are in metres.
vec2 swell(vec2 p, vec2 k, float rate, float amp, float footprint) {
	float f = length(k)*footprint;
	float phase = dot(p,k) - TIME*rate;
	return k * amp * (cos(phase)+.17*cos(2.0*phase)) * (1.0-smoothstep(.5,2.6,f));
}

vec2 drops(vec2 p, float footprint) {
	float resolve = 1.0-smoothstep(.028,.13,footprint);
	if (resolve <= .001 || harbor_rain_amount <= .001) {
		return vec2(0.0);
	}
	// The ring support is smaller than half a cell. Pick the nearest of
	// four neighbouring placements so rings remain whole at grid boundaries.
	vec2 cells = p*1.85;
	vec2 base = floor(cells - .5);
	vec2 slope = vec2(0.0);
	for (int j=0;j<2;j++) {
		for (int i=0;i<2;i++) {
			vec2 cell = base + vec2(float(i),float(j));
			vec2 seed = hash2(cell);
			vec2 to_drop = (cells - (cell + .5 + (seed-.5)*.36))/1.85;
			float d = length(to_drop);
			float age = fract(TIME * mix(1.08,1.86,seed.y) + seed.x);
			float ring = d - (.018 + age*.142);
			float life = smoothstep(0.0,.13,age) * (1.0-smoothstep(.38,1.0,age));
			float wave = sin(ring*130.0)*(1.0-smoothstep(.009,.036,abs(ring)));
			slope += to_drop / max(.003,d) * wave * life;
		}
	}
	return slope * resolve * harbor_rain_amount * .19;
}

void fragment() {
	vec2 p = world.xz;
	float footprint = max(length(dFdx(p)),length(dFdy(p)));
	float crosswind = sin(dot(p,vec2(.092,.146))-TIME*.22);
	vec2 slope = swell(p,vec2(1.28,.59),2.34,.074,footprint);
	slope += swell(p+crosswind*.22,vec2(-.62,2.31),2.95,.047,footprint);
	slope += swell(p,vec2(3.42,1.34),4.35,.015,footprint);
	slope += swell(p,vec2(-2.3,5.66),5.98,.009,footprint);
	slope += drops(p,footprint);

	vec3 up = normalize(vec3(-slope.x,1.0,-slope.y));
	vec3 eye = normalize(CAMERA_POSITION_WORLD-world);
	float facing = clamp(dot(up,eye),0.0,1.0);
	float fresnel = .025+.975*pow(1.0-facing,5.0);
	vec3 reflected = reflect(-eye,up);
	float altitude = max(reflected.y,0.0);
	float north = max(0.0,dot(normalize(vec3(-.15,.035,-.99)),reflected));
	vec3 sky = mix(vec3(.034,.057,.084),vec3(.011,.023,.047),pow(altitude,.52));
	vec3 harbor = vec3(.077,.036,.012)*pow(north,7.0)*exp(-altitude*9.0);

	NORMAL = normalize(mat3(VIEW_MATRIX) * up);
	ALBEDO = mix(vec3(.013,.028,.036),vec3(.019,.035,.044),.5+.5*crosswind);
	METALLIC = .0;
	SPECULAR = .48;
	ROUGHNESS = mix(.16,.29,harbor_rain_amount) + smoothstep(.07,.45,footprint)*.08;
	// Low-frequency sky fill on compatibility devices without screen-space
	// reflections. Real lamps add direct specular via the spatial material.
	EMISSION = (sky + harbor) * fresnel;
}
