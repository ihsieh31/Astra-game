shader_type canvas_item;
render_mode unshaded;

// Keep text against a dark midline without hiding the silhouette of the
// harbor on either side. The world remains a live, paused camera, not a card.
void fragment() {
	vec2 delta = abs(UV - vec2(0.5));
	float reading_field = 1.0 - smoothstep(0.16, 0.38, delta.x);
	float edges = smoothstep(0.30, 0.52, length(delta * vec2(0.75, 1.0)));
	vec3 tint = mix(vec3(0.042, 0.072, 0.085), vec3(0.014, 0.028, 0.037), clamp(reading_field + 0.3 * edges, 0.0, 1.0));
	COLOR = vec4(tint, 0.71 + 0.16 * reading_field + 0.08 * edges);
}
