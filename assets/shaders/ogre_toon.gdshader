shader_type spatial;
// world_toon.gdshader for Chằn Tinh: UV.y = 1 marks his skin, which reddens as the courses go.
// A little of his own colour is added back and the rim is stronger, so he reads at night and in a
// blackout.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform float flush_amount = 0.0;
uniform float fill = 0.10;
uniform float rim_strength = 0.34;

void fragment() {
	vec3 base = max(COLOR.rgb, vec3(0.0));
	float skin = step(0.5, UV.y);
	base = mix(base, base * vec3(1.18, 0.28, 0.55) + vec3(0.17, 0.0, 0.03), flush_amount * skin);
	vec3 c = pow(base, vec3(2.2));
	int kind = int(UV.x + 0.5);
	ALBEDO = c;
	ROUGHNESS = 0.72;
	SPECULAR = 0.3;
	METALLIC = 0.0;
	vec3 e = c * fill;
	if (kind == 1) {
		ROUGHNESS = 0.42;
		SPECULAR = 0.4;
	} else if (kind == 2) {
		METALLIC = 0.45;
		ROUGHNESS = 0.4;
		e += c * 0.08;
	} else if (kind == 4) {
		ROUGHNESS = 0.16;
		SPECULAR = 0.55;
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = e + mix(c, vec3(0.45, 0.55, 0.9), 0.35) * rim * rim_strength;
}
