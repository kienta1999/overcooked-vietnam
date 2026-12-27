shader_type spatial;
// A blob of extinguisher foam: white on top, pale blue underneath, the same by day and in the dark.
render_mode unshaded, blend_mix, cull_back, shadows_disabled, depth_draw_opaque, fog_disabled, skip_vertex_transform;

uniform vec3 lit : source_color = vec3(0.98, 0.99, 1.0);
uniform vec3 shade : source_color = vec3(0.6, 0.74, 0.86);
// drawn this much nearer, so the foam lands on the flames instead of vanishing inside them
uniform float toward_camera = 0.55;

varying float up;
varying float fade;

void vertex() {
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	fade = COLOR.a;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// along the line of sight, so it stays where it was on screen
	VERTEX *= 1.0 - toward_camera / length(VERTEX);
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	ALBEDO = mix(shade, lit, smoothstep(-0.25, 0.35, up));
	ALPHA = fade;
}
