shader_type spatial;
render_mode cull_back;
varying vec3 metre;
void vertex(){metre=VERTEX;}
void fragment(){
	float facing=max(.0,dot(normalize(NORMAL),normalize(VIEW)));
	float rim=pow(1.-facing,4.5);
	// A thin glaze catches the existing lighting. It has no emitted or
	// screen-space wallpaper reflection; a viewer sees actual room geometry.
	float edge=1.-smoothstep(.015,.09,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	ALBEDO=vec3(.34,.47,.43)*(1.-.08*edge);
	METALLIC=.07;ROUGHNESS=.17+.14*edge;SPECULAR=.54;
	ALPHA=.115+.25*rim+.071*edge;
}
