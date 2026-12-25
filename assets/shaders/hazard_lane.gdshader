shader_type spatial;
// Danger paint over a lane: a red wash with chevrons that run the way the train or scooter will go.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float along_x = 0.0; // 1 = the lane runs along X, 0 = along Z
uniform float direction = 1.0;
uniform float centre = 0.0;
uniform float half_width = 1.0;
uniform float wash = 0.3;
uniform float arrows = 1.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float along = mix(world.z, world.x, along_x) * direction;
	float across = abs(mix(world.x, world.z, along_x) - centre) / half_width;
	float pulse = 0.72 + 0.28 * sin(TIME * 11.0);
	float phase = fract((along + across * half_width * 0.7) / 1.3 - TIME * 2.2);
	float chevron = step(phase, 0.3) * step(across, 0.66) * arrows;
	float edge = smoothstep(0.8, 0.86, across);
	vec3 c = vec3(1.0, 0.09, 0.04);
	c = mix(c, vec3(1.0, 0.82, 0.05), chevron);
	float a = wash * pulse;
	a = max(a, chevron * 0.88);
	a = max(a, edge * 0.9 * pulse);
	ALBEDO = c;
	ALPHA = a;
}
