shader_type canvas_item;
// The film camera of the child's wrath: black bars, colours that come apart at the edges, everything rushing at whoever screams, grain, and blood on the glass.
uniform sampler2D view : filter_linear, repeat_disable;
uniform float much = 0.0; // 0-1: all of it, and the bars.
uniform float rush = 0.0;
uniform vec2 from = vec2(0.5, 0.45);
uniform float blood = 0.0;
uniform float black = 0.0;
uniform float t = 0.0;
uniform float wide = 1.78;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	vec2 p = (uv - 0.5) * vec2(wide, 1.0);
	// Drops on the glass: each a little lens.
	float red = 0.0;
	vec2 bend = vec2(0.0);
	float shine = 0.0;
	if (blood > 0.0) {
		for (int i = 0; i < 26; i++) {
			float k = float(i);
			vec2 at = vec2((hash(vec2(k, 1.0)) - 0.5) * wide, hash(vec2(k, 2.0)) - 0.5);
			float r = mix(0.006, 0.05, pow(hash(vec2(k, 3.0)), 4.0));
			float ran = (1.0 - blood) * r * 9.0 * hash(vec2(k, 4.0)); // Runs down,
			at.y += ran;
			vec2 o = p - at;
			float a = atan(o.y, o.x);
			float d = length(o * vec2(1.0, o.y < 0.0 ? 0.62 : 1.0)) / (r * (1.0 + 0.16 * sin(a * 2.0 + k) + 0.08 * sin(a * 5.0 + k * 2.0)));
			float in_ = smoothstep(1.0, 0.8, d);
			float trail = smoothstep(r * 0.62, r * 0.3, abs(o.x + 0.12 * r * sin(o.y * 60.0 + k))) * step(o.y, 0.0) * smoothstep(-ran - r, -ran, o.y); // and leaves a trail.
			red = max(red, max(in_ * (0.72 + 0.28 * d), trail * 0.5));
			shine += smoothstep(0.3, 0.05, length(o / r - vec2(-0.35, -0.4))) * in_;
			bend += -o * in_ * 0.8;
		}
	}
	uv += bend / vec2(wide, 1.0);
	vec2 out_ = uv - from;
	vec3 c = vec3(0.0);
	float jump = hash(UV * 913.0 + t) * 0.5;
	for (int i = 0; i < 8; i++) {
		float k = (float(i) + jump) / 8.0;
		c += texture(view, clamp(uv - out_ * k * rush * 0.16, vec2(0.001), vec2(0.999))).rgb;
	}
	c /= 8.0;
	vec2 apart = (UV - 0.5) * dot(p, p) * (0.009 + 0.007 * rush) * much;
	c.r = mix(c.r, texture(view, clamp(uv + apart, vec2(0.001), vec2(0.999))).r, 0.8);
	c.b = mix(c.b, texture(view, clamp(uv - apart, vec2(0.001), vec2(0.999))).b, 0.8);
	c = mix(c, c * vec3(0.55, 0.012, 0.016) + vec3(0.055, 0.0, 0.002), red * min(blood * 3.0, 1.0)) + shine * 0.1 * min(blood * 3.0, 1.0);
	c *= 1.0 - much * smoothstep(0.35, 1.15, length(p)) * 0.75;
	c += (hash(UV * 1531.0 + fract(t) * 37.0) - 0.5) * 0.035 * much;
	c *= 1.0 - black;
	float bar = 0.115 * much;
	if (UV.y < bar || UV.y > 1.0 - bar) {
		c = vec3(0.0);
	}
	COLOR = vec4(c, 1.0);
}
