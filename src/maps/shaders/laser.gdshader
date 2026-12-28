shader_type spatial;
// One laser beam. Air shows nothing: what you see is smoke drifting through a line of light, brightest when it comes towards you.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;
uniform sampler3D smoke : repeat_enable, filter_linear;
uniform float power = 1.0;
varying vec3 world;
varying vec3 along;
varying float far;
void vertex() {
	vec3 a = MODEL_MATRIX[3].xyz;
	vec3 line = MODEL_MATRIX[1].xyz;
	vec3 p = a + line * UV.y;
	vec3 eye = CAMERA_POSITION_WORLD - p;
	float off = length(eye);
	along = normalize(line);
	vec3 side = normalize(cross(along, eye) + vec3(1e-5, 0.0, 0.0));
	world = p + side * (UV.x - 0.5) * max(0.11, off * 0.0085); // Never thinner than the picture can hold.
	far = length(line) * UV.y;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
float wisps(vec3 p) {
	float a = texture(smoke, p * 0.085 + vec3(TIME * 0.012, -TIME * 0.02, TIME * 0.009)).r;
	float b = texture(smoke, p * 0.31 + vec3(-TIME * 0.035, TIME * 0.02, TIME * 0.03)).r;
	return smoothstep(0.36, 0.7, a * 0.55 + b * 0.45);
}
void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float core = exp(-x * x * 34.0);
	float halo = exp(-x * x * 4.5) * (1.0 - x * x);
	float s = wisps(world);
	float c = dot(along, normalize(CAMERA_POSITION_WORLD - world));
	float toward = clamp(0.75 / pow(1.25 - c, 1.5), 0.5, 2.4); // Smoke throws light on, hardly back.
	float near = smoothstep(0.3, 1.6, length(CAMERA_POSITION_WORLD - world));
	vec3 col = COLOR.rgb;
	ALBEDO = (mix(col, vec3(1.0), 0.16 * core * s) * core * (0.10 + 1.5 * s) + col * halo * (0.02 + 0.55 * s * s)) * toward * exp(-far * 0.012) * power * near * COLOR.a;
}
