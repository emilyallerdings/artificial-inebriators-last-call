shader_type spatial;
// A splash of something on the floor: a ragged edge, a few drops around it, and wet. On a PlaneMesh; seed makes each one different.
render_mode cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(0.2, 0.0, 0.01);
instance uniform float seed = 0.0;

float drop(vec2 p, vec2 at, float r) {
	return r * r / max(dot(p - at, p - at), 0.0004);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float edge = 0.5 + 0.09 * sin(a * 3.0 + seed) + 0.06 * sin(a * 7.0 + seed * 2.3) + 0.035 * sin(a * 13.0 - seed * 1.7);
	float f = pow(edge / max(length(p), 0.01), 3.0);
	for (int i = 0; i < 6; i++) {
		float k = float(i) * 1.05 + sin(seed * 3.1 + float(i) * 5.0) * 0.4;
		f += drop(p, vec2(cos(k), sin(k)) * (0.66 + 0.2 * sin(seed + float(i) * 2.7)), 0.05 + 0.03 * sin(seed * 5.0 + float(i) * 3.3));
	}
	if (f < 1.0) {
		discard;
	}
	float deep = smoothstep(1.0, 2.2, f);
	ALBEDO = color * mix(1.5, 0.75, deep);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(p.x, 0.0, p.y, 0.0)).xyz * (1.0 - deep) * 0.7); // Its rim is round.
}
