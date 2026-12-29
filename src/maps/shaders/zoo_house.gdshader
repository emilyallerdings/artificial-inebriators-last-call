shader_type spatial;
// The zoo's other houses (gorilla_world.gd). UV: metres along the wall and up. UV2: length of the wall, height. COLOR: tint, alpha the kind: 0 wall, 0.5 edge of the roof, 1 roof.
uniform sampler2D plaster : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float grey(vec3 c) { return dot(c, vec3(0.3, 0.6, 0.1)); }
float inside(vec2 p, vec2 a, vec2 b) { // Soft box, so that far windows don't flicker.
	vec2 w = fwidth(p) + 0.001;
	vec2 s = smoothstep(a - w, a + w, p) - smoothstep(b - w, b + w, p);
	return s.x * s.y;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float glass = 0.0;
	if (COLOR.a < 0.25) {
		c *= 0.62 + 0.75 * grey(texture(plaster, UV / 2.4).rgb);
		float foot = 1.0 - smoothstep(1.35, 1.36 + fwidth(UV.y), UV.y);
		c = mix(c, texture(brick, UV / 1.6).rgb * 0.8, foot);
		c *= 1.0 - 0.35 * inside(UV, vec2(-1.0, 1.34), vec2(999.0, 1.42)); // The joint over the bricks.
		c *= mix(0.72, 1.0, smoothstep(0.0, 1.1, UV2.y - UV.y)); // Shade under the eaves.
		float n = floor(UV2.x / 3.4);
		if (n >= 1.0) {
			float w = UV2.x / n;
			vec2 p = vec2(mod(UV.x, w) - w * 0.5, UV.y - (UV2.y - 2.55));
			float there = step(0.3, h2(vec2(floor(UV.x / w), floor(UV2.x * 7.0))));
			float hole = inside(p, vec2(-0.95, 0.0), vec2(0.95, 1.35)) * there;
			float rim = inside(p, vec2(-1.07, -0.14), vec2(1.07, 1.47)) * there;
			float pane = (inside(p, vec2(-0.88, 0.07), vec2(-0.03, 1.28)) + inside(p, vec2(0.03, 0.07), vec2(0.88, 1.28))) * there;
			c = mix(c, vec3(0.55, 0.50, 0.42), rim);
			c = mix(c, vec3(0.05, 0.045, 0.04), hole);
			c = mix(c, vec3(0.07, 0.11, 0.13) + 0.06 * p.y, pane);
			glass = pane;
		}
	} else if (COLOR.a > 0.75) {
		c *= 0.35 + 1.3 * grey(texture(gravel, UV / 2.6).rgb);
	}
	ALBEDO = c;
	ROUGHNESS = mix(0.9, 0.12, glass);
	SPECULAR = mix(0.3, 0.6, glass);
}
