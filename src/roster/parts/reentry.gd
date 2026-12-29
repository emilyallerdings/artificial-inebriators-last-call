extends Node3D
## Terminal Velocity: he goes so fast that the air burns. A shell of glowing air stands before his fist like before something falling out
## of orbit, its flames run back past him into a long tail, and the floor under him is left molten. fly() starts it, stop() ends it.
## blow() is the fireball at the end. Only for show.

const Self := preload("res://src/roster/parts/reentry.gd")
const Beam := preload("res://src/roster/parts/plasma_beam.gd")
const Trail := preload("res://src/roster/parts/burn_trail.gd")
const LONG := 7.5 ## Metres from the nose to the end of the tail.

const SHELL := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
uniform vec3 white;
uniform vec3 tint;
uniform vec3 deep;
uniform float wide = 1.2;
uniform float reach = 7.5;
uniform float power = 1.0;
uniform float t;
uniform float thick = 0.4; // How closed the flames are.
uniform float big = 1.0; // How much it has grown to be seen from far off. Whoever flies along with them (View.RIDES) sees it as big as they are, and them in it.
varying float close;
varying float s;
varying vec2 side;
NOISE
float shape(float x) { return pow(x, 0.42) * (1.0 - 0.72 * smoothstep(0.22, 1.0, x)); }
void vertex() {
	s = pow(0.5 - VERTEX.y, 1.7); // More rings at the nose.
	side = normalize(VERTEX.xz);
	float n = noise(vec3(side * 2.2, s * 7.0 - t * 17.0)) - 0.5;
	float r = wide * shape(max(s, 0.0004)) * (1.0 + n * (0.25 + 1.6 * s));
	float slope = (shape(s + 0.02) - shape(max(s - 0.02, 0.0))) * wide / (0.04 * reach);
	VERTEX = vec3(side.x * r, -s * reach, side.y * r);
	NORMAL = normalize(vec3(side.x, slope, side.y));
	close = big > 1.0 ? 1.0 - smoothstep(20.0, 60.0, distance(CAMERA_POSITION_WORLD, NODE_POSITION_WORLD)) : 0.0;
	VERTEX = (VERTEX + vec3(0.0, 1.75, 0.0)) * mix(1.0, 1.0 / big, close) - vec3(0.0, 1.75, 0.0); // 1.75: where they are.
}
void fragment() {
	float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float n = noise(vec3(side * 3.0, s * 9.0 - t * 24.0)) * 0.6 + noise(vec3(side * 7.5, s * 21.0 - t * 41.0)) * 0.4;
	float flame = smoothstep(thick + s * 0.32, thick + 0.25 + s * 0.3, n);
	float nose = smoothstep(0.1, 0.0, s);
	float heat = clamp(nose * 0.9 + flame * (0.75 - s), 0.0, 1.0);
	ALBEDO = mix(mix(deep, tint, smoothstep(0.0, 0.45, heat)), white, smoothstep(0.5, 1.0, heat));
	ALPHA = clamp((nose * (0.25 + 0.75 * rim) + flame * (0.35 + 0.65 * rim)) * power * (1.0 - smoothstep(0.55, 1.0, s)), 0.0, 1.0) * (1.0 - 0.72 * close);
}"

