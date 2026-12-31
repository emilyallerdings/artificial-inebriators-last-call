shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
// The edge of somebody who is invisible, shimmering, with hardly anything inside it (roster/parts/spy_outline.gd).

uniform vec3 color : source_color = vec3(1.0, 0.6, 0.55);
uniform float amount : hint_range(0.0, 1.0) = 1.0;
varying vec3 at;

void vertex() {
	VERTEX += NORMAL * 0.012;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = smoothstep(0.42, 0.8, 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))));
	float wave = 0.5 + 0.5 * sin(at.y * 24.0 - TIME * 17.0 + 2.2 * sin(at.x * 7.0 + at.z * 6.0 + TIME * 5.0));
	ALBEDO = color * (1.0 + 1.6 * wave * edge);
	ALPHA = amount * clamp(edge * (0.55 + 0.45 * wave) + 0.12 * wave * wave, 0.0, 1.0);
}
