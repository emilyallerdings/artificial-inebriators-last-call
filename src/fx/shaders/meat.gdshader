shader_type spatial;
// The horror itself: a lump of flesh that folds, pulses and never quite holds still. On a finely cut sphere.
uniform float age = 0.0;
varying vec3 at;

float hash(vec3 p) {
	uvec3 q = uvec3(ivec3(p) + 5000);
	uint h = q.x * 374761393u + q.y * 668265263u + q.z * 2147483647u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float beat() { float t = fract(age * 1.6); return exp(-t * 5.0) + 0.6 * exp(-abs(t - 0.28) * 16.0); }
float fold(vec3 d) {
	vec3 w = d * 2.2 + vec3(sin(age * 1.1), age * 0.35, cos(age * 0.9)) * 0.5;
	return 1.0 - abs(sin((noise(w) + 0.5 * noise(w * 2.1 + 4.0)) * 9.0));
}
float high(vec3 d) { return 0.80 + 0.85 * (noise(d * 1.9 + vec3(3.0, age * 0.5, 7.0)) - 0.45) + 0.12 * fold(d) + 0.07 * beat() - 0.12 * max(-d.y, 0.0) * sin(age * 5.0 + d.x * 6.0); }

void vertex() {
	vec3 d = normalize(VERTEX);
	at = d;
	float r = length(VERTEX);
	vec3 a = normalize(cross(d, abs(d.y) < 0.9 ? vec3(0, 1, 0) : vec3(1, 0, 0)));
	vec3 b = cross(d, a);
	vec3 p = d * high(d);
	vec3 pa = normalize(d + a * 0.04); pa *= high(pa);
	vec3 pb = normalize(d + b * 0.04); pb *= high(pb);
	vec3 n = normalize(cross(pa - p, pb - p));
	NORMAL = dot(n, d) < 0.0 ? -n : n;
	VERTEX = p * r;
}

void fragment() {
	vec3 d = normalize(at);
	float f = fold(d);
	vec3 meat = mix(vec3(0.035, 0.0, 0.003), vec3(0.24, 0.018, 0.02), f);
	meat = mix(meat, vec3(0.42, 0.20, 0.10), smoothstep(0.62, 0.8, noise(d * 4.3 + 9.0)) * 0.7);
	meat = mix(meat, vec3(0.05, 0.004, 0.06), smoothstep(0.03, 0.0, abs(noise(d * 5.5 + 21.0) - 0.5)) * 0.75);
	ALBEDO = meat;
	EMISSION = meat * (0.16 + 0.22 * beat());
	ROUGHNESS = mix(0.32, 0.1, f);
	SPECULAR = 0.75;
}
