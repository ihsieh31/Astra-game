// glTF stores vertex paint in linear space. Compatibility's lighting path
// expects sRGB. This material is installed only for that renderer.
shader_type spatial;
uniform float roughness : hint_range(0.0, 1.0) = 0.69;
void fragment() {
	vec3 c = max(COLOR.rgb, vec3(0.0));
	vec3 rgb = mix(12.92*c, 1.055*pow(c,vec3(1.0/2.4))-.055, step(vec3(.0031308),c));
	ALBEDO = rgb;
	ROUGHNESS = roughness;
}
