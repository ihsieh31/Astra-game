shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	int part=int(UV2.x+0.5);
	vec3 timber=vec3(.294,.202,.129);
	vec3 paint=vec3(.211,.322,.264);
	vec3 steel=vec3(.305,.313,.278);
	vec3 putty=vec3(.421,.391,.289);
	vec3 porcelain=vec3(.690,.683,.544);
	vec3 tile=vec3(.399,.426,.358);
	vec3 brass=vec3(.498,.354,.146);
	vec3 paper=vec3(.658,.594,.430);
	vec3 c=part==0?timber:part==1?paint:part==2?steel:part==3?putty:part==4?porcelain:part==5?tile:part==6?brass:paper;
	vec2 meter=vec2(local.z+local.x*.49,local.y+local.x*.44);
	float broad=texture(grain,meter*4.7+UV2.y*.63).r;
	float grit=texture(grain,meter*25.9).g;
	float rough=part==0?.66:part==1?.50:part==2?.51:part==4?.33:part==5?.68:part==6?.43:.79;
	float metal=part==2?.59:part==6?.67:0.;
	if(part==0 || part==1){
		float fiber=texture(grain,vec2(meter.x*28.,meter.y*2.2)+UV2.y).g;
		c*=.83+.39*fiber;
		// Damp on the lower frame; hands polish the lock-height stiles.
		float use=(1.-smoothstep(.15,.32,abs(local.y-1.14)));
		rough-=.075*use;
		c*=1.-.15*(1.-smoothstep(.17,.39,local.y));
	}
	if(part==4){c=mix(c,vec3(.285,.413,.348),.82*smoothstep(.63,.81,UV.y));}
	if(part==7){
		float rows=cos(UV.x*55.0+.8);
		float stable=1.-smoothstep(.25,1.05,fwidth(UV.x)*55.);
		c*=1.-.13*stable*smoothstep(.55,.92,rows);
	}
	ALBEDO=c*(.84+.24*broad+.04*grit+.07*UV2.y);
	ROUGHNESS=clamp(rough+.12*(broad-.52),.27,.91);METALLIC=metal;SPECULAR=.37;
}
