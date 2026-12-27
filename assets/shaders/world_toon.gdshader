shader_type spatial;
// One material for all world art: sRGB vertex colour, surface class in UV.x
// (0 matte, 1 satin, 2 metal, 3 glow, 4 wet).
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform float glow = 1.5;
uniform float rim_strength = 0.10;
// Only the cooks' materials set this: UV.y then marks the shirt (1), its trim (2) and two aprons
// (3, 4), which are white in the model and take a colour from the seat. Colours are sRGB, as the
// vertex colours are.
uniform float seat_tint = 0.0;
uniform vec3 shirt = vec3(1.0);
uniform vec3 shirt_dark = vec3(1.0);
uniform vec3 apron_yellow = vec3(1.0);
uniform vec3 apron_green = vec3(1.0);

void fragment() {
	// MSAA can extrapolate colours below zero, and pow() of that is NaN.
	vec3 base = max(COLOR.rgb, vec3(0.0));
	int part = int(UV.y * seat_tint + 0.5);
	if (part == 1) {
		base *= shirt;
	} else if (part == 2) {
		base *= shirt_dark;
	} else if (part == 3) {
		base *= apron_yellow;
	} else if (part == 4) {
		base *= apron_green;
	}
	vec3 c = pow(base, vec3(2.2));
	int kind = int(UV.x + 0.5);
	ALBEDO = c;
	ROUGHNESS = 0.72;
	SPECULAR = 0.3;
	METALLIC = 0.0;
	vec3 e = vec3(0.0);
	if (kind == 1) {
		ROUGHNESS = 0.42;
		SPECULAR = 0.4;
	} else if (kind == 2) {
		METALLIC = 0.45;
		ROUGHNESS = 0.46;
	} else if (kind == 3) {
		e = c * glow;
	} else if (kind == 4) {
		ROUGHNESS = 0.16;
		SPECULAR = 0.55;
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = e + c * rim * rim_strength;
}
