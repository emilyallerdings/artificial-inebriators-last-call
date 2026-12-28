extends Node3D
## Yandere Dev's chalice: a crystal bowl on a golden foot, held by the stem. The milk in it stands as high as f.mem.milk says, leans when he
## moves and slops about when he is hit. It stays upright whatever the hand does, except when he drinks. Origin: where the fist is.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const MILK := Color(0.95, 0.94, 0.89)
const GOLD := Color("d9a53a")
const BIG := 1.25
## Outlines [radius, height], turned round the y axis.
const FOOT: Array[Vector2] = [Vector2(0.0, -0.125), Vector2(0.074, -0.125), Vector2(0.078, -0.117), Vector2(0.07, -0.108), Vector2(0.036, -0.094), Vector2(0.018, -0.074), Vector2(0.013, -0.045),
	Vector2(0.013, -0.028), Vector2(0.026, -0.012), Vector2(0.03, 0.0), Vector2(0.026, 0.012), Vector2(0.013, 0.028), Vector2(0.014, 0.05), Vector2(0.03, 0.062), Vector2(0.052, 0.074), Vector2(0.066, 0.092), Vector2(0.069, 0.096)]
const BOWL: Array[Vector2] = [Vector2(0.03, 0.064), Vector2(0.056, 0.078), Vector2(0.074, 0.1), Vector2(0.086, 0.13), Vector2(0.092, 0.165), Vector2(0.094, 0.2), Vector2(0.097, 0.235)]
const FLOOR := 0.068 ## Inside of the bowl...
const BRIM := 0.222 ## ...and how high the milk stands when it is full.
const MOUTH := Vector3(0, 0.05, -0.125) ## From the bottom of his head.
const LIP := Vector3(0, 0.235, 0.095) ## The place on the rim he drinks from.

static var _meshes := {}

var f: Fighter
var body: Body
var tip := 0.0 ## 0 upright, 1 at his mouth.
var _milk := ShaderMaterial.new()
var _lean := Vector2.ZERO
var _lean_v := Vector2.ZERO
var _was := Vector3.INF
var _vel := Vector3.ZERO
var _level := 0.5
var _hand := -1


static func give(f_: Fighter, body_: Body) -> Node3D:
	var c: Node3D = (load("res://src/roster/parts/chalice.gd") as GDScript).new()
	c.f = f_
	c.body = body_
	if body_.poser == null:
		return c
	c._hand = body_.poser._find("DEF-hand.L")
	body_.poser.sk.add_child(c)
	body_.posed.connect(c._follow)
	c._follow(0.016)
	return c


func _init() -> void:
	add_child(foot())
	add_child(bowl())
	_milk.shader = load("res://src/fx/shaders/milk_cup.gdshader")
	add_child(Kit.shape(turned("milk", BOWL.map(func(p: Vector2) -> Vector2: return Vector2(p.x - 0.005, p.y + 0.003)) as Array, true), _milk))


static func gold() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = GOLD
	m.metallic = 0.55
	m.roughness = 0.24
	m.metallic_specular = 0.7
	m.emission_enabled = true
	m.emission = Color("7a4c0c")
	m.emission_energy_multiplier = 0.25
	return m


static func crystal() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.94, 1.0, 0.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.04
	m.metallic_specular = 0.9
	m.rim_enabled = true
	m.rim = 0.7
	return m


static func foot() -> Node3D:
	var g := gold()
	var n := Kit2.group([Kit2.part(turned("foot", FOOT), g)])
	n.add_child(Kit2.part(Kit2.hoop(0.093, 0.102), g, Vector3(0, 0.235, 0)))
	for i in 6: # Stones on the knot and claws up the bowl.
		var a := TAU * i / 6.0
		var way := Vector3(cos(a), 0, sin(a))
		n.add_child(Kit2.part(Kit2.ball(0.0085), Kit.glow(Color("ff3f8c"), 0.7), way * 0.029))
		var claw := Kit2.part(Kit2.tube(0.0065, 0.002, 0.075, 6), g, way * 0.081 + Vector3.UP * 0.116)
		claw.rotation = Vector3(0, -a, 0)
		claw.rotate_object_local(Vector3.BACK, -0.3)
		n.add_child(claw)
	return n


static func bowl() -> MeshInstance3D:
	return Kit2.part(turned("bowl", BOWL), crystal(), Vector3.ZERO, Vector3.ZERO, false)


