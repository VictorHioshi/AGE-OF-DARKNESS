shader_type canvas_item;
render_mode unshaded;

// Preserve the hand-painted fortress. Only its playable terrace is resurfaced.
// Perspective-correct coordinates keep irregular flagstones aligned to the floor.
vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5453);
}

void fragment() {
	vec2 px = UV * vec2(1672.0,941.0);
	float s = (px.y - 259.0) / 391.0;
	float width = mix(512.0,810.0,s);
	float xx = (px.x - 840.0) / width + 0.5;
	vec4 original = texture(TEXTURE,UV);
	COLOR = original;
	if (s >= 0.0 && s <= 1.0 && xx >= 0.0 && xx <= 1.0) {
		float z = s*512.0/(810.0-s*298.0);
		vec2 p = vec2(xx*11.5,z*12.5);
		// Slightly distorted Voronoi: unequal, non-orthogonal stone joints.
		p += vec2(sin(p.y*1.65+p.x*0.7),sin(p.x*1.55-p.y*0.9))*0.14;
		vec2 cell = floor(p);
		vec2 local = fract(p);
		float d1 = 10.0;
		float d2 = 10.0;
		vec2 stone = vec2(0.0);
		vec2 off = vec2(0.0);
		for (int j=-1;j<=1;j++) {
			for (int i=-1;i<=1;i++) {
				vec2 neighbor = vec2(float(i),float(j));
				vec2 seed = hash2(cell+neighbor);
				vec2 delta = neighbor+mix(vec2(0.15),vec2(0.85),seed)-local;
				float d = dot(delta,delta);
				if (d < d1) { d2=d1; d1=d; stone=seed; off=delta; }
				else { d2=min(d2,d); }
			}
		}
		// Original painted slate texture, sampled entirely inside a single stone.
		vec2 sample_px = vec2(656.0,350.0)+clamp(off,-0.8,0.8)*vec2(17.0,13.0);
		vec3 grain = texture(TEXTURE,sample_px/vec2(1672.0,941.0)).rgb;
		vec3 slate = mix(vec3(0.255,0.235,0.31),grain,0.55);
		slate *= mix(0.86,1.12,stone.x);
		float joint = smoothstep(0.012,0.065,d2-d1);
		slate *= mix(0.66,1.0,joint);
		// Soft moonlight and warm edge illumination, with no checkerboard contrast.
		float edge = pow(abs(xx-0.5)*2.0,5.0);
		slate += vec3(0.12,0.045,0.036)*edge;
		slate *= 0.94+0.12*sin(z*3.14159);
		// Keep the original golden lunar seal, but not its surrounding paving.
		float gold = smoothstep(0.06,0.18,original.r-original.b) * smoothstep(0.36,0.62,original.r);
		float emblem = 1.0-smoothstep(0.09,0.15,length((px-vec2(840.0,407.0))/vec2(810.0,650.0)));
		slate = mix(slate,original.rgb,gold*emblem*0.80);
		COLOR=vec4(slate,1.0);
	}
}
