shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, shadows_disabled;
uniform sampler2D waves : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D large : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 shallow : source_color = vec3(0.30, 0.46, 0.45); uniform vec3 deep : source_color = vec3(0.10, 0.22, 0.25);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float thick = max(0.0, VERTEX.z - v.z / v.w);
	vec2 a = texture(waves, wp.xz * 0.12 + TIME * vec2(0.02, 0.014)).rg + texture(waves, wp.xz * 0.19 - TIME * vec2(0.013, 0.022)).rg - 1.0;
	vec2 b = texture(large, wp.xz * 0.025 + TIME * vec2(0.004, -0.006)).rg - 0.5;
	vec2 s = a * 0.22 + b * 0.35;
	float f = texture(foam, wp.xz * 0.16 + s * 0.3 + TIME * 0.01).r;
	float shore = (1.0 - smoothstep(0.0, 0.9, thick)) * smoothstep(0.25, 0.6, f + 0.25 * sin(TIME * 0.9 + wp.x * 0.3));
	ALBEDO = mix(mix(shallow, deep, smoothstep(0.0, 6.0, thick)), vec3(0.85, 0.93, 0.92), shore * 0.7);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(s.x, 1.0, s.y)), 0.0)).xyz);
	ROUGHNESS = 0.22; SPECULAR = 0.35;
	ALPHA = clamp(0.35 + thick * 0.35 + shore, 0.0, 0.95);
}
