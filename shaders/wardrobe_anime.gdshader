shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

// A single inexpensive lighting pass for vertex-painted character tailoring.
// The fitted geometry supplies true normals; no screen buffers, extra passes,
// or per-character lights are needed in the battle renderer.
uniform float gem : hint_range(0.0,1.0) = 0.0;

void fragment() {
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) { n = -n; }
	vec3 v = normalize(VIEW);
	vec3 l = normalize(vec3(-0.50,0.75,0.65));
	float ndl = dot(n,l);
	float mid = smoothstep(-0.18,-0.02,ndl);
	float key = smoothstep(0.38,0.46,ndl);
	vec3 ink = vec3(0.30,0.32,0.46);
	vec3 pigment = mix(ink,vec3(0.76,0.78,0.88),mid);
	pigment = mix(pigment,vec3(1.05,1.00,0.93),key);
	float edge = 1.0-smoothstep(0.14,0.35,abs(dot(n,v)));
	float sheen = pow(max(0.0,dot(n,normalize(l+v))),18.0);
	float rim = pow(1.0-max(0.,dot(n,v)),3.0)*smoothstep(0.,0.75,dot(n,vec3(0.72,0.50,-0.3)));
	vec3 base = COLOR.rgb * pigment * (1.0-0.24*edge);
	base += COLOR.rgb * (0.20*sheen + 0.10*rim);
	ALBEDO = mix(base,COLOR.rgb * (0.90+0.18*key),gem*0.70);
}