const FIRE := "shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never, blend_mix;
uniform vec3 white;
uniform vec3 tint;
uniform vec3 deep;
uniform float x = 0.0; // 0 just now, 1 gone.
uniform float seed;
varying vec3 way;
NOISE
void vertex() {
	way = normalize(VERTEX);
	float n = noise(way * 2.4 + seed + vec3(0.0, -x * 1.5, 0.0)) * 0.65 + noise(way * 5.5 + seed) * 0.35;
	VERTEX *= 0.8 + 0.4 * n;
}
void fragment() {
	float n = noise(way * 4.5 + seed + vec3(0.0, -x * 3.0, x)) * 0.48 + noise(way * 11.0 + seed - vec3(0.0, x * 5.0, 0.0)) * 0.32 + noise(way * 27.0 + seed - vec3(0.0, x * 9.0, 0.0)) * 0.2;
	float rim = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float heat = clamp(1.12 - x * 2.5 + (n - 0.5) * 1.3 - (1.0 - rim) * 0.6, 0.0, 1.0);
	vec3 smoke = vec3(0.035, 0.03, 0.03) + deep * 0.03;
	ALBEDO = mix(mix(smoke, deep, smoothstep(0.02, 0.3, heat)), mix(tint, white, smoothstep(0.6, 1.0, heat)), smoothstep(0.25, 0.65, heat));
	ALPHA = smoothstep(x * 1.25 - 0.28, x * 1.25 - 0.04, n) * smoothstep(0.05, 0.62, rim) * (1.0 - smoothstep(0.7, 1.0, x)) * smoothstep(1.5, 5.5, length(VERTEX)); // Never a curtain before somebody's eyes.
}"

## A pressure wave: a thin bright front with a torn, fading wake behind it.
const FRONT := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
uniform vec3 white;
uniform vec3 tint;
uniform float x = 0.0;
uniform float seed;
NOISE
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float n = noise(vec3(cos(a) * 3.0, sin(a) * 3.0, seed + x)) * 0.5 + noise(vec3(cos(a) * 11.0, sin(a) * 11.0, seed + r * 6.0 - x * 5.0)) * 0.5;
	float at = 0.96 * (1.0 - pow(1.0 - x, 3.0)) - 0.03 * n;
	float front = exp(-pow((r - at) / mix(0.05, 0.012, x), 2.0));
	float wake = smoothstep(at - 0.34, at, r) * step(r, at) * smoothstep(0.3, 0.8, n);
	float left = pow(1.0 - x, 1.6);
	ALBEDO = mix(tint, white, front * left);
	ALPHA = clamp((front * (0.35 + n) + wake * 0.4) * left, 0.0, 1.0) * smoothstep(1.0, 0.97, r) * smoothstep(2.5, 8.0, length(VERTEX));
}"

static var _shaders := {}

var f: Fighter
var way := Vector3.FORWARD
var thrown := false ## Somebody who was knocked out of the map this way, not a move: it follows them, and grows, to be seen from far off.
var _big := 1.0
var _t := 0.0
var _off := -1.0
var _mats: Array[ShaderMaterial] = []
var _shells: Array[MeshInstance3D] = []
var _light := OmniLight3D.new()
var _trail: Node3D
var _hot: Color


static func shader(which: String) -> Shader:
	if not _shaders.has(which):
		var s := Shader.new()
		s.code = {"shell": SHELL, "fire": FIRE, "front": FRONT}[which].replace("NOISE", Beam.NOISE)
		_shaders[which] = s
	return _shaders[which]


static func colors(blue: bool) -> Dictionary:
	return {"white": Vector3(1.5, 2.5, 4.0), "tint": Vector3(0.12, 0.85, 3.2), "deep": Vector3(0.04, 0.2, 1.9)} if blue \
		else {"white": Vector3(4.0, 2.7, 1.3), "tint": Vector3(3.4, 0.8, 0.09), "deep": Vector3(1.9, 0.1, 0.03)}


static func hot(blue: bool) -> Color:
	return Color(0.4, 1.6, 4.0) if blue else Color(4.0, 1.4, 0.25)


static func fly(who: Fighter, way_: Vector3, blue: bool) -> Node3D:
	var n: Node3D = Self.new()
	n.f = who
	n.way = way_
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n._hot = hot(blue)
	who.arena.fx.add_child(n)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 1.0
	mesh.radial_segments = 36
	mesh.rings = 60
	mesh.cap_top = false
	mesh.cap_bottom = false
	for l: Array in [[1.75, 1.0, 0.42, 0.85], [1.15, 0.8, 0.34, 1.0]]: # [wide, long, thick, power]
		var m := ShaderMaterial.new()
		m.shader = shader("shell")
		m.render_priority = 3 + n._mats.size()
		var c := colors(blue)
		for k: String in c:
			m.set_shader_parameter(k, c[k])
		m.set_shader_parameter("wide", l[0])
		m.set_shader_parameter("thick", l[2])
		var i := MeshInstance3D.new()
		i.mesh = mesh
		i.material_override = m
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.custom_aabb = AABB(Vector3(-4, -LONG - 1, -4), Vector3(8, LONG + 2, 8))
		i.set_meta("long", l[1])
		i.set_meta("power", l[3])
		n.add_child(i)
		n._shells.append(i)
		n._mats.append(m)
	n._light.light_color = Color("3f95ff") if blue else Color("ff7a2c")
	n._light.omni_range = 13.0
	n.add_child(n._light)
	n._trail = Trail.make(who.arena.fx, blue)
	n._place()
	return n


