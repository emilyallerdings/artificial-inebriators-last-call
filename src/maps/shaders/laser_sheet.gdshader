shader_type spatial;
// A beam swept so fast that it is a sheet: it cuts the smoke open, and you see the swirls in the cut.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler3D smoke : repeat_enable, filter_linear;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 color : source_color = vec4(0.1, 1.0, 0.2, 1.0);
uniform float power = 1.0;
uniform float spread = 0.6;
varying vec3 world;
varying vec3 ray;
void vertex() {
	float a = (UV.x - 0.5) * 2.0 * spread;
	VERTEX = vec3(sin(a), 0.0, cos(a)) * UV.y * 36.0;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ray = (MODEL_MATRIX * vec4(sin(a), 0.0, cos(a), 0.0)).xyz;
}
void fragment() {
	vec3 bend = texture(smoke, world * 0.05 + vec3(0.0, TIME * 0.012, 0.0)).rrr - 0.5;
	float a = texture(smoke, world * 0.075 + bend * 0.35 + vec3(TIME * 0.016, 0.0, -TIME * 0.011)).r;
	float b = texture(smoke, world * 0.27 + bend * 0.8 - vec3(TIME * 0.03, 0.0, TIME * 0.022)).r;
	float s = smoothstep(0.33, 0.72, a * 0.6 + b * 0.4);
	float c = dot(normalize(ray), normalize(CAMERA_POSITION_WORLD - world));
	float toward = clamp(0.75 / pow(1.25 - c, 1.5), 0.4, 2.6);
	float r = UV.y * 36.0;
	float lines = 0.82 + 0.18 * sin(UV.x * 520.0);
	float sides = smoothstep(0.0, 0.012, UV.x) * smoothstep(1.0, 0.988, UV.x);
	// Where it meets a wall or a body it is a sharp line.
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).x, 1.0);
	float gap = VERTEX.z - v.z / v.w;
	float cut = smoothstep(0.14, 0.0, gap) * step(0.0, gap);
	float near = smoothstep(0.4, 3.0, length(CAMERA_POSITION_WORLD - world));
	ALBEDO = color.rgb * ((0.05 + s * s * 0.8) * lines * toward * 5.0 / (4.0 + r) + cut * 0.8) * power * sides * near;
}
