shader_type spatial;
// A stream of a drink running round somebody (drink_swirl.gd). The mesh is only a grid: UV.x along it, tail to head, UV.y round it.
render_mode cull_back, depth_draw_always, shadows_disabled;
#include "res://src/fx/shaders/drink_liquid.gdshaderinc"

uniform float ring = 0.75; // How far from the middle.
uniform float turns = 1.1;
uniform float rise = 0.6;
uniform float wide = 0.085;
uniform float coil = 0.0; // Above 0: a thin one that winds round the big one this far out.
uniform float grown = 1.0; // 0-1: how much of it has poured out yet, from the head back.
uniform float dry = 0.0; // 0-1: falls apart into drops.
uniform float now = 0.0;
uniform float seed = 0.0;

varying vec2 skin;
varying float up;
varying float torn;

vec3 middle(float u) {
	float a = (u - 1.0) * turns * TAU;
	float s = now + seed;
	float r = ring + 0.045 * sin(a * 2.3 - s * 2.6) + 0.02 * sin(a * 5.1 + s * 3.7);
	float y = (u - 0.5) * rise + 0.06 * sin(a * 1.7 - s * 2.1) + 0.022 * sin(a * 4.3 - s * 4.4);
	if (coil > 0.0) {
		float w = u * 24.0 - s * 5.0;
		float off = coil * (0.75 + 0.35 * sin(u * 9.0 + s * 2.0));
		r += cos(w) * off;
		y += sin(w) * off;
	}
	return vec3(sin(a) * r, y, cos(a) * r);
}

float girth(float u) {
	float s = now + seed;
	float flow = u * 9.0 - s * 2.2; // Lumps run towards the tail: the head pulls ahead of them.
	float n = noise3(vec3(flow, seed * 3.1, s * 0.35)) * 0.62 + noise3(vec3(flow * 2.9, seed, s * 0.7)) * 0.38;
	float from = 1.0 - grown;
	float along = clamp((u - from) / max(grown, 0.001), 0.0, 1.0);
	float shape = pow(along, 0.75) * 1.05;
	float need = mix(0.66, 0.0, smoothstep(0.0, 0.42, along)); // At the tail only the lumps are left of it, each a drop of its own.
	need = max(need, dry * 0.95);
	float left = clamp((n - need + 0.12) / (1.0 - need + 0.12), 0.0, 1.0);
	float tip = sqrt(clamp((1.0 - u) * 22.0, 0.0, 1.0)); // Round in front, not cut off.
	return wide * shape * tip * sqrt(left) * (0.78 + 0.5 * n) * step(0.001, grown);
}

vec3 place(float u, float v) {
	vec3 c = middle(u);
	vec3 along = normalize(middle(u + 0.004) - middle(u - 0.004));
	vec3 out_ = normalize(vec3(c.x, 0.0, c.z));
	out_ = normalize(out_ - along * dot(out_, along));
	vec3 high = cross(along, out_);
	// Flat like something poured, and turning over as it goes.
	float w = u * 7.0 - (now + seed) * 1.1;
	float a = v * TAU;
	vec2 oval = vec2(cos(a) * (coil > 0.0 ? 1.0 : 0.72), sin(a) * (coil > 0.0 ? 1.0 : 1.35));
	oval = mat2(vec2(cos(w * 0.5), sin(w * 0.5)), vec2(-sin(w * 0.5), cos(w * 0.5))) * oval;
	float dents = 1.0 + 0.2 * (noise3(vec3(u * 22.0 - (now + seed) * 4.5, cos(a) * 1.4 + 2.0, sin(a) * 1.4 + 2.0)) - 0.5);
	return c + (out_ * oval.x + high * oval.y) * girth(u) * dents;
}

void vertex() {
	float u = UV.x;
	float v = UV.y;
	vec3 p = place(u, v);
	vec3 du = place(u + 0.003, v) - place(u - 0.003, v);
	vec3 dv = place(u, v + 0.02) - place(u, v - 0.02);
	vec3 n = cross(dv, du);
	vec3 plain = p - middle(u);
	n = dot(n, n) > 1e-14 ? normalize(n) : vec3(0.0, 1.0, 0.0);
	if (dot(n, plain) < 0.0) n = -n;
	NORMAL = n;
	VERTEX = p;
	up = (MODEL_NORMAL_MATRIX * n).y;
	torn = girth(u) / wide;
	skin = vec2(u * turns * ring * 125.0 - now * 14.0, v * 10.0);
}

void fragment() {
	float head = froth * smoothstep(0.58, 0.8, up + 0.35 * (noise3(vec3(skin * 0.35, now * 0.3)) - 0.5)) * smoothstep(0.1, 0.35, torn);
	vec3 a;
	vec3 g;
	float r;
	liquid(normalize(NORMAL), VIEW, SCREEN_UV, FRAGCOORD.z, skin, head, a, g, r);
	ALBEDO = a;
	EMISSION = g;
	ROUGHNESS = r;
	SPECULAR = mix(0.4, 0.15, head);
	ALPHA = 1.0;
}
