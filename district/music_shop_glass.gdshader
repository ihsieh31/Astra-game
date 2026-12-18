shader_type spatial;
render_mode cull_back;
void fragment(){
	float angle=clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.);
	float rim=pow(1.-angle,4.);
	float edge=1.-smoothstep(.012,.055,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	ALBEDO=vec3(.373,.501,.506);
	ROUGHNESS=.18+.18*edge;
	SPECULAR=.53;METALLIC=.05;
	ALPHA=.096+.30*rim+.068*edge;
}
