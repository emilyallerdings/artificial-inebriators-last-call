shader_type spatial;
// Spilled milk on whatever floor there is (the mesh already lies on it). It runs outward from the middle with a wave at its front, has an
// edge of its own and a few drops round it, ripples where people stand in it, and draws together again when it dries.
render_mode cull_disabled;
uniform float reach = 1.0; // Metres it has run so far.
uniform float full = 1.0; // Metres it will run.
uniform float wave = 0.0; // Height of the front while it runs.
uniform float dry = 0.0; // 0-1
uniform float seed = 0.0;
uniform vec4 feet[8]; // x, z from the middle, how fast they move
uniform int count = 0;
uniform vec3 milk : source_color = vec3(0.74, 0.73, 0.68);
varying vec2 at;
varying float there; // Whether there is a floor (from the mesh).

float rim(float a) {
	return 1.0 + 0.07 * sin(a * 3.0 + seed) + 0.055 * sin(a * 5.0 + seed * 2.3) + 0.03 * sin(a * 9.0 - seed * 1.7) + 0.02 * sin(a * 17.0 + seed * 3.1);
}

// Metres to the edge, negative inside.
float body(vec2 p) {
	return length(p) - reach * rim(atan(p.y, p.x)) * 0.93 + dry * full * 1.1;
}

float edge(vec2 p) {
	float d = body(p) - dry * full * 1.1;
	float size = min(full * 0.05, 0.3) + 0.05;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785 + sin(seed + float(i) * 4.1) * 0.35;
		float far = reach * (1.04 + 0.06 * sin(seed * 1.3 + float(i) * 2.7));
		d = min(d, length(p - vec2(cos(a), sin(a)) * far) - size * (0.55 + 0.45 * sin(seed + float(i) * 1.9)));
	}
	return d + dry * full * 1.1;
}

// The wave: steep in front, long behind, broken up along its crest.
float front(vec2 p) {
	float d = body(p);
	float x = (d + 0.38) / (d > -0.38 ? 0.2 : 0.75);
	float a = atan(p.y, p.x);
	float crest = 0.75 + 0.16 * sin(a * 7.0 + seed + reach * 0.9) + 0.12 * sin(a * 13.0 - seed * 2.0 - reach * 1.4) + 0.06 * sin(a * 29.0 + reach * 3.0);
	return wave * exp(-x * x) * crest;
}

// Slow swell from every side, bent so that no pattern shows.
float lap(vec2 p, float fast) {
	p += 0.35 * vec2(sin(p.y * 1.7 + seed), sin(p.x * 1.3 - seed));
	float h = 0.0;
	for (int i = 0; i < 4; i++) {
		float a = 0.7 + float(i) * 2.4;
		h += sin(dot(p, vec2(cos(a), sin(a))) * (1.6 + 0.9 * float(i)) + TIME * fast * (1.1 + 0.3 * float(i)) + seed * float(i)) / (1.0 + 0.5 * float(i));
	}
	return h;
}

float surface(vec2 p) {
	float d = edge(p);
	float h = 0.045 * sqrt(clamp(-d / 0.2, 0.0, 1.0)) + front(p) + 0.05 * wave * lap(p * 3.1, 2.0);
	h += 0.0016 * lap(p, 1.0);
	for (int i = 0; i < count; i++) {
		float r = length(p - feet[i].xy);
		h += (0.004 + 0.012 * min(feet[i].z / 6.0, 1.0)) * sin(r * 22.0 - TIME * 14.0) * exp(-r * 2.4);
	}
	return h;
}

void vertex() {
	at = VERTEX.xz;
	there = UV.x;
	VERTEX.y += front(at) * there;
}

void fragment() {
	float d = max(edge(at), (0.55 - there) * UV2.x + 0.04 * sin(at.x * 7.0 + seed) * sin(at.y * 6.0));
	if (d > 0.0) { discard; }
	float e = 0.02;
	float h = surface(at);
	vec3 n = normalize(vec3(h - surface(at + vec2(e, 0.0)), e, h - surface(at + vec2(0.0, e))));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	float thin = smoothstep(0.0, 0.1, -d);
	float foam = smoothstep(0.05, 0.3, wave) * smoothstep(1.3, 0.2, -d);
	ALBEDO = mix(milk * vec3(0.62, 0.63, 0.7), milk, thin);
	EMISSION = ALBEDO * 0.012;
	ROUGHNESS = mix(0.12, 0.45, foam);
	SPECULAR = 0.5;
}
