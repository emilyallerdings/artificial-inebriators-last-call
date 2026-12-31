shader_type spatial;
// Drops of a drink, thrown off its streams (drink_swirl.gd). They wobble as they fly and dry up at the end.
render_mode cull_back, depth_draw_always, shadows_disabled;
#include "res://src/fx/shaders/drink_liquid.gdshaderinc"

varying float which;

void vertex() {
	float age = INSTANCE_CUSTOM.y;
	which = float(INSTANCE_ID % 17);
	float s = smoothstep(0.0, 0.08, age) * sqrt(max(1.0 - age, 0.0));
	float w = 0.22 * sin(age * 26.0 + which) * (1.0 - age);
	float tail = 1.0 + 0.9 * (1.0 - age) * step(VERTEX.y, 0.0); // A drop: round in front, drawn out behind.
	VERTEX *= s * vec3(1.0 - w * 0.5, (1.0 + w) * tail, 1.0 - w * 0.5);
}

void fragment() {
	vec3 a;
	vec3 g;
	float r;
	liquid(normalize(NORMAL), VIEW, SCREEN_UV, FRAGCOORD.z, UV * 3.0 + which, 0.0, a, g, r);
	ALBEDO = a;
	EMISSION = g;
	ROUGHNESS = r;
	SPECULAR = 0.55;
	ALPHA = 1.0;
}
