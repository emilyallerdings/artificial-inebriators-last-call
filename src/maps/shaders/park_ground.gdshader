shader_type spatial;
// The ground of a real place (parts/real_place.gd), laid over the world from above. where: red bare earth, green gravel path, blue paving, alpha 0 asphalt. COLOR.r: how much leaf litter lies there.
uniform sampler2D where : filter_linear, repeat_disable;
uniform vec4 area; // x, z of its corner, width, depth.
uniform float lush = 0.0; // 0 dry grass, 1 green.
uniform vec3 paving_tint = vec3(0.76, 0.73, 0.69);
uniform vec3 earth_tint = vec3(0.26, 0.215, 0.150);
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paving_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D asphalt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_nm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_nm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float grey(vec3 c) { return dot(c, vec3(0.3, 0.6, 0.1)); }
void vertex() {
	at = VERTEX;
	TANGENT = vec3(1, 0, 0);
	BINORMAL = vec3(0, 0, 1);
}
void fragment() {
	vec2 p = at.xz;
	vec2 q = vec2(p.y, -p.x) * 0.37 + 5.3; // A second, larger and turned copy, so that nothing repeats visibly.
	vec4 w = texture(where, (p - area.xy) / area.zw);
	float rough = n2(p * 1.7) * 0.6 + n2(p * 6.0) * 0.4;
	float broad = n2(p * 0.09) * 0.6 + n2(p * 0.31 + 9.0) * 0.4;
	float mixer = smoothstep(0.3, 0.7, n2(p * 0.4 + 3.0));
	// Dry grass in the open, greener here and there.
	float blades = grey(mix(texture(grass_tex, p / 1.7).rgb, texture(grass_tex, q / 1.3).rgb, mixer));
	vec3 dry = mix(vec3(0.205, 0.175, 0.085), vec3(0.115, 0.135, 0.048), smoothstep(0.35, 0.72, broad));
	dry = mix(dry, mix(vec3(0.085, 0.125, 0.038), vec3(0.058, 0.092, 0.030), broad), lush);
	vec3 c = dry * (0.35 + blades * 4.2);
	vec3 soil = mix(texture(earth_tex, p / 2.3).rgb, texture(earth_tex, q / 1.9).rgb, mixer);
	float g_soil = grey(soil);
	// Under trees: earth, brown leaves, some moss.
	vec3 fallen = mix(vec3(0.16, 0.10, 0.055), vec3(0.26, 0.17, 0.085), h2(floor(p * 9.0 + n2(p * 5.0) * 3.0)));
	vec3 litter = mix(soil * vec3(0.75, 0.68, 0.55), fallen, smoothstep(0.45, 0.62, rough));
	litter = mix(litter, dry * (0.3 + blades * 3.4), smoothstep(0.52, 0.8, broad) * 0.65);
	c = mix(c, litter, smoothstep(0.25, 0.8, COLOR.r + (rough - 0.5) * 0.5));
	// Bare, light earth.
	float bare = smoothstep(0.42, 0.85, w.r + (rough - 0.5) * 0.45 + (0.18 - blades) * 0.5);
	c = mix(c, earth_tint * (0.72 + g_soil * 1.3) * (0.88 + 0.24 * broad), bare);
	// Gravel path, edges worn into the grass.
	float stony = smoothstep(0.36, 0.62, w.g + (rough - 0.5) * 0.35);
	float grit = grey(mix(texture(gravel_tex, p / 1.3).rgb, texture(gravel_tex, q * 1.9).rgb, 0.5));
	c = mix(c, mix(vec3(0.27, 0.24, 0.20), vec3(0.20, 0.17, 0.135), broad) * (0.62 + grit * 1.5), stony);
	float slabs = smoothstep(0.45, 0.55, w.b);
	c = mix(c, texture(paving_tex, p / 2.4).rgb * paving_tint * (0.85 + 0.3 * broad), slabs);
	float tar = smoothstep(0.45, 0.55, 1.0 - w.a);
	c = mix(c, texture(asphalt_tex, p / 3.0).rgb * 0.9 * (0.85 + 0.3 * broad), tar);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.85, max(slabs, tar));
	SPECULAR = 0.25;
	NORMAL_MAP = mix(texture(grass_nm, p / 1.7).rgb, texture(earth_nm, p / 2.3).rgb, max(bare, stony));
	NORMAL_MAP_DEPTH = mix(0.9, 0.12, max(slabs, tar));
}
