shader_type spatial;
// Stones: thrown, tumbling, bouncing where there is floor and falling on where there is none.
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://src/fx/shaders/quake.gdshaderinc"
#include "res://src/fx/shaders/quake_look.gdshaderinc"
varying vec3 own;
varying vec3 own_n;
varying float shade;

vec3 spin(vec3 v, vec3 k, float a) { return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a)); }

void vertex() {
	float id = float(INSTANCE_ID) * 1.37 + 3.0;
	vec3 r = h3(id), q = h3(id + 90.0), w = h3(id + 210.0);
	float big = r.x * r.x * r.x * r.x;
	float size = mix(0.035, mix(0.16, 0.42, power), big);
	float a = q.x * TAU;
	vec2 way = vec2(cos(a), sin(a));
	float from = mix(0.08, 0.6, q.y);
	vec3 p = vec3(way.x * from * radius, 0.0, way.y * from * radius);
	p.y = land(p.xz / radius).x;
	float t = age - when(from) - 0.03 * w.z;
	float speed = mix(5.0, 14.5, power) * mix(1.15, 0.6, big);
	vec3 v = vec3(way.x, 0.0, way.y) * speed * (0.12 + 0.62 * w.x) + vec3(0.0, speed * (0.35 + 0.8 * w.y * w.y), 0.0);
	float g = 21.0;
	float turned = 0.0;
	float rate = mix(16.0, 5.0, big) * (0.5 + r.y);
	bool shown = t > 0.0 && age < life;
	t = max(t, 0.0);
	if (down.y > -0.5) { // Out of a wall.
		p += v * t + 0.5 * down * g * t * t;
		turned = t * rate;
		size *= 1.0 - smoothstep(1.0, 1.5, t);
	} else {
		for (int i = 0; i < 4; i++) {
			// Where it comes down, and how high the floor is there.
			float air = 2.0 * v.y / g;
			vec2 g2 = land((p.xz + v.xz * air) / radius);
			float floor_y = (g2.y > 0.5 ? g2.x : -60.0) + size * 0.42;
			float hit = (v.y + sqrt(max(v.y * v.y + 2.0 * g * (p.y - floor_y), 0.0))) / g;
			if (t < hit || i == 3) {
				if (i == 3) { t = min(t, 0.0); }
				p += v * t + vec3(0.0, -0.5 * g * t * t, 0.0);
				turned += t * rate;
				break;
			}
			p += v * hit; 
			p.y = floor_y;
			t -= hit;
			turned += hit * rate;
			v = vec3(v.x * 0.5, (g * hit - v.y) * 0.3, v.z * 0.5);
			rate *= 0.55;
		}
	}
	float bye = smoothstep(life - 1.1 - 0.6 * w.z, life - 0.3, age);
	size *= 1.0 - bye;
	vec3 shape = size * mix(vec3(0.65), vec3(1.25), h3(id + 300.0));
	own = VERTEX * (0.3 + shape) + r * 7.0;
	own_n = NORMAL;
	vec3 k = normalize(q - 0.5 + vec3(0.001));
	VERTEX = shown ? spin(VERTEX * shape, k, turned) + p : vec3(0.0, -400.0, 0.0);
	NORMAL = spin(normalize(NORMAL / max(shape, vec3(0.0001))), k, turned);
	shade = 0.7 + 0.6 * w.x;
}

void fragment() {
	vec3 a = abs(own_n);
	vec2 uv = (a.y > 0.6 ? own.xz : (a.x > a.z ? own.zy : own.xy)) * 0.9;
	ALBEDO = inside(uv) * shade * 1.1;
	ROUGHNESS = 0.94;
	SPECULAR = 0.1;
	NORMAL = bump(normalize(NORMAL), VERTEX, uv, texture(rock_normal, uv).rgb, 0.8);
}
