shader_type spatial;
// The skin of the giant child (tools/import/make_demon_child.py): charred, with fire in the cracks; a rotten striped shirt, shorts, a cap and shoes.
// COLOR: r shirt, g shorts, b cap and shoes, a inside of the mouth (0.5: the eye sockets). UV, UV2.x: where a point is in the T-pose, y upside down.
#include "res://src/maps/shaders/hell_noise.gdshaderinc"
uniform float age = 0.0;
uniform float heat = 1.0; // How bright the cracks are.
uniform float throat = 0.3;
varying vec3 at;
varying vec4 what;

void vertex() {
	at = vec3(UV.x, 1.0 - UV.y, UV2.x);
	what = COLOR;
}

void fragment() {
	float shirt = smoothstep(0.35, 0.65, what.r);
	float shorts = smoothstep(0.35, 0.65, what.g);
	float red = smoothstep(0.35, 0.65, what.b);
	float cloth = max(shirt, max(shorts, red));
	float inside = smoothstep(0.7, 0.95, what.a);
	float socket = smoothstep(0.15, 0.45, what.a) * (1.0 - inside);
	float rough = layers(at * 60.0, 3);
	float blotch = layers(at * 9.0 + 7.0, 3);
	vec3 skin = mix(vec3(0.028, 0.012, 0.012), vec3(0.17, 0.05, 0.036), smoothstep(0.25, 0.75, blotch * 0.7 + rough * 0.4));
	skin = mix(skin, vec3(0.30, 0.115, 0.085), smoothstep(0.55, 0.8, rough) * 0.5);
	// Cracks: where two sheets of noise cross their middle.
	vec3 w = at * 13.0 + layers(at * 21.0, 2) * 0.9;
	float crack = 1.0 - smoothstep(0.0, 0.075, abs(noise(w) - 0.5));
	crack *= smoothstep(0.42, 0.62, noise(at * 5.0 + 31.0) + 0.22 * smoothstep(0.35, 0.0, distance(at, vec3(0.0, 1.1, 0.1))));
	float hair = (1.0 - smoothstep(0.0, 0.05, abs(noise(at * 37.0 + 3.0) - 0.5))) * 0.25 * crack;
	float beat = 0.72 + 0.28 * sin(age * 5.2 - at.y * 7.0) + 0.25 * (noise(vec3(at.xy * 6.0, age * 1.7)) - 0.5);
	vec3 lava = mix(vec3(1.5, 0.05, 0.0), vec3(3.6, 1.15, 0.16), crack) * (crack + hair) * beat * heat;
	float stripe = step(0.5, fract(at.y * 12.5 + 0.012 * sin(at.x * 60.0) * 12.5));
	vec3 dress = shirt * mix(vec3(0.62, 0.40, 0.045), vec3(0.03, 0.22, 0.18), stripe) + shorts * vec3(0.03, 0.05, 0.17) + red * vec3(0.42, 0.018, 0.012);
	float dirt = smoothstep(0.3, 0.68, blotch * 0.8 + rough * 0.3);
	dress *= mix(1.0, 0.16, dirt);
	dress = mix(dress, vec3(0.10, 0.002, 0.003), smoothstep(0.52, 0.6, layers(at * vec3(16.0, 5.0, 16.0) + 40.0, 3)) * 0.85); // Old blood, run down.
	vec3 meat = mix(vec3(0.05, 0.0, 0.002), vec3(0.34, 0.03, 0.022), rough);
	ALBEDO = mix(mix(mix(skin, dress, cloth), meat, inside), vec3(0.002), socket);
	float deep = smoothstep(0.13, 0.05, at.z);
	EMISSION = lava * (1.0 - cloth * 0.94) * (1.0 - socket) * (1.0 - inside) + mix(vec3(0.5, 0.02, 0.004), vec3(1.9, 0.42, 0.05), smoothstep(0.35, 0.75, layers(vec3(at.x * 26.0, at.y * 17.0 - age * 2.4, age * 1.2), 3))) * inside * deep * throat * smoothstep(0.17, 0.02, length((at.xy - vec2(0.0, 1.415)) * vec2(0.8, 1.6)));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += vec3(0.75, 0.07, 0.025) * rim * (1.0 - socket) * 0.6;
	ROUGHNESS = mix(mix(0.38 + 0.4 * rough, 0.92, cloth), 0.12, inside);
	SPECULAR = 0.6;
	float bump = rough * 0.012 + crack * -0.02;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 grad = sign(det) * (dFdx(bump) * r1 + dFdy(bump) * r2) * 19.0;
	NORMAL = normalize(max(abs(det), 0.00001) * NORMAL - grad * 0.9);
}