func _place() -> void:
	var on := smoothstep(0.0, 0.12, _t) * (1.0 - smoothstep(0.0, 0.22, _off))
	var nose := f.center() + way * 1.75 * _big
	global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way)).scaled(Vector3.ONE * _big), nose)
	for i in _shells.size():
		_mats[i].set_shader_parameter("t", _t + i * 3.0)
		_mats[i].set_shader_parameter("big", _big)
		_mats[i].set_shader_parameter("power", on * float(_shells[i].get_meta("power")))
		_mats[i].set_shader_parameter("reach", LONG * float(_shells[i].get_meta("long")) * smoothstep(0.0, 0.2, _t) * (1.0 + maxf(_off, 0.0)) + 0.4)
	_light.light_energy = 11.0 * on * (0.9 + 0.1 * sin(_t * 70.0))


func _physics_process(dt: float) -> void:
	if not is_instance_valid(f):
		queue_free()
		return
	_t += dt
	if thrown and _off < 0.0:
		if f.state != Fighter.S.DEAD or not f.visible:
			stop()
		elif f.velocity.length() > 1.0:
			way = f.velocity.normalized()
			_big = 1.0 + _t * 3.2
			if Engine.get_physics_frames() % 4 == 0:
				f.arena.fx.burst(f.center() - way * 2.0, {"count": 9, "dir": -way, "spread": 30.0, "speed": 15.0, "box": 1.2 * _big, "color": _hot, "size": 0.07 * _big, "stretch": 7.0, "life": 0.7, "gravity": 3.0, "drag": 3.0})
				f.arena.fx.smoke(f.center() - way * 5.0 * _big, 0.9 * _big, Color(0.13, 0.11, 0.11, 0.45), 4, 1.8)
	_trail.burn(dt, 0.0)
	if _off >= 0.0:
		_off += dt
		_trail.fade(1.0 - smoothstep(1.6, 2.8, _off))
		if _off > 2.8:
			queue_free()
	elif f.alive():
		var under := f.arena.ray(f.center(), f.center() + Vector3.DOWN * 3.0)
		if not under.is_empty():
			_trail.touch(under.position, under.normal)
		var fx := f.arena.fx
		if Engine.get_physics_frames() % 2 == 0: # Embers torn off the shell.
			fx.burst(f.center() + way * 0.6, {"count": 9, "dir": -way, "spread": 24.0, "speed": 15.0, "box": 1.2, "color": _hot, "size": 0.05, "stretch": 9.0, "life": 0.45, "gravity": 3.0, "drag": 5.0})
		if Engine.get_physics_frames() % 3 == 0:
			fx.smoke(f.center() - way * 3.5, 0.9, Color(0.13, 0.11, 0.11, 0.4), 4, 1.3)
	_place()


func stop() -> void:
	if _off < 0.0:
		_off = 0.0


func _exit_tree() -> void:
	if is_instance_valid(_trail):
		_trail.queue_free()


