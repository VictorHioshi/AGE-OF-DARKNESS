shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(.8,.3,.9,1.);
uniform float phase = 0.;
float hash(vec2 p) {return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p) {
	vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
	float edge=pow(max(0.,1.-abs(UV.y*2.-1.)),1.05);
	float taper=pow(max(0.,sin(UV.x*3.14159)),.55);
	float fire=noise(vec2(UV.x*18.-phase*5.,UV.y*5.+phase*3.));
	float core=pow(edge,4.)*(.65+.35*fire);
	ALBEDO=tint.rgb*(1.7+fire*2.0)+vec3(core*.7);
	float crest=.78+.22*sin(UV.x*31.0-phase*12.0+fire*3.0);
	ALPHA=edge*taper*crest*(1.-smoothstep(.55,1.,phase));
}