## An outline turned round the y axis. closed: with a floor and a lid. from, to: only a slice of it (turns).
static func turned(key: String, line: Array, closed := false, from := 0.0, to := 1.0, sides := 36) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	var pts := line.duplicate()
	if closed:
		pts.push_front(Vector2(0, line[0].y))
		pts.append(Vector2(0, line[-1].y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sides:
		var a := TAU * lerpf(from, to, i / float(sides))
		var b := TAU * lerpf(from, to, (i + 1) / float(sides))
		for k in pts.size() - 1:
			var p: Vector2 = pts[k]
			var q: Vector2 = pts[k + 1]
			var v := [Vector3(cos(a) * p.x, p.y, sin(a) * p.x), Vector3(cos(b) * p.x, p.y, sin(b) * p.x), Vector3(cos(b) * q.x, q.y, sin(b) * q.x), Vector3(cos(a) * q.x, q.y, sin(a) * q.x)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(v[j])
	st.index()
	st.generate_normals()
	_meshes[key] = st.commit()
	return _meshes[key]


## Slops about.
func jolt(much: float) -> void:
	_lean_v += Vector2.from_angle(randf() * TAU) * much


## Where the milk comes out.
func rim() -> Vector3:
	return global_transform * Vector3(0, 0.24, 0)


func _follow(dt: float) -> void:
	if not visible or not is_inside_tree():
		return
	var sk := body.poser.sk
	var hand := sk.get_bone_global_pose(_hand)
	var at := hand.origin + hand.basis.y.normalized() * 0.08
	var yaw := Basis(Vector3.UP, body.global_rotation.y)
	var slant := lerpf(1.28, 0.95, _level) * smoothstep(0.0, 1.0, tip) # He tips it toward himself, further the less there is in it.
	var up := yaw * Basis(Vector3.RIGHT, slant)
	if tip > 0.01: # To his mouth, by the rim. His head leans back, so the bowl stands off from his face.
		var head := body.poser._find("DEF-head")
		var h := sk.get_bone_global_pose(head)
		var turned_by := h.basis.orthonormalized() * sk.get_bone_global_rest(head).basis.orthonormalized().inverse()
		var level := body.poser.sk.global_basis.orthonormalized().inverse()
		var mouth := h.origin + turned_by * (level * (yaw * MOUTH))
		var held := mouth - (level * up) * LIP * BIG
		at = at.lerp(held, smoothstep(0.0, 1.0, tip))
	transform = Transform3D((sk.global_basis.orthonormalized().inverse() * up).scaled(Vector3.ONE * BIG), at)
	# The milk leans against whatever the cup does.
	var now := sk.global_transform * at
	if dt > 0.0 and _was != Vector3.INF:
		var vel := ((now - _was) / dt).limit_length(25.0)
		var push := yaw.inverse() * ((vel - _vel) / dt).limit_length(60.0)
		_vel = _vel.lerp(vel, 0.4)
		_lean_v += ((Vector2(-push.x, -push.z) * 0.012 - _lean) * 130.0 - _lean_v * 6.0) * dt
		_lean = (_lean + _lean_v * dt).limit_length(0.7)
	_was = now
	var full := 0.6
	if is_instance_valid(f):
		full = clampf(float(f.mem.get("milk", 60.0)) / 100.0, 0.0, 1.0)
	_level = lerpf(_level, full, 1.0 - exp(-dt * 10.0))
	# Tipped, the milk stays level and runs to his mouth: never higher than the rim there, and gone when the cup is empty.
	var steep := tan(slant)
	var high := lerpf(FLOOR - 0.004, BRIM, _level)
	high = lerpf(high, minf(high, LIP.y - LIP.z * steep) - 0.3 * (1.0 - smoothstep(0.0, 0.12, _level)), clampf(slant * 4.0, 0.0, 1.0))
	_milk.set_shader_parameter("level", high)
	_milk.set_shader_parameter("tilt", _lean * (1.0 - tip) + Vector2(0, steep))


## It breaks: every piece flies off, bounces and stays for a moment.
static func shatter(fx: Fx, at: Vector3) -> void:
	var n: Node3D = Pieces.new()
	fx.add_child(n)
	n.global_position = at


class Pieces extends Node3D:
	var _parts: Array[Node3D] = []
	var _vel: Array[Vector3] = []
	var _spin: Array[Vector3] = []
	var _t := 0.0

	func _ready() -> void:
		var me := load("res://src/roster/parts/chalice.gd") as GDScript
		var glass: StandardMaterial3D = me.crystal()
		glass.albedo_color.a = 0.45
		for ring in 2:
			for i in 9:
				var line: Array = BOWL.slice(ring * 3, ring * 3 + 4)
				var p := Kit.shape(me.turned("piece%d_%d" % [ring, i], line, false, i / 9.0, (i + 0.96) / 9.0, 4), glass)
				_throw(p, Vector3(cos(TAU * (i + 0.5) / 9.0), 0, sin(TAU * (i + 0.5) / 9.0)))
		_throw(Kit2.part(me.turned("foot", FOOT), me.gold()), Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)) # Well away, not up into his face.
		_throw(Kit2.part(Kit2.hoop(0.093, 0.102), me.gold()), Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)))

	func _throw(p: Node3D, way: Vector3) -> void:
		add_child(p)
		p.scale = Vector3.ONE * BIG * 1.3
		_parts.append(p)
		_vel.append(way * randf_range(2.5, 6.5) + Vector3.UP * randf_range(3.0, 7.5))
		_spin.append(Vector3(randf_range(-14, 14), randf_range(-14, 14), randf_range(-14, 14)))

	func _process(dt: float) -> void:
		_t += dt
		for i in _parts.size():
			var p := _parts[i]
			_vel[i].y -= 20.0 * dt
			p.position += _vel[i] * dt
			if p.position.y < 0.06 and _vel[i].y < 0.0:
				p.position.y = 0.06
				_vel[i] = _vel[i] * Vector3(0.5, -0.32, 0.5)
				_spin[i] *= 0.45
			p.rotate_x(_spin[i].x * dt)
			p.rotate_y(_spin[i].y * dt)
			p.scale = p.scale.limit_length(maxf(2.9 * (1.0 - smoothstep(2.2, 3.0, _t)), 0.02))
		if _t > 3.0:
			queue_free()
