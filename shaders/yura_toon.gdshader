shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

// A consistent anime lighting rig on vertex-painted mesh, including WebGL 2.
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 light_dir = normalize((VIEW_MATRIX * vec4(-0.42, 0.77, 0.48, 0.0)).xyz);
	float diffuse = dot(n, light_dir);
	float band = 0.78 + 0.13 * smoothstep(-0.25, -0.04, diffuse) + 0.15 * smoothstep(0.37, 0.43, diffuse);
	vec3 tint = mix(vec3(0.82,0.83,1.03),vec3(1.04,1.00,0.96),smoothstep(-0.2,0.4,diffuse));
	float edge = smoothstep(0.09,0.26,abs(dot(n,normalize(VIEW))));
	ALBEDO = COLOR.rgb * band * tint * mix(0.83,1.0,edge);
}
