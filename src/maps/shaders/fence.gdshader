shader_type spatial;
// The see-through wall that shows where people can't go on, only round those who come near it (gielinor_map.gd).
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
uniform vec4 people[8]; // Where they are; w 1 if somebody is.
uniform vec3 color : source_color = vec3(0.30, 0.78, 1.0);
uniform float seen = 11.0; // From how near.
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float near = 0.0;
	for (int i = 0; i < 8; i++) {
		if (people[i].w > 0.5) {
			near = max(near, 1.0 - smoothstep(2.0, seen, distance(at, people[i].xyz)));
		}
	}
	if (near < 0.004) {
		discard;
	}
	float up = at.y - UV.y; // Over the ground.
	// Slanted lattice, a line along the ground, and a glow that rises.
	vec2 p = vec2(UV.x + up, UV.x - up) / 1.4;
	vec2 d = abs(fract(p) - 0.5);
	vec2 w = fwidth(p) + 0.02;
	float lines = max(smoothstep(0.5 - w.x - 0.02, 0.5, d.x), smoothstep(0.5 - w.y - 0.02, 0.5, d.y));
	float foot = 1.0 - smoothstep(0.05, 0.35, abs(up - 0.1));
	float rise = pow(fract(up / 5.0 - TIME * 0.25), 6.0);
	ALBEDO = mix(color, vec3(1.0), 0.35 * max(lines, foot));
	ALPHA = near * clamp(0.20 + 0.38 * lines + 0.55 * foot + 0.16 * rise, 0.0, 0.85);
}
