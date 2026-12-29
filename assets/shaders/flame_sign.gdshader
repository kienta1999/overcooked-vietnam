shader_type spatial;
// A round warning sign with a flame on it, facing the camera and drawn over everything. The red
// ring around it closes as the breath gets closer.
render_mode unshaded, cull_disabled, shadows_disabled, depth_test_disabled, depth_draw_never, fog_disabled;

uniform float progress = 0.0;
uniform float beat = 0.0;

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s,
			INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

float flame(vec2 p, float r, float h) {
	float up = clamp(p.y / h, 0.0, 1.0);
	p.x -= sin(p.y * 7.0 - beat * 6.0) * 0.08 * up;
	if (p.y <= 0.0) {
		return length(p) - r;
	}
	return max(abs(p.x) - r * pow(1.0 - up, 0.9) * (1.0 + 0.5 * up), p.y - h);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float d = length(p);
	if (d > 1.0) {
		discard;
	}
	vec3 c = vec3(1.0, 0.93, 0.62);
	if (d > 0.93) {
		c = vec3(0.22, 0.03, 0.02);
	} else if (d > 0.7) {
		float turn = fract(atan(p.x, p.y) / 6.2832);
		c = turn < progress ? vec3(0.93, 0.08, 0.04) : vec3(0.45, 0.2, 0.17);
	}
	vec2 q = p - vec2(0.0, -0.18);
	if (d < 0.7 && flame(q, 0.3, 0.72) < 0.0) {
		c = vec3(0.93, 0.2, 0.03);
		if (flame(q - vec2(0.0, -0.05), 0.2, 0.44) < 0.0) {
			c = vec3(1.0, 0.62, 0.02);
		}
		if (flame(q - vec2(0.0, -0.1), 0.11, 0.22) < 0.0) {
			c = vec3(1.0, 0.95, 0.4);
		}
	}
	ALBEDO = pow(c, vec3(2.2));
}
