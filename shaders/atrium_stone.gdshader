shader_type spatial;
render_mode cull_back;
uniform vec4 stone_color : source_color = vec4(0.15, 0.19, 0.25, 1.0);

void fragment() {
	// Analytic stone veining, no external textures or renderer-specific buffers.
	vec2 p = UV;
	float swirls = sin(p.x * 15.0 + sin(p.y * 7.0) * 2.2 + p.y * 9.0);
	float veins = pow(1.0 - abs(swirls), 18.0);
	float grain = sin(p.x * 85.0 + sin(p.y * 95.0)) * sin(p.y * 78.0);
	float edge = min(min(p.x, 1.0 - p.x), min(p.y, 1.0 - p.y));
	float border = 1.0 - smoothstep(0.01, 0.035, edge);
	ALBEDO = stone_color.rgb * (0.96 + 0.045 * swirls + 0.018 * grain + 0.08 * veins + border * 0.15);
	ROUGHNESS = 0.83;
	METALLIC = 0.08;
	EMISSION = stone_color.rgb * 0.14;
}
