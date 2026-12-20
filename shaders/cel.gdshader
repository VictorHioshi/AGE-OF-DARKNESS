shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// Sombreado cel de dos/tres tonos con contorno de luz selectivo.
// Inspirado en las sombras diseñadas de la ilustración anime: los saltos de
// tono son nítidos y el color de sombra se elige, no se calcula.

uniform vec3 albedo : source_color = vec3(0.8, 0.8, 0.85);
uniform vec3 shadow_tint : source_color = vec3(0.42, 0.38, 0.58);
uniform float shadow_threshold : hint_range(0.0, 1.0) = 0.32;
uniform float mid_threshold : hint_range(0.0, 1.0) = 0.12;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.25;
uniform vec3 rim_color : source_color = vec3(1.0, 0.95, 0.9);
uniform float emission_strength : hint_range(0.0, 4.0) = 0.0;

void fragment() {
	ALBEDO = albedo;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = rim_color * fres * rim_strength + albedo * emission_strength;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float ramp = 0.42;
	if (ndl > shadow_threshold + mid_threshold) {
		ramp = 1.0;
	} else if (ndl > shadow_threshold) {
		ramp = 0.72;
	}
	vec3 lit = albedo * mix(shadow_tint, vec3(1.12, 1.08, 1.15), ramp);
	DIFFUSE_LIGHT += lit * LIGHT_COLOR * ATTENUATION * ramp;
}
