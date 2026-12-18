shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

global uniform float harbor_rain_amount;
uniform vec3 edge_world;
uniform float half_span;
uniform float ground_y;
uniform float sample_time = -1.0;
varying float alpha_factor;
varying float is_splash;
varying float ripple_phase;

float hash(float p) {
	return fract(sin(p*83.471+17.37)*14259.472);
}
void vertex() {
	vec4 data = INSTANCE_CUSTOM;
	float rain = clamp(harbor_rain_amount,0.,1.);
	float t = sample_time >= 0. ? sample_time : TIME;
	// All sources share one Eave, but cycle and spacing are independent.
	float period = mix(1.32,.80,rain) + .29*data.z;
	float fraction = fract(t/period+data.x);
	float cycle = floor(t/period+data.x);
	float leak = hash(cycle+data.z*21.39);
	float gather = .09+.07*data.z;
	float release = .66;
	float falling = clamp((fraction-gather)/(release-gather),0.,1.);
	float y = mix(edge_world.y,ground_y,falling*falling);
	float z = edge_world.z + half_span*(data.y*2.-1.) + (leak-.5)*.015*falling;
	vec3 center = vec3(edge_world.x+.045*falling*falling,y,z);
	float dist = distance(center,CAMERA_POSITION_WORLD);
	float visible = smoothstep(.18,.65,rain)*smoothstep(.45,.8,dist)*(1.-smoothstep(6.5,10.5,dist))*
		smoothstep(.23,.68,leak+rain*.42);
	is_splash = float(data.w>.5);
	ripple_phase=clamp((fraction-release)/(.29-.048*data.z),0.,1.);
	vec3 pos;
	if (data.w>.5) {
		float radius = .026 + .102*ripple_phase;
		pos = vec3(edge_world.x+.045,ground_y, z) + vec3(VERTEX.x,0.,VERTEX.y)*radius*2.;
		alpha_factor=.43*visible*step(release,fraction)*(1.-ripple_phase);
	} else {
		vec3 look = CAMERA_POSITION_WORLD-center;
		vec3 side_dir = cross(vec3(0.,1.,0.), look);
		side_dir = dot(side_dir,side_dir)<.0001 ? vec3(1.,0.,0.) : normalize(side_dir);
		float length = mix(.018,.219,falling*falling);
		pos = center + VERTEX.x*.016*side_dir + vec3(0.,VERTEX.y*length,0.);
		alpha_factor = .68*visible*smoothstep(gather-.07,gather+.04,fraction)*(1.-smoothstep(.61,release,fraction));
	}
	VERTEX = (inverse(MODEL_MATRIX)*vec4(pos,1.)).xyz;
}
void fragment() {
	vec2 p = UV*2.-1.;
	float dr = 1.-smoothstep(.34,1.,abs(p.x));
	float tip = (1.-smoothstep(.48,1.,abs(p.y)));
	float radial=length(p);
	float ring_radius=.28+.41*ripple_phase;
	float ring=(1.-smoothstep(.027,.10,abs(radial-ring_radius)));
	float fan=(1.-smoothstep(.08,.40,radial))*(1.-smoothstep(0.,.18,ripple_phase));
	ALBEDO = mix(vec3(.78,.73,.59),vec3(.54,.60,.66),is_splash);
	ALPHA = alpha_factor*mix(dr*tip,max(ring,fan*.6),is_splash);
}
