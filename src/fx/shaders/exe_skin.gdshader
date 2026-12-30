shader_type spatial;
// Lit like an early computer picture: a few hard steps from light to black and small, burning highlights. What it writes as its normal and roughness
// is the same everywhere and like nothing else in the game: exe_pixels.gdshader knows it by that. The real normal only goes to the light.
render_mode cull_disabled, specular_disabled;
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D tex : source_color, hint_default_white, filter_nearest;
uniform vec4 inside : source_color = vec4(0.05, 0.0, 0.01, 1.0);
uniform float gloss = 0.7;
uniform float glow = 0.0;
uniform float dark = 0.0;
uniform vec4 flash = vec4(0.0);
uniform float mark = 0.9137; // What exe_pixels.gdshader looks for. Another one for whoever it treats in another way.
uniform bool holes = false; // One pixel of every block stays open: there the filter sees what is behind somebody see-through.
uniform float rows = 250.0;
uniform bool ball = false; // The picture covers the front half of it (+Z).
varying vec3 real;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	if (holes) {
		float px = max(floor(VIEWPORT_SIZE.y / rows + 0.5), 3.0);
		vec2 in_block = mod(floor(FRAGCOORD.xy), px);
		if (in_block.x < 0.5 && in_block.y < 0.5) {
			discard;
		}
	}
	vec4 t = vec4(1.0);
	if (ball) {
		vec3 d = normalize(at);
		vec2 p = d.xy / sqrt(1.0 + max(d.z, 0.0)); // Even all over the half.
		t = d.z > 0.0 ? texture(tex, vec2(0.5 + p.x * 0.5, 0.5 - p.y * 0.5)) : albedo;
	} else {
		t = texture(tex, UV) * albedo;
	}
	if (t.a < 0.5) {
		discard;
	}
	vec3 c = FRONT_FACING ? t.rgb : inside.rgb;
	ALBEDO = c * (1.0 - dark);
	EMISSION = flash.rgb * flash.a + c * glow;
	real = normalize(NORMAL);
	NORMAL = vec3(0.36, 0.48, 0.8);
	ROUGHNESS = mark;
}

void light() {
	float d = max(dot(real, LIGHT), 0.0);
	d = floor(d * 6.0 + 0.5) / 6.0;
	vec3 come = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += come * d * 1.15;
	float s = pow(max(dot(real, normalize(LIGHT + VIEW)), 0.0), 44.0);
	SPECULAR_LIGHT += come * floor(s * 3.0 + 0.4) / 3.0 * gloss * (1.0 - dark) * step(0.01, d) * 0.7;
}
