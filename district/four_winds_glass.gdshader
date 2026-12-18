shader_type spatial;
render_mode cull_back;
void fragment(){
	float f=1.-max(0.,dot(normalize(NORMAL),normalize(VIEW)));
	float border=1.-smoothstep(.015,.065,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	float starch=(1.-smoothstep(.055,.44,UV.y))*UV2.y;
	ALBEDO=vec3(.47,.55,.51);
	ROUGHNESS=.17+.15*border+.12*starch;
	SPECULAR=.49;METALLIC=.08;
	ALPHA=.085+.18*pow(f,4.0)+.062*border+.19*starch;
}
