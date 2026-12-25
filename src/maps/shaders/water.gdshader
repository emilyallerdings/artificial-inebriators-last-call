shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
uniform vec4 deep : source_color = vec4(0.01, 0.05, 0.08, 1.0);
uniform vec4 shallow : source_color = vec4(0.05, 0.3, 0.32, 1.0);
uniform vec4 foam : source_color = vec4(0.8, 0.95, 1.0, 1.0);
uniform vec2 flow = vec2(0.0, 1.0);
uniform float speed = 1.0;
uniform float size = 1.0;
uniform float swirl = 0.0; // Turns round the middle instead of flowing.
uniform float foamy = 0.4;
uniform float alpha = 0.9;
uniform float wave = 0.05;
varying vec3 wp;
varying vec3 lp;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
vec2 place(vec3 l, vec3 w) {
	if (swirl > 0.0) {
		float r = length(l.xz);
		float a = atan(l.z, l.x) / 6.28318;
		// Whole turns only, so the seam closes.
		return vec2(a * 12.0 + TIME * speed * swirl, r * 1.4 + TIME * speed);
	}
	return w.xz * size - flow * TIME * speed;
}
float tide(vec2 p) {
	if (swirl > 0.0) {
		float f = fract(p.x / 12.0) * 12.0;
		float k = smoothstep(10.0, 12.0, f);
		return mix(n2(vec2(f, p.y)), n2(vec2(f - 12.0, p.y)), k);
	}
	return n2(p) * 0.6 + n2(p * 2.3 + 4.0) * 0.4;
}
void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(wp.x * 1.7 + TIME * 1.9) + cos(wp.z * 1.3 + TIME * 1.5)) * wave * 0.5;
}
void fragment() {
	vec2 p = place(lp, wp);
	float h = tide(p);
	float hx = tide(p + vec2(0.12, 0.0));
	float hy = tide(p + vec2(0.0, 0.12));
	vec3 n = normalize(vec3((h - hx) * 1.6, 1.0, (h - hy) * 1.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float f = smoothstep(0.72 - foamy * 0.25, 0.86, h + 0.12 * n2(wp.xz * 9.0 - TIME));
	ALBEDO = mix(mix(deep.rgb, shallow.rgb, h * 0.8), foam.rgb, f * foamy);
	ROUGHNESS = mix(0.06, 0.5, f * foamy);
	SPECULAR = 0.6;
	EMISSION = shallow.rgb * 0.08;
	ALPHA = clamp(alpha + fres * 0.3 + f * 0.2, 0.0, 1.0);
}
