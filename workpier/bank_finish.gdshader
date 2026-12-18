shader_type spatial;
// A single opaque pass per wharf block. UV2 labels physical finishes and
// panel-to-panel variation; the small, mipmapped original paper supplies grit.
uniform sampler2D grit_map : repeat_enable, filter_linear_mipmap;
uniform vec4 cement : source_color = vec4(.63,.62,.55,1.);
uniform vec4 brick : source_color = vec4(.60,.37,.27,1.);
uniform vec4 jade : source_color = vec4(.25,.49,.48,1.);
uniform vec4 steel : source_color = vec4(.20,.25,.26,1.);
uniform vec4 zinc : source_color = vec4(.47,.54,.51,1.);
uniform vec4 darkglass : source_color = vec4(.19,.32,.35,1.);
uniform vec4 worklight : source_color = vec4(1.,.76,.43,1.);
uniform vec4 coolglass : source_color = vec4(.56,.72,.69,1.);
uniform vec4 rust : source_color = vec4(.68,.39,.20,1.);
uniform vec4 levels : source_color = vec4(.24,.30,.26,1.);
varying vec3 pos;
varying vec3 n;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	int k=int(UV2.x+.5);
	vec3 p=k==0?cement.rgb:k==1?brick.rgb:k==2?jade.rgb:k==3?steel.rgb:k==4?zinc.rgb:k==5?darkglass.rgb:k==6?worklight.rgb:k==7?coolglass.rgb:k==8?rust.rgb:levels.rgb;
	float q = abs(n.x)>.6 ? pos.z : pos.x;
	vec2 wall = vec2(q,pos.y);
	if(abs(n.y)>.6){wall=pos.xz;}
	float fine=texture(grit_map,wall*.75).r;
	float streak=texture(grit_map,vec2(q*.29,pos.y*.053)).b;
	float age=UV2.y;
	float value=(.83+.21*fine+.10*streak)*mix(.89,1.07,age);
	if(k==1){
		// Bond courses recede gracefully rather than ringing at a distance.
		vec2 brick_uv=wall/vec2(.55,.226);
		brick_uv.x+=step(1.,mod(floor(brick_uv.y),2.))*.5;
		vec2 seam=abs(fract(brick_uv)-.5);
		float mortar=smoothstep(.39,.49,max(seam.x,seam.y))*(1.-smoothstep(.30,.80,max(fwidth(brick_uv.y),fwidth(wall.x/.55))));
		p=mix(p,cement.rgb,mortar*.26);
	}
	if(k==2 || k==4){
		float wave=cos(q*25.18);
		value*=1.+wave*.09*(1.-smoothstep(.6,2.6,fwidth(q)*25.18));
	}
	float stain=(1.-smoothstep(-.5,1.4,pos.y))*(.62+.38*streak);
	if(k==0 || k==1 || k==9) p=mix(p,levels.rgb,stain*.78);
	ALBEDO=p*(k==6||k==7?1.:value);
	METALLIC=k==2||k==3||k==4?.32:0.;
	ROUGHNESS=k==5||k==6||k==7?.25:(k==0||k==1?.76:.53)-stain*.12;
	SPECULAR=.42;
	if(k==6) EMISSION=worklight.rgb*mix(.50,1.15,age);
	if(k==7) EMISSION=coolglass.rgb*mix(.07,.24,age);
}
