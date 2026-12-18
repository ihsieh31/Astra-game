shader_type spatial;
// Material coordinates are in the porter's own assembled mesh, not the world.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 enamel : source_color = vec4(0.39,0.53,0.49,1.0);
uniform vec4 oxidation : source_color = vec4(0.29,0.22,0.16,1.0);
varying vec3 part;
void vertex(){ part=VERTEX; }
float h(vec3 p) {
	p=fract(p*vec3(0.1031,0.1030,0.0973)); p+=dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}
float n(vec3 p){
	vec3 q=floor(p), u=fract(p); u=u*u*(3.0-2.0*u);
	return mix(mix(mix(h(q),h(q+vec3(1,0,0)),u.x),mix(h(q+vec3(0,1,0)),h(q+vec3(1,1,0)),u.x),u.y),
		mix(mix(h(q+vec3(0,0,1)),h(q+vec3(1,0,1)),u.x),mix(h(q+vec3(0,1,1)),h(q+vec3(1,1,1)),u.x),u.y),u.z);
}
void fragment(){
	float broad=n(part*vec3(5.,2.,7.));
	// Long vertical rain discoloration and short paint chips at low splash height.
	float drip=n(part*vec3(42.,4.,39.));
	float range=1.-smoothstep(0.015,0.035,length(fwidth(part)));
	float flake=smoothstep(.71,.85,n(part*vec3(73.,115.,92.))*.74+broad*.26)*range;
	float dirt=1.-smoothstep(.33,.82,part.y);
	ALBEDO=mix(enamel.rgb*(.87+.16*broad+.08*drip),oxidation.rgb,clamp(.12*dirt+flake*.67,0.,.70));
	ROUGHNESS=clamp(.42+.20*drip+.12*dirt+flake*.20,.38,.94);
	METALLIC=.34;
}
