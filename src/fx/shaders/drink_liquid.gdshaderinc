// What a drink looks like in the air: bends what is behind it, swallows more of it the thicker it is, and shines. For the streams and the drops.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 tint : source_color = vec3(1.0, 0.5, 0.0);
uniform vec3 foam : source_color = vec3(1.0);
uniform float froth = 0.0; // How much of a head it has.
uniform float cloud = 0.3; // 0: clear like water. 1: nothing gets through, like milk.
uniform float fizz = 0.0; // Little bubbles inside.

float hash31(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 w = fract(p);
	w = w * w * (3.0 - 2.0 * w);
	return mix(mix(mix(hash31(i), hash31(i + vec3(1, 0, 0)), w.x), mix(hash31(i + vec3(0, 1, 0)), hash31(i + vec3(1, 1, 0)), w.x), w.y),
		mix(mix(hash31(i + vec3(0, 0, 1)), hash31(i + vec3(1, 0, 1)), w.x), mix(hash31(i + vec3(0, 1, 1)), hash31(i + vec3(1, 1, 1)), w.x), w.y), w.z);
}

// Round cells: x how far from the middle of the nearest one, y which one it is.
vec2 cells(vec2 p) {
	vec2 i = floor(p);
	vec2 best = vec2(9.0, 0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 at = c + 0.5 + 0.38 * (vec2(hash31(vec3(c, 1.0)), hash31(vec3(c, 7.0))) * 2.0 - 1.0);
			float d = length(p - at);
			if (d < best.x) best = vec2(d, hash31(vec3(c, 3.0)));
		}
	}
	return best;
}

// n, v: normal and view in view space. on: a place on the skin that flows along with it. head: 0-1, how much foam lies here.
void liquid(vec3 n, vec3 v, vec2 suv, float z, vec2 on, float head, out vec3 albedo, out vec3 glow, out float rough) {
	float facing = clamp(dot(n, v), 0.0, 1.0);
	float thick = mix(0.35, 1.0, smoothstep(0.0, 0.75, facing)); // Of a round stream: thickest where one looks straight at it.
	vec2 bent = suv - vec2(n.x, -n.y) * (0.035 + 0.05 * thick) * vec2(1.0, 1.0);
	bent = clamp(bent, vec2(0.002), vec2(0.998));
	if (texture(depth, bent).r > z) bent = suv; // Something in front of it doesn't show through it.
	vec3 back = textureLod(screen, bent, 1.0 + cloud * 3.0).rgb;
	vec3 through = back * exp(-(vec3(1.02) - tint) * (0.7 + 3.4 * thick));
	// Light that gets lost inside comes out again in the colour of the drink, more so near the edges.
	float body = cloud * mix(0.65, 1.0, thick);
	float inner = pow(1.0 - facing, 1.6);
	vec3 deep = tint * 0.6; // Bright and strong at once turns pale on the screen.
	albedo = deep * body * 0.6;
	glow = through * (1.0 - body) + deep * (0.1 + 0.22 * inner) * mix(0.7, 1.0, cloud);
	rough = 0.04;
	// Bubbles caught in it: a bright ring with a spark in each.
	if (fizz > 0.0) {
		vec2 c = cells(on * vec2(1.0, 1.0));
		float size = 0.1 + 0.2 * fract(c.y * 7.3);
		float there = step(1.0 - fizz * 0.75, c.y);
		float ring = smoothstep(0.09, 0.0, abs(c.x - size)) * there;
		float spark = smoothstep(size * 0.5, 0.0, c.x) * there;
		glow += (tint * 0.5 + 0.5) * (ring * 0.16 + spark * 0.3) * thick;
	}
	// The window every glass in a photograph has in it, up on the left, and its answer below.
	vec3 r = reflect(-v, n);
	float window = smoothstep(0.80, 0.90, dot(r, normalize(vec3(-0.45, 0.8, 0.45))));
	float answer = smoothstep(0.86, 0.97, dot(r, normalize(vec3(0.5, -0.65, 0.5))));
	float edge = pow(1.0 - facing, 4.0);
	glow += vec3(1.0) * (window * 0.65 + edge * 0.16) + mix(tint, vec3(1.0), 0.35) * answer * 0.35;
	if (head > 0.0) {
		vec2 a = cells(on * 1.7 + 3.0);
		vec2 b = cells(on * 3.6);
		float pits = smoothstep(0.62, 0.2, a.x) * 0.55 + smoothstep(0.6, 0.15, b.x) * 0.45;
		vec3 c = foam * mix(0.62, 1.0, pits);
		albedo = mix(albedo, c * 0.7, head);
		glow = mix(glow, c * 0.32, head);
		rough = mix(rough, 0.75, head);
	}
}
