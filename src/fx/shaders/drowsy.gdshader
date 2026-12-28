shader_type canvas_item;
// Somebody who can hardly keep their eyes open: the picture leans and swims, goes soft towards the edges, and the lids sink.
uniform sampler2D view : filter_linear, repeat_disable;
uniform float strong = 0.0;
uniform float lids = 0.0; // How much of the height each of them covers.
uniform float t = 0.0;
uniform float wide = 1.78;

vec3 look(vec2 uv) { return texture(view, clamp(uv, vec2(0.001), vec2(0.999))).rgb; }

void fragment() {
	vec2 p = (UV - 0.5) * vec2(wide, 1.0);
	float lean = 0.042 * sin(t * 1.25) * strong;
	p = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * p;
	p *= 1.0 - 0.075 * strong; // Closer, so that the corners aren't empty.
	p += vec2(sin(t * 1.7), 0.7 * sin(t * 2.3 + 1.0)) * 0.017 * strong;
	p += vec2(sin(p.y * 7.0 + t * 2.1), sin(p.x * 6.0 + t * 1.6)) * 0.0055 * strong;
	vec2 uv = p / vec2(wide, 1.0) + 0.5;
	float soft = (0.0008 + 0.007 * smoothstep(0.1, 0.75, length(p))) * strong * (1.0 + lids * 2.0);
	vec3 c = look(uv) * 1.5;
	float all = 1.5;
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 2.399963;
		vec2 o = vec2(cos(a) / wide, sin(a)) * soft * sqrt(float(i) + 1.0) * 0.6;
		c += look(uv + o);
		all += 1.0;
	}
	c /= all;
	vec2 twice = vec2(0.009 * sin(t * 1.1), 0.004) * strong; // Sees a little double.
	c = mix(c, look(uv + twice), 0.28 * strong);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(0.86, 0.9, 1.08), 0.3 * strong);
	float curve = 0.11 * pow(abs(UV.x - 0.5) * 2.0, 2.0) * smoothstep(0.0, 0.1, lids);
	float shut = max(smoothstep(0.09, -0.03, UV.y - lids - curve), smoothstep(0.09, -0.03, (1.0 - UV.y) - lids * 0.8 - curve));
	COLOR = vec4(c * (1.0 - 0.9 * shut * smoothstep(0.0, 0.06, lids)), 1.0);
}
