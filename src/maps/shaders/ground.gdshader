shader_type spatial;
// A floor laid over the world from above: two sizes of the same material so it never tiles visibly, stains, puddles that mirror.
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 stain : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform float metres = 2.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0; // Share of the floor under puddles.
uniform float damp : hint_range(0.0, 1.0) = 0.0; // Overall sheen.
uniform float dirt : hint_range(0.0, 1.0) = 0.5;
uniform float ripples = 0.0;
varying vec3 wp;
varying vec3 wn;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 t = abs(wn.x) > 0.7 ? vec3(0, 0, 1) : vec3(1, 0, 0);
	TANGENT = normalize((inverse(MODEL_MATRIX) * vec4(t, 0.0)).xyz);
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}
void fragment() {
	vec3 a = abs(wn);
	vec2 uv = a.y > 0.6 ? wp.xz : (a.x > a.z ? wp.zy : wp.xy);
	vec2 u = uv / metres;
	float blend = smoothstep(0.35, 0.65, n2(uv * 0.23 + 3.0));
	vec2 u2 = vec2(u.y, -u.x) * 0.83 + 0.37;
	vec3 c = mix(texture(color_tex, u).rgb, texture(color_tex, u2).rgb, blend);
	vec3 nm = mix(texture(normal_tex, u).rgb, texture(normal_tex, u2).rgb, blend);
	float r = mix(texture(rough_tex, u).r, texture(rough_tex, u2).r, blend);
	float big = n2(uv * 0.35) * 0.6 + n2(uv * 1.3) * 0.3 + n2(uv * 5.0) * 0.1;
	c *= tint.rgb;
	c = mix(c, c * stain.rgb * 1.6, dirt * smoothstep(0.4, 0.8, big));
	float pool = wet > 0.0 && wn.y > 0.8 ? smoothstep(1.0 - wet - 0.05, 1.0 - wet + 0.03, n2(uv * 0.42 + 17.0) * 0.72 + n2(uv * 1.7) * 0.2 + (1.0 - c.g) * 0.08) : 0.0;
	float soak = max(damp * 0.6, pool);
	ALBEDO = c * mix(1.0, 0.5, soak);
	ROUGHNESS = mix(mix(r, r * 0.5, damp), 0.035, pool);
	SPECULAR = mix(0.45, 0.65, soak);
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = mix(1.0, 0.04, pool);
	if (ripples > 0.0 && pool > 0.01) {
		vec2 g = floor(uv * 2.5);
		float t = fract(TIME * 1.3 + h2(g));
		vec2 f = fract(uv * 2.5) - 0.5 - (vec2(h2(g + 3.0), h2(g + 9.0)) - 0.5) * 0.5;
		float w = sin((length(f) - t * 0.5) * 45.0) * smoothstep(0.12, 0.0, abs(length(f) - t * 0.4)) * (1.0 - t);
		NORMAL = normalize(NORMAL + vec3(f * w * ripples * pool * 1.5, 0.0));
	}
}
