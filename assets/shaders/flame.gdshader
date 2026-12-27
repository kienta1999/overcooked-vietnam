shader_type spatial;
// One cartoon flame on a quad that faces the camera: three tongues in flat bands (dark red,
// orange, yellow, pale heart) and a few sparks, all drawn here. Every burning station shares the
// material; where it stands is what makes its flicker its own.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque, fog_disabled;

uniform vec3 rim : source_color = vec3(0.62, 0.06, 0.02);
uniform vec3 outer : source_color = vec3(0.93, 0.19, 0.03);
uniform vec3 middle : source_color = vec3(1.0, 0.54, 0.02);
uniform vec3 core : source_color = vec3(1.0, 0.86, 0.1);
uniform vec3 heart : source_color = vec3(1.0, 0.98, 0.66);

// the quad in metres; y = 0 is where the flame stands
uniform vec2 size = vec2(1.2, 1.4);
uniform float below = 0.2;
// how far the flame is drawn in front of the thing that burns
uniform float toward_camera = 0.26;

varying float seed;

void vertex() {
	seed = MODEL_MATRIX[3].x * 3.7 + MODEL_MATRIX[3].z * 5.3;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sx, INV_VIEW_MATRIX[1] * sy,
			INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.z += toward_camera;
}

// Distance to a teardrop: a round foot of radius r at c, drawn out to a point h above it.
float tongue(vec2 p, vec2 c, float r, float h, float t, float k) {
	vec2 q = p - c;
	float up = clamp(q.y / h, 0.0, 1.0);
	// the tip licks from side to side, the foot stays put
	q.x -= sin(q.y * 9.0 - t * 9.0 + k) * 0.085 * up + sin(t * 3.1 + k) * 0.05 * up;
	if (q.y <= 0.0) {
		return length(q) - r;
	}
	float w = r * pow(1.0 - up, 0.9) * (1.0 + 0.55 * up);
	return max(abs(q.x) - w, q.y - h);
}

// Union of the three tongues, shrunk towards the foot for the inner bands.
float flame(vec2 p, float s, float t) {
	float a = 0.84 + 0.1 * sin(t * 11.0) + 0.06 * sin(t * 17.3 + 1.0);
	float b = 0.5 + 0.1 * sin(t * 13.0 + 2.0);
	float c = 0.57 + 0.1 * sin(t * 9.0 + 4.0);
	float d = tongue(p, vec2(0.0, 0.15 * s + 0.03), 0.265 * s, a * s, t, 0.0);
	d = min(d, tongue(p, vec2(-0.21 * s, 0.07 * s + 0.04), 0.16 * s, b * s, t, 2.1));
	d = min(d, tongue(p, vec2(0.22 * s, 0.09 * s + 0.04), 0.17 * s, c * s, t, 4.3));
	return d;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * size.x, (1.0 - UV.y) * size.y - below);
	float t = TIME + seed;
	vec3 colour = vec3(0.0);
	bool hit = false;
	float d = flame(p, 1.0, t);
	if (d < 0.0) {
		hit = true;
		colour = d > -0.026 ? rim : outer;
		if (flame(p - vec2(0.0, 0.015), 0.76, t + 0.13) < 0.0) {
			colour = middle;
		}
		if (flame(p - vec2(0.0, 0.035), 0.52, t + 0.31) < 0.0) {
			colour = core;
		}
		if (flame(p - vec2(0.0, 0.055), 0.27, t + 0.5) < 0.0) {
			colour = heart;
		}
	} else {
		// a loose lick that tears off the top
		float life = fract(t * 1.3);
		vec2 at = vec2(sin(seed + floor(t * 1.3) * 2.4) * 0.13, 0.66 + life * 0.3);
		float lick = tongue(p, at, 0.07 * (1.0 - life), 0.17 * (1.0 - life), t, 1.0);
		if (lick < 0.0) {
			hit = true;
			colour = lick > -0.018 ? outer : middle;
		}
		for (int i = 0; i < 5; i++) {
			float k = float(i);
			float f = fract(t * (0.75 + 0.11 * k) + k * 0.37);
			vec2 s = vec2(sin(k * 2.7 + seed) * 0.34 + sin(f * 7.0 + k) * 0.05, 0.22 + f * 0.86);
			vec2 q = abs(p - s);
			if (q.x * 1.6 + q.y < 0.05 * (1.0 - f * 0.7)) {
				hit = true;
				colour = i % 2 == 0 ? core : middle;
			}
		}
	}
	if (!hit) {
		discard;
	}
	ALBEDO = colour;
}
