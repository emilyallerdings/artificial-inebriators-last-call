shader_type spatial;
// The torn air behind the front. UV.x round, UV.y from the speaker (0) to the end (1).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 color : source_color = vec4(1.0);
uniform float front = 0.0;
uniform float reach = 40.0;
void fragment() {
	float d = front - UV.y * reach;
	float streak = pow(0.5 + 0.5 * sin(UV.x * 6.2832 * 34.0 + sin(UV.y * 20.0) * 1.5), 3.0);
	float ring = smoothstep(0.6, 1.0, fract(d * 0.45));
	float near = smoothstep(0.5, 5.0, -VERTEX.z);
	ALBEDO = color.rgb * step(0.0, d) * exp(-d * 0.16) * (0.05 + 0.22 * streak + 0.4 * ring) * near;
}
