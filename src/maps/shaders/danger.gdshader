shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// A warning painted on the floor. fill 0..1 grows as the moment comes nearer.
uniform vec4 color : source_color = vec4(1.0, 0.3, 0.1, 1.0);
uniform float fill = 0.0;
uniform bool round = false;
uniform vec2 size = vec2(4.0);
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = round ? length(p) : max(abs(p.x), abs(p.y));
	if (d > 1.0) discard;
	vec2 m = (UV - 0.5) * size;
	float edge = round ? smoothstep(0.93, 0.97, d) : 1.0 - smoothstep(0.08, 0.14, min(size.x * 0.5 - abs(m.x), size.y * 0.5 - abs(m.y)));
	float stripe = step(0.5, fract((m.x + m.y) * 0.7 - TIME * 1.2));
	ALBEDO = color.rgb * (edge * 1.6 + step(d, fill) * (0.22 + 0.25 * stripe));
}
