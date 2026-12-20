shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

// Material aditivo para efectos: destellos, arcos de carga y auras.

uniform vec4 tint : source_color = vec4(1.0, 0.5, 0.6, 1.0);
uniform float intensity : hint_range(0.0, 8.0) = 1.0;

void fragment() {
	ALBEDO = tint.rgb * intensity;
	ALPHA = tint.a;
}
