shader_type spatial;
// A lamp's cone in smoky air: soft at the sides, and never even, for it is the smoke you see. Same mesh as shaft.gdshader.
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 color : source_color = vec4(1.0);
uniform float power = 0.12;
uniform sampler3D smoke : repeat_enable, filter_linear;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float soft = f * f * f;
	float a = texture(smoke, world * 0.07 + vec3(TIME * 0.01, -TIME * 0.018, 0.0)).r;
	float b = texture(smoke, world * 0.24 + vec3(-TIME * 0.03, 0.0, TIME * 0.025)).r;
	float s = smoothstep(0.32, 0.76, a * 0.6 + b * 0.4);
	float down = clamp(1.0 - UV.y * 1.9, 0.0, 1.0);
	float near = smoothstep(0.5, 5.0, -VERTEX.z);
	ALBEDO = color.rgb * power * soft * (0.25 + 1.9 * s) * (pow(down, 1.1) + 2.2 * pow(down, 9.0)) * near;
}
