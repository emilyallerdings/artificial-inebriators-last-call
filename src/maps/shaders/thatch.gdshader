shader_type spatial;
// A roof of dry grass. The piece's own height and angle lay the stalks downhill.
render_mode cull_disabled;
uniform vec4 wall = vec4(0.0, 0.0, 0.0, -1.0); // A plane in the world behind which there is none.
varying vec3 at;
varying vec3 world;
varying flat float low;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	at = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	low = NORMAL.y < -0.5 ? 1.0 : 0.0;
}
void fragment() {
	if (dot(world, wall.xyz) < wall.w) {
		discard;
	}
	bool under = low > 0.5;
	float turn = atan(at.z, at.x);
	float fine = clamp(fwidth(turn) * 60.0, 0.0, 1.0);
	float a = h2(vec2(floor(turn * 170.0), floor(at.y * 5.0 + 3.0 * h2(vec2(floor(turn * 170.0), 1.0)))));
	float b = h2(vec2(floor(turn * 60.0), 4.0));
	float layer = fract(at.y * 1.7 + 0.12 * b);
	vec3 c = mix(vec3(0.26, 0.18, 0.11), vec3(0.47, 0.36, 0.23), mix(a * 0.7 + b * 0.3, 0.5, fine));
	ALBEDO = c * (0.62 + 0.4 * layer) * (under ? 0.4 : 1.0);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
