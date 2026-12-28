shader_type spatial;
// Yandere High: many pictures in one pile. UV2.x says which, UV2.y how much it shines by itself; COLOR is the tint.
// See-through: window panes.
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
uniform sampler2DArray pile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying flat float which;

void vertex() {
	which = UV2.x;
}

void fragment() {
	vec4 c = texture(pile, vec3(UV, floor(which + 0.5)));
	ALBEDO = c.rgb * COLOR.rgb;
	EMISSION = ALBEDO * UV2.y * 0.8;
	ROUGHNESS = 1.0;
	ALPHA = c.a * COLOR.a;
}
