shader_type spatial;
// The see-through faces of something that moves.
render_mode cull_back, blend_mix, depth_draw_never, specular_disabled, diffuse_lambert;
#include "gielinor_moving.gdshaderinc"

void fragment() {
	if (seen >= 0.99 || seen < 0.01) {
		discard;
	}
	ALBEDO = linear(COLOR.rgb) * 0.6;
	ROUGHNESS = 1.0;
	ALPHA = seen;
}
