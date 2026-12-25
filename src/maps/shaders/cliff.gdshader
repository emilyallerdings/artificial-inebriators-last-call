shader_type spatial;
render_mode cull_disabled;
// Distant rock: photographed stone in tilted bands, pale ledges, and haze that is thickest at the foot.
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 dark : source_color = vec4(0.3, 0.25, 0.3, 1.0);
uniform vec4 pale : source_color = vec4(0.6, 0.5, 0.45, 1.0);
uniform vec4 haze : source_color = vec4(0.4, 0.35, 0.5, 1.0);
uniform float mist = 0.4;
uniform float foot = 0.0;
uniform float tall = 20.0;
uniform float metres = 9.0;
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
}
void fragment() {
	float along = atan(wp.z, wp.x) * length(wp.xz);
	vec3 t = mix(texture(stone, vec2(along, wp.y) / metres).rgb, texture(stone, wp.xz / metres).rgb, smoothstep(0.5, 0.85, abs(wn.y)));
	float grit = dot(t, vec3(0.4));
	float band = n2(vec2(along * 0.012, wp.y * 0.55 + n2(vec2(along * 0.05, 3.0)) * 3.0));
	vec3 c = mix(dark.rgb, pale.rgb, smoothstep(0.3, 0.75, band)) * (0.45 + grit * 1.5);
	c = mix(c, pale.rgb * 1.15, smoothstep(0.55, 0.9, wn.y) * 0.6);
	float k = clamp(mist + (1.0 - mist) * 0.75 * exp(-max(wp.y - foot, 0.0) / tall * 3.2), 0.0, 1.0);
	ALBEDO = c * (1.0 - k);
	EMISSION = haze.rgb * k;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
