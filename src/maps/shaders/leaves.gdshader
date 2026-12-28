shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Leaves and grass: drawn as a leaf shape on a quad, swaying. Instance colour tints.
uniform vec4 tint : source_color = vec4(0.2, 0.4, 0.12, 1.0);
uniform vec4 tint2 : source_color = vec4(0.35, 0.5, 0.15, 1.0);
uniform float sway = 0.06;
uniform float blade = 0.0; // 1 for grass.
uniform float thin_from = 5.0; // Nearer to the camera than this there are no leaves,
uniform float thin_to = 12.0; // and farther than this all of them.
varying float pick;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = mix(1.0, 1.0 - UV.y, blade);
	VERTEX.x += sin(TIME * 1.6 + w.x * 0.8 + w.z * 0.6) * sway * k;
	VERTEX.z += cos(TIME * 1.3 + w.z * 0.9) * sway * 0.7 * k;
	pick = fract(sin(dot(floor(w.xyz * 3.0), vec3(12.98, 78.2, 37.7))) * 4375.5);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float leaf = 1.0 - abs(p.y) - pow(abs(p.x), 1.4) * 1.5;
	float grass = (1.0 - UV.y) < 1.0 ? (UV.y * 0.9 + 0.08) - abs(p.x) : 0.0;
	if (mix(leaf, grass, blade) < 0.0) discard;
	if (blade < 0.5) {
		float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (smoothstep(thin_from, thin_to, length(VERTEX)) < grain) discard;
	}
	ALBEDO = mix(tint.rgb, tint2.rgb, pick) * mix(1.0, 0.45 + 0.75 * (1.0 - UV.y), blade) * COLOR.rgb;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	BACKLIGHT = tint2.rgb * 0.45;
}
