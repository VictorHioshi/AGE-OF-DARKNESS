shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform vec4 dye : source_color = vec4(1.0);
uniform sampler2D painted : source_color, filter_linear_mipmap, hint_default_white;
uniform float metallicity : hint_range(0.0,1.0) = 0.0;
void fragment() {
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) { n = -n; }
	vec3 l = normalize(vec3(-0.50,0.75,0.65));
	vec3 v = normalize(VIEW);
	float d = dot(n,l);
	float mid = smoothstep(-0.21,-0.04,d);
	float key = smoothstep(0.33,0.43,d);
	vec3 lit = mix(vec3(0.32,0.35,0.48),vec3(0.76,0.80,0.91),mid);
	lit = mix(lit,vec3(1.06,1.02,0.96),key);
	vec3 base = texture(painted,UV).rgb*dye.rgb;
	float shine = pow(max(0.0,dot(n,normalize(l+v))),16.0);
	float contour = 1.0-smoothstep(0.10,0.30,abs(dot(n,v)));
	ALBEDO = base*lit*(1.0-contour*.22) + base*shine*(.06+metallicity*.34);
}
