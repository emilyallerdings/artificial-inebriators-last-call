shader_type spatial;
// What is under the floor: loose earth in the middle, and splits with real depth that run outward and close up again.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://src/fx/shaders/quake.gdshaderinc"
#include "res://src/fx/shaders/quake_look.gdshaderinc"
uniform sampler2D cracks : filter_linear_mipmap, repeat_disable;
uniform sampler2D gravel_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 at;
varying vec3 look; // From the eye, in the surface's own axes.
varying float there;

void vertex() {
	at = VERTEX.xz;
	vec2 g = land(at);
	there = g.y;
	VERTEX = vec3(at.x * radius, g.x + 0.07, at.y * radius);
	look = VERTEX - (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float split(vec2 p, float run, float close) {
	vec3 c = textureLod(cracks, p / 2.3 + 0.5, 0.0).rgb;
	float open = smoothstep(0.0, 0.16, run - c.g * 1.15) * close;
	return max(c.r - (1.0 - open), 0.0) * step(0.001, open) ;
}

void fragment() {
	float close = 1.0 - smoothstep(life - 1.3, life - 0.25, age);
	float run = front(age);
	float d = length(at);
	vec2 m = at * radius;
	float rough_edge = texture(gravel_color, m * 0.16 + seed).g * 0.5 + texture(rock_color, m * 0.5).g * 0.3;
	float soil = min(run, mix(0.68, 0.98, power) * close) - d + (rough_edge - 0.4) * 0.34;
	vec3 v = normalize(look);
	float deep = mix(0.14, 0.42, power) / radius; // Of the splits, in radii.
	vec2 slide = v.xz / max(-v.y, 0.22) * deep;
	// Walk down into the split until its wall is met.
	float low = 0.0;
	vec2 p = at;
	float s = split(p, run, close);
	bool in_split = s > 0.06;
	if (soil < 0.0 && !in_split) { discard; }
	if (there < 0.98) { discard; }
	if (in_split) {
		for (int i = 0; i < 12; i++) {
			low += 1.0 / 12.0;
			p = at + slide * low;
			s = split(p, run, close);
			if (s < low) { break; }
		}
	}
	vec2 gu = (soil > 0.0 ? at : p) * radius * 0.6;
	vec3 earth = texture(gravel_color, gu).rgb;
	vec3 wall = inside(p * radius * 1.1 + low * 0.4);
	vec3 c = in_split ? wall * mix(0.75, 0.03, smoothstep(0.0, 0.85, low)) : mix(inside(gu) , earth * 0.62, 0.6) * mix(0.55, 1.0, smoothstep(0.0, 0.16, soil));
	vec2 e = vec2(0.006, 0.0);
	vec3 n = in_split ? normalize(vec3(split(p + e.xy, run, close) - split(p - e.xy, run, close), 0.35, split(p + e.yx, run, close) - split(p - e.yx, run, close)))
		: vec3(0.0, 1.0, 0.0);
	ALBEDO = c;
	ROUGHNESS = 0.96;
	SPECULAR = in_split ? 0.05 : 0.2;
	vec3 vn = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	NORMAL = in_split ? vn : bump(vn, VERTEX, gu, texture(gravel_normal, gu).rgb, 1.8);
	AO = in_split ? 1.0 - 0.9 * low : 0.8;
	AO_LIGHT_AFFECT = 0.8;
}
