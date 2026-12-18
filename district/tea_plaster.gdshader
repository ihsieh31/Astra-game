shader_type spatial;

// Brushed mineral render over the upper tea house: rain weeps down fine
// channels, leaving dry lime and embedded sand rather than a tiled decal.
uniform vec4 tint : source_color = vec4(.50,.42,.34,1.);
varying vec3 world;
varying vec3 face;
float hash21(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 c=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(c),hash21(c+vec2(1.,0.)),f.x),
		mix(hash21(c+vec2(0.,1.)),hash21(c+vec2(1.)),f.x),f.y);
}
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment() {
	vec3 n=abs(normalize(face));
	vec2 p=n.y>max(n.x,n.z) ? world.xz : (n.x>n.z ? world.zy : world.xy);
	float pitch=max(fwidth(p.x),fwidth(p.y));
	float grain_fade=1.-smoothstep(.004,.028,pitch);
	float grit=(hash21(floor(p*122.))-.5)*grain_fade;
	float render_pass=noise2(p*vec2(.56,.89));
	float ridge=noise2(p*vec2(4.9,16.));
	float brush=noise2(p*vec2(29.,12.));
	float runoff=smoothstep(.48,.83,noise2(p*vec2(5.4,.67))+.19*render_pass);
	float salt=smoothstep(.56,.76,render_pass+.14*ridge)*(1.-runoff*.65);
	vec3 mix_color=tint.rgb * (.84+.32*render_pass+.07*ridge+.12*grit);
	mix_color=mix(mix_color,tint.rgb*vec3(.76,.80,.75),runoff*.54);
	ALBEDO=mix(mix_color,tint.rgb*vec3(1.15,1.13,1.055),salt*.56);
	ROUGHNESS=clamp(.88+.055*brush-.23*runoff,.56,.97);
	SPECULAR=.19+.09*runoff;
	NORMAL_MAP=vec3(.5+(ridge-.5)*.046+(brush-.5)*.10*grain_fade,.5+grit*.064,1.);
	NORMAL_MAP_DEPTH=.37;
}
