// Something of RuneScape's world that moves (the runes of the Fountain of Rune, smoke, fireballs): a picture holds the place and the opacity of every corner of
// its triangles, one column to a corner and one row to a frame. Steps from frame to frame without blending, as the original does.
uniform sampler2D moves : filter_nearest, repeat_disable;
uniform float frame_time = 0.12;
uniform int only = -1; // This frame, instead of all in turn.
uniform float gamma = 0.8; // As in gielinor.gdshader.
uniform bool together = false; // Parts of one machine, which have to keep step.
varying flat float seen;

void vertex() {
	int frames = textureSize(moves, 0).y;
	// Each one of many at a point of its own in the turn, as there.
	float ahead = together ? 0.0 : fract(sin(dot(floor(MODEL_MATRIX[3].xz * 10.0), vec2(12.9898, 78.233))) * 43758.5453) * float(frames);
	int frame = only >= 0 ? min(only, frames - 1) : (int(TIME / frame_time) + int(ahead)) % frames;
	vec4 m = texelFetch(moves, ivec2(VERTEX_ID, frame), 0);
	VERTEX = m.xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
	seen = m.a;
}

vec3 linear(vec3 c) {
	c = pow(c, vec3(gamma));
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}
