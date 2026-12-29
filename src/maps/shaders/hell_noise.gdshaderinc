// Value noise and layers of it, for the sky, the skin and the wounds of the child's wrath.
float n_hash(vec3 p) {
	uvec3 q = uvec3(ivec3(p) + 5000);
	uint h = q.x * 374761393u + q.y * 668265263u + q.z * 2147483647u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(n_hash(i), n_hash(i + vec3(1, 0, 0)), f.x), mix(n_hash(i + vec3(0, 1, 0)), n_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(n_hash(i + vec3(0, 0, 1)), n_hash(i + vec3(1, 0, 1)), f.x), mix(n_hash(i + vec3(0, 1, 1)), n_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float layers(vec3 p, int n) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < n; i++) {
		s += a * noise(p);
		p = p * 2.03 + 11.3;
		a *= 0.5;
	}
	return s;
}
