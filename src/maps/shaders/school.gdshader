shader_type spatial;
// Yandere High: many pictures in one pile. UV2.x says which, UV2.y how much it shines by itself; COLOR is the tint.
render_mode cull_disabled, specular_disabled;
uniform sampler2DArray pile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray more : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // The pictures from number `split` on (yandere_high.gd).
uniform float split = 100000.0;
varying flat float which;

void vertex() {
	which = UV2.x;
}

void fragment() {
	float n = floor(which + 0.5);
	vec4 c;
	if (n < split) { // The same for the whole triangle.
		c = texture(pile, vec3(UV, n));
	} else {
		c = texture(more, vec3(UV, n - split));
	}
	ALBEDO = c.rgb * COLOR.rgb;
	EMISSION = ALBEDO * UV2.y * 0.8;
	ROUGHNESS = 1.0;
}
