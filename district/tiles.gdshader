shader_type spatial;
// Staggered, rain-darkened glazed tile. Real-width grout, soft bed bevels,
// occasional glaze loss, mineral blooms at the foot and sheltered drip runs.
uniform vec4 tint : source_color = vec4(.36,.37,.32,1.);
uniform vec2 tile_size = vec2(.34,.18);
varying vec3 world;
varying vec3 axis_normal;

float hash21(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+1.),f.x),f.y);
}
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 n=normalize(axis_normal);
	vec3 an=abs(n);
	// Project on the actual dominant face, including tiles on lintel returns;
	// the former sum-of-axes projection smeared aggregate on end walls.
	vec2 metres=an.y>max(an.x,an.z) ? world.xz :
		(an.x>an.z ? vec2(world.z,world.y) : world.xy);
	vec2 unit=metres/tile_size;
	vec2 fw=max(fwidth(metres),vec2(.00008));
	float fp=max(fw.x,fw.y);
	float relief_lod=1.-smoothstep(.015,.098,fp);
	float row=floor(unit.y);
	unit.x += mod(row,2.)*.5+.016*(hash21(vec2(row,3.7))-.5);
	vec2 cell=floor(unit);
	vec2 uv=fract(unit);
	float kiln=hash21(cell+vec2(2.1,6.7));
	float batch=noise2(metres*vec2(.39,.25));
	float streaks=noise2(metres*vec2(3.4,.42));
	float fine=noise2(metres*11.7)-.5;
	// Distance to nearest edge in metres. Filter each axis separately on
	// oblique elevations. Fade to material coverage rather than black moiré.
	vec2 edge=min(uv,1.-uv)*tile_size;
	float wear=.0009*(fine+kiln-.5);
	vec2 half_joint=vec2(.0036+wear);
	vec2 aa=max(fw*.57,vec2(.0008));
	vec2 inside=smoothstep(half_joint-aa,half_joint+aa,edge);
	vec2 axis_lod=1.-smoothstep(tile_size*.15,tile_size*.54,fw);
	vec2 ceramic_axis=mix(1.-2.*half_joint/tile_size,inside,axis_lod);
	float face=ceramic_axis.x*ceramic_axis.y;
	// Fine exposed grains are visible in broadside close views, resolving
	// to their mean rather than sparkling on distant grazing angles.
	float micro_lod = 1.-smoothstep(.004,.021,fp);
	float fleck = hash21(floor(metres*98.))-.5;
	float glaze_wash = smoothstep(.38,.76,streaks+.12*fine);
	// A fraction of corners reveal matte fired biscuit; avoid a repeated
	// diagonal stamp by varying corner and edge length, fading past close range.
	vec2 corner=mix(uv,1.-uv,step(vec2(.5),vec2(kiln,hash21(cell+14.))));
	float corner_d=dot(corner*tile_size, vec2(.87,1.22))+(fine*.0035);
	float chipped=step(.78,kiln)*(1.-smoothstep(.012,.020+fp,corner_d))*relief_lod*face;
	float base=1.-smoothstep(.1,1.75,world.y);
	float damp_streak=smoothstep(.49,.81,streaks)*(.45+.55*batch);
	float salt=smoothstep(.52,.75,batch+.20*fine)*base;
	float damp=clamp(.11+.43*base+.41*damp_streak,0.,1.);
	vec3 glaze=tint.rgb * (.91+.16*kiln+.13*(batch-.5));
	glaze *= mix(vec3(1.045,1.008,.952),vec3(.959,1.004,1.059),kiln);
	glaze *= (1.-damp*.19) * (1.+.21*fine*relief_lod+.115*fleck*micro_lod);
	glaze *= mix(vec3(1.),vec3(.94,.948,.952),glaze_wash);
	// Rough salt bloom also leaves a faint pale tide along chipped edges,
	// not a uniformly noisy coating over the entire facade.
	float rim=1.-smoothstep(.004,.026,min(edge.x,edge.y)+fine*.005);
	glaze=mix(glaze,tint.rgb*1.06,rim*relief_lod*max(salt,.3*damp_streak)*.33);
	glaze=mix(glaze,tint.rgb*1.14,salt*.25);
	vec3 mortar=tint.rgb*vec3(.79,.78,.74)*(.89+.15*batch+.17*salt);
	ALBEDO=mix(mortar,glaze,face);
	ALBEDO=mix(ALBEDO,tint.rgb*vec3(.98,.76,.64),chipped);
	ROUGHNESS=mix(.926,mix(.615,.425,damp)+.055*(kiln-.5)+fine*.095*relief_lod,face);
	ROUGHNESS=mix(ROUGHNESS,.88,chipped);
	SPECULAR=mix(.22,.40,face)*(1.-chipped*.34);
	vec2 bevel=sign(.5-uv)*(1.-smoothstep(vec2(.0026),vec2(.0094),edge));
	bevel *= relief_lod*.066;
	NORMAL_MAP=vec3(.5+bevel.x,.5+bevel.y+fine*.017*relief_lod,1.);
	NORMAL_MAP_DEPTH=.58;
}
