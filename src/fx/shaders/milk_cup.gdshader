shader_type spatial;
// Milk in a glass: the inside of the cup, cut off at the surface. What shows through the cut is painted as the surface.
render_mode cull_disabled;
uniform float level = 0.1; // Metres above the bottom of the cup.
uniform vec2 tilt = vec2(0.0);
uniform vec3 milk : source_color = vec3(0.95, 0.94, 0.89);
varying vec3 p;

void vertex() { p = VERTEX; }

void fragment() {
	float top = level + dot(p.xz, tilt);
	if (p.y > top) { discard; }
	if (!FRONT_FACING) {
		NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(-tilt.x, 1.0, -tilt.y, 0.0)).xyz);
	}
	ALBEDO = milk;
	EMISSION = milk * 0.06;
	ROUGHNESS = 0.16;
	SPECULAR = 0.5;
}
