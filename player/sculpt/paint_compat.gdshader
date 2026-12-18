// glTF stores linear vertex paint. Compatibility's lighting path uses sRGB.
shader_type spatial;
uniform float roughness : hint_range(0.0, 1.0) = 0.69;
varying vec3 portrait_local;
void vertex() { portrait_local = VERTEX; }
vec3 ocular_pigment(vec3 p) {
	float o = abs(p.x);
	float cy = p.x > 0.0 ? .1659 : .16525;
	vec2 v = vec2((o-.0336)/.00545,(p.y-cy-.0006)/.0056);
	float r = length(v);
	float a = atan(v.y, v.x);
	float edge = max(.020, fwidth(r)*.56);
	vec3 white = mix(vec3(.793,.760,.710),vec3(.716,.510,.465),
		.56*smoothstep(.53,.99,abs((o-.0345)/.014)));
	white *= 1.0-.20*smoothstep(.0008,.0044,p.y-cy);
	float vascular = smoothstep(.83,.97,o/.014-1.5) * (1.0-smoothstep(.12,.70,r));
	white = mix(white, vec3(.743,.499,.430), .14*vascular);
	float texture_blend = 1.0-smoothstep(.10,.36,fwidth(a)*17.);
	float strands = (.083*sin(41.*a+5.*r)+.055*cos(23.*a-2.*r))*texture_blend;
	vec3 brown = mix(vec3(.245,.190,.146),vec3(.451,.329,.224),
		(1.0-smoothstep(.49,1.,r))*.84);
	brown *= 1.0+strands*smoothstep(.40,.62,r);
	brown = mix(brown,vec3(.177,.154,.139),.43*smoothstep(.86,1.,r));
	brown = mix(brown,vec3(.104,.084,.070),1.0-smoothstep(.394-edge,.489+edge,r));
	return mix(white,brown,1.0-smoothstep(1.0-edge,1.0+edge,r));
}
float grain_hash(vec2 q) {
	vec3 p=fract(vec3(q.xyx)*.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float falloff(vec2 p, vec2 c, vec2 w) {
	vec2 d=(p-c)/w;
	return exp(-dot(d,d));
}
void fragment() {
	vec3 c = max(COLOR.rgb, vec3(0.0));
	vec3 rgb = mix(12.92*c, 1.055*pow(c, vec3(1.0/2.4))-.055, step(vec3(.0031308), c));
	// Low-contrast skin relief disappears below one pixel. It is a finish
	// detail only and does not change hair, costume, lighting, or anatomy.
	vec2 grain_uv = portrait_local.xy * 3300.0;
	float footprint = max(fwidth(grain_uv.x), fwidth(grain_uv.y));
	float near_field = (1.0-smoothstep(.72,2.30,footprint))*max(0.0, UV.y);
	vec2 warping = vec2(sin(grain_uv.y*.43+.7*cos(grain_uv.x*.17)),
		cos(grain_uv.x*.51+sin(grain_uv.y*.21)));
	vec2 patch = grain_uv + 2.3*warping;
	float pores = pow(max(0.0, sin(patch.x)*cos(patch.y*1.23)), 3.6);
	float tone = sin(grain_uv.x*.14+warping.x)*cos(grain_uv.y*.17+warping.y)
		*(1.0-smoothstep(1.0,4.4,footprint));
	float rough = UV.x > .08 ? UV.x : roughness;
	bool eye = UV.x < .34 && UV.x > .08;
	bool hair = UV.y < -.2;
	vec2 xy=portrait_local.xy;
	float x=abs(xy.x);
	float y=xy.y;
	float follicle_zone = (.88*falloff(vec2(x,y),vec2(.021,.093),vec2(.023,.017))
		+.64*falloff(vec2(x,y),vec2(.048,.104),vec2(.030,.021))
		+.47*falloff(xy,vec2(.0,.117),vec2(.032,.005))) * near_field;
	vec2 hair_pos=vec2(xy.x+.33*portrait_local.z,y+.09*portrait_local.z)*925.;
	vec2 cell=floor(hair_pos);
	float cell_ink=grain_hash(cell);
	vec2 offset=vec2(cell_ink,grain_hash(cell+31.4))*.52+.24;
	float shaft=length((fract(hair_pos)-offset)*vec2(1.15,.74));
	float hair_coverage=(1.0-smoothstep(.056,.174,shaft)) * smoothstep(.43,.87,cell_ink)*follicle_zone;

	float face_roughness = max(0.0,UV.y);
	// Oil film differs between T-zone, dry cheek and tear meniscus.
	float oil=falloff(xy,vec2(0.0,.148),vec2(.019,.044))*face_roughness;
	float tear_d = abs(y - (x > .0001 ? (xy.x > 0.0 ? .1659 : .16525) : .1655) + .00268);
	float tearline=(1.0-smoothstep(.00020,.00098,tear_d))
		*falloff(vec2(x,y),vec2(.033,.161),vec2(.012,.008))*face_roughness;
	vec3 film = rgb*(1.0 + (.036*tone-.048*pores)*near_field);
	film=mix(film,film*vec3(.64,.70,.73),.60*hair_coverage);
	film+=vec3(.009,.004,.003)*tearline;
	ALBEDO = eye ? ocular_pigment(portrait_local) : film;
	ROUGHNESS = clamp(rough + (.035*pores-.023*tone)*near_field -.063*tearline, .14, .86);
	SPECULAR = eye ? mix(.57,.38,smoothstep(.19,.29,rough)) : (hair ? .27 : (.28+.10*oil+.12*tearline));

	// Analytic, band-limited micro relief at micron scale; no fake whitening.
	// Project the slope into the surface tangent plane in view coordinates.
	float relief = near_field * (-pores*.000022 + tone*.000012);
	vec3 dr1 = cross(dFdy(VERTEX), NORMAL);
	vec3 dr2 = cross(NORMAL, dFdx(VERTEX));
	float area = dot(dFdx(VERTEX), dr1);
	vec3 slide = sign(area)*(dFdx(relief)*dr1 + dFdy(relief)*dr2);
	if (abs(area) > 1e-11) { NORMAL = normalize(abs(area)*NORMAL - slide); }

}
