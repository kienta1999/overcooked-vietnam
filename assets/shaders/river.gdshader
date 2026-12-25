shader_type spatial;
// Flowing river in world space. Inside the channel (|x| < half_width, z > mouth_z) it runs
// toward +Z (off the near edge); elsewhere it drifts along X.
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec3 deep : source_color = vec3(0.07, 0.33, 0.45);
uniform vec3 shallow : source_color = vec3(0.13, 0.52, 0.62);
uniform vec3 foam : source_color = vec3(0.75, 0.95, 0.98);
uniform float half_width = 1.5;
uniform float mouth_z = -5.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), u.x), u.y);
}

// x across the current, y along it
float streaks(vec2 p) {
	float wobble = sin(p.y * 2.3 + p.x * 4.0) * 0.12;
	float n = noise(vec2((p.x + wobble) * 7.5, p.y * 1.5));
	return smoothstep(0.73, 0.9, n);
}

void fragment() {
	float channel = smoothstep(0.35, -0.15, abs(world.x) - half_width) * smoothstep(-0.4, 0.5, world.z - mouth_z);
	vec2 down = vec2(world.x, world.z - TIME * 0.9);
	vec2 along = vec2(world.z, world.x - TIME * 0.25);
	float lines = mix(streaks(along) * 0.45, streaks(down), channel);
	float swell = mix(noise(along * vec2(1.6, 0.9)), noise(down * vec2(2.2, 1.1)), channel);
	vec3 c = mix(deep, shallow, swell * (0.45 + 0.55 * channel));
	c = mix(c, foam, lines * 0.55);
	ALBEDO = c;
	ROUGHNESS = 0.3;
	SPECULAR = 0.4;
	EMISSION = c * 0.16;
}
