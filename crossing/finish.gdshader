shader_type spatial;
// Scale-aware surface grain stays attached to a moving hull. Used selectively
// on large hero surfaces, never on the sea or in a full-screen post pass.
uniform vec4 tint : source_color = vec4(0.35,0.38,0.38,1);
uniform int finish_type = 0; // salt-swept concrete, planked oilwood, painted clapboard, glass
varying vec3 local;
varying vec3 face;
void vertex(){
	local=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	face=NORMAL;
}
float hash(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float mottled(vec2 p) {
	vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec3 f=abs(face);
	vec2 uv=f.y>max(f.x,f.z) ? local.xz : (f.x>f.z ? local.zy : local.xy);
	float low=mottled(uv*.61);
	float grain=mottled(uv*15.3);
	float shade=1.;float gloss=.79;
	if(finish_type==0){
		vec2 bay=uv/vec2(2.8,3.22);
		bay.x+=.5*mod(floor(bay.y),2.);
		vec2 edge=min(fract(bay),1.-fract(bay))*vec2(2.8,3.22);
		float seam=1.-smoothstep(.007,.022+fwidth(uv.x+uv.y),min(edge.x,edge.y));
		float salt=smoothstep(.57,.87,low*.55+mottled(uv*1.8)*.45);
		shade=.75+.14*hash(floor(bay))+.24*low+.12*grain+.40*salt-.31*seam;
		gloss=.65+grain*.22-salt*.20;
	}else if(finish_type==1 || finish_type==2){
		float board=floor(uv.y/(finish_type==1?.275:.195));
		float grain_line=mottled(vec2(uv.x*.93,uv.y*39.+sin(uv.x*2.+board)*.7));
		float join=min(fract(uv.y/.195),1.-fract(uv.y/.195));
		shade=.69+.21*hash(vec2(board,3.))+.25*grain_line+.13*grain;
		if(finish_type==2)shade-=.24*(1.-smoothstep(.008,.07+fwidth(uv.y)*3.,join));
		gloss=.57+.24*grain_line;
	}else{
		float reflection=smoothstep(.26,.34,UV.y+.07*(UV.x-.5));
		float run=smoothstep(.80,.94,mottled(vec2(uv.x*101.,uv.y*3.3)));
		shade=.54+.45*reflection+.18*low+.24*run;
		gloss=.21+grain*.09;
	}
	ALBEDO=tint.rgb*shade;
	ROUGHNESS=gloss;
	METALLIC=finish_type==3?.39:.075;
}
