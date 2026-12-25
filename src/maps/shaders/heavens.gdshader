shader_type sky;
// Night or dusk sky: gradient, stars, moon, drifting clouds, glow low over the horizon.
uniform vec3 top : source_color;
uniform vec3 mid : source_color;
uniform vec3 low : source_color;
uniform vec3 under : source_color;
uniform vec3 moon_color : source_color = vec3(1.0);
uniform vec3 moon_dir = vec3(0.4, 0.5, -0.7);
uniform float moon_size = 0.05;
uniform float moon_glow = 1.0;
uniform float stars = 1.0;
uniform float clouds = 0.5;
uniform vec3 cloud_color : source_color = vec3(0.3);
uniform float cloud_speed = 0.004;

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5, s = 0.0;
	for (int i = 0; i < 5; i++) { s += a * n2(p); p = p * 2.03 + 7.1; a *= 0.5; }
	return s;
}
void sky() {
	float y = EYEDIR.y;
	vec3 c = mix(low, mid, smoothstep(0.0, 0.22, y));
	c = mix(c, top, smoothstep(0.15, 0.8, y));
	c = mix(c, under, smoothstep(0.0, -0.25, y));
	float d = distance(normalize(moon_dir), EYEDIR);
	float disc = smoothstep(moon_size, moon_size * 0.94, d);
	float halo = exp(-d * 5.0) * 0.35 + exp(-d * 22.0) * 0.6;
	if (!AT_CUBEMAP_PASS) {
		vec3 q = EYEDIR * 160.0;
		vec3 cell = floor(q);
		float r = h3(cell);
		float s = step(0.9965, r) * smoothstep(0.5, 0.05, length(fract(q) - 0.5));
		c += s * stars * smoothstep(0.02, 0.4, y) * (1.0 - disc) * (0.6 + 0.6 * fract(r * 971.0)) * vec3(0.9, 0.95, 1.1);
	}
	float crater = 0.8 + 0.35 * fbm(EYEDIR.xy * 26.0 + EYEDIR.z * 13.0);
	c += moon_color * (disc * 1.7 * crater + halo * moon_glow);
	if (clouds > 0.0 && y > 0.0) {
		vec2 uv = EYEDIR.xz / (y + 0.18) * 1.1 + TIME * cloud_speed;
		float k = smoothstep(0.62 - clouds * 0.35, 0.95, fbm(uv * 1.7 + fbm(uv * 3.0) * 0.6));
		vec3 lit = cloud_color + moon_color * halo * 1.4 * moon_glow;
		c = mix(c, lit, k * 0.85 * smoothstep(0.0, 0.16, y));
	}
	COLOR = c;
}
