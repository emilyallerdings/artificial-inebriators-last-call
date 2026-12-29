shader_type canvas_item;
// A green lamp held against the picture, mixed the way Photoshop's Hard Light does it.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 lamp : source_color = vec3(0.24, 0.72, 0.08);
uniform float strong = 0.0;
uniform float share = 0.82; // Of the mix; the rest is the picture as it was.
uniform float harsh = 0.45; // More contrast before the light falls on it.

void fragment() {
	vec3 was = texture(screen, SCREEN_UV).rgb;
	vec3 c = mix(was, smoothstep(vec3(0.08), vec3(0.92), was), harsh);
	vec3 lit = mix(2.0 * c * lamp, 1.0 - 2.0 * (1.0 - c) * (1.0 - lamp), step(0.5, lamp));
	COLOR = vec4(mix(was, lit, share * strong), 1.0);
}
