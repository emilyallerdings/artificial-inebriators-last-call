shader_type spatial;
// The solid faces of something that moves.
render_mode cull_back, specular_disabled, diffuse_lambert;
#include "gielinor_moving.gdshaderinc"
uniform sampler2DArray pictures : filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	if (seen < 0.99) {
		discard;
	}
	if (UV2.x > 0.5) { // Textured: brightness in red, the number of the texture in green.
		vec4 p = texture(pictures, vec3(UV, floor(COLOR.g * 255.0 + 0.5)));
		if (p.a < 0.3) {
			discard;
		}
		ALBEDO = linear(p.rgb * COLOR.r) * 0.6;
	} else {
		ALBEDO = linear(COLOR.rgb) * 0.6;
	}
	ROUGHNESS = 1.0;
}
