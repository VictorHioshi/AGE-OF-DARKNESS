shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, depth_draw_opaque;

// Contorno selectivo por casco invertido: solo las piezas de silueta lo llevan.

uniform vec4 outline_color : source_color = vec4(0.05, 0.04, 0.09, 1.0);
uniform float outline_width : hint_range(0.0, 0.08) = 0.012;

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
