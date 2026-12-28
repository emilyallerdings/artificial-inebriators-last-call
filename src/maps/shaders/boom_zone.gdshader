shader_type spatial;
// Paints everything that stands in the way of the booms, by its real place in the room: what is lit gets hit.
render_mode unshaded, blend_add, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 from[2];
uniform vec3 dir[2];
uniform vec4 color[2] : source_color;
uniform float half_angle = 0.26;
uniform float warn = 0.0;
uniform float front = -1.0;
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).x, 1.0);
	vec3 w = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	vec3 o = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		vec3 q = w - from[i];
		float l = length(q);
		float a = acos(clamp(dot(q / l, dir[i]), -1.0, 1.0)) / half_angle;
		float inside = 1.0 - smoothstep(0.985, 1.0, a);
		float edge = smoothstep(1.0 - 0.25 / max(l * half_angle, 0.5), 1.0, a);
		if (warn > 0.0) {
			float grown = step(l, 3.0 + warn * 46.0);
			float ring = smoothstep(0.62, 1.0, fract(l * 0.28 - TIME * 2.5));
			o += color[i].rgb * inside * grown * (0.05 + 0.07 * warn + ring * (0.12 + 0.16 * warn) + edge * 0.9);
		}
		if (front > 0.0) {
			float d = front - l;
			o += color[i].rgb * inside * step(0.0, d) * (exp(-d * 1.1) * 1.3 + exp(-d * 0.22) * (0.22 + 0.6 * edge));
		}
	}
	ALBEDO = o * step(length(w), 60.0);
}
