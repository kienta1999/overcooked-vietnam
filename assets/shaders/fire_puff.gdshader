shader_type spatial;
// One puff of the ogre's fire: a ragged cartoon disc that faces the camera. COLOR.r is how far
// along the stream it is, COLOR.g sets its own flicker.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque, fog_disabled;

varying float along;
varying float seed;

void vertex() {
	along = COLOR.r;
	seed = COLOR.g * 6.28;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s,
			INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	// later puffs lie over earlier ones
	VERTEX.z += along * 0.3;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float edge = 0.92 + 0.08 * sin(a * 3.0 + seed + TIME * 13.0);
	float d = length(p) / edge;
	if (d > 1.0) {
		discard;
	}
	vec3 rim = mix(vec3(1.0, 0.45, 0.02), vec3(0.65, 0.07, 0.02), along);
	vec3 mid = mix(vec3(1.0, 0.8, 0.08), vec3(1.0, 0.32, 0.03), along);
	vec3 heart = mix(vec3(1.0, 0.98, 0.7), vec3(1.0, 0.72, 0.06), along);
	vec3 c = d > 0.8 ? rim : (d > 0.45 ? mid : heart);
	ALBEDO = pow(c, vec3(2.2));
}
