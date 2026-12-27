shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Air you can see because it carries chalk: torn streaks that run along u. v is across.

uniform vec4 chalk : source_color = vec4(0.86, 0.83, 0.78, 1.0);
uniform vec4 cloth : source_color = vec4(0.72, 0.09, 0.07, 1.0);
uniform float alpha = 1.0;
uniform float run = 1.6; // Turns per second.
uniform float climb = 0.0; // How far a streak climbs in one turn: whole numbers only, or a seam shows.
uniform float arc = 0.0; // 1: one swing with a head and a tail, 0: goes all the way round.
uniform float thick = 0.5;
uniform float side = 0.0; // 1: thins out where the surface is seen from its edge.

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Repeats every `wrap` cells in x, so that a closed shape has no seam.
float cloud(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = dice(vec2(mod(i.x, wrap), i.y));
	float b = dice(vec2(mod(i.x + 1.0, wrap), i.y));
	float c = dice(vec2(mod(i.x, wrap), i.y + 1.0));
	float d = dice(vec2(mod(i.x + 1.0, wrap), i.y + 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float u = UV.x - TIME * run;
	float v = UV.y - UV.x * climb;
	float n = cloud(vec2(u * 5.0, v * 15.0), 5.0) * 0.6 + cloud(vec2(u * 11.0, v * 34.0 + 7.0), 11.0) * 0.4;
	float edge = smoothstep(0.0, 0.4, UV.y) * smoothstep(1.0, 0.72, UV.y);
	float body = smoothstep(1.0 - thick, 1.0 - thick * 0.45, n + 0.12 * edge);
	float swing = mix(1.0, UV.x * UV.x * smoothstep(1.0, 0.93, UV.x), arc);
	float red = smoothstep(0.56, 0.66, cloud(vec2(u * 3.0, v * 6.0 + 31.0), 3.0));
	ALBEDO = mix(chalk.rgb, cloth.rgb, red) * (0.75 + 0.4 * n);
	swing *= mix(1.0, smoothstep(0.12, 0.6, abs(dot(normalize(NORMAL), VIEW))), side);
	ALPHA = clamp(body * edge * swing * alpha, 0.0, 0.9);
}
