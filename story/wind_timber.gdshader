shader_type spatial;

uniform bool crossgrain = false;
varying vec3 grain_pos;
void vertex() { grain_pos=VERTEX; }
void fragment() {
	vec3 p=grain_pos;
	if (crossgrain) { p=grain_pos.yxz; }
	float warp=.8*sin(p.y*11.+p.z*39.)+.2*sin(p.y*34.-p.z*270.);
	float t=p.x*391.+p.z*357.+warp+1.42*sin(p.x*42.+p.z*19.);
	float filter_grain=1.-smoothstep(.43,2.5,fwidth(t));
	float pores=sin(t)*.48+sin(t*2.72+.52)*.20+sin(t*.28)*.29;
	float finish=sin(p.y*8.+p.z*16.)*.03;
	vec3 stain=mix(COLOR.rgb,vec3(.48,.346,.242),.43);
	if (!OUTPUT_IS_SRGB) { stain=mix(stain/12.92,pow((stain+.055)/1.055,vec3(2.4)),step(vec3(.04045),stain)); }
	ALBEDO=stain*(1.+pores*.215*filter_grain+finish);
	ROUGHNESS=.68+pores*.065*filter_grain;
	SPECULAR=.37;
	METALLIC=0.;
}
