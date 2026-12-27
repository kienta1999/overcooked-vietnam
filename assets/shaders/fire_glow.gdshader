shader_type spatial;
// The orange light a fire throws on its counter, painted rather than lit: flat and added on top.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.42, 0.05);

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float seed = MODEL_MATRIX[3].x * 3.7 + MODEL_MATRIX[3].z * 5.3;
	float flicker = 0.88 + 0.12 * sin(TIME * 11.0 + seed) * sin(TIME * 6.3 + seed * 2.0);
	ALBEDO = tint;
	ALPHA = (1.0 - smoothstep(0.15, 1.0, d)) * 0.5 * flicker;
}
