shader_type spatial;
// Aged hot mix next to course-cut utility reinstatements. All pattern scales
// are in world metres. Standing water lives in low spots and wheel paths;
// specular highlights come from actual lights/the environment, not painted neon.
uniform vec4 worn_mix : source_color = vec4(0.166,0.164,0.155,1.0);
uniform vec4 repair_mix : source_color = vec4(0.109,0.120,0.126,1.0);
uniform vec4 white_paint : source_color = vec4(.55,.55,.47,1.);
uniform vec4 amber_paint : source_color = vec4(.57,.40,.15,1.);
varying vec3 world;

global uniform float harbor_rain_amount;
#include "res://weather/street_water.gdshaderinc"

// Signed distance to a flush thermoplastic marking, in metres.
float mark(vec2 p,vec2 half_extent,vec2 aa,float chip) {
	vec2 d=abs(p)-half_extent+chip;
	vec2 coverage=1.-smoothstep(-aa,aa,d);
	return coverage.x*coverage.y;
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
	float boundary = repair_boundary(p,tooth,feed);
	float feather = max(.012,footprint*.6);
	float patch = 1.-smoothstep(-feather,feather,boundary);
	float tack = (1.-smoothstep(.018,.047+feather,abs(boundary+.018)))*small_lod;
	// Thin seal line mostly runs on the older surfacing, not through repairs.
	float snake = p.x-1.35 - (lay-.5)*.54 - (tooth-.5)*.082;
	float crack = (1.-smoothstep(.007,.019+feather,abs(snake))) *
		smoothstep(.38,.69,lay)*(1.-patch)*small_lod;
	float pool = street_pool(p,lay,tooth,patch,harbor_rain_amount);
	float chalk = smoothstep(.44,.80,lay) * (1.-pool) * (1.-patch);
	vec3 mix_color = mix(worn_mix.rgb,repair_mix.rgb,patch);
	mix_color *= .88+.18*lay+.08*(tooth-.5);
	mix_color *= 1.+sand_lod*grit*(.24-.13*patch)+small_lod*(feed-.5)*.12;
	mix_color *= mix(vec3(1.),vec3(1.08,1.005,.89),chalk);
	ALBEDO = mix_color * (1.-pool*.38) * (1.-.21*tack-.38*crack);
	float dry_roughness = mix(.84,.70,patch)+small_lod*(feed-.5)*.11;
	float damp = harbor_rain_amount * (.44+.32*lay);
	float aggregate = mix(dry_roughness,.43+.12*tooth,damp);
	float film = .17+.075*tooth+.09*smoothstep(.045,.32,footprint);
	ROUGHNESS = clamp(mix(aggregate,film,pool)-tack*.045,.14,.94);
	SPECULAR = mix(.28,.46,pool);
	AO = (1.-.28*crack-.15*tack) * (1.-.38*smoothstep(5.32,5.56,abs(p.x)));
	// Same world limits and spacing as the signed street layout. Unlike
	// floating paint boxes, tyres, gaps and reflected light share this surface.
	vec2 aa=max(du*.55,vec2(.0025));
	float chip=(feed-.45)*.021+(tooth-.57)*.024;
	float crossing_z=min(abs(p.y-21.8),abs(p.y+58.8));
	float cross_x=mod(p.x+.92,.92)-.46;
	float bars=mark(vec2(cross_x,crossing_z),vec2(.25,1.2),aa,chip)
		*(1.-smoothstep(4.34-aa.x,4.34+aa.x,abs(p.x)));
	float edge_lines=mark(vec2(abs(p.x)-5.12,p.y+21.),vec2(.0275,47.),aa,chip*.38);
	float dash_z=mod(p.y-23.+2.25,4.5)-2.25;
	float dash=mark(vec2(p.x,dash_z),vec2(.0395,1.05),aa,chip*.45)
		*step(-62.55,p.y)*step(p.y,24.05);
	float axle=exp(-13.*pow(abs(p.x)-1.33,2.))*.78+exp(-20.*pow(abs(p.x)-1.86,2.))*.23;
	float missing=smoothstep(.54,.83,feed+axle*.36)*smoothstep(.25,.82,tooth+axle*.20);
	float pores=(.08+.23*axle)*grit*sand_lod;
	float paint=max(bars,max(dash,edge_lines))*clamp(.96-.54*missing-pores,0.,1.);
	vec3 pigment=mix(white_paint.rgb,amber_paint.rgb,dash);
	pigment*=.80+.31*tooth+.12*feed-.23*axle-.14*pool;
	ALBEDO=mix(ALBEDO,pigment,paint);
	ROUGHNESS=mix(ROUGHNESS,mix(.63,.33,pool),paint);
	SPECULAR=mix(SPECULAR,.36,paint);
	// High frequencies merge at distance. Only pooled water receives a very
	// small wind slope; dry aggregate never animates.
	vec2 row = vec2((feed-.5)*.14,(tooth-.5)*.075) * small_lod;
	// Wind runs down the channel. Unequal wavelengths break the regular
	// bands a periodic normal would draw in a long grazing highlight.
	vec2 wave = vec2(noise2(p*vec2(16.6,24.1)+vec2(.61,-1.35)*TIME),
		noise2(p.yx*vec2(27.3,9.4)+vec2(1.11,.49)*TIME))-.5;
	vec2 ripple = wave*vec2(.047,.078) + vec2(grit*.023*sand_lod,(feed-.5)*.049);
	vec2 grain = row + grit*vec2(.074,.085)*sand_lod;
	NORMAL_MAP = vec3(.5+mix(grain,ripple*small_lod,pool),1.);
	NORMAL_MAP_DEPTH = .52;
}
