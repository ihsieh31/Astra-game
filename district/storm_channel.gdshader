shader_type spatial;
// Opaque concrete, worn casting, and interior. No emissive or painted reflection.
global uniform float harbor_rain_amount;
uniform sampler2D roof_heights : filter_nearest,repeat_disable;
// Authored pigment chips in sRGB. source_color also makes the Forward+ linear
// path interpret the same physical pigment as Compatibility.
uniform vec4 cement_base : source_color = vec4(.325,.337,.321,1.);
uniform vec4 cement_sand : source_color = vec4(.391,.382,.347,1.);
uniform vec4 oxide_gray : source_color = vec4(.242,.261,.257,1.);
uniform vec4 oxide_umber : source_color = vec4(.317,.259,.215,1.);
uniform vec4 recess_oxide : source_color = vec4(.132,.148,.144,1.);
uniform vec4 rubbed_iron : source_color = vec4(.390,.402,.383,1.);
uniform vec4 sump_gray : source_color = vec4(.161,.168,.164,1.);
uniform vec4 sump_silt : source_color = vec4(.219,.211,.187,1.);
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float h(vec2 t){vec3 a=fract(t.xyx*vec3(.1031,.1030,.0973));a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
float stone(vec2 t){
	vec2 i=floor(t),f=fract(t);f=f*f*(3.-2.*f);
	return mix(mix(h(i),h(i+vec2(1.,0.)),f.x),mix(h(i+vec2(0.,1.)),h(i+1.),f.x),f.y);
}
void fragment(){
	float grain=stone(p.xz*18.)-.5;
	float areas=stone(p.xz*vec2(2.6,.82));
	float footprint=max(fwidth(p.x),fwidth(p.z));
	float fine=(stone((p.xz+p.y*.11)*119.)-.5)*(1.-smoothstep(.003,.020,footprint));
	float sky=1.-smoothstep(1.54,1.88,texture(roof_heights,(p.xz-vec2(-48.,-152.))/vec2(144.,204.)).r*20.);
	float rain=harbor_rain_amount*sky;
	float invert=clamp(-p.y/.020,0.,1.);
	float pooled=smoothstep(.23,.80,invert+.15*(areas-.5)+.06*grain);
	float film=rain*(.24+.63*pooled+.11*areas);
	AO=1.;METALLIC=0.;
	if(UV.x<.5){
		vec3 mineral=mix(cement_base.rgb,cement_sand.rgb,areas);
		ALBEDO=mineral*(1.+grain*.21+fine*.18)*(1.-.34*film);
		ROUGHNESS=mix(.86+grain*.09,.28+areas*.12,film);SPECULAR=mix(.29,.43,film);
		AO=.96-UV.y*.105;
	}else if(UV.x<1.5){
		vec3 aged=mix(oxide_gray.rgb,oxide_umber.rgb,smoothstep(.42,.80,areas+grain*.20));
		// The dark graphite/rust skin is porous oxide. Only actual rolled rib
		// shoulders get a partly exposed metal response; the whole cast is not a mirror.
		float burnish=UV.y*UV.y;
		// The shoulders rub bright while the lower flanks retain matte black oxide
		// and fine silt. This follows the actual recessed vertical metal faces,
		// not a projected stripe; it survives a change of view and light.
		float flank=1.-smoothstep(.10,.31,UV.y);
		float below=1.-smoothstep(-.023,.0005,p.y);
		float deposit=flank*(.28+.66*below);
		vec3 face=mix(aged,rubbed_iron.rgb,UV.y*.73);
		ALBEDO=mix(face,recess_oxide.rgb,deposit)*(1.-film*.17+fine*.09);
		METALLIC=mix(.035+.42*burnish,.015,deposit);ROUGHNESS=mix(.84-.19*UV.y,.49-.12*UV.y,film);
		SPECULAR=.37;AO=1.-.23*flank*below;
	}else{
		vec3 damp=mix(sump_gray.rgb,sump_silt.rgb,areas);
		ALBEDO=damp*(1.+grain*.23-.30*rain);ROUGHNESS=.89-.20*rain;SPECULAR=.23;
		AO=mix(.88,.66,smoothstep(.025,.15,-p.y));
	}
}
