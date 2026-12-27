shader_type spatial;
// Fans of dirt that shoot up round the middle, hang, and come down again.
render_mode skip_vertex_transform, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
#include "res://src/fx/shaders/quake.gdshaderinc"
uniform sampler2D spray : filter_linear_mipmap, repeat_disable;
uniform sampler2D floor_color : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 floor_tint : source_color = vec4(1.0);
varying flat float cell;
varying flat float x;

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 r = h3(id * 2.3 + 900.0), q = h3(id * 2.3 + 950.0);
	float a = (id * 2.399) + r.x;
	vec3 way = vec3(cos(a), 0.0, sin(a));
	float ring = mix(0.03, 0.5, r.y);
	float t = age - when(ring);
	float lasts = mix(0.5, 0.95, q.x) * mix(0.8, 1.3, power);
	x = t / lasts;
	float tall = mix(2.4, 9.5, power) * mix(0.55, 1.15, r.z) * (1.0 - ring * 0.8) * (down.y > -0.5 ? 0.55 : 1.0);
	float up = 1.0 - pow(1.0 - clamp(x, 0.0, 1.0), 4.0);
	vec3 axis = normalize(vec3(0.0, 1.0, 0.0) + way * (0.06 + ring * 1.1) + (q - 0.5) * 0.25);
	vec3 p0 = way * ring * radius;
	p0.y = land(p0.xz / radius).x - 0.1;
	vec3 vb = (VIEW_MATRIX * MODEL_MATRIX * vec4(p0 + down * tall * 0.55 * x * x, 1.0)).xyz;
	vec3 va = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(axis, 0.0)).xyz);
	vec3 vs = normalize(cross(va, vb) + vec3(0.0001, 0.0, 0.0));
	vec3 v = vb + va * (VERTEX.y + 0.5) * tall * up + vs * VERTEX.x * tall * (0.65 + 0.6 * x) * (q.y > 0.5 ? 1.0 : -1.0);
	if (t <= 0.0 || x >= 1.0) { v = vec3(0.0, 0.0, 1000.0); }
	cell = floor(q.z * 3.99);
	VERTEX = v;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec4 s = texture(spray, (vec2(mod(cell, 2.0), floor(cell / 2.0)) + clamp(UV, 0.004, 0.996)) * 0.5);
	vec3 mean = textureLod(floor_color, vec2(0.5), 12.0).rgb * floor_tint.rgb;
	ALBEDO = mix(vec3(0.24, 0.2, 0.16), mean, 0.25) * mix(0.25, 1.15, s.r);
	ALPHA = smoothstep(x * 0.75, x * 0.75 + 0.25, s.a) * (1.0 - smoothstep(0.6, 1.0, x));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + vec3(0.0, 0.0, 0.8));
	BACKLIGHT = ALBEDO * 0.35;
	ROUGHNESS = 1.0;
}
