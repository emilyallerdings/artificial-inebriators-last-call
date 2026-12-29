shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// A stage light far off: a hot spot with a star drawn by the lens.
uniform float power = 1.0;
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.52);

void vertex() {
	mat4 to_cam = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * to_cam * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.707;
	float r = length(p);
	float star = exp(-abs(q.x) * 34.0) * exp(-abs(q.y) * 4.5) + exp(-abs(q.y) * 34.0) * exp(-abs(q.x) * 4.5);
	float spot = exp(-r * r * 90.0) * 3.0 + exp(-r * 6.0) * 0.35;
	ALBEDO = tint * (spot + star) * power * smoothstep(1.0, 0.6, r);
}
