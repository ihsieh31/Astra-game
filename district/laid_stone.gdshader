shader_type spatial;

// Measured slate courses and a separate, coarse cut curb finish. Wetness
// responds to the real roof atlas, not to the position of the camera.
global uniform float harbor_rain_amount;
uniform sampler2D roof_heights : filter_nearest, repeat_disable;
uniform vec4 pigment : source_color;
uniform bool curb = false;
varying vec3 world;
varying vec3 axis;

float hash21(vec2 p) {
	vec3 a=fract(vec3(p.xyx)*.1031);
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise2(vec2 p) {
	vec2 a=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(a),hash21(a+vec2(1,0)),f.x),mix(hash21(a+vec2(0,1)),hash21(a+1.),f.x),f.y);
}
float open_sky(vec2 p) {
	vec2 at=(p-vec2(-48.,-152.))/vec2(144.,204.);
	float covered=step(0.,min(at.x,at.y))*step(max(at.x,at.y),1.);
	float height=texture(roof_heights,at).r*20.;
	return 1.-covered*smoothstep(1.54,1.88,height);
}
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment() {
	vec3 n=abs(normalize(axis));
	vec2 g=vec2(abs(world.x)-5.64,world.z);
	vec2 f=vec2(max(fwidth(g.x),.001),max(fwidth(g.y),.001));
	float footprint=max(f.x,f.y);
	vec2 pitch=curb ? vec2(.94,1.08) : vec2(.47,.76);
	float course=floor(g.x/pitch.x);
	vec2 slot=vec2(g.x,g.y+mod(course,2.)*.38)/pitch;
	vec2 id=floor(slot);
	vec2 q=fract(slot);
	vec2 edge=min(q,1.-q)*pitch;
	float personality=hash21(id+vec2(7.6,2.7));
	float patch=noise2(g*.41);
	float chips=noise2(world.xz*13.4);
	float joint_width=.0034+.0023*personality+.0045*chips;
	float lengthwise=smoothstep(joint_width-f.y*.55,joint_width+f.y*.55,edge.y);
	float crosswise=curb ? 1. : smoothstep(joint_width-f.x*.55,joint_width+f.x*.55,edge.x);
	float coverage=mix(.944,lengthwise*crosswise,1.-smoothstep(.07,.31,footprint));
	float mineral=noise2(g*vec2(12.5,4.1));
	float grit=(hash21(floor(g*148.))-.5)*(1.-smoothstep(.003,.026,footprint));
	float sky=open_sky(world.xz)*.76+open_sky(world.xz+vec2(.20,-.09))*.24;
	float runoff=1.-smoothstep(.12,.65,abs(g.x+.035));
	float wet=harbor_rain_amount*clamp(sky*(.73+.26*patch)+runoff*.19,0.,1.);
	float patch_tone=.89+.21*personality+.13*(patch-.5)+.15*(mineral-.5)+.13*grit;
	vec3 stone=pigment.rgb*patch_tone*mix(vec3(.95,.96,.96),vec3(1.06,1.031,.92),personality);
	stone*=1.-wet*(.27+.11*mineral);
	float mortar_v=(.70+.11*chips)*(1.-wet*.20);
	ALBEDO=mix(pigment.rgb*mortar_v,stone,coverage);
	// Sheltered stone sees less of the sky. Keep direct lantern light in
	// the joints, and let the outer edge pick up the actual rain film.
	AO=mix(.71,1.,coverage) * mix(.63,1.,sky);
	ROUGHNESS=mix(.96,mix(.89+.06*mineral,.34+.20*mineral,wet),coverage);
	SPECULAR=mix(.20,.38,wet)*(.8+.2*coverage);
	// Only close stones receive a normal perturbation: preserve grazing
	// silhouettes and eliminate pulsing lines when viewing the street length.
	float fade=1.-smoothstep(.008,.068,footprint);
	float bevel=1.-smoothstep(.007,.044,min(edge.y,curb?1.:edge.x));
	vec2 relief=(vec2((mineral-.5)*.066,(chips-.5)*.068)+grit*.05)*fade;
	relief.y+=sign(.5-q.y)*bevel*.052*fade*n.y;
	NORMAL_MAP=vec3(.5+relief,1.);
	NORMAL_MAP_DEPTH=.48;
}
