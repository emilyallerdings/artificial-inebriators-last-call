shader_type spatial;
render_mode unshaded, shadows_disabled;
// A floor of cloud seen from above: soft heaps, lit on one side, fading into the horizon colour.
uniform vec4 low : source_color = vec4(0.6, 0.45, 0.6, 1.0);
uniform vec4 high : source_color = vec4(1.0, 0.85, 0.8, 1.0);
uniform vec4 horizon : source_color = vec4(1.0, 0.8, 0.7, 1.0);
uniform vec2 light = vec2(0.7, -0.7);
uniform float size = 0.022;
varying vec3 wp;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5, s = 0.0;
	for (int i = 0; i < 5; i++) { s += a * (1.0 - abs(n2(p) * 2.0 - 1.0)); p = p * 2.1 + 5.3; a *= 0.5; }
	return s;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz * size + TIME * 0.006;
	float h = fbm(p);
	float lit = clamp(0.5 + (h - fbm(p + normalize(light) * 0.12)) * 3.0, 0.0, 1.0);
	vec3 c = mix(low.rgb, high.rgb, clamp(h * 0.55 + lit * 0.55 - 0.1, 0.0, 1.0));
	ALBEDO = mix(c, horizon.rgb, smoothstep(60.0, 230.0, length(VERTEX)));
}
