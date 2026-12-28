shader_type spatial;
// Artificial rock as zoos build it: large smooth faces, long cracks, dark streaks of water, moss on top. Laid by the world, so that blocks set into each other look like one. COLOR tints.
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_nm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 stone : source_color = vec3(0.50, 0.43, 0.38);
uniform float mossy = 0.35;
varying vec3 at;
varying vec3 way;
float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize(mat3(MODEL_MATRIX) * NORMAL);
	TANGENT = normalize(cross(NORMAL, vec3(0.0, 0.0, 1.0)) + vec3(0.0001));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}
void fragment() {
	vec3 a = abs(way);
	vec2 uv = a.y > 0.65 ? at.xz : (a.x > a.z ? at.zy : at.xy);
	float g = dot(texture(grain, uv / 1.9).rgb, vec3(0.33)) * 0.6 + dot(texture(grain, uv / 0.53).rgb, vec3(0.33)) * 0.4;
	float broad = n3(at * 0.45);
	float mid = n3(at * 1.6 + 7.0);
	// A crack runs where the noise crosses its middle.
	float w = 0.007 + length(fwidth(at)) * 0.35;
	float bend = n3(at * vec3(0.55, 0.28, 0.55) + 3.0) * 0.8 + mid * 0.2;
	float crack = 1.0 - smoothstep(0.0, w, abs(bend - 0.5));
	float streak = n3(vec3(at.x * 2.6, at.y * 0.16, at.z * 2.6)) * (1.0 - smoothstep(0.3, 0.7, way.y));
	vec3 c = stone * COLOR.rgb * (0.62 + 0.5 * broad) * (0.25 + g * 1.75);
	c = mix(c, c * vec3(1.18, 1.0, 0.82), smoothstep(0.45, 0.75, mid));
	c *= 1.0 - 0.45 * smoothstep(0.55, 0.85, streak);
	c *= 1.0 - 0.42 * crack * smoothstep(0.35, 0.6, n3(at * 0.8 + 11.0));
	float moss = smoothstep(0.62, 0.9, way.y) * smoothstep(0.5, 0.68, n3(at * 0.9 + 20.0) * 0.7 + g * 0.5) * mossy;
	c = mix(c, vec3(0.10, 0.13, 0.04) * (0.6 + g), moss);
	ALBEDO = c;
	ROUGHNESS = 0.92 - 0.25 * smoothstep(0.55, 0.85, streak);
	SPECULAR = 0.3;
	NORMAL_MAP = texture(grain_nm, uv / 1.9).rgb;
	NORMAL_MAP_DEPTH = 1.3;
}
