shader_type spatial;
// Quarter-sawn hardwood. Geometry supplies arrises and joins; grain is
// oriented along the actual board (long rails and vertical stiles differ).
uniform vec4 pigment : source_color = vec4(.46,.25,.15,1.);
uniform bool vertical = false;
varying vec3 metre;
void vertex() { metre=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
float hash21(vec2 p) {
	vec3 a=fract(vec3(p.xyx)*.1031);a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float grain(vec2 p) {
	vec2 i=floor(p),t=fract(p);t=t*t*(3.-2.*t);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0)),t.x),mix(hash21(i+vec2(0,1)),hash21(i+1.),t.x),t.y);
}
void fragment(){
	vec2 uv=vertical?vec2(metre.y,metre.z+.73*metre.x):vec2(metre.z+.43*metre.x,metre.y+.81*metre.x);
	float bend=grain(uv*vec2(1.45,5.5));
	float blade=grain(vec2(.7*uv.x,uv.y*17.+bend*1.4));
	float scratch=grain(vec2(4.4*uv.x,uv.y*145.+4.6*blade));
	float lod=1.-smoothstep(.003,.018,fwidth(uv.y));
	ALBEDO=pigment.rgb*(.72+.42*blade+.12*bend+(scratch-.5)*.20*lod);
	ROUGHNESS=.46+.17*blade+.045*scratch;SPECULAR=.35;
}
