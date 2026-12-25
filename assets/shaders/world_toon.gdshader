shader_type spatial;
// One material for all world art: sRGB vertex colour, surface class in UV.x
// (0 matte, 1 satin, 2 metal, 3 glow, 4 wet).
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform float glow = 1.5;
uniform float rim_strength = 0.10;

void fragment() {
	// MSAA can extrapolate colours below zero, and pow() of that is NaN.
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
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
