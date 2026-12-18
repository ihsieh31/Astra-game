shader_type spatial;
// Aged hot mix next to course-cut utility reinstatements. All pattern scales
// are in world metres. Standing water lives in low spots and wheel paths;
// specular highlights come from actual lights/the environment, not painted neon.
uniform vec4 worn_mix : source_color = vec4(0.166,0.164,0.155,1.0);
uniform vec4 repair_mix : source_color = vec4(0.109,0.120,0.126,1.0);
varying vec3 world;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * .1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+1.),f.x),f.y);
}
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p = world.xz;
	vec2 du = fwidth(p);
	float footprint = max(du.x,du.y);
	float sand_lod = 1.0-smoothstep(.008,.065,footprint);
	float small_lod = 1.0-smoothstep(.033,.22,footprint);
	float lay = noise2(p*vec2(.45,.31));
	float tooth = noise2(p*2.17);
	float feed = noise2(p*11.9);
	float grit = hash21(floor(p*89.4))-.5;
	// Old narrow utility cut. Irregular bite in the perimeter is softer/slower
	// than the aggregate, so it reads as a repair rather than a texture grid.
	float bay = floor((p.y+7.5)/16.5);
	float longitudinal = mod(p.y+7.5,16.5)-8.25;
	float key = hash21(vec2(bay,17.7));
	float flank = mix(-1.,1.,step(.63,hash21(vec2(bay,3.4))));
	float cx = flank * mix(1.7,3.1,key);
	vec2 d = abs(vec2(p.x-cx,longitudinal))
		-vec2(.39+.31*key,2.45+key*2.5);
	float boundary = max(d.x,d.y) + (tooth-.5)*.065 + (feed-.5)*.028;
	float feather = max(.012,footprint*.6);
	float patch = 1.-smoothstep(-feather,feather,boundary);
	float tack = (1.-smoothstep(.018,.047+feather,abs(boundary+.018)))*small_lod;
	// Thin seal line mostly runs on the older surfacing, not through repairs.
	float snake = p.x-1.35 - (lay-.5)*.54 - (tooth-.5)*.082;
	float crack = (1.-smoothstep(.007,.019+feather,abs(snake))) *
		smoothstep(.38,.69,lay)*(1.-patch)*small_lod;
	float wheels = 1.-smoothstep(.11,.49,abs(abs(p.x)-2.05-.12*(tooth-.5)));
	float pool = smoothstep(.445,.69,lay*.72+tooth*.28+wheels*.095-patch*.1);
	float chalk = smoothstep(.44,.80,lay) * (1.-pool) * (1.-patch);
	vec3 mix_color = mix(worn_mix.rgb,repair_mix.rgb,patch);
	mix_color *= .88+.18*lay+.08*(tooth-.5);
	mix_color *= 1.+sand_lod*grit*(.24-.13*patch)+small_lod*(feed-.5)*.12;
	mix_color *= mix(vec3(1.),vec3(1.08,1.005,.89),chalk);
	ALBEDO = mix_color * (1.-pool*.38) * (1.-.21*tack-.38*crack);
	float dry_roughness = mix(.84,.70,patch)+small_lod*(feed-.5)*.11;
	ROUGHNESS = clamp(mix(dry_roughness,.245+tooth*.075,pool)-tack*.065,.17,.94);
	SPECULAR = mix(.32,.43,pool);
	// High frequencies merge at distance. Only pooled water receives a very
	// small wind slope; dry aggregate never animates.
	float wet_wave = sin(p.x*27.+p.y*7.-TIME*2.7) * sin(p.y*18.+TIME*1.35);
	float row = (feed-.5)*.14*small_lod;
	NORMAL_MAP = vec3(.5+(row + grit*.074*sand_lod)*(1.-pool*.8)
		+.011*wet_wave*pool*small_lod,
		.5+((tooth-.5)*.075+grit*.085*sand_lod)*(1.-pool*.8),1.);
	NORMAL_MAP_DEPTH = .52;
}
