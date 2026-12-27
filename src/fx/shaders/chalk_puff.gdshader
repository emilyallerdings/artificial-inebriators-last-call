shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// One puff of chalk: the smoke pictures of the quake dust, lit from above and a little from the side. For particles.

uniform sampler2D dust_a : filter_linear_mipmap, repeat_disable; // right, top, back, cover
uniform sampler2D dust_b : filter_linear_mipmap, repeat_disable; // left, bottom, front
uniform vec4 tint : source_color = vec4(0.93, 0.91, 0.86, 1.0);
uniform vec4 shade : source_color = vec4(0.46, 0.43, 0.45, 1.0);
uniform float cover = 0.8;
uniform sampler2D depth : hint_depth_texture, filter_nearest;

varying float age;
varying float kind;

void vertex() {
	age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	kind = fract(float(INSTANCE_ID) * 0.618);
	float size = length(MODEL_MATRIX[0].xyz);
	float a = (kind - 0.5) * 2.4 + age * (kind - 0.5) * 1.6;
	mat4 face = mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	float frame = floor(age * 15.0);
	vec2 at = vec2(kind > 0.5 ? 1.0 - UV.x : UV.x, UV.y);
	vec2 cell = (at * 0.97 + 0.015 + vec2(mod(frame, 4.0), floor(frame / 4.0))) * 0.25;
	vec4 a = texture(dust_a, cell);
	vec3 b = texture(dust_b, cell).rgb;
	float lit = clamp(a.g * 0.75 + a.r * 0.2 + b.b * 0.3, 0.0, 1.0);
	ALBEDO = mix(shade.rgb, tint.rgb, lit);
	// Thins out where it meets the floor, instead of being cut off by it.
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).r, 1.0);
	float room = clamp((VERTEX.z - behind.z / behind.w) / 0.35, 0.0, 1.0);
	ALPHA = room * a.a * cover * COLOR.a * smoothstep(0.0, 0.06, age);
}
