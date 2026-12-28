shader_type spatial;
// The front of a sonic boom: a piece of a sphere that bends what is behind it. UV.x: 0 in the middle, 1 at the rim.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 color : source_color = vec4(1.0);
uniform float strong = 1.0;
void fragment() {
	float rim = smoothstep(0.72, 1.0, UV.x);
	float wave = sin(UV.x * 46.0 - TIME * 30.0);
	float rays = 0.5 + 0.5 * sin(UV.y * 6.2832 * 24.0);
	vec2 push = normalize(NORMAL.xy + vec2(1e-4)) * (0.010 + 0.022 * rim + 0.006 * wave) * strong;
	vec3 behind = textureLod(screen, clamp(SCREEN_UV + push, vec2(0.001), vec2(0.999)), 0.0).rgb;
	float near = smoothstep(0.5, 4.0, -VERTEX.z);
	ALBEDO = behind * (1.0 + 0.15 * strong) + color.rgb * strong * (1.05 * pow(rim, 2.0) + 0.14 * max(wave, 0.0) + 0.10 * rays * UV.x);
	ALPHA = clamp(strong * 1.6, 0.0, 1.0) * smoothstep(1.0, 0.985, UV.x) * near;
}
