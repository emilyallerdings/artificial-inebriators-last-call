shader_type spatial;
// Turns whatever wears exe_skin.gdshader into big square pixels, its outline too, and nothing else. Drawn over a box round it: every block shows the
// colour in its middle; where the middle is not on the model, the bits of model in the block give way to what is next to them.
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D marks : hint_normal_roughness_texture, filter_nearest, repeat_disable;
uniform float mark = 0.9137;
uniform float solid = 1.0; // Below 1 one can see through them (their skin has `holes` then).
uniform float rows = 250.0; // Blocks from the top of the picture to the bottom.

bool worn(vec2 uv) {
	vec4 m = texture(marks, uv);
	return abs(m.a - mark) < 0.015 && distance(normalize(m.xyz * 2.0 - 1.0), vec3(0.36, 0.48, 0.8)) < 0.03;
}

float away(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(uv * 2.0 - 1.0, texture(depths, uv).r, 1.0);
	return -v.z / v.w;
}

void fragment() {
	float px = max(floor(VIEWPORT_SIZE.y / rows + 0.5), 3.0);
	vec2 mid = (floor(FRAGCOORD.xy / px) * px + floor(px * 0.5) + 0.5) / VIEWPORT_SIZE;
	bool here = worn(SCREEN_UV);
	bool block = worn(mid);
	if (!here && !block) {
		discard;
	}
	vec3 c;
	if (block) {
		if (!here && away(SCREEN_UV, INV_PROJECTION_MATRIX) < away(mid, INV_PROJECTION_MATRIX) - 0.12) {
			discard; // Something stands in front of him.
		}
		c = texture(screen, mid).rgb;
		c = pow(max(c, vec3(0.0)), vec3(0.4545));
		c = floor(c * 20.0 + 0.5) / 20.0;
		c = pow(c, vec3(2.2));
		if (solid < 1.0) {
			c = mix(texture(screen, (floor(FRAGCOORD.xy / px) * px + 0.5) / VIEWPORT_SIZE).rgb, c, solid);
		}
	} else {
		bool found = false;
		for (int r = 1; r <= 4 && !found; r++) {
			for (int k = 0; k < 8; k++) {
				float a = float(k) * PI * 0.25;
				vec2 uv = SCREEN_UV + vec2(cos(a), sin(a)) * px * 0.4 * float(r) / VIEWPORT_SIZE;
				if (!worn(uv)) {
					c = texture(screen, uv).rgb;
					found = true;
					break;
				}
			}
		}
		if (!found) {
			discard;
		}
	}
	ALBEDO = c;
}
