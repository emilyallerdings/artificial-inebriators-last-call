shader_type spatial;
// One puff out of a smoke machine. Its edge is torn by the same smoke the lasers shine through, so that many make one plume.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler3D smoke : repeat_enable, filter_linear;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(0.6, 0.55, 0.8, 1.0);
uniform float thick = 0.9;
varying vec3 world;
void vertex() {
	float big = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * big, INV_VIEW_MATRIX[1] * big, INV_VIEW_MATRIX[2] * big, MODEL_MATRIX[3]);
	world = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = texture(smoke, world * 0.22 + vec3(0.0, -TIME * 0.05, TIME * 0.02)).r;
	float b = texture(smoke, world * 0.7 + vec3(TIME * 0.06, -TIME * 0.09, 0.0)).r;
	float s = a * 0.6 + b * 0.4;
	float body = smoothstep(0.0, 0.7, 1.0 - r - (0.62 - s) * 1.1) * smoothstep(1.0, 0.75, r);
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).x, 1.0);
	float soft = clamp((VERTEX.z - v.z / v.w) / 0.9, 0.0, 1.0);
	float near = smoothstep(1.5, 5.0, -VERTEX.z); // Never a wall in front of somebody's eyes.
	ALBEDO = tint.rgb * (0.45 + 0.9 * s);
	ALPHA = COLOR.a * body * soft * near * thick;
}
