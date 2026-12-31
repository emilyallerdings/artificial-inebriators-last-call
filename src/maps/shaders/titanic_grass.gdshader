shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
varying float up;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.7 + o.x * 0.35 + o.z * 0.2) + sin(TIME * 3.1 + o.x) * 0.3;
	VERTEX.x += s * 0.1 * max(0.0, VERTEX.y); VERTEX.z += s * 0.05 * max(0.0, VERTEX.y);
	up = VERTEX.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() { vec4 t = texture(tex, UV); ALBEDO = t.rgb * tint * mix(0.75, 1.25, smoothstep(0.0, 1.8, up)); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.4; ROUGHNESS = 1.0; }
