shader_type spatial;
// A person cut out of film, standing in the world: one upright picture that turns to whoever looks, and shows them the side they are
// looking at. Works per view, so split screen and shadows each see their own side. See film_body.gd.
render_mode skip_vertex_transform, cull_disabled, depth_prepass_alpha, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D film : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D frames : filter_nearest, repeat_disable; // Row 0: where on the sheet. Row 1: left, bottom, width, height in metres.
uniform int start[5]; // The first picture of the action from the front, front left, left, back left, back.
uniform int step_l = 0; // Which one of them now...
uniform int step_r = 0; // ...and for the right side, which is the left side mirrored.
uniform int crowd = 0; // Many of them in one MultiMesh: how many pictures the action has. Each says in INSTANCE_CUSTOM where in it he is, and how he sways.
uniform vec4 shirt : source_color = vec4(0.0); // The colour of other clothes; a: how strong.
uniform vec4 paint : source_color = vec4(0.0); // Over everything: the flash of a hit, or a ghost's colour.
uniform float stain : hint_range(0.0, 1.0) = 0.0; // How much red paint, or whatever it was, is on his clothes.
uniform vec4 power : source_color = vec4(0.0); // Powered up: his outline burns in this colour and light runs up him. a: how much.
uniform float gone = 0.0;
varying vec2 place; // Metres across and up from where he stands.
uniform float glow = 0.22;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	int one_l = step_l;
	int one_r = step_r;
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 left = MODEL_MATRIX[0].xyz / max(size.x, 0.001);
	vec3 up = MODEL_MATRIX[1].xyz / max(size.y, 0.001);
	vec3 ahead = MODEL_MATRIX[2].xyz / max(size.z, 0.001);
	if (crowd > 0) {
		one_l = (step_l + int(INSTANCE_CUSTOM.x)) % crowd;
		one_r = (one_l + crowd / 2) % crowd;
		root += left * 0.12 * sin(TIME * 5.0 + INSTANCE_CUSTOM.y * TAU) + up * INSTANCE_CUSTOM.z * abs(sin(TIME * 9.0 + INSTANCE_CUSTOM.y * TAU));
	}
	bool sun = PROJECTION_MATRIX[3][3] > 0.5; // Looking along parallel lines: the shadow of a sun.
	vec3 eye = sun ? normalize(INV_VIEW_MATRIX[2].xyz) : normalize(INV_VIEW_MATRIX[3].xyz - (root + up * 0.9 * size.y));

	float turn = atan(dot(eye, left), dot(eye, ahead));
	int side = int(round(abs(turn) / 0.7853982));
	bool other = turn < 0.0 && side > 0 && side < 4;
	int i = start[side] + (other ? one_r : one_l);
	vec4 on = texelFetch(frames, ivec2(i, 0), 0);
	vec4 box = texelFetch(frames, ivec2(i, 1), 0);

	vec3 seen = up - eye * dot(up, eye);
	float tall = length(seen);
	vec3 rise = tall > 0.35 ? up : (tall > 0.01 ? seen / tall : normalize(INV_VIEW_MATRIX[1].xyz)) * 0.35; // Never quite edge on.
	vec3 right = normalize(cross(tall > 0.01 ? seen : rise, eye));
	float x = box.x + UV.x * box.z;
	vec3 at = root + right * (other ? -x : x) * size.x + rise * (box.y + (1.0 - UV.y) * box.w) * size.y;
	if (sun) {
		at -= eye * 0.28; // Or it would lie across the picture itself.
	}
	place = vec2(x, box.y + (1.0 - UV.y) * box.w);
	UV = on.xy + UV * on.zw;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(eye + up * 0.45, 0.0)).xyz);
}

float blot(vec2 p) { // Runs down more than across.
	p *= vec2(1.0, 0.55);
	return sin(p.x * 17.0 + sin(p.y * 9.0) * 1.7) * sin(p.y * 13.0 + sin(p.x * 11.0) * 2.1) * 0.6 + sin(p.x * 41.0 + p.y * 7.0) * sin(p.y * 31.0 - p.x * 13.0) * 0.4;
}

void fragment() {
	vec4 c = texture(film, UV);
	vec3 seen = sqrt(c.rgb); // As the eye has it, or a grey shirt in blue light counts as blue.
	float high = max(seen.r, max(seen.g, seen.b));
	float grey = 1.0 - smoothstep(0.17, 0.27, (high - min(seen.r, min(seen.g, seen.b))) / max(high, 0.001));
	grey *= (1.0 - smoothstep(0.015, 0.07, (seen.r - seen.b) / max(high, 0.001))) * smoothstep(0.24, 0.36, high) * shirt.a; // Skin is never bluish.
	c.rgb = mix(c.rgb, shirt.rgb * high * high * 1.9, grey);
	float cloth = 1.0 - smoothstep(0.015, 0.07, (seen.r - seen.b) / max(high, 0.001)); // Never his face or hands.
	c.rgb = mix(c.rgb, vec3(0.11, 0.0, 0.004) * (0.3 + high * 1.1), cloth * smoothstep(0.82 - stain * 0.4, 0.88 - stain * 0.4, blot(place) * 0.5 + 0.5) * min(stain * 3.0, 1.0));
	ALBEDO = mix(c.rgb, vec3(0.0), paint.a);
	EMISSION = mix(c.rgb * glow, paint.rgb, paint.a);
	if (power.a > 0.0) {
		vec2 px = 5.0 / vec2(textureSize(film, 0));
		float full = min(min(texture(film, UV + vec2(px.x, 0.0)).a, texture(film, UV - vec2(px.x, 0.0)).a), min(texture(film, UV + vec2(0.0, px.y)).a, texture(film, UV - vec2(0.0, px.y)).a));
		float band = pow(0.5 + 0.5 * sin(place.y * 9.0 - TIME * 11.0), 6.0);
		EMISSION += power.rgb * ((1.0 - full) * 2.4 + band * 0.3 + 0.06) * power.a * (1.0 - paint.a);
	}
	ROUGHNESS = 1.0;
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	ALPHA = c.a * (1.0 - gone);
}
