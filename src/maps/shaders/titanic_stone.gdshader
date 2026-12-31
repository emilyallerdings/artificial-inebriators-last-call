shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_disabled;
uniform sampler2D body : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D body_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool by_uv = false; uniform float metres = 0.142; uniform float bias = -1.0;
uniform vec3 tint : source_color = vec3(1.0); uniform float gain = 2.0; uniform float moss_gain = 2.0;
varying vec3 wp; varying vec3 wn;

vec3 tri(sampler2D t, vec3 p, vec3 w) { return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z; }
vec3 bump(sampler2D t, vec3 p, vec3 w, vec3 n, float k) {
	vec2 a = (texture(t, p.zy).rg - 0.5) * k; vec2 b = (texture(t, p.xz).rg - 0.5) * k; vec2 c = (texture(t, p.xy).rg - 0.5) * k;
	return normalize(n + vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c.x, c.y, 0.0) * w.z);
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 n = normalize(wn); vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z;
	vec3 p = wp * metres; vec3 c; vec3 nn;
	if (by_uv) { c = texture(body, UV).rgb; nn = bump(body_n, wp * 0.3, w, n, 0.25); }
	else { c = tri(body, p, w); nn = bump(body_n, p, w, n, 1.2); }
	vec3 g = texture(moss, wp.xz * 0.218).rgb;
	float b = bias < 0.0 ? COLOR.r : bias;
	float on = smoothstep(b - 0.05, b + 0.16, n.y + (c.g - 0.3) * 0.25);
	ALBEDO = mix(c * tint * gain, g * vec3(0.80, 1.16, 0.9) * moss_gain, on);
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
