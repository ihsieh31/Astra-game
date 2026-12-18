shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never;

varying vec3 local_pos;
void vertex() { local_pos=VERTEX; }
void fragment() {
	float r=length(local_pos.xy);
	float edge=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),3.);
	float rings=sin(r*732.);
	float filter_ring=1.-smoothstep(.4,2.9,fwidth(r*732.));
	float glint=pow(max(0.,dot(reflect(-normalize(vec3(-.47,.72,.51)),normalize(NORMAL)),normalize(VIEW))),56.);
	ALBEDO=vec3(.51,.65,.57);
	ROUGHNESS=.16+filter_ring*rings*.016;
	SPECULAR=.36;
	ALPHA=clamp(.045+edge*.20+glint*.15+filter_ring*rings*.026,.017,.34);
}
