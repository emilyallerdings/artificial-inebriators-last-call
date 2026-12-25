shader_type spatial;
// Far-off buildings: lit windows in a grid, each building its own (instance colour: r seed, g share lit, b warm).
uniform vec4 wall : source_color = vec4(0.03, 0.035, 0.06, 1.0);
uniform vec4 lit_a : source_color = vec4(1.0, 0.72, 0.38, 1.0);
uniform vec4 lit_b : source_color = vec4(0.5, 0.75, 1.0, 1.0);
uniform vec4 haze : source_color = vec4(0.1, 0.1, 0.2, 1.0);
uniform float energy = 1.2;
uniform float far = 160.0;
varying vec3 lp;
varying vec3 ln;
varying vec3 size;
varying flat vec4 ic;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * size;
	ln = NORMAL;
	ic = COLOR;
}
void fragment() {
	vec2 uv = abs(ln.x) > 0.5 ? lp.zy : lp.xy;
	vec2 g = uv / vec2(1.7, 2.6);
	vec2 cell = floor(g);
	vec2 f = fract(g);
	float on = step(1.0 - ic.g, h2(cell + ic.r * 91.0));
	float w = step(0.2, f.x) * step(f.x, 0.8) * step(0.25, f.y) * step(f.y, 0.8) * step(abs(ln.y), 0.5);
	vec3 c = mix(lit_a.rgb, lit_b.rgb, step(ic.b, h2(cell * 1.7 + ic.r * 13.0)));
	float d = clamp(length(VERTEX) / far, 0.0, 1.0);
	ALBEDO = wall.rgb * (0.7 + 0.5 * ic.r) * (1.0 - d);
	ROUGHNESS = 0.7;
	EMISSION = c * on * w * energy * (0.4 + 0.8 * h2(cell + 5.0)) * (1.0 - d * 0.6) + haze.rgb * d * 0.8;
}
