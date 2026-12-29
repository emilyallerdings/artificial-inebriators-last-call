shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// A tongue of fire beside the strongman as he roars: the dust picture, run upwards and bent.
uniform sampler2D dust : source_color, repeat_enable;
uniform float power = 0.0;
uniform float shift = 0.0;

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float bend = texture(dust, vec2(p.x * 0.2 + shift, p.y * 0.35 - TIME * 0.9)).a - 0.4;
	float x = p.x + bend * p.y * 1.3;
	float n = texture(dust, vec2(x * 0.32 + shift, p.y * 0.3 - TIME * 1.5)).a * 0.6 + texture(dust, vec2(x * 0.9 - shift, p.y * 0.55 - TIME * 2.3)).a * 0.5;
	float wide = mix(0.75, 0.05, p.y);
	float heat = smoothstep(wide, wide * 0.1, abs(x)) * (n + 0.55 - p.y * 0.95) * smoothstep(0.0, 0.06, p.y);
	heat = clamp(heat * 1.25, 0.0, 1.0) * smoothstep(1.0, 0.8, abs(p.x));
	ALBEDO = (vec3(1.6, 0.22, 0.015) * smoothstep(0.08, 0.4, heat) + vec3(0.7, 0.75, 0.06) * smoothstep(0.35, 0.8, heat)) * power;
}
