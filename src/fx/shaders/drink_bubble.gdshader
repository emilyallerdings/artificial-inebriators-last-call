shader_type spatial;
// A bubble: a skin one can see through, with colours that swim on it like on soap, a window in it, and at the end it bursts.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);

varying float age;
varying float which;

void vertex() {
	age = INSTANCE_CUSTOM.y;
	which = fract(float(INSTANCE_ID) * 0.618);
	float size = length(MODEL_MATRIX[0].xyz) * smoothstep(0.0, 0.18, age);
	float wob = 0.07 * sin(TIME * 9.0 + which * 40.0);
	vec2 p = VERTEX.xy * vec2(1.0 + wob, 1.0 - wob);
	vec3 at = MODEL_MATRIX[3].xyz + vec3(sin(TIME * 2.6 + which * 30.0), 0.0, cos(TIME * 2.1 + which * 50.0)) * 0.035;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0) + vec4(p * size, 0.0, 0.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * 1.35; // Room round it for the burst.
	p.y = -p.y;
	float r = length(p);
	float px = max(fwidth(r), 0.002);
	float burst = clamp((age - 0.9) / 0.1, 0.0, 1.0);
	if (burst > 0.0) {
		float a = atan(p.y, p.x);
		float reach = 1.0 + 0.3 * burst;
		float bits = smoothstep(0.35, 0.75, 0.5 + 0.5 * sin(a * 9.0 + which * 20.0));
		float line = smoothstep(0.13 * (1.0 - burst) + px, 0.0, abs(r - reach)) * bits;
		ALBEDO = mix(tint, vec3(1.0), 0.6) * 1.2;
		ALPHA = line * (1.0 - burst);
	} else {
		if (r > 1.0 + px) discard;
		float z = sqrt(max(1.0 - r * r, 0.0));
		vec3 n = vec3(p, z);
		float rim = pow(1.0 - z, 2.2);
		vec3 back = textureLod(screen, SCREEN_UV - vec2(p.x, -p.y) * rim * 0.03, 0.0).rgb;
		float film = z * 5.0 + p.y * 2.2 + sin(p.x * 3.0 + TIME * 1.4 + which * 9.0) * 0.6 + which * 6.0;
		vec3 soap = 0.5 + 0.5 * cos(film + vec3(0.0, 2.1, 4.2));
		vec3 c = back * mix(vec3(1.0), tint, 0.25 + 0.4 * rim);
		c += mix(tint, soap, 0.45) * rim * 0.85;
		vec2 w = p - vec2(-0.42, 0.46);
		float window = smoothstep(0.24, 0.13, length(w * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * vec2(1.0, 1.9)));
		float answer = smoothstep(0.12, 0.03, abs(r - 0.78)) * smoothstep(0.75, 0.97, dot(normalize(p + 0.0001), normalize(vec2(0.6, -0.8))));
		c += window * 1.1 + answer * 0.55;
		ALBEDO = c;
		ALPHA = smoothstep(1.0 + px, 1.0 - px, r);
	}
}
