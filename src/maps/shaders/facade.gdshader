shader_type spatial;
// Buildings some way off (koyo_nishi_park.gd). UV: metres along the wall and up. UV2: length of the wall, height. COLOR: wall colour, alpha the kind: 0 flats, 0.25 house, 0.5 school, 0.75 plain panels, 1 roof.
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float inside(vec2 p, vec2 a, vec2 b) { // Soft box, so that far windows don't flicker.
	vec2 w = fwidth(p) + 0.001;
	vec2 s = smoothstep(a - w, a + w, p) - smoothstep(b - w, b + w, p);
	return s.x * s.y;
}
void fragment() {
	vec3 wall = COLOR.rgb;
	float kind = COLOR.a;
	vec3 c = wall;
	float glass = 0.0;
	float far = clamp(length(fwidth(UV)) * 0.6, 0.0, 1.0);
	if (kind < 0.12) { // Flats: a balcony on every floor, dark behind the parapet.
		float n = max(floor(UV2.x / 6.2), 1.0);
		vec2 cell = vec2(UV.x / UV2.x * n, UV.y / 2.95);
		vec2 f = fract(cell);
		float open = inside(f, vec2(0.05, 0.40), vec2(0.95, 0.94)) * step(1.0, cell.y) * step(UV.y, UV2.y - 1.2);
		float pane = inside(f, vec2(0.12, 0.40), vec2(0.52, 0.86)) + inside(f, vec2(0.60, 0.40), vec2(0.9, 0.80));
		c = mix(c, wall * 0.42, open);
		c = mix(c, vec3(0.10, 0.13, 0.16) + 0.12 * h2(floor(cell)), open * pane);
		c = mix(c, wall * 1.14, inside(f, vec2(0.05, 0.03), vec2(0.95, 0.38)) * step(1.0, cell.y));
		glass = open * pane;
	} else if (kind < 0.62) { // House and school: windows in a row.
		float wide = kind < 0.37 ? 3.4 : 4.2;
		float n = max(floor(UV2.x / wide), 1.0);
		vec2 cell = vec2(UV.x / UV2.x * n, UV.y / (kind < 0.37 ? 2.8 : 3.5));
		vec2 f = fract(cell);
		float there = kind < 0.37 ? step(0.35, h2(floor(cell) + floor(UV2 * 3.0))) : 1.0;
		float hole = inside(f, kind < 0.37 ? vec2(0.26, 0.32) : vec2(0.08, 0.30), kind < 0.37 ? vec2(0.74, 0.76) : vec2(0.92, 0.82)) * there;
		float frame = hole * (1.0 - inside(vec2(fract(f.x * 2.0), f.y), vec2(0.10, 0.34), vec2(0.90, 0.74)));
		c = mix(c, vec3(0.13, 0.17, 0.20) + 0.14 * h2(floor(cell) + 4.0), hole);
		c = mix(c, vec3(0.62), frame * 0.8);
		glass = hole * (1.0 - frame);
	} else if (kind < 0.87) { // Panels and long strips of glass.
		vec2 cell = vec2(UV.x / 1.8, UV.y / 4.2);
		vec2 f = fract(cell);
		float strip = inside(f, vec2(0.03, 0.42), vec2(0.97, 0.78)) * step(1.0, cell.y);
		c = mix(c * (1.0 - 0.12 * (1.0 - inside(f, vec2(0.02), vec2(0.98)))), vec3(0.14, 0.19, 0.24), strip);
		glass = strip;
	} else { // Roof tiles.
		c *= 0.86 + 0.2 * mix(smoothstep(0.1, 0.5, fract(UV.y / 0.32)), 0.7, far);
	}
	ALBEDO = c;
	ROUGHNESS = mix(0.85, 0.15, glass);
	SPECULAR = mix(0.3, 0.6, glass);
}
