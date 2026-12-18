shader_type spatial;

uniform float openness : hint_range(0., 1.) = 0.;
void vertex() {
	// UV2 holds the actual local hinge line for each independently hinged slat.
	// One shared surface renders both sets of slats; no moving sheets overlap.
	float angle=1.38*openness*sign(UV2.y);
	float c=cos(angle),s=sin(angle);
	mat3 pivot=mat3(vec3(c,0.,-s),vec3(0.,1.,0.),vec3(s,0.,c));
	vec3 hinge=vec3(UV2.x,0.,UV2.y);
	VERTEX=hinge+pivot*(VERTEX-hinge);
	NORMAL=pivot*NORMAL;
}
void fragment() {
	vec3 c=COLOR.rgb;
	if (!OUTPUT_IS_SRGB) { c=mix(c/12.92,pow((c+.055)/1.055,vec3(2.4)),step(vec3(.04045),c)); }
	ALBEDO=c;
	ROUGHNESS=UV.x;
	METALLIC=UV.y;
	SPECULAR=.44;
}
