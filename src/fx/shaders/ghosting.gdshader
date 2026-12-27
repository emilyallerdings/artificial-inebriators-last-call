shader_type canvas_item;
// A cheap monitor: where the picture was a moment ago stays on it, smeared the way the head turned.
uniform sampler2D view : filter_linear, repeat_disable;
uniform vec2 was[5]; // How far the picture has moved since, oldest last (in screens).
uniform float strong = 0.0;

vec3 look(vec2 uv) { return texture(view, clamp(uv, vec2(0.001), vec2(0.999))).rgb; }

void fragment() {
	vec3 c = look(UV);
	vec3 sum = c;
	float all = 1.0;
	for (int i = 0; i < 5; i++) {
		float k = float(i + 1);
		vec2 drift = vec2(sin(TIME * 3.1 + k * 1.7), cos(TIME * 2.3 + k * 2.1) * 0.6) * 0.0075 * k;
		vec2 o = (was[i] + drift) * strong;
		float w = strong * (1.0 - k * 0.12);
		sum += vec3(look(UV + o * 1.12).r, look(UV + o).g, look(UV + o * 0.9).b) * w;
		all += w;
	}
	c = sum / all;
	// The screen itself: blue in the dark parts, and lines.
	c += vec3(0.0, 0.015, 0.045) * strong * (1.0 - c);
	c *= 1.0 - 0.07 * strong * step(0.5, fract(FRAGCOORD.y / 4.0));
	COLOR = vec4(c, 1.0);
}
