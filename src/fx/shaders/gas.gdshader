shader_type spatial;
// One puff of a cloud of gas: always faces the camera, soft where it meets things and where the camera is inside it.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D deep : hint_depth_texture, filter_nearest, repeat_disable;
uniform float age = 0.0;
uniform float level = 1.0;
uniform vec3 low = vec3(0.16, 0.22, 0.02);
uniform vec3 high = vec3(0.62, 0.74, 0.14);
uniform float thick = 0.34;
instance uniform float seed = 0.0;

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + 100000); uint h = q.x * 374761393u + q.y * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u; return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fog(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 3.0) * 0.15; }

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float turn = age * (0.25 + 0.1 * sin(seed)) + seed;
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	float n = fog(q * 2.2 + seed * 3.7 + vec2(0.0, age * 0.3));
	float a = smoothstep(1.0, 0.15, length(p) + (0.5 - n) * 0.9) * (0.35 + n * 0.8);
	a *= smoothstep(1.0, 0.7, length(p)); // Gone before the sheet ends, or its straight edges show.
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(deep, SCREEN_UV, 0.0).r, 1.0);
	float room = VERTEX.z - v.z / v.w; // How far behind the puff the next thing is.
	a *= smoothstep(0.0, 0.9, room) * smoothstep(0.4, 2.4, -VERTEX.z);
	ALBEDO = mix(low, high, n * n * 1.7);
	ALPHA = a * thick * level;
}
