shader_type spatial;
// Trowelled, spray-exposed marine deck and edge-painted folded steel.
// Use actual world scale for the rake and a tiny sampled aggregate for grain.
uniform vec4 pigment : source_color = vec4(.39,.45,.42,1.);
uniform sampler2D paper : repeat_enable, filter_linear_mipmap;
uniform int kind = 0;
varying vec3 wp;
varying vec3 norm;
void vertex() {
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
 vec3 w=abs(normalize(norm)); w*=w; w*=w; w/=max(.001,w.x+w.y+w.z);
 float grit=dot(w,vec3(texture(paper,wp.zy*.92).r,texture(paper,wp.xz*.92).r,texture(paper,wp.xy*.92).r));
 float broad=texture(paper,wp.xz*.032+wp.y*.07).b;
 float wet=smoothstep(.28,.70,broad*.58+grit*.16+.16+.12*sin(wp.z*2.5+sin(wp.x*.29)));
 if(kind==0){
  ALBEDO=pigment.rgb*(.73+.37*grit+.09*broad)*(1.-.20*wet);
  ROUGHNESS=mix(.73,.30,wet);SPECULAR=.45;
 } else {
  ALBEDO=pigment.rgb*(.87+.20*grit+.045*broad);ROUGHNESS=.46+.16*grit;METALLIC=.27;
 }
}
