shader_type spatial;
render_mode cull_back;
uniform vec4 pigment : source_color = vec4(0.4,0.4,0.35,1.0);
uniform float roughness_base = 0.7;
uniform float metal = 0.0;
uniform int finish = 0;
varying vec3 wp;
float h(vec3 q){
	q=fract(q*vec3(0.1013,0.1131,0.0917));
	q+=dot(q,q.yxz+13.17);
	return fract((q.x+q.z)*q.y);
}
float n(vec3 p){
	vec3 q=floor(p),w=fract(p);
	w=w*w*(3.0-2.0*w);
	return mix(mix(mix(h(q),h(q+vec3(1,0,0)),w.x),mix(h(q+vec3(0,1,0)),h(q+vec3(1,1,0)),w.x),w.y),mix(mix(h(q+vec3(0,0,1)),h(q+vec3(1,0,1)),w.x),mix(h(q+vec3(0,1,1)),h(q+vec3(1,1,1)),w.x),w.y),w.z);
}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec3 p=wp+vec3(101.2,47.62,18.93);
	float broad=n(p*1.30)-0.5;
	float grain=n(p*vec3(4.2,6.7,3.5))-0.5;
	float soften=1.0-smoothstep(0.03,0.13,length(fwidth(wp)));
	float fine=(n(p*55.0)-0.5)*soften;
	float contrast=grain*0.058+fine*0.095+broad*.115;
	float gloss=roughness_base;
	if(finish==1){ // worn, rubbed spruce counter: anisotropic grain runs along the counter.
		float fibre=n(p*vec3(36.,21.,1.7))-0.5;
		contrast+=fibre*0.29*soften;
		gloss-=0.075*smoothstep(0.05,0.34,fibre);
	}
	if(finish==2){ // cast cement under the kiln glaze, occasional pale mineral inclusions.
		float aggregate=smoothstep(.69,.85,n(p*76.0))*soften;
		contrast+=aggregate*.24+fine*.10;
		gloss+=fine*.12;
	}
	if(finish==3){ // steam-cleaned enameled woodwork
		contrast+=0.07*(n(p*vec3(18.,1.7,16.))-.5)*soften;
		gloss+=grain*.12;
	}
	ALBEDO=pigment.rgb*max(.55,1.0+contrast);
	METALLIC=metal;
	ROUGHNESS=clamp(gloss,0.08,1.0);
}
