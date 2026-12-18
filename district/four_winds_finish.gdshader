shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	int k=int(UV2.x+.5);
	float variation=UV2.y;
	vec3 c=vec3(.366,.405,.313);
	float rough=.67;
	float metal=.05;
	vec2 m=vec2(p.z+.74*p.x,p.y+.26*p.x);
	float g=texture(grain,m*4.2+variation*.81).r;
	float fine=texture(grain,m*29.1).g;
	if(k==1){
		c=vec3(.480,.353,.219);
		float fibers=texture(grain,vec2(m.x*2.7,m.y*34.)+variation*.71).r;
		c*=.75+.45*fibers;
		rough=.68;
	}
	if(k==2){c=vec3(.284,.316,.298);rough=.59;metal=.56;}
	if(k==3){c=vec3(.608,.624,.552);rough=.36;metal=.67;}
	if(k==4){c=vec3(.561,.411,.220);rough=.41;metal=.62;}
	if(k==5){c=vec3(.705,.627,.455);rough=.87;}
	if(k==6){
		c=vec3(.757,.666,.477);rough=.78;
		float stripes=UV.x*8.;
		float f=1.-smoothstep(.20,.65,fwidth(stripes));
		c*=.90+.12*f*cos(6.28318*stripes);
	}
	if(k==7){c=vec3(.615,.655,.516);rough=.33;}
	if(k==8){c=vec3(.576,.552,.440);rough=.93;}
	if(k==9){c=vec3(.366,.396,.343);rough=.81;}
	if(k==10){c=vec3(.591,.510,.360);rough=.89;}
	if(k==11){c=vec3(.219,.237,.187);rough=.67;metal=.44;}
	ALBEDO=c*(.80+.26*g+.08*variation+.045*fine);
	ROUGHNESS=clamp(rough+.18*(g-.5),.28,.96);
	METALLIC=metal;SPECULAR=.38;
}
