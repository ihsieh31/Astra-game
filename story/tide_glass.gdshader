shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never;

varying vec3 in_case;
void vertex() { in_case = VERTEX; }
void fragment() {
	// A faint laminated reflection at the bevel, not painted over the scale.
	// Center remains optically clear in both Forward+ and GL Compatibility.
	float rim=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),4.0);
	float glint=pow(max(0.,dot(reflect(-normalize(vec3(-.45,.67,.59)),normalize(NORMAL)),normalize(VIEW))),66.);
	float stripe=clamp(1.-abs(in_case.x + in_case.y*.29)*21.,0.,1.);
	ALBEDO=vec3(.54,.69,.72);
	METALLIC=.0;
	ROUGHNESS=.22;
	SPECULAR=.24;
	ALPHA=clamp(.035+rim*.17+glint*stripe*.17,.035,.27);
}
