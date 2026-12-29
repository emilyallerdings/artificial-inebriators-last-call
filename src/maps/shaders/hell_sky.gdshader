shader_type spatial;
// The sky while the child is angry: blood-red clouds that turn round a black sun, with lightning inside. On a large ball round the map, drawn only where
// nothing else is. Lets the usual sky through while `much` is below 1.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;
#include "res://src/maps/shaders/hell_noise.gdshaderinc"
uniform float much = 0.0;
uniform float age = 0.0;
uniform float flash = 0.0;
uniform vec3 flash_way = vec3(0.0, 0.5, -1.0);
uniform vec3 eye_way = vec3(0.0, 0.6, -0.8); // Where the black sun stands.
varying vec3 way;

void vertex() {
	way = VERTEX;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = 0.000001 * POSITION.w; // Behind everything.
}

void fragment() {
	vec3 d = normalize(way);
	vec3 e = normalize(eye_way);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), e));
	vec3 up = cross(e, side);
	float off = acos(clamp(dot(d, e), -1.0, 1.0));
	vec2 p = vec2(dot(d, side), dot(d, up));
	// Everything is dragged round the sun, the closer the faster.
	float turn = 1.5 / (off + 0.32) + age * 0.16 / (off + 0.35);
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * normalize(p + 0.0001) * off;
	vec3 q = vec3(p * 2.6, age * 0.05);
	float bend = layers(q * 1.3 + 4.0, 3);
	float c = layers(q + bend * 1.6, 5);
	float fine = layers(q * 3.4 + vec3(bend * 2.0, 0.0, age * 0.1), 3);
	float cloud = smoothstep(0.28, 0.72, c * 0.8 + fine * 0.25);
	float low = smoothstep(0.32, -0.05, d.y);
	vec3 dark = vec3(0.016, 0.006, 0.011);
	vec3 red = vec3(0.17, 0.012, 0.012);
	vec3 hot = vec3(0.95, 0.15, 0.035);
	vec3 col = mix(red, dark, cloud);
	col += hot * pow(1.0 - cloud, 4.0) * (0.35 + 0.9 * smoothstep(1.3, 0.2, off));
	col = mix(col, vec3(0.36, 0.045, 0.02) * (0.55 + 0.75 * fine), low * 0.85); // It burns behind the horizon.
	// The sun: black, with a ragged crown.
	float ray = layers(vec3(normalize(p + 0.0001) * 3.0, age * 0.35), 3);
	float r = 0.125;
	float crown = exp(-max(off - r, 0.0) * (17.0 - 10.0 * ray));
	col += vec3(2.3, 0.5, 0.13) * crown * (0.55 + ray) * smoothstep(r - 0.008, r + 0.004, off);
	col *= mix(1.0, smoothstep(r - 0.012, r + 0.002, off), 0.97);
	float near = exp(-acos(clamp(dot(d, normalize(flash_way)), -1.0, 1.0)) * 2.6);
	col += vec3(2.4, 0.85, 0.75) * flash * near * (0.35 + 1.6 * pow(fine, 2.0) * 2.0);
	ALBEDO = col;
	// It comes from the sun outwards, in rags.
	float edge = much * 4.6 - off - bend * 1.2;
	ALPHA = smoothstep(0.0, 0.7, edge);
}
