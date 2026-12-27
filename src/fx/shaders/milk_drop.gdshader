shader_type spatial;
// A flying blob of milk: a ball that wobbles and never keeps its shape.
uniform vec3 milk : source_color = vec3(0.9, 0.89, 0.84);
uniform float wobble = 0.28;
uniform float seed = 0.0;

float lumps(vec3 n) {
	float t = TIME * 9.0 + seed * 17.0;
	return sin(n.x * 4.1 + t) * sin(n.y * 3.7 - t * 0.8) + 0.6 * sin(n.z * 6.3 + t * 1.3) * sin(n.x * 5.2 - t);
}

void vertex() {
	vec3 n = NORMAL;
	vec3 a = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = cross(n, a);
	float h = lumps(n);
	float e = 0.08;
	NORMAL = normalize(n - wobble * (a * (lumps(normalize(n + a * e)) - h) + b * (lumps(normalize(n + b * e)) - h)) / e * 0.6);
	VERTEX *= 1.0 + wobble * h;
}

void fragment() {
	ALBEDO = milk;
	EMISSION = milk * 0.02;
	ROUGHNESS = 0.14;
	SPECULAR = 0.5;
}
