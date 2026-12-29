shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Zangief's ring (parts/storm_stage.gd): the haze behind it, and the floor.
uniform sampler2D dust : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D cracks : repeat_disable;
uniform float ground = 0.0; // 1: the floor
uniform float fire = 0.0;   // 1: black with burning paint, as he roars
uniform float dark = 0.0;   // 1: nothing but the floor is lit, seen from above
uniform float burst = 0.0;  // how far the blow has run through the floor
varying vec3 at;

void vertex() { at = VERTEX; }

float smoke(vec2 p) {
	return texture(dust, p * 0.5 + vec2(TIME * 0.012, 0.0)).a * 0.6 + texture(dust, p * 1.13 - vec2(TIME * 0.02, 0.31)).a * 0.4;
}

// The same without its edges: far away and out of focus.
float haze(vec2 p) {
	return textureLod(dust, p * 0.4 + vec2(TIME * 0.012, 0.0), 6.0).a * 0.6 + textureLod(dust, p * 1.0 - vec2(TIME * 0.02, 0.31), 4.5).a * 0.4;
}

void fragment() {
	vec3 col;
	if (ground > 0.5) {
		float r = length(at.xz);
		float a = atan(at.z, at.x);
		float plank = smoothstep(0.0, 0.03, abs(fract(at.x * 1.1) - 0.5));
		col = mix(vec3(0.05, 0.007, 0.008), vec3(0.19, 0.03, 0.03), exp(-r * 0.16)) * (0.75 + 0.25 * plank) * (0.8 + 0.4 * smoke(at.xz * 0.12));
		if (burst > 0.0) {
			float far = burst * 7.0;
			float stroke = smoke(vec2(a * 1.6, r * 0.05)) + 0.5 * smoke(vec2(a * 5.0, r * 0.11));
			float paint = smoothstep(far, far * 0.35, r + (0.6 - stroke) * 3.2);
			vec3 gold = mix(vec3(1.0, 0.72, 0.03), vec3(0.95, 0.2, 0.02), smoothstep(0.35, 0.95, stroke));
			col = mix(col * (1.0 - dark), gold * (0.45 + stroke), paint * (0.55 + 0.45 * plank));
			vec2 uv = at.xz / 9.0 + 0.5;
			float line = uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0 ? texture(cracks, uv).r : 0.0;
			col = mix(col, vec3(0.02, 0.0, 0.0), line * smoothstep(far, far * 0.7, r) * 0.9);
			float ring = exp(-pow((r - burst * 9.0) * 2.2, 2.0)) * (1.0 - smoothstep(0.7, 1.4, burst));
			col += vec3(0.75, 0.72, 0.7) * ring * (0.3 + haze(at.xz * 0.3));
		}
		col *= smoothstep(13.5, 8.0, r);
	} else {
		vec3 d = normalize(at);
		vec2 flat_at = d.xz / (1.15 + abs(d.y)); // No seam, and nothing drawn together overhead.
		float s = smoothstep(0.1, 0.75, haze(flat_at * 1.1 + vec2(d.y * 0.4, d.y * 0.6)));
		float a = atan(d.x, -d.z) / TAU * 4.0;
		col = mix(vec3(0.11, 0.008, 0.012), vec3(0.38, 0.055, 0.055), s * (0.5 + 0.5 * smoothstep(-0.2, 0.7, d.y)));
		vec3 stroke = mix(vec3(0.75, 0.03, 0.0), vec3(1.0, 0.75, 0.05), smoke(vec2(a * 0.7 + d.y, d.y * 0.2 - a) * 1.7));
		float brush = smoothstep(0.52, 0.72, smoke(vec2(a * 0.5 + d.y * 0.9, d.y * 3.0 - a * 0.4)));
		col = mix(col, vec3(0.012, 0.008, 0.01) + stroke * brush, fire);
		col *= 1.0 - dark;
	}
	ALBEDO = col;
}
