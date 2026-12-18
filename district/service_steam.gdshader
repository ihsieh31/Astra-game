shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Local condensation at the hot lid. Motion and density are deterministic;
// no noise textures, light, physics actor, or weather-wide fog is introduced.
uniform vec3 vent_world;
uniform vec3 window_axis = vec3(1., 0., 0.);
uniform float sample_time = -1.0;
uniform float flow : hint_range(0.,1.) = 1.0;
varying float opacity;
varying float age;
varying float seed;
varying float sequence_time;

float hash21(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
		mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);
}
void vertex() {
	float t = sample_time >= 0. ? sample_time : TIME;
	vec4 rand_data = INSTANCE_CUSTOM;
	float tick = t*.86 + rand_data.x;
	float cycle = floor(tick);
	age = fract(tick);
	seed = hash21(vec2(cycle,rand_data.y*49.));
	float thermal = .72 + .28*sin(6.283185*(cycle*.172+rand_data.z));
	float height = .039 + age*.66 - age*age*.12;
	float swirl = sin(9.*age+seed*6.28);
	float drift = age*age*.17;
	vec3 sideways = vec3(-window_axis.z,0.,window_axis.x);
	vec3 center = vent_world + vec3(0.,height,0.) + window_axis*(drift+.045*age*swirl)
		+ sideways*(.066*age*swirl + (seed-.5)*age*.116);
	vec3 to_camera = CAMERA_POSITION_WORLD-center;
	vec3 forward = normalize(to_camera+vec3(.00001,.00003,0.));
	vec3 right = cross(vec3(0.,1.,0.),forward);
	right = dot(right,right)<.001 ? window_axis : normalize(right);
	vec3 up = normalize(cross(forward,right));
	float scale = (.065 + .273*pow(age,1.23))*(.82+.34*rand_data.w);
	vec3 expanded = center + right*VERTEX.x*scale + up*VERTEX.y*scale*1.37;
	VERTEX = (inverse(MODEL_MATRIX)*vec4(expanded,1.)).xyz;
	sequence_time=t;
	opacity = flow*thermal*.28*smoothstep(.0,.105,age)*(1.-smoothstep(.31,1.,age))*
		(1.-smoothstep(5.8,9.5,length(to_camera)));
}
void fragment() {
	vec2 p = UV*2.-1.;
	float r = dot(p,p);
	float n = noise2(p*2.6+vec2(seed*48.,-age*2.2-sequence_time*.56));
	n = .74*n+.26*noise2(p*7.7+vec2(seed*21.,-age*5.7));
	float fog = max(0.,1.-r*(1.04+.32*n));
	float density = fog*fog*smoothstep(.09,.84,n+.21);
	ALBEDO = mix(vec3(.79,.694,.53),vec3(.70,.766,.798),age);
	ALPHA = opacity*density;
}
