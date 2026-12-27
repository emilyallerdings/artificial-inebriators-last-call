shader_type spatial;
// The floor in pieces: they jump as the blow passes under them, tip away from the middle, settle, and sink back at the end.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://src/fx/shaders/quake.gdshaderinc"
#include "res://src/fx/shaders/quake_look.gdshaderinc"
varying vec3 home; // Where this bit of floor was before.
varying vec3 home_n;
varying vec3 own; // Place on the piece, metres.
varying vec3 own_n;
varying float worn;
varying float side;

vec3 spin(vec3 v, vec3 k, float a) { return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a)); }

void vertex() {
	vec2 mid = CUSTOM0.xy;
	float id = CUSTOM0.z * 311.0;
	float d = length(mid);
	vec2 way = d > 0.001 ? mid / d : vec2(1.0, 0.0);
	vec3 r = h3(id);
	vec2 g = land(mid);
	float reach = 0.5 + 0.62 * pow(h1(id + 5.0), 0.6); // Whole in the middle, then fewer and fewer.
	float t = age - when(d);
	float thick = mix(0.16, 0.5, power) * (0.7 + 0.6 * r.x);
	float rim = smoothstep(0.08, 0.6, d) * smoothstep(1.02, 0.66, d);
	// Springs up past its place and rings out.
	float up = t <= 0.0 ? 0.0 : 1.0 - exp(-t * 9.0) * cos(t * 17.0);
	float hop = t <= 0.0 ? 0.0 : max(0.0, 1.0 - pow(t / (0.13 + 0.13 * power) - 1.0, 2.0)) * (0.15 + 0.95 * power) * r.y * (0.35 + rim);
	float tip = (radians(7.0) + radians(25.0) * rim * (0.55 + 0.75 * r.z)) * mix(0.65, 1.0, power);
	tip = min(tip, 0.75);
	float lift = (0.02 + rim * mix(0.09, 0.34, power) * (0.5 + 0.9 * r.y));
	float bye = smoothstep(life - 1.25 - 0.45 * r.x, life - 0.2, age);
	vec3 p = vec3((VERTEX.x - mid.x) * radius, VERTEX.y * thick, (VERTEX.z - mid.y) * radius) * 0.985;
	own = p + r * 9.0;
	own_n = NORMAL;
	vec3 axis = normalize(vec3(way.y, 0.0, -way.x) + (r - 0.5) * 0.7);
	float wild = hop * (r.z - 0.5) * 1.6;
	p = spin(p, axis, tip * up + wild);
	NORMAL = spin(NORMAL, axis, tip * up + wild);
	home = (MODEL_MATRIX * vec4(VERTEX.x * radius, g.x, VERTEX.z * radius, 1.0)).xyz;
	home_n = normalize(mat3(MODEL_MATRIX) * vec3(0.0, 1.0, 0.0));
	p += vec3(mid.x * radius, g.x + lift * up + hop, mid.y * radius);
	p.xz += way * up * 0.05 * radius * rim * power;
	p.y -= bye * (thick + lift + 0.35);
	if (t <= 0.0 || g.y < 0.98 || d > reach || age >= life) { p = vec3(0.0, -400.0, 0.0) ; }
	VERTEX = p;
	worn = COLOR.r;
	side = COLOR.g;
}

void fragment() {
	vec2 fu = floor_uv(home, home_n);
	vec3 a = abs(own_n);
	vec2 ru = (a.y > 0.6 ? own.xz : (a.x > a.z ? own.zy : own.xy)) * 0.75;
	vec3 top = texture(floor_color, fu).rgb * floor_tint.rgb;
	vec3 core = inside(ru);
	float grit = texture(rock_color, ru * 2.3).g;
	float broken = smoothstep(0.2, 0.7, side + worn * 0.4 * smoothstep(0.2, 0.7, grit));
	vec3 c = mix(top, core * 1.05, broken);
	c = mix(c, core * 1.1, worn * worn * 0.25 * (1.0 - side)); // Fresh edges are pale.
	float powder = smoothstep(0.3, 0.75, texture(rock_color, home.xz * 0.21).g + 0.12) * (1.0 - side) * 0.35;
	c = mix(c, vec3(0.36, 0.33, 0.29), powder);
	ALBEDO = c;
	ROUGHNESS = mix(texture(floor_rough, fu).r, 0.93, max(broken, powder));
	SPECULAR = mix(0.4, 0.12, broken);
	vec3 n = normalize(NORMAL);
	vec3 n_in = bump(n, VERTEX, ru, texture(rock_normal, ru).rgb, 1.7);
	vec3 n_top = bump(n, VERTEX, fu, texture(floor_normal, fu).rgb, 1.0);
	NORMAL = side > 0.6 ? n_in : normalize(mix(n_top, n, worn * 0.8));
	AO = mix(1.0, 0.45, side * smoothstep(0.0, -0.3, own_n.y + 0.2));
	AO_LIGHT_AFFECT = 0.5;
}
