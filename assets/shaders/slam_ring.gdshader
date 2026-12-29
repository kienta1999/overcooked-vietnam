shader_type spatial;
// The ring where the fist will land: a thick red edge with a pale lip, turning dashes, and a red
// fill that reaches the edge when it does.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform float progress = 0.0;
uniform float beat = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	if (d > 1.0) {
		discard;
	}
	float pulse = 0.5 + 0.5 * sin(beat * 9.0);
	vec3 c = vec3(0.93, 0.08, 0.05);
	float a = 0.2 + 0.08 * pulse;
	if (d < progress) {
		a = 0.46;
		if (d > progress - 0.07) {
			c = vec3(1.0, 0.45, 0.1);
			a = 0.85;
		}
	}
	float dash = step(0.45, fract((atan(p.y, p.x) / 6.2832) * 14.0 + beat * 0.35));
	if (d > 0.72 && d < 0.8) {
		c = mix(c, vec3(1.0, 0.9, 0.6), dash);
		a = max(a, dash * 0.9);
	}
	if (d > 0.82) {
		c = mix(vec3(0.82, 0.02, 0.02), vec3(1.0, 0.2, 0.08), pulse);
		a = 0.95;
	}
	if (d > 0.945) {
		c = vec3(1.0, 0.93, 0.75);
		a = 1.0;
	}
	ALBEDO = pow(c, vec3(2.2));
	ALPHA = a;
}
