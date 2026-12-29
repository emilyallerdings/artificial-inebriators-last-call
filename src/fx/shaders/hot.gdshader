shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Body heat: only cameras with bit 20 in their cull mask see it (parts/streak_lens.gd).
void fragment() {
	ALBEDO = vec3(2.2) * (0.72 + 0.28 * clamp(dot(NORMAL, VIEW), 0.0, 1.0));
	ALPHA = (CAMERA_VISIBLE_LAYERS & (1u << 20u)) != 0u ? 1.0 : 0.0;
}
