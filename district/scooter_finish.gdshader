shader_type spatial;
// One opaque pass. UV2.x labels the part's physical finish, not a separate
// draw. Etched ribs, stitching and tread filter out at grazing distance.
uniform vec4 lacquer : source_color = vec4(.21,.53,.56,1.);
uniform vec4 ivory : source_color = vec4(.78,.73,.57,1.);
uniform vec4 iron : source_color = vec4(.26,.29,.29,1.);
uniform vec4 bright : source_color = vec4(.62,.65,.61,1.);
uniform vec4 rubber : source_color = vec4(.14,.145,.14,1.);
uniform vec4 saddle : source_color = vec4(.25,.19,.15,1.);
uniform vec4 amber : source_color = vec4(.95,.54,.14,1.);
uniform vec4 ruby : source_color = vec4(.65,.13,.075,1.);
uniform vec4 head : source_color = vec4(.72,.78,.69,1.);
uniform vec4 mirror_glass : source_color = vec4(.43,.55,.58,1.);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
	int k=int(UV2.x+.5);
	vec3 col=k==0?lacquer.rgb:k==1?ivory.rgb:k==2?iron.rgb:k==3?bright.rgb:k==4?rubber.rgb:k==5?saddle.rgb:k==6?amber.rgb:k==7?ruby.rgb:k==8?head.rgb:mirror_glass.rgb;
	float rough=k==0?.33:k==1?.44:k==2?.63:k==3?.34:k==4?.84:k==5?.70:k==9?.15:.235;
	float metal=k==0?.28:k==2?.48:k==3?.72:k==9?.77:0.;
	vec2 projection=vec2(local.z+local.x*.34,local.y+local.x*.47);
	float dirt=texture(grain,projection*1.8).r;
	float detail=texture(grain,projection*16.).g;
	float salt=(1.-smoothstep(.18,.68,local.y))*(.3+.7*dirt);
	if(k==0||k==1||k==2||k==3) {
		col*=.89+.16*dirt;
		col=mix(col,iron.rgb, (.13*salt+.035*smoothstep(.65,.88,detail))*(k==3?.55:1.));
		rough+=.13*salt+.068*(detail-.5);
	}
	if(k==4) {
		// Circumferential tyre UV, sliced chevron sipes on rolling band only.
		float phase=(UV.x*43.+abs(UV.y-.5)*1.8);
		float notch=(1.-smoothstep(.05,.23,abs(fract(phase)-.5)))*(1.-smoothstep(.12,.55,fwidth(phase)));
		float band=smoothstep(.18,.33,UV.y)*(1.-smoothstep(.68,.82,UV.y))*UV2.y;
		col*=.81+.16*dirt+.10*detail-.44*notch*band;
		rough-=.06*band*(1.-notch);
	}
	if(k==5) {
		col*=.85+.19*detail+.09*dirt;
		rough+=.095*(detail-.5);
	}
	if(k==6||k==7||k==8) {
		float f=UV.x*25.;
		float flute=cos(f*6.283185)*(1.-smoothstep(.15,.55,fwidth(f)));
		col*=.83+.14*flute;
		rough+=.055*(1.-flute);
		// Parked bike: prisms catch the sky/light, not self-lit running lamps.
	}
	ALBEDO=col; ROUGHNESS=clamp(rough,.1,.95); METALLIC=metal; SPECULAR=.43;
}
