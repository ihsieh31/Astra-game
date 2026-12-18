shader_type spatial;
render_mode cull_disabled;
// Silk/oiled paper breathes light through the center; the darker wire ribs
// and hoops still read in neutral light. Grain filters into its mean at range.
void fragment() {
	float belly=pow(max(sin(UV.y*3.14159265),0.),.67);
	float footprint=max(fwidth(UV.x),fwidth(UV.y));
	float detail=1.-smoothstep(.002,.024,footprint);
	float rib=pow(.5+.5*cos(UV.x*150.79645),12.)*detail;
	float hoops=pow(.5+.5*cos(UV.y*87.96459),10.)*detail;
	float paper=sin(UV.x*823.097+sin(UV.y*127.))*sin(UV.y*331.)*.045*detail;
	float stain=smoothstep(.52,.84,.5+.35*sin(31.*UV.x+sin(18.*UV.y))+.15*cos(21.*UV.y));
	float sewn=.10*pow(.5+.5*cos(UV.x*6.2831853),80.);
	ALBEDO=mix(vec3(.34,.095,.032),vec3(.78,.38,.11),belly)*(1.-.22*rib-.17*hoops-.12*stain-sewn+paper);
	EMISSION=vec3(1.,.29,.063)*(.14+.71*belly)*(1.-.49*rib-.29*hoops-.12*stain-sewn);
	ROUGHNESS=.82+.10*stain;
	SPECULAR=.22;
}
