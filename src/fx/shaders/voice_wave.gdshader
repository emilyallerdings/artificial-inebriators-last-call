shader_type spatial;
// Something he said, flying along: a letter bent out of a glowing tube, or a ring of bars that jump like the ones on a stereo.
render_mode unshaded, cull_back, shadows_disabled, depth_prepass_alpha;
uniform vec3 color : source_color = vec3(1.0);
uniform float age = 0.0;
uniform float fade = 1.0;
uniform float shiver = 9.0; // How finely it trembles: more is shriller.
uniform float bars = 0.0;

void vertex() {
	float r = length(VERTEX.xy);
	if (bars > 0.5) {
		float a = atan(VERTEX.y, VERTEX.x);
		VERTEX.xy *= 1.0 + step(0.92, r) * 0.42 * abs(sin(age * 21.0 + sin(floor(a * 6.4) * 12.9) * 7.0));
	} else {
		VERTEX.x += 0.026 * sin(VERTEX.y * shiver + age * 38.0);
		VERTEX.y += 0.026 * sin(VERTEX.x * shiver - age * 33.0);
	}
}

void fragment() {
	float core = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(color * color * 1.6, color * 0.6 + vec3(1.5), core * 0.7);
	ALPHA = fade;
}
