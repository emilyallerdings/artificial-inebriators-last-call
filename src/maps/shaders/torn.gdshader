shader_type spatial;
// Half of a body: everything on the other side of a ragged line across the belly is gone, what is left there is wet and red, and one sees the inside.
// UV2: where a point is in the T-pose (x, y).
render_mode cull_disabled;
#include "res://src/maps/shaders/hell_noise.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform float cut = 1.02; // Metres above the feet.
uniform float side = 0.0; // 1: the upper half, -1: the lower one, 0: still in one piece.
uniform float blood = 0.0;
varying vec2 at;

void vertex() { at = UV2; }

void fragment() {
	float rag = (noise(vec3(at.x * 11.0, UV * 23.0)) - 0.5) * 0.16 + (noise(vec3(at.x * 46.0, UV * 61.0)) - 0.5) * 0.06;
	float above = (at.y + rag - cut) * side;
	if (side != 0.0 && above < 0.0) {
		discard;
	}
	vec3 fur = min(texture(skin, UV).rgb * vec3(2.1, 2.0, 1.95), vec3(1.0));
	float n = noise(vec3(at * 24.0, UV.x * 30.0));
	float wet = side == 0.0 ? smoothstep(0.2, 0.0, abs(at.y - cut) + (n - 0.5) * 0.25) * blood : smoothstep(0.36, 0.04, above + (n - 0.5) * 0.4) * blood;
	vec3 red = mix(vec3(0.075, 0.0, 0.002), vec3(0.30, 0.004, 0.008), n);
	ALBEDO = mix(fur, red, wet);
	ROUGHNESS = mix(0.72, 0.13, wet);
	SPECULAR = mix(0.35, 0.7, wet);
	NORMAL_MAP = texture(bumps, UV).rgb;
	EMISSION = vec3(0.95, 0.30, 0.13) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6) * 0.75 + ALBEDO * 0.10; // The burning sky behind him.
	if (!FRONT_FACING) {
		float f = noise(vec3(at * 40.0, 3.0));
		ALBEDO = mix(vec3(0.10, 0.0, 0.004), vec3(0.42, 0.03, 0.03), f);
		ROUGHNESS = 0.18;
		EMISSION = ALBEDO * 0.12;
	}
}
