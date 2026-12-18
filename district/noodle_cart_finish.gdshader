shader_type spatial;
// Authored metre-scale pigments for one opaque surface. The mesh supplies
// UV2.x=finish and UV2.y=small workshop colour variations, never distance.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 enamel : source_color = vec4(.19,.39,.38,1.);
uniform vec4 pine : source_color = vec4(.53,.32,.19,1.);
uniform vec4 iron : source_color = vec4(.24,.27,.27,1.);
uniform vec4 tin : source_color = vec4(.65,.68,.66,1.);
uniform vec4 brass : source_color = vec4(.69,.45,.24,1.);
uniform vec4 rubber : source_color = vec4(.13,.145,.14,1.);
uniform vec4 canvas : source_color = vec4(.76,.68,.52,1.);
uniform vec4 oxide : source_color = vec4(.56,.23,.16,1.);
uniform vec4 paper : source_color = vec4(.98,.80,.47,1.);
uniform vec4 crock : source_color = vec4(.68,.78,.71,1.);
uniform vec4 broth : source_color = vec4(.32,.19,.09,1.);
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	int k=int(UV2.x+.5);
	vec3 c=k==0?enamel.rgb:k==1?pine.rgb:k==2?iron.rgb:k==3?tin.rgb:k==4?brass.rgb:k==5?rubber.rgb:k==6?canvas.rgb:k==7?oxide.rgb:k==8?paper.rgb:k==9?crock.rgb:broth.rgb;
	vec2 p=vec2(pos.z+.47*pos.x,pos.y+.37*pos.x);
	float broad=texture(grain,p*2.5+UV2.y*2.).r;
	float micro=texture(grain,p*23.).g;
	float rough=k==0?.47:k==1?.71:k==2?.67:k==3?.30:k==4?.39:k==5?.89:k==9?.26:k==10?.16:.84;
	float metal=k==0?.15:k==2?.49:k==3?.76:k==4?.65:0.;
	c*= .84+.18*broad+.035*micro+.07*UV2.y;
	if(k==1){
		float fiber=texture(grain,vec2(pos.z*3.+pos.x*.45,pos.y*39.)+UV2.y).g;
		c*=.79+.39*fiber;
	}
	if(k==6||k==7){
		vec2 weave=UV*vec2(146.,18.);
		vec2 w=1.-smoothstep(vec2(.12),vec2(.48),fwidth(weave));
		c*=1.+.028*dot(cos(weave*6.28318),w);
	}
	if(k==8){
		// Paper shade only; no additional live light and no glare wash.
		float a=UV.y*14.;
		float rib=cos(a*6.28318)*(1.-smoothstep(.1,.5,fwidth(a)));
		c*=.94+.06*rib;
		float borders=1.-smoothstep(.008,.016,min(abs(UV.y-.17),abs(UV.y-.83)));
		c=mix(c,c*vec3(.70,.19,.12),borders*.68);
		EMISSION=c*.32;
	}
	ALBEDO=c;ROUGHNESS=clamp(rough+.11*(broad-.5)+.035*(micro-.5),.12,.96);
	METALLIC=metal;SPECULAR=.4;
}
