shader_type spatial;
// Single opaque surface for each moving rigid group. The source colors are
// stored as authored sRGB; no extra texture/sampler or per-part draw.
varying vec3 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
	vec3 c=COLOR.rgb;
	if (!OUTPUT_IS_SRGB) { c=mix(c/12.92,pow((c+.055)/1.055,vec3(2.4)),step(vec3(.04045),c)); }
	float rough=UV.x, metal=UV.y;
	// Lightly variable cast/grain value. Avoid subpixel sheen at street LOD.
	float coat=clamp(1.-abs(rough-.40)*12.,0.,1.);
	float grit=sin(local_pos.y*560.+local_pos.x*44.)*sin(local_pos.z*410.+local_pos.x*530.);
	float lod=1.-smoothstep(.001,.006,length(fwidth(local_pos)));
	ALBEDO=c*(1.+.013*grit*coat*lod);
	ROUGHNESS=clamp(rough+grit*.04*coat*lod,.10,1.);
	METALLIC=metal;
	SPECULAR=.45;
}
