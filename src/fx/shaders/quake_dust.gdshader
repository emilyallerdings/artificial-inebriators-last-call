shader_type spatial;
// Clouds that take the light of the place: the picture says how much of it gets through from each of six sides.
// The first ones run along the ground as a wall, the others go up in the middle. No hard edge where they touch things.
render_mode skip_vertex_transform, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
#include "res://src/fx/shaders/quake.gdshaderinc"
uniform sampler2D dust_a : filter_linear_mipmap, repeat_disable; // right, top, back, cover
uniform sampler2D dust_b : filter_linear_mipmap, repeat_disable; // left, bottom, front
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(0.62, 0.55, 0.47, 1.0);
uniform float skirt = 30.0; // How many of them are the wall.
uniform float amount = 1.0;
varying flat float turn;
varying flat float stage;
varying flat float cover;
varying flat float flip;
varying flat float soft;
varying vec3 from_right;
varying vec3 from_left;

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 r = h3(id * 1.7 + 500.0), q = h3(id * 1.7 + 700.0);
	bool low = id < skirt;
	float a = low ? (id + r.x * 0.8) / skirt * TAU : r.x * TAU;
	vec3 way = vec3(cos(a), 0.0, sin(a));
	float lasts, size;
	vec3 p;
	float t = age - (low ? 0.02 : 0.03 * q.z);
	if (low) {
		lasts = mix(0.9, 1.9, r.y) * mix(0.75, 1.25, power);
		float drag = 4.2;
		float gone = (1.0 - exp(-t * drag)) / drag;
		float near = 0.16 + 0.2 * q.x;
		p = way * radius * (near + (0.6 + 0.42 * q.y) * drag * gone) ;
		size = radius * mix(0.13, 0.3, 1.0 - exp(-t * 2.6)) * mix(0.75, 1.25, r.z);
		p.y = land(p.xz / radius).x + size * 0.42 + 0.25 * t * q.z;
	} else {
		lasts = mix(0.7, 1.7, r.y) * mix(0.7, 1.25, power);
		float drag = 3.0;
		float gone = (1.0 - exp(-t * drag)) / drag;
		float up = mix(4.0, 21.0, power) * mix(0.12, 1.1, q.x * q.x);
		p = way * radius * (0.16 * r.z + 0.75 * gone * (1.0 - 0.75 * q.x)) + vec3(0.0, up * gone + 0.2, 0.0) ;
		p += down * 0.45 * t * t;
		size = mix(0.5, 1.5, power) * mix(0.7, 1.9, 1.0 - exp(-t * 2.2)) * mix(0.7, 1.3, r.z);
		p.y += land(vec2(0.0)).x;
	}
	float x = clamp(t / lasts, 0.0, 1.0);
	stage = pow(x, 0.8) * 14.99;
	cover = smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.45, 1.0, x)) * amount * (low ? 0.72 : 0.56);
	flip = q.y > 0.5 ? 1.0 : -1.0;
	turn = (h1(id * 3.1 + 60.0) - 0.5) * TAU + (q.x - 0.5) * 0.9 * (1.0 - exp(-t * 1.5));
	soft = size;
	vec2 c = VERTEX.xy * 2.0;
	vec2 o = vec2(c.x * cos(turn) - c.y * sin(turn), c.x * sin(turn) + c.y * cos(turn)) * size;
	vec3 view = (VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0)).xyz + vec3(o, 0.0);
	if (t <= 0.0 || x >= 1.0) { view = vec3(0.0, 0.0, 1000.0); }
	VERTEX = view;
	NORMAL = vec3(0.0, 0.0, 1.0);
	// Never in the way right in front of the eye.
	cover *= smoothstep(0.6, 3.2, -view.z);
}

void fragment() {
	vec2 uv = vec2(flip > 0.0 ? UV.x : 1.0 - UV.x, UV.y);
	float f = floor(stage);
	vec2 c0 = (vec2(mod(f, 4.0), floor(f / 4.0)) + clamp(uv, 0.004, 0.996)) / 4.0;
	float f1 = min(f + 1.0, 15.0);
	vec2 c1 = (vec2(mod(f1, 4.0), floor(f1 / 4.0)) + clamp(uv, 0.004, 0.996)) / 4.0;
	float k = fract(stage);
	vec4 ta = mix(texture(dust_a, c0), texture(dust_a, c1), k);
	vec3 tb = mix(texture(dust_b, c0), texture(dust_b, c1), k).rgb;
	from_right = flip > 0.0 ? ta.rgb : vec3(tb.r, ta.gb);
	from_left = flip > 0.0 ? tb : vec3(ta.r, tb.gb);
	float raw = texture(depth, SCREEN_UV).r;
	vec4 back = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float gap = VERTEX.z - back.z / back.w;
	ALPHA = clamp(ta.a * cover, 0.0, 1.0) * smoothstep(0.0, 0.3 * soft + 0.05, gap);
	ALBEDO = tint.rgb;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + vec3(0.0, 0.0, 0.6));
	AO = 0.25 + 0.75 * (from_right.g * 0.6 + from_left.b * 0.4);
}

void light() {
	float c = cos(turn), s = sin(turn);
	vec3 l = vec3(LIGHT.x * c + LIGHT.y * s, -LIGHT.x * s + LIGHT.y * c, LIGHT.z);
	vec3 a = max(l, 0.0), b = max(-l, 0.0);
	float got = dot(a * a, vec3(from_right.r, from_right.g, from_left.b)) + dot(b * b, vec3(from_left.r, from_left.g, from_right.b * 1.3));
	vec3 lamp = LIGHT_COLOR * ATTENUATION / PI;
	lamp /= 1.0 + 1.5 * max(lamp.r, max(lamp.g, lamp.b)); // Right next to a lamp it would burn out.
	DIFFUSE_LIGHT += lamp * got * 1.35;
}
