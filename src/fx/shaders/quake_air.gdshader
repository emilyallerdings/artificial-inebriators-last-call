shader_type spatial;
// Pressed air: nothing of its own to see, it only bends what is behind it.
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float x = 0.0;
uniform float strong = 1.0;
void fragment() {
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float band = smoothstep(0.35, 0.8, edge) * smoothstep(1.0, 0.86, edge);
	float k = band * (1.0 - x) * strong;
	ALBEDO = textureLod(screen, SCREEN_UV - NORMAL.xy * vec2(1.0, -1.0) * k * 0.06, 0.0).rgb * (1.0 + 0.12 * k);
	ALPHA = smoothstep(0.0, 0.12, k);
}
