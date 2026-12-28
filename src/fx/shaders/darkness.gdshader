shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Lies over the finished picture of everything solid, before anything see-through is drawn (see darkness.gd): sparks, beams and
// smoke stay as bright as they are. Dark as far as the wave has come, with a little light left round everybody.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 mid;
uniform float reach = 0.0;
uniform float edge = 1.0; // How bright the front of the wave is.
uniform vec4 who[10]; // Feet, height.
uniform int people = 0;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float d = texture(depth, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(d, 0.0000001), 1.0);
	v.xyz /= v.w;
	bool sky = d <= 0.0000001;
	if (sky) {
		v.xyz = normalize(v.xyz) * 180.0;
	}
	vec3 at = (INV_VIEW_MATRIX * vec4(v.xyz, 1.0)).xyz;
	vec3 out_ = at - mid;
	float far = length(out_);
	far = far < 100.0 ? far : 100.0 + 70.0 * (1.0 - exp((100.0 - far) / 150.0)); // However far away it is, the wave gets there.
	float rough = (noise(out_ * 0.5 + TIME) - 0.5) * 2.4;
	float x = far - reach + rough * step(0.01, reach);
	float inside = 1.0 - smoothstep(-1.6, 0.0, x);
	float front = exp(-x * x / 3.5) * edge * step(0.01, reach);
	vec2 push = normalize((VIEW_MATRIX * vec4(out_, 0.0)).xy + vec2(0.0001)) * front * 0.03;
	vec3 c = texture(screen, SCREEN_UV + push).rgb;
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 dark = mix(vec3(lum), c, 0.45) / (1.0 + lum * 0.9) * vec3(0.075, 0.055, 0.135) + c * smoothstep(0.9, 2.6, lum) * 0.22;
	float lit = 0.0;
	for (int i = 0; i < people; i++) {
		vec3 p = at - who[i].xyz;
		p.y -= clamp(p.y, 0.0, who[i].w);
		lit = max(lit, 1.0 - smoothstep(0.25, 3.6, length(p)));
	}
	if (sky) { // Something moves up there.
		vec3 way = normalize(out_);
		float n = noise(way * 5.0 + vec3(TIME * 0.12, 0.0, TIME * 0.07)) * noise(way * 11.0 - vec3(0.0, TIME * 0.2, 0.0));
		dark = c * 0.03 + vec3(0.10, 0.03, 0.20) * n;
	} else {
		dark = mix(dark, mix(vec3(lum), c, 0.8) * vec3(0.74, 0.66, 0.95) / (1.0 + lum * 0.35), lit * lit * 0.85);
	}
	ALBEDO = mix(c, dark, inside) + vec3(0.42, 0.10, 1.1) * front * 1.3;
}
