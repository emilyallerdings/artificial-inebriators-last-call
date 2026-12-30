extends Node3D
## The air Dedede breathes in: two funnels of streaks winding their way into his mouth, as wide and as long as what it reaches. Only for show,
## the pull itself is in dedede.gd. The same air stands around him as a whirlwind while he spins (whirl()). Goes along with whoever breathes and fades out once their move is over or shut() is called.

const Self := preload("res://src/roster/parts/suck_cone.gd")

const WIND := "shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
uniform float t;
uniform float power = 0.0;
uniform float turns = 5.0;
varying float far;
varying vec2 way;
float hash(vec3 p) { // Whole numbers: the usual sine leaves blocks on some cards.
	uvec3 q = uvec3(ivec3(p) + 100000); uint h = q.x * 374761393u + q.y * 668265263u + q.z * 2246822519u;
	h = (h ^ (h >> 13u)) * 1274126177u; return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	far = VERTEX.y + 0.5; // 0 at the mouth.
	way = normalize(VERTEX.xz);
}
void fragment() {
	float a = far * 2.6 + t * 2.4;
	vec2 w = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * way;
	float s = noise(vec3(w * turns, pow(far, 0.6) * 3.2 + t * 4.2));
	float fine = noise(vec3(w * turns * 2.3, pow(far, 0.6) * 5.0 + t * 6.5));
	float streak = smoothstep(0.56, 0.74, s) + 0.6 * smoothstep(0.62, 0.8, fine);
	float ends = smoothstep(1.0, 0.72, far) * smoothstep(0.0, 0.06, far);
	ALBEDO = mix(vec3(1.15), vec3(0.72, 0.9, 1.15), far);
	ALPHA = clamp(streak * mix(0.6, 0.26, smoothstep(0.1, 0.7, far)) + 0.03, 0.0, 0.7) * ends * power; // Thinner further out, where people are to be seen in it.
}"

static var _shader: Shader

var c: Cast
var long := 9.0
var where: Callable ## Gives the place of the mouth; -Z is where it breathes from.
var level: Callable ## Takes the cast and gives how strong it is, 0-1. None: all of it.
var _t := 0.0
var _power := 0.0
var _shut := false
var _skins: Array[ShaderMaterial] = []


## mouth: a callable that takes the cast and gives a Transform3D. slope: how much wider it gets with each metre.
static func begin(c_: Cast, mouth: Callable, long_: float, narrow: float, slope: float) -> Node3D:
	var n: Node3D = Self.new()
	n.c = c_
	n.long = long_
	n.where = mouth
	c_.arena.add_child(n)
	n._build(narrow, slope)
	return n


## A whirlwind around whoever makes the move, wider at the top. level: see above; it also turns the faster.
static func whirl(c_: Cast, tall: float, low: float, high: float, level_: Callable) -> Node3D:
	var n := begin(c_, func(c2: Cast) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c2.f.global_position), tall, low, (high - low) / tall)
	n.level = level_
	return n


func _build(narrow: float, slope: float) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _shader == null:
		_shader = Shader.new()
		_shader.code = WIND
	for k: Array in [[1.0, 5.0], [0.55, 3.2]]:
		var m := CylinderMesh.new()
		m.height = 1.0
		m.bottom_radius = narrow * k[0]
		m.top_radius = (narrow + long * slope) * k[0]
		m.radial_segments = 40
		m.rings = 10
		m.cap_top = false
		m.cap_bottom = false
		var skin := ShaderMaterial.new()
		skin.shader = _shader
		skin.set_shader_parameter("turns", k[1])
		_skins.append(skin)
		var i := MeshInstance3D.new()
		i.mesh = m
		i.material_override = skin
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(1, long, 1)), Vector3(0, 0, -long * 0.5))
		add_child(i)


func shut() -> void:
	_shut = true


func _process(dt: float) -> void:
	var much: float = level.call(c) if level.is_valid() else 1.0
	_t += dt * (1.0 if not level.is_valid() else 0.4 + 1.6 * much)
	var on := not _shut and not c.done and is_instance_valid(c.f) and c.f.alive()
	_power = move_toward(_power, 1.0 if on else 0.0, dt * (6.0 if on else 7.0))
	if not on and _power <= 0.0:
		queue_free()
		return
	if is_instance_valid(c.f):
		global_transform = where.call(c)
	for s in _skins:
		s.set_shader_parameter("t", _t)
		s.set_shader_parameter("power", _power * much)
