shader_type spatial;
render_mode depth_prepass_alpha,cull_disabled;
/* Reeded rolled glass. Cross-section bends light from the actual sky and
   practical lamps by changing the surface normal; no duplicated scene copy.
   At distance the ridge normal fades to a uniform rough dielectric. */
uniform sampler2D glass_film : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 face;
void vertex(){p=VERTEX;face=NORMAL;}
void fragment(){
	vec3 n=normalize(face);
	vec3 t=normalize(vec3(n.z,0.,-n.x)+vec3(.0001,0.,0.));
	float u=dot(p,t);
	float phi=u*TAU/.045;
	float resolvable=1.-smoothstep(.004,.024,fwidth(u));
	float reed=sin(phi)*resolvable;
	float rounding=cos(phi)*resolvable;
	float damp_streak=texture(glass_film,vec2(u*.83+p.y*.017,p.y*.12)).b;
	float east=smoothstep(5.75,6.04,p.x)*(1.-smoothstep(2.95,3.5,p.y));
	float sill=exp(-max(0.,p.y-1.37)*6.)*east;
	// Windward panes collect thin vertical runnels interrupted by dry strips;
	// the front and the sheltered instrument door keep the clearer finish.
	float ribbon=smoothstep(.58,.77,damp_streak)*east;
	float reveal=texture(glass_film,vec2(u*1.61,p.y*.047)).g;
	ribbon*=smoothstep(.30,.64,reveal);
	vec3 micro=normalize(n+t*(.145*reed+(reveal-.5)*ribbon*.09));
	vec3 vv=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*micro);
	NORMAL=FRONT_FACING?vv:-vv;
	float grazing=pow(1.-clamp(abs(dot(vv,normalize(VIEW))),0.,1.),2.3);
	float salt=sill*smoothstep(.46,.69,damp_streak);
	vec3 tint=mix(vec3(.19,.29,.27),vec3(.48,.56,.49),grazing*.68+(.5+.5*rounding)*.27);
	ALBEDO=mix(tint,vec3(.53,.58,.51),salt*.24+.07*ribbon);
	ROUGHNESS=.165+.040*(1.-rounding)+grazing*.07+salt*.16+.07*ribbon;
	SPECULAR=.77;METALLIC=0.;
	EMISSION=vec3(.018,.024,.019);
	ALPHA=.26+.26*grazing+resolvable*.057*(1.+rounding)+salt*.11+ribbon*.055;
}
