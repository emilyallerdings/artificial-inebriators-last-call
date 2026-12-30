shader_type spatial;
// The snow of a screen without a picture, in coarse blocks, on whatever it is put on.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float gone : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tint : source_color = vec3(0.75, 0.3, 1.0);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	float beat = floor(TIME * 14.0);
	vec2 cell = floor(UV * vec2(140.0, 70.0));
	float n = hash(cell + beat * 17.0);
	float line = step(0.82, hash(vec2(cell.y, beat)));
	ALBEDO = mix(vec3(n * 1.1), tint * 1.5, step(0.8, hash(cell.yx + beat * 5.0)) + line * 0.4);
	ALPHA = step(gone * 1.05 + 0.25, hash(cell * 1.7 + beat)) * 0.7;
}
