shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

void fragment() {
	vec2 p = (UV-vec2(0.5))*2.0;
	ALBEDO = vec3(0.045,0.025,0.070);
	ALPHA = (1.0-smoothstep(0.08,1.0,length(p)))*0.68;
}
