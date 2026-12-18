shader_type spatial;
/* Coordinates in metres on the recording house. Linear data, not colour maps.
   The landing sheds water towards a slotted drain; neither its covered
   gallery nor the soffit acquires the same standing film as the apron. */
uniform sampler2D surface_atlas : repeat_enable, filter_linear_mipmap;
uniform sampler2D aggregate : repeat_enable, filter_linear_mipmap;
uniform vec4 pigment : source_color = vec4(.52,.50,.44,1.);
uniform int surface_kind = 0;
// Residual water on landing only; independent of ground staining.
uniform float retained_water : hint_range(0.,1.) = 1.;
varying vec3 p;
varying vec3 face;
void vertex(){ p=VERTEX; face=NORMAL; }

float canopy_edge(vec2 xz){
	// Footprint of the gallery, including its entrance overhang.
	vec2 q=abs(xz-vec2(.28,-.22))-vec2(6.27,4.99);
	return length(max(q,vec2(0.)))+min(max(q.x,q.y),0.);
}
void fragment(){
	vec3 n=normalize(face);
	vec3 an=abs(n);
	bool horizontal=an.y>.68;
	vec3 u=horizontal || an.z>an.x?vec3(1.,0.,0.):vec3(0.,0.,1.);
	vec3 v=horizontal?vec3(0.,0.,1.):vec3(0.,1.,0.);
	vec2 uv=vec2(dot(p,u),dot(p,v));
	vec3 macro=texture(surface_atlas,uv*.27+vec2(.18,.57)).rgb;
	vec3 grain=texture(surface_atlas,uv*.92).rgb;
	vec4 chips=texture(aggregate,uv/0.72).rgba;
	float aw=max(fwidth(uv.x),fwidth(uv.y));
	float cavity=max(0.,(chips.a-.12)*1.16);
	float skirt=1.-smoothstep(-.02,.67,p.y+.13*(macro.b-.5));
	float edge=canopy_edge(p.xz);
	float jet=smoothstep(-.17,.76,edge+(macro.b-.5)*.28);
	float sky=max(jet,smoothstep(3.65,4.56,p.y));
	// Remnant wash below outside sills; salt/eave streaks fall vertically.
	float trace=texture(surface_atlas,vec2(uv.x*1.08+p.y*.012,uv.y*.11)).b;
	float wash=smoothstep(.50,.76,trace);
	float damp=clamp(sky*(.13+.49*skirt+.25*wash)+.06*skirt,0.,1.);
	float refl=.4;
	float rough=.81;
	vec2 slope=(chips.rg-.5)*.60;
	vec3 c=pigment.rgb*(.88+.13*macro.b+.08*grain.g+.27*(chips.b-.5));
	c*=1.-.30*cavity;
	if(surface_kind==0 && !horizontal){
		float cy=uv.y/.243;
		float row=floor(cy);
		// Separate board ends, not continuous lines around every wall.
		float phase=fract(row*.381966+.21);
		float xseam=abs(fract(uv.x/4.15+phase+.5)-.5)*4.15;
		float yseam=abs(fract(cy+.5)-.5)*.243;
		float seam=(1.-smoothstep(.001,.006+aw*.58,min(xseam,yseam)))/(1.+aw*55.);
		vec2 d=(fract(uv/vec2(1.38,.972)+vec2(.14,.31))-.5)*vec2(1.38,.972);
		float radius=length(d);
		float tie=(1.-smoothstep(.012,.023+aw*.5,radius))/(1.+aw*39.);
		float lip=(1.-smoothstep(.002,.007+aw*.55,abs(radius-.023)))/(1.+aw*41.);
		// Long spruce boards leave a faint raised summerwood grain. Vary
		// grain curvature and phase per shutter; fade before subpixel aliasing.
		float wood_angle=TAU*(uv.y*56.+phase+macro.b*.77+.28*sin(uv.x*2.7+phase*6.));
		float wood=sin(wood_angle)*(1.-smoothstep(.002,.011,aw));
		float drip=(1.-smoothstep(.003,.020+aw,abs(d.x+.005*sin(d.y*22.))))*
			smoothstep(-.28,-.07,d.y)*(1.-smoothstep(-.035,0.,d.y))*sky;
		c*=.87+.16*grain.g+.06*phase-.14*seam-.45*tie+.11*lip-.13*drip+.024*wood;
		// Moisture creep beneath the two exposed window sills, separate from
		// the clean chart-room face behind the window.
		float outward=max(smoothstep(5.97,6.22,p.x)*max(0.,n.x),
			smoothstep(2.98,3.18,p.z)*max(0.,n.z)*smoothstep(2.8,3.3,p.x));
		float drip_end=exp(-max(0.,1.25-p.y)*mix(2.,5.,grain.b));
		float sill_wash=outward*step(p.y,1.29)*drip_end*(.23+.77*wash);
		damp+=sill_wash*.58;
		slope.y+=.024*wood;
		slope.y+=(grain.g-.5)*.14;
		damp+=.16*drip;
		rough=.84-.19*damp;
	} else if(surface_kind==2){
		// Flat, pressure-trowelled landing. Pockets of runoff collect in
		// low patches and expansion cuts; the sheltered floor stays satin.
		float runoff=texture(surface_atlas,p.xz*vec2(.38,.085)+vec2(.52,.24)).b;
		float cut=abs(fract((p.x+5.54)/3.83+.5)-.5)*3.83;
		float wet_cut=(1.-smoothstep(.02,.16+macro.g*.16,cut))*smoothstep(4.1,4.7,p.z);
		float pool=smoothstep(.37,.61,.68*runoff+.32*macro.b);
		float drain=(1.-smoothstep(.10,.60,abs(p.z-3.73)))*
			(1.-smoothstep(2.42,2.89,abs(p.x-1.5)));
		float film=clamp(jet*(.39+.38*pool+.14*wet_cut)+.49*drain,0.,1.)*max(0.,n.y)*retained_water;
		damp=mix(damp,.03+.94*film,max(0.,n.y));
		rough=mix(.77+.10*grain.r,.15+.10*macro.b,film);
		refl=mix(.38,.57,film);
		c=mix(c,c*vec3(.84,.91,.91),film);
		slope*=mix(.71,.10,film);
	} else if(surface_kind==1){
		// Low-chrome painted steel: thin coating survives in shelter;
		// only damaged patches expose dark copper/oxide.
		float loss=smoothstep(.61,.81,.44*macro.b+.40*grain.r+.16*chips.b);
		c=mix(pigment.rgb*(.91+.13*macro.g),pigment.rgb*vec3(1.58,.73,.45),loss*.68);
		rough=.29+.16*grain.r+.32*loss;
		refl=.58;slope*=.25;damp*=.36;
	}
	if(n.y<-.68){ damp=.04;rough=.88; }
	c=mix(c,c*vec3(.59,.68,.68),clamp(damp,0.,1.));
	vec3 gradient=u*slope.x+v*slope.y;
	vec3 bumped=normalize(n-gradient+n*dot(gradient,n));
	NORMAL=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*bumped);
	ALBEDO=c;ROUGHNESS=clamp(rough,.12,.96);METALLIC=surface_kind==1?.20:0.;SPECULAR=refl;
}
