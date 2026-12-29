shader_type canvas_item;
// The camera of something that flies: heat is white, everything else is grey, seen on an old tube. People get their glow from hot.gdshader.
uniform sampler2D view : filter_linear, repeat_disable;
uniform float strong = 1.0; // 0-1
uniform float tube = 1.0;   // How much of an old screen it is: blur, lines, bent corners.
uniform float t = 0.0;
uniform vec2 px = vec2(1920.0, 1080.0);

float grey(vec2 uv) { return dot(texture(view, clamp(uv, vec2(0.001), vec2(0.999))).rgb, vec3(0.32, 0.56, 0.12)); }
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 p = UV - 0.5;
	vec2 uv = 0.5 + p * (1.0 + 0.07 * tube * dot(p, p) * 2.0);
	uv.x += tube * 0.0009 * sin(uv.y * 90.0 + t * 23.0) + tube * 0.004 * step(0.992, rnd(vec2(floor(uv.y * 60.0), floor(t * 14.0))));
	vec2 o = (0.7 + 1.5 * tube) / px * (px.y / 1080.0);
	float g = grey(uv) * 0.24;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		g += grey(uv + vec2(cos(a), sin(a)) * o * (1.0 + float(i % 2))) * 0.095;
	}
	// The cold world, flat and dark; whatever burns goes past the end of the scale.
	float hot = smoothstep(0.80, 0.97, g);
	float cold = 0.10 + 0.50 * pow(clamp(g, 0.0, 1.0), 0.8);
	float v = mix(cold, 1.0, hot);
	v += (rnd(floor(UV * px / 2.0) + fract(t) * 61.0) - 0.5) * (0.05 + 0.05 * tube);
	v *= 1.0 - 0.17 * tube * (0.5 + 0.5 * sin(UV.y * px.y * 3.14159 / 2.0));
	v *= 1.0 + 0.05 * tube * sin((UV.y - t * 0.35) * 6.2832);
	v *= 1.0 - 0.75 * smoothstep(0.42, 0.86, length(p));
	COLOR = vec4(vec3(v) * vec3(0.97, 1.0, 0.98), strong);
}
