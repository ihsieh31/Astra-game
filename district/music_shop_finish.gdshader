shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	int k=int(UV2.x+.5);
	float tint=UV2.y;
	vec2 p=vec2(local.z+local.x*.45,local.y+.28*local.x);
	float g=texture(grain,p*3.4+tint*.7).r;
	float m=texture(grain,p*31.3).g;
	vec3 c=vec3(.20,.275,.296);
	float r=.59;float metal=.03;
	if(k==1){
		c=vec3(.376,.249,.146);
		float f=texture(grain,vec2(p.x*4.1,p.y*35.)+tint).r;
		c*=.74+.43*f;r=.68;
	}
	if(k==2){c=vec3(.47,.49,.45);r=.44;metal=.64;}
	if(k==3){c=vec3(.15,.16,.151);r=.82;}
	if(k==4){c=vec3(.55,.44,.25);r=.40;metal=.70;}
	if(k==5){
		c=vec3(.136,.125,.115);r=.37;
		float ring=UV.y*53.;
		float f=1.-smoothstep(.18,.60,fwidth(ring));
		c*=1.+.13*f*cos(ring*6.283185);
		r+=.075*f*cos(ring*6.283185);
	}
	if(k>=6 && k<=9){
		vec2 a=UV-.50;
		vec3 stock=k==6?vec3(.606,.273,.155):k==7?vec3(.155,.417,.403):k==8?vec3(.676,.612,.458):vec3(.227,.342,.480);
		vec3 ink=k==8?vec3(.234,.328,.322):vec3(.771,.657,.416);
		float d=length(a-vec2(.049,-.056));
		float disc=(1.-smoothstep(.235,.253,d))*smoothstep(.065,.080,d);
		float graphic=step(.227,abs(.62*a.x+a.y))*.71;
		float band=1.-smoothstep(.027,.041,abs(a.y+.358));
		float edge=1.-smoothstep(.006,.034,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
		c=mix(stock,ink,max(disc,graphic)*.82);
		c=mix(c,stock*.58,band*.76);c=mix(c,vec3(.663,.569,.422),edge*.75);
		r=.73;
	}
	if(k==10){c=vec3(.60,.56,.41);r=.55;EMISSION=vec3(.19,.129,.076);}
	if(k==11){c=vec3(.48,.49,.38);r=.76;}
	if(k==12){c=vec3(.345,.299,.223);r=.83;}
	ALBEDO=c*(.84+.24*g+.044*m+.064*tint);
	ROUGHNESS=clamp(r+.12*(g-.53),.22,.93);
	METALLIC=metal;SPECULAR=.38;
}
