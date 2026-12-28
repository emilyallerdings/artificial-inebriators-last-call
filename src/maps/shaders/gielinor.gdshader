shader_type spatial;
// RuneScape's world (assets/maps/wilderness): colours and light are painted on the corners, as in the original, so every surface is lit as if
// it faced up and only shadows, lamps and fog are added. Textured surfaces carry their brightness in red and the number of their texture in green.
render_mode cull_back, specular_disabled, diffuse_lambert;
uniform sampler2DArray pictures : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D high : filter_nearest, repeat_disable; // The height of the ground at the corners of the tiles, row 0 in the south.
uniform vec2 corner;
uniform float tile = 1.2;
uniform float last = 447.999; // Just short of the number of tiles along a side.
uniform bool bend = false; // Plants and stones follow the ground under them.
uniform bool textured = false;
uniform float gamma = 0.8; // The brightness setting of the original: 0.8 is its normal one, 1.0 its darkest.

void vertex() {
	NORMAL = vec3(0.0, 1.0, 0.0);
	if (bend) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec2 t = clamp(vec2(w.x - corner.x, corner.y - w.z) / tile, vec2(0.0), vec2(last));
		ivec2 i = ivec2(t);
		vec2 u = fract(t);
		float a = mix(texelFetch(high, i, 0).r, texelFetch(high, i + ivec2(1, 0), 0).r, u.x);
		float b = mix(texelFetch(high, i + ivec2(0, 1), 0).r, texelFetch(high, i + ivec2(1, 1), 0).r, u.x);
		VERTEX.y += mix(a, b, u.y);
	}
}

vec3 linear(vec3 c) {
	c = pow(c, vec3(gamma));
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void fragment() {
	if (textured) {
		float number = floor(COLOR.g * 255.0 + 0.5);
		// Number 34, the sparkles on the Fountain of Rune, runs sideways: a dot every 20 ms, as in the original.
		vec4 p = texture(pictures, vec3(UV - vec2(number == 34.0 ? fract(TIME * 50.0 / 128.0) : 0.0, 0.0), number));
		if (p.a < 0.3) {
			discard;
		}
		ALBEDO = linear(p.rgb * COLOR.r) * 0.6;
	} else {
		ALBEDO = linear(COLOR.rgb) * 0.6; // So that with the lights of the map it comes out as bright as there.
	}
	ROUGHNESS = 1.0;
}
