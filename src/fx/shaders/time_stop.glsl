#[compute]
#version 450
// Time stops: a ball grows out of somebody, and everything seen through it turns into its negative and swims. What it leaves behind
// is cold and grey. Works on the finished picture (before tone mapping) and knows how far away everything is.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0) uniform sampler2D picture;
layout(set = 0, binding = 1) uniform sampler2D depth;
layout(rgba16f, set = 0, binding = 2) uniform restrict writeonly image2D result;
layout(push_constant, std430) uniform P {
	vec4 right; // The eye's axes; w: tan of half the view, across
	vec4 up; // w: and up
	vec4 back; // w, and the eye's: how depth becomes metres
	vec4 eye;
	vec4 ball; // middle, radius
	vec4 who; // The one it is about: feet, height. Keeps the true colours.
	vec4 look; // inside, outside (0 as it is, 1 negative, 2 stopped), seconds, how much
} p;

vec3 to_screen(vec3 c) { c = max(c, 0.0); return pow(c / (c + 0.38), vec3(0.62)); }
vec3 to_light(vec3 c) { c = pow(clamp(c, 0.0, 0.985), vec3(1.0 / 0.62)); return 0.38 * c / (1.0 - c); }
vec3 hue(vec3 c, float a) {
	const vec3 k = vec3(0.57735);
	return c * cos(a) + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cos(a));
}
vec3 stopped(vec3 c) {
	float g = pow(dot(c, vec3(0.3, 0.55, 0.15)), 0.72); // Dark places too stay readable.
	float s = smoothstep(0.0, 1.05, g);
	vec3 cold = mix(vec3(0.035, 0.05, 0.13), vec3(0.74, 0.84, 1.0), mix(g, s, 0.45));
	return mix(cold, pow(c, vec3(0.8)) * vec3(0.62, 0.72, 1.0), 0.16);
}
vec3 negative(vec3 c, float a) {
	// Dark rooms are spread out first, or their negative would be nothing but white.
	float g = dot(c, vec3(0.33));
	c *= pow(max(g, 0.002), 0.5) / max(g, 0.002);
	c = mix(vec3(dot(c, vec3(0.33))), c, 1.35);
	vec3 n = 1.0 - clamp(c, 0.0, 1.0);
	float l = dot(n, vec3(0.33));
	// Bands of colour that run through the light and dark of it.
	vec3 band = 0.5 + 0.5 * cos(6.2832 * (l * 0.9 + a * 0.16 + vec3(0.0, 0.33, 0.67)));
	n = hue(n, a) * 0.55 + band * (0.12 + 0.5 * l);
	n = mix(vec3(dot(n, vec3(0.33))), n, 1.35);
	return clamp(n * 0.86, 0.0, 0.93);
}

void main() {
	ivec2 at = ivec2(gl_GlobalInvocationID.xy);
	ivec2 size = imageSize(result);
	if (at.x >= size.x || at.y >= size.y) return;
	vec2 uv = (vec2(at) + 0.5) / vec2(size);
	vec2 nd = vec2(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0);
	vec3 ray = p.right.xyz * nd.x * p.right.w + p.up.xyz * nd.y * p.up.w - p.back.xyz;
	float raw = textureLod(depth, uv, 0.0).r;
	float z = raw <= 0.0 ? 1e5 : p.eye.w / (raw + p.back.w);
	vec3 pos = p.eye.xyz + ray * z;
	float long_ = length(ray);
	vec3 dir = ray / long_;
	float seen = z * long_;
	float time = p.look.z, R = p.ball.w;

	// Where the look goes into the ball and out again.
	vec3 oc = p.eye.xyz - p.ball.xyz;
	float b = dot(oc, dir), c0 = dot(oc, oc) - R * R, h = b * b - c0;
	bool inside = false;
	float rim = 0.0, bend = 0.0, line = 0.0;
	float past = sqrt(max(dot(oc, oc) - b * b, 0.0)); // How closely it goes by the middle.
	if (R > 0.02 && h > 0.0) {
		float s = sqrt(h), t0 = -b - s, t1 = -b + s;
		inside = t1 > 0.0 && max(t0, 0.0) < seen;
		if (inside) {
			float k = past / R;
			bool out_there = c0 > 0.0; // The eye is still outside: it looks like a ball of glass.
			bend = out_there ? smoothstep(0.35, 1.0, k) : 0.18;
			rim = out_there ? smoothstep(0.9, 1.0, k) : 0.0;
		}
	}
	if (R > 0.02 && raw > 0.0) { // Its edge on the floor and the walls.
		float wide = 0.12 + R * 0.018;
		line = smoothstep(wide, 0.0, abs(distance(pos, p.ball.xyz) - R));
	}
	// The middle of the ball in the picture.
	vec3 rel = p.ball.xyz - p.eye.xyz;
	float zz = -dot(rel, p.back.xyz);
	vec2 mid = zz > 0.1 ? vec2(dot(rel, p.right.xyz) / (zz * p.right.w), -dot(rel, p.up.xyz) / (zz * p.up.w)) * 0.5 + 0.5 : vec2(0.5);
	vec2 away = uv - mid;
	float look = inside ? p.look.x : p.look.y;
	vec2 off = vec2(0.0);
	if (inside && p.look.x > 0.5) {
		float d = length(away * vec2(float(size.x) / float(size.y), 1.0));
		float a = atan(away.y, away.x);
		off = -away * bend * 0.42;
		off += normalize(away + 1e-5) * sin(d * 34.0 - time * 26.0) * 0.011;
		off += vec2(-away.y, away.x) * 0.16 * sin(time * 7.0 + d * 5.0 + sin(a * 3.0) * 0.4);
	}
	off += normalize(away + 1e-5) * line * 0.02;
	vec2 split = normalize(away + 1e-5) * (0.0022 + 0.012 * bend + 0.008 * line) * (inside || line > 0.0 ? 1.0 : 0.0);
	vec3 c = vec3(textureLod(picture, uv + off + split, 0.0).r, textureLod(picture, uv + off, 0.0).g, textureLod(picture, uv + off - split, 0.0).b);
	vec3 plain = c;
	vec3 s = to_screen(c);
	vec3 done = s;
	if (look > 1.5) {
		done = stopped(s);
		vec2 v = nd * vec2(0.75, 0.8);
		done *= 1.0 - 0.45 * smoothstep(0.35, 1.25, dot(v, v));
		// He is the only one time still goes on for.
		vec3 q = pos - p.who.xyz;
		float own = smoothstep(1.75, 1.15, length(q.xz)) * smoothstep(0.02, 0.16, q.y) * smoothstep(p.who.w + 0.75, p.who.w + 0.35, q.y);
		done = mix(done, s, own);
	} else if (look > 0.5) {
		float ring = past * 0.16;
		done = negative(s, time * 5.5 - ring + bend * 1.4);
	}
	vec3 o = to_light(mix(s, done, p.look.w));
	if (look < 0.5) o = plain;
	float shine = max(rim * 0.55, line * 0.8);
	o += vec3(0.95, 0.92, 1.0) * shine * (p.look.x > 0.5 ? 0.9 : 0.6);
	imageStore(result, at, vec4(o, 1.0));
}
