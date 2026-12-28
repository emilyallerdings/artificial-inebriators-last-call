shader_type spatial;
// Long, flat, pale bricks with dark joints, as on the pillars of the pergola in Koyo Nishi Park. Laid by the piece's own corners.
uniform vec2 brick = vec2(0.31, 0.066);
varying vec3 at;
varying vec3 face;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	at = VERTEX;
	face = NORMAL;
}
void fragment() {
	vec3 a = abs(face);
	vec2 p = a.y > 0.7 ? at.xz : (a.x > a.z ? at.zy : at.xy);
	p.y += 10.0;
	vec2 q = p / brick;
	float row = floor(q.y);
	q.x += 0.5 * mod(row, 2.0) + 20.0;
	vec2 f = abs(fract(q) - 0.5) * brick; // Metres from the middle of a brick.
	vec2 w = fwidth(p) + 0.0008;
	vec2 solid = 1.0 - smoothstep(brick * 0.5 - vec2(0.005) - w, brick * 0.5 - vec2(0.005) + w, f);
	float s = mix(solid.x * solid.y, 0.8, clamp(max(w.x, w.y) / 0.03, 0.0, 1.0));
	vec2 id = vec2(floor(q.x), row);
	vec3 c = vec3(0.50, 0.47, 0.40) * (0.86 + 0.24 * h2(id));
	float grime = smoothstep(0.35, 0.0, at.y + 1.375) * 0.35 + 0.12 * h2(floor(p * 60.0));
	ALBEDO = mix(vec3(0.10, 0.09, 0.08), c, s) * (1.0 - grime);
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
