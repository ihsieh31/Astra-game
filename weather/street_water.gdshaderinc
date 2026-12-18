// Shared by the asphalt fragments and the sparse impact vertices.
// World metres, including the same utility repairs, crown and wheel paths.
float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * .1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+1.),f.x),f.y);
}

float repair_boundary(vec2 p, float tooth, float feed) {
	float bay = floor((p.y+7.5)/16.5);
	float longitudinal = mod(p.y+7.5,16.5)-8.25;
	float key = hash21(vec2(bay,17.7));
	float flank = mix(-1.,1.,step(.63,hash21(vec2(bay,3.4))));
	float cx = flank * mix(1.7,3.1,key);
	vec2 d = abs(vec2(p.x-cx,longitudinal))
		-vec2(.39+.31*key,2.45+key*2.5);
	float boundary = max(d.x,d.y) + (tooth-.5)*.065 + (feed-.5)*.028;
	return boundary;
}

float street_pool(vec2 p, float lay, float tooth, float patch, float rain) {
	float wheels = 1.-smoothstep(.11,.49,abs(abs(p.x)-2.05-.12*(tooth-.5)));
	float gutter = smoothstep(3.75,5.4,abs(p.x));
	float depression = lay*.61 + tooth*.25 + wheels*.13 + gutter*.13 - patch*.11;
	// As the water table falls, the shallow margins disappear first.
	float level = .80 - .33 * rain;
	return smoothstep(level-.11,level+.06,depression) * smoothstep(.02,.46,rain);
}
