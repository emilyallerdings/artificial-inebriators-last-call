shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_disabled; // From below as well: some ledges are under other land.
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lichen : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0); uniform float gain = 2.0; uniform float water_y = -1.1;
varying vec3 wp; varying vec3 wn;

vec3 tri(sampler2D t, vec3 p, vec3 w) { return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z; }
vec3 bump(sampler2D t, vec3 p, vec3 w, vec3 n, float k) {
	vec2 a = (texture(t, p.zy).rg - 0.5) * k; vec2 b = (texture(t, p.xz).rg - 0.5) * k; vec2 c = (texture(t, p.xy).rg - 0.5) * k;
	return normalize(n + vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c.x, c.y, 0.0) * w.z);
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 n = normalize(wn) * (FRONT_FACING ? 1.0 : -1.0); vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z;
	vec3 p = wp * 0.218;
	vec3 g = texture(grass, p.xz).rgb; vec3 l = texture(lichen, p.xz * 0.8).rgb; vec3 r = tri(rock, p * vec3(0.55), w);
	float big = texture(noise, wp.xz * 0.011).r;
	g *= mix(0.78, 1.18, big);
	vec3 k = COLOR.rgb * vec3(1.29, 1.27, 0.76) + vec3(r.g, g.g, l.g) * 0.5;
	k.r += smoothstep(0.80, 0.62, n.y) * 2.0;
	float top = max(k.r, max(k.g, k.b)) - 0.16;
	k = max(k - top, 0.0); k /= k.r + k.g + k.b;
	vec3 c = r * vec3(0.52, 0.86, 1.0) * k.r + g * vec3(0.80, 1.16, 0.9) * k.g + l * vec3(0.8, 0.9, 0.8) * k.b;
	float wet = 1.0 - smoothstep(0.0, 0.7, wp.y - water_y + (big - 0.5) * 0.5);
	c *= mix(1.0, 0.55, wet);
	ALBEDO = c * tint * gain;
	NORMAL = normalize((VIEW_MATRIX * vec4(bump(mud_n, p, w, n, 0.7), 0.0)).xyz);
	ROUGHNESS = 1.0;
}
