shader_type spatial;
// Strips of lights up the tower wall. UV: which strip (0..1 round the wall), how high (0..1). song: seconds into the song, 150 beats a minute.
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float song = 0.0;
uniform float power = 1.0;
const float STRIPS = 28.0;
const float ROWS = 40.0;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec3 tint(float x) {
	float i = mod(floor(x), 4.0);
	return i < 1.0 ? vec3(0.05, 0.75, 1.0) : i < 2.0 ? vec3(1.0, 0.04, 0.3) : i < 3.0 ? vec3(0.4, 1.0, 0.06) : vec3(0.42, 0.12, 1.0);
}
void fragment() {
	float strip = floor(UV.x * STRIPS);
	float row = floor(UV.y * ROWS);
	float y = (row + 0.5) / ROWS;
	float beat = song * 2.5;
	float hit = pow(1.0 - fract(beat), 2.0);
	float turn = strip / STRIPS;
	float round_ = mod(song, 16.0);
	float mode = mod(floor(song / 6.4 + floor(song / 16.0)), 5.0);
	float on;
	vec3 c = tint(strip + floor(beat / 4.0));
	if (round_ > 12.8) { // The build-up fills them, the gap before the drop empties them.
		float k = (round_ - 12.8) / 2.8;
		on = round_ < 15.6 ? step(y, k * k) * (0.7 + 0.3 * step(0.5, fract(y * 4.0 - song * 2.5))) : 0.0;
		c = mix(c, vec3(1.0), k * 0.7);
	} else if (mode < 1.0) {
		on = step(y, (0.25 + 0.75 * rnd(vec2(strip, floor(beat)))) * (0.35 + 0.65 * hit));
		c = mix(tint(2.0), tint(1.0), smoothstep(0.3, 0.8, y));
	} else if (mode < 2.0) {
		on = smoothstep(0.55, 1.0, fract(-y * 1.5 + beat * 0.5 + mod(strip, 2.0) * 0.5));
	} else if (mode < 3.0) {
		on = smoothstep(0.6, 0.95, fract(turn * 3.0 + y * 1.2 - beat * 0.25));
		c = tint(floor(turn * 3.0 + y * 1.2 - beat * 0.25));
	} else if (mode < 4.0) {
		on = step(0.5, fract((strip + floor(row / 8.0) + floor(beat)) * 0.5)) * (0.25 + 0.75 * hit);
	} else {
		on = step(0.8, rnd(vec2(strip * 7.0 + row, floor(beat * 2.0)))) + 0.5 * step(abs(y - fract(beat * 0.25)), 0.04);
	}
	if (round_ < 0.9) { on = max(on, 1.0 - round_ / 0.9); c = mix(c, vec3(1.0), 0.6 * (1.0 - round_ / 0.9)); }
	float gap = step(0.14, fract(UV.y * ROWS)) ;
	ALBEDO = (vec3(0.012) + c * on * 2.3 * power) * mix(0.3, 1.0, gap);
}
