shader_type canvas_item;
render_mode unshaded;

// The approved painting has seven horizontal courses. Reproject its painted stone
// into eight tactical rows instead of replacing the illustrated board with boxes.
void fragment() {
	vec2 uv = UV;
	float fy = 259.0 / 941.0;
	float ny = 581.0 / 941.0;
	float fw = 512.0 / 1672.0;
	float nw = 744.0 / 1672.0;
	float s = clamp((uv.y-fy)/(ny-fy),0.0,1.0);
	float width = mix(fw,nw,s);
	float center = mix(846.0,840.0,s)/1672.0;
	float x = (uv.x-center)/width+0.5;
	if (uv.y>fy && uv.y<ny && x>0.0 && x<1.0) {
		float t = s*fw/(nw-s*(nw-fw));
		float row = min(floor(t*8.0),7.0);
		float local = fract(t*8.0);
		int src = int(max(row-1.0,0.0));
		float bounds[8] = float[8](259.0,295.0,331.0,372.0,414.0,463.0,518.0,581.0);
		float source_y = mix(bounds[src],bounds[src+1],local)/941.0;
		float ss = (source_y-fy)/(ny-fy);
		float source_center = mix(846.0,840.0,ss)/1672.0;
		float source_width = mix(fw,nw,ss);
		float source_x = x;
		if (row == 0.0) {
			source_x = mod(x+0.125,1.0);
		}
		vec4 paint = texture(TEXTURE,vec2(source_center+(source_x-0.5)*source_width,source_y));
		COLOR = paint;
	} else {
		COLOR = texture(TEXTURE,UV);
	}
}
