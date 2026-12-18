shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float drift = 0.0;
varying vec2 coord;
void vertex() {
	coord=UV;
	float h=1.0-UV.y;
	VERTEX.x+=h*h*(0.045*sin(TIME*1.45+h*8.0+drift)+0.022*cos(TIME*2.3-h*9.0));
}
void fragment() {
	float h=1.0-coord.y;
	float thread=coord.x-0.5-0.12*sin(h*13.0-TIME*2.3+drift);
	float edge=1.0-smoothstep(0.025,0.13+0.16*h,abs(thread));
	float lift=smoothstep(0.0,0.22,h)*(1.0-smoothstep(0.47,1.0,h));
	float wisps=0.52+0.36*cos(h*15.0-TIME*3.5+drift);
	ALBEDO=vec3(0.79,0.83,0.78);ALPHA=edge*lift*wisps*0.30;
}
