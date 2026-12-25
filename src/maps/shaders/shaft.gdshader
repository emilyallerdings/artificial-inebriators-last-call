shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0);
uniform float power = 0.12;
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	ALBEDO = color.rgb * power * edge * pow(1.0 - UV.y * 1.9 > 0.0 ? 1.0 - UV.y * 1.9 : 0.0, 1.3);
}
