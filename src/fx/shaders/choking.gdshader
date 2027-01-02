shader_type canvas_item;
// Smoke in the eyes: dark all round, drifting, with a small pool left to see through.
uniform float strong = 0.0;
uniform float t = 0.0;

float hash(vec2 p) { // Whole numbers: with sin() the corners two squares share don't come out the same, and their edges show.
	uvec2 q = uvec2(ivec2(p) + 100000); uint h = q.x * 374761393u + q.y * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u; return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV - 0.5;
	float n = noise(p * 5.0 + vec2(t * 0.25, -t * 0.35)) * 0.6 + noise(p * 11.0 - vec2(t * 0.3, t * 0.5)) * 0.4;
	float r = length(p * vec2(1.0, 0.6)) + (n - 0.5) * 0.12;
	float pool = smoothstep(0.34, 0.08, r) * (0.85 + 0.15 * sin(t * 9.0) * sin(t * 3.3));
	COLOR = vec4(mix(vec3(0.03), vec3(0.2, 0.2, 0.19), n * n), (0.97 - 0.55 * pool) * strong);
}