static func shock(fx: Fx, at: Vector3, normal: Vector3, radius: float, secs: float, blue: bool) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * 2.0
	var m := ShaderMaterial.new()
	m.shader = shader("front")
	m.render_priority = 5
	var c := colors(blue)
	m.set_shader_parameter("white", c.white)
	m.set_shader_parameter("tint", c.tint)
	m.set_shader_parameter("seed", randf() * 40.0)
	var i := MeshInstance3D.new()
	i.mesh = q
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(i)
	i.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, normal.normalized()) if normal.y > -0.99 else Quaternion(Vector3.RIGHT, PI)).scaled(Vector3.ONE * radius), at)
	var tw := i.create_tween()
	tw.tween_method(func(x: float) -> void: m.set_shader_parameter("x", x), 0.0, 1.0, secs)
	tw.tween_callback(i.queue_free)


## Air rushing in to him while it all heats up. x: 0-1.
static func inhale(fx: Fx, at: Vector3, x: float, blue: bool) -> void:
	for i in 2:
		var off := Vector3(randf_range(-1, 1), randf_range(-0.35, 1), randf_range(-1, 1)).normalized() * (1.6 + 1.4 * x)
		fx.burst(at + off, {"count": 2, "dir": -off, "spread": 3.0, "speed": 7.0 + 7.0 * x, "drag": 0.0, "color": hot(blue), "size": 0.05 + 0.03 * x, "stretch": 9.0, "life": 0.22, "gravity": 0.0})


## The end of it. out: away from whatever stopped him.
static func blow(arena: Arena, at: Vector3, out: Vector3, blue: bool, size := 1.0) -> void:
	var fx := arena.fx
	var tint := Color("3f95ff") if blue else Color("ff7a2c")
	var lit := hot(blue)
	var c := colors(blue)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 72
	ball.rings = 40
	for l: Array in [[3.9, 1.05], [2.3, 0.7]]: # [radius, seconds]
		var m := ShaderMaterial.new()
		m.shader = shader("fire")
		m.render_priority = 4
		for k: String in c:
			m.set_shader_parameter(k, c[k])
		m.set_shader_parameter("seed", randf() * 40.0)
		var i := MeshInstance3D.new()
		i.mesh = ball
		i.material_override = m
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.custom_aabb = AABB(Vector3.ONE * -1.4, Vector3.ONE * 2.8)
		fx.add_child(i)
		i.global_position = at + out * 0.8
		i.scale = Vector3.ONE * 0.5
		var tw := i.create_tween().set_parallel()
		tw.tween_property(i, "scale", Vector3.ONE * float(l[0]) * size, float(l[1])).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(i, "global_position", i.global_position + Vector3.UP * 1.3 + out * 0.5, float(l[1]))
		tw.tween_method(func(x: float) -> void: m.set_shader_parameter("x", x), 0.0, 1.0, float(l[1]))
		tw.chain().tween_callback(i.queue_free)
	fx.light(at + out, Color(1, 0.95, 0.9), 22.0, 20.0, 0.1)
	fx.light(at + out, tint, 22.0, 18.0, 0.7)
	shock(fx, at + out * 0.3, out if out.length() > 0.1 else Vector3.UP, 9.5 * size, 0.6, blue)
	shock(fx, at + out * 0.8, Vector3.UP if absf(out.y) < 0.5 else Vector3.RIGHT, 7.0 * size, 0.45, blue)
	fx.burst(at, {"count": 60, "dir": out + Vector3.UP * 0.3, "spread": 85.0, "speed": 27.0, "color": lit, "size": 0.09, "stretch": 9.0, "life": 0.9, "gravity": 16.0, "drag": 3.0})
	fx.burst(at, {"count": 34, "dir": out + Vector3.UP * 0.6, "spread": 70.0, "speed": 12.0, "color": lit, "size": 0.14, "life": 1.7, "gravity": 9.0, "drag": 1.0})
	fx.smoke(at + Vector3.UP * 0.6, 2.8, Color(0.09, 0.08, 0.08, 0.55), 20, 2.2)
	for w: Variant in arena.views:
		w.shake_at(at, 1.2)
	for i in 3: # It rolls on.
		var tw := fx.create_tween()
		tw.tween_interval(0.18 + 0.15 * i)
		tw.tween_callback(func() -> void:
			for w: Variant in arena.views:
				w.shake_at(at, 0.3 - 0.07 * i))
