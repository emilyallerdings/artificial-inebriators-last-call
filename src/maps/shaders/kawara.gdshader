shader_type spatial;
// A Japanese tile roof: flat tiles overlapping downhill, a row of round ones over every joint. UV: metres along the eaves, metres uphill.
render_mode cull_disabled;
uniform vec3 tint : source_color = vec3(0.45, 0.48, 0.52);
uniform float wide = 0.27;
uniform float long_ = 0.31;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV / vec2(wide, long_);
	float far = clamp(max(fwidth(p.x), fwidth(p.y)) * 1.6, 0.0, 1.0);
	float x = fract(p.x) - 0.5; // 0 on the ridge of a round tile.
	float cap = 1.0 - smoothstep(0.24, 0.28, abs(x));
	float row = p.y + (cap > 0.5 ? 0.0 : 0.5);
	float y = fract(row);
	float lip = smoothstep(0.0, 0.10, y); // Dark where one tile ends over the next.
	float gap = 1.0 - smoothstep(0.0, 0.05, abs(abs(x) - 0.27));
	vec2 id = vec2(floor(p.x) * 2.0 + cap, floor(row));
	float old = n2(UV * 0.45) * 0.6 + n2(UV * 1.9) * 0.4;
	vec3 c = tint * (0.8 + 0.34 * h2(id)) * (0.82 + 0.36 * old);
	c = mix(c, vec3(0.20, 0.23, 0.13), smoothstep(0.62, 0.86, old) * 0.35 * (1.0 - cap));
	float dark = mix(1.0, 0.45, (1.0 - lip) * 0.9) * mix(1.0, 0.4, gap);
	ALBEDO = c * mix(dark, 0.86, far);
	float lean = cap > 0.5 ? x / 0.27 * 0.95 : -x * 0.5;
	vec3 n = normalize(NORMAL + (TANGENT * lean + BINORMAL * (y - 0.4) * 0.22) * (1.0 - far));
	NORMAL = n;
	ROUGHNESS = mix(0.5, 0.75, old);
	SPECULAR = 0.4;
}
