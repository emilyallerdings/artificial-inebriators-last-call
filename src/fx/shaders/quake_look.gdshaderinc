// The floor's own material, so wood breaks into wood and tiles into tiles.
uniform sampler2D floor_color : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_rough : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 floor_tint : source_color = vec4(1.0);
uniform float floor_metres = 2.0;
uniform sampler2D rock_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

vec3 bump(vec3 n, vec3 p, vec2 uv, vec3 tex, float deep) {
	vec3 dx = dFdx(p), dy = dFdy(p);
	vec2 ux = dFdx(uv), uy = dFdy(uv);
	vec3 a = cross(dy, n), b = cross(n, dx);
	vec3 t = a * ux.x + b * uy.x, s = a * ux.y + b * uy.y;
	float k = max(dot(t, t), dot(s, s));
	if (k < 1e-16) { return n; }
	k = inversesqrt(k);
	vec2 m = (tex.xy * 2.0 - 1.0) * deep;
	return normalize(n + (t * k * m.x + s * k * m.y) * sign(dot(cross(dx, dy), n) + 1e-9) );
}
vec2 floor_uv(vec3 wp, vec3 wn) {
	vec3 a = abs(wn);
	vec3 p = wp / floor_metres;
	return a.y > 0.6 ? p.xz : (a.x > a.z ? p.zy * vec2(-1.0, -1.0) : p.xy * vec2(1.0, -1.0));
}
// What it is made of inside: rock, in the colour the floor has on average.
vec3 inside(vec2 uv) {
	vec3 mean = textureLod(floor_color, vec2(0.5), 12.0).rgb * floor_tint.rgb;
	float g = dot(texture(rock_color, uv).rgb, vec3(0.33));
	vec3 r = vec3(1.0, 0.95, 0.88) * (0.05 + g * 1.5);
	float m = max(dot(mean, vec3(0.33)), 0.001);
	vec3 hue = mix(vec3(1.0), mean / m, 0.32); // The colour, but never as strong or as pale as the floor itself.
	return r * hue * clamp(m * 2.4, 0.45, 0.95);
}
