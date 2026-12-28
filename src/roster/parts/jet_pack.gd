extends Node3D
## The cyborg's jet pack: two flames out of the pack on his back while `on`, a roar, a glow, and smoke once it runs hot.
## Only for show. How long he may fly is decided in cyborg.gd.

const Self := preload("res://src/roster/parts/jet_pack.gd")
## The nozzles, seen from the T-pose.
const NOZZLES: Array[Vector3] = [Vector3(0.12, 1.2, -0.25), Vector3(-0.12, 1.2, -0.25)]

const FLAME := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 tint;
uniform float t;
uniform float power = 1.0;
varying float down;
float hash(vec2 p) { // Whole numbers: the usual sine leaves blocks on some cards.
	uvec2 q = uvec2(ivec2(p) + 100000); uint h = q.x * 374761393u + q.y * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u; return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	down = 0.5 - VERTEX.y;
	float shake = down * down * 0.5;
	VERTEX.x += (noise(vec2(down * 4.0 - t * 17.0, 3.0)) - 0.5) * shake;
	VERTEX.z += (noise(vec2(down * 4.0 - t * 17.0, 9.0)) - 0.5) * shake;
}
void fragment() {
	float rim = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.3);
	float lick = noise(vec2(UV.x * 9.0, down * 5.0 - t * 19.0));
	float body = smoothstep(1.0, 0.25, down + (lick - 0.5) * 0.7);
	float diamond = 1.0 + 0.7 * pow(0.5 + 0.5 * cos(down * 30.0), 4.0) * (1.0 - down);
	ALBEDO = tint * diamond;
	ALPHA = body * rim * power;
}"

static var _shader: Shader
static var _burning: AudioStream

var f: Fighter
var on := false
var heat := 0.0 ## 0-1
var blue := false
var _level := 0.0
var _t := 0.0
var _flames: Array[MeshInstance3D] = [] ## Outer and inner, for each nozzle.
var _hot: Array[MeshInstance3D] = []
var _light := OmniLight3D.new()
var _roar := AudioStreamPlayer3D.new()
var _socket: Node3D
var _root := Vector3.ZERO


static func on_back(who: Fighter, body: Body) -> Node3D:
	var n: Node3D = Self.new()
	n.f = who
	who.add_child(n)
	n._build(body)
	return n


func _build(body: Body) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FLAME
	_socket = body.socket("DEF-spine.003")
	_root = body.poser.sk.get_bone_global_rest(body.poser._find("DEF-spine.003")).origin
	for i in NOZZLES.size():
		for l: Array in [[0.105, 1.0], [0.055, 0.62]]:
			var c := CylinderMesh.new()
			c.top_radius = l[0]
			c.bottom_radius = l[0] * 0.35
			c.height = 1.0
			c.radial_segments = 16
			c.rings = 14
			c.cap_top = false
			c.cap_bottom = false
			var m := MeshInstance3D.new()
			m.mesh = c
			var p := ShaderMaterial.new()
			p.shader = _shader
			m.material_override = p
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.top_level = true
			m.visible = false
			m.set_meta("long", l[1])
			add_child(m)
			_flames.append(m)
	_light.omni_range = 5.0
	_light.position = Vector3(0, 0.9, 0.5)
	_light.visible = false
	add_child(_light)
	if _burning == null:
		var clip := Sfx.clip("sfx/cyborg/jet_loop")
		if clip:
			_burning = clip.duplicate()
			_burning.loop = true
	_roar.stream = _burning
	_roar.bus = &"Sfx"
	_roar.unit_size = 9.0
	_roar.max_distance = 60.0
	_roar.volume_db = -60.0
	_roar.pitch_scale = 0.8
	add_child(_roar)


func nozzle(i: int) -> Vector3:
	return _socket.to_global(NOZZLES[i] - _root)


func _process(dt: float) -> void:
	_t += dt
	_level = move_toward(_level, 1.0 if on and f.alive() else 0.0, dt * (12.0 if on else 8.0))
	var lit := _level > 0.01
	_light.visible = lit
	if lit and not _roar.playing:
		_roar.play(randf() * 2.5)
	elif not lit and _roar.playing:
		_roar.stop()
	for m in _flames:
		m.visible = lit
	if not lit:
		return
	_roar.volume_db = linear_to_db(maxf(_level, 0.01)) - 3.0
	_roar.pitch_scale = 0.92 + 0.3 * heat
	# Pushed the other way from where he is going, and it splutters when it is nearly too hot.
	var choke := 1.0 if heat < 0.78 else 0.62 + 0.38 * signf(sin(_t * 47.0) + 0.3)
	var way := (Vector3.DOWN * 9.0 - Vector3(f.velocity.x, 0, f.velocity.z) * 0.55).normalized()
	var turn := Basis(Quaternion(Vector3.UP, -way))
	var outer := Vector3(0.25, 0.9, 2.8) if blue else Vector3(2.6, 0.8 - 0.4 * heat, 0.16)
	var inner := Vector3(1.6, 2.4, 3.2) if blue else Vector3(3.2, 2.5, 1.5)
	for i in _flames.size():
		var m := _flames[i]
		var long: float = float(m.get_meta("long")) * _level * choke * (0.95 + 0.12 * sin(_t * 61.0 + i * 2.1))
		var at := nozzle(i / 2)
		m.global_transform = Transform3D(turn * Basis.from_scale(Vector3(_level, maxf(long, 0.01), _level)), at + way * long * 0.5)
		var p: ShaderMaterial = m.material_override
		p.set_shader_parameter("tint", inner if i % 2 else outer)
		p.set_shader_parameter("t", _t + i * 3.7)
		p.set_shader_parameter("power", _level)
	_light.light_color = Color("3a9bff") if blue else Color("ff8a2a")
	_light.light_energy = 3.5 * _level * choke
