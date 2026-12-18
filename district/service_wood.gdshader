shader_type spatial;
// Sill wood laid along the facade (world Z), with worn varnish on corners.
varying vec3 world;
varying vec3 local_surface;
varying vec3 face_normal;

float hash21(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 x) {
	vec2 i=floor(x),f=fract(x);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
		mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);
}
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local_surface=VERTEX;
	face_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 n=abs(normalize(face_normal));
	vec2 face=n.x>n.y ? world.zy : world.zx;
	vec2 endface=world.xy;
	float endgrain=smoothstep(.8,1.,n.z);
	float warp=noise2(face*vec2(1.35,3.7));
	float fibre_coordinate=(face.y+warp*.036)*198.;
	float wide=noise2(vec2(face.x*2.3,fibre_coordinate*.086));
	float detail=1.-smoothstep(.18,1.3,fwidth(fibre_coordinate));
	float fine=noise2(vec2(face.x*8.2,fibre_coordinate));
	float rings=1.-smoothstep(.13,.41,abs(sin(length((endface+vec2(7.6,-1.0))*vec2(2.,1.))*203.)));
	float grain=mix(wide*.48+fine*.43*detail,rings*detail,endgrain);
	vec3 e=abs(local_surface);
	float edge=smoothstep(.37,.50,n.x>.75 ? max(e.y,e.z) : (n.y>.75 ? max(e.x,e.z) : max(e.x,e.y)));
	float varnish=clamp(.53+.31*wide-.37*edge,0.,1.);
	vec3 brown=mix(vec3(.28,.122,.052),vec3(.50,.259,.117),clamp(grain+.10*edge,0.,1.));
	ALBEDO=brown*(.89+.14*warp);
	ROUGHNESS=mix(.87,.41,varnish);
	SPECULAR=.24+.14*varnish;
	NORMAL_MAP=vec3(.5,.5+(fine-.5)*.077*detail,1.);
	NORMAL_MAP_DEPTH=.31;
}
