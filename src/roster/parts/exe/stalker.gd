extends Node3D
## What he turns into: a horned, one-eyed thing on limbs far too long for it, with runes burning in its ribs. Our own creature, made of simple shapes and
## moved by hand (only the shape of the quills is still his): its feet go to where a stride puts them, and knees and elbows follow. Faces -Z. About 1.9 m tall before it is made larger.

const HIDE := Color("6c6678")
const SHADE := Color("37313f")
const BONE := Color("cfc3a4")
const HORN := Color("1d1a22")
const RUNE := Color("35f2c0")
const EYE := Color("f2b51f")
const GUM := Color("4a0d1d")

var _trunk := Node3D.new()
var _head := Node3D.new()
var _jaw := Node3D.new()
var _pupil: Node3D
var _runes: Array[MeshInstance3D] = []
var _limbs: Array[Dictionary] = []
var _quills: Array[Node3D] = []
var _t := 0.0
var _step := 0.0
var _go := 0.0
var _grab := 0.0
var _chew := 0.0


static func _paint(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if glow > 0.0:
		m.emission_enabled = true
		m.emission_energy_multiplier = glow
	return m


static func _ball(r: float, c: Color, stretch := Vector3.ONE, glow := 0.0) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 6
	s.material = _paint(c, glow)
	var n := MeshInstance3D.new()
	n.mesh = s
	n.scale = stretch
	return n


static func _stick(low: float, high: float, c: Color, sides := 6) -> MeshInstance3D: # One metre long, along Y.
	var s := CylinderMesh.new()
	s.bottom_radius = low
	s.top_radius = high
	s.height = 1.0
	s.radial_segments = sides
	s.rings = 1
	s.material = _paint(c)
	var n := MeshInstance3D.new()
	n.mesh = s
	return n


static func _put(on: Node3D, n: Node3D, at: Vector3, turn := Vector3.ZERO) -> Node3D:
	on.add_child(n)
	n.position = at
	n.rotation_degrees = turn
	return n


static func _span(n: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	n.position = (a + b) * 0.5
	if d.length() < 0.001:
		return
	var u := d.normalized()
	n.basis = (Basis(Quaternion(Vector3.UP, u)) if u.y > -0.999 else Basis(Vector3.RIGHT, PI)) * Basis.from_scale(Vector3(1, d.length(), 1))


func _init() -> void:
	add_child(_trunk)
	_trunk.position = Vector3(0, 1.12, 0)
	# A starved body: a deep rib cage, a waist that is hardly there.
	_put(_trunk, _ball(0.3, HIDE, Vector3(1.0, 1.15, 0.95)), Vector3(0, 0.16, -0.16), Vector3(-24, 0, 0))
	_put(_trunk, _ball(0.15, SHADE, Vector3(0.9, 1.5, 0.9)), Vector3(0, -0.1, 0.1), Vector3(28, 0, 0))
	_put(_trunk, _ball(0.19, HIDE, Vector3(1.0, 0.8, 1.0)), Vector3(0, -0.26, 0.22))
	for i in 6: # The spine sticks out.
		_put(_trunk, _stick(0.045, 0.0, BONE, 4), Vector3(0, 0.44 - 0.12 * i, 0.04 + 0.065 * i), Vector3(35 + 12 * i, 0, 0)).scale.y = 0.24 - 0.02 * i
	# The runes: a ring with a crooked key through it, and a stroke on each rib.
	var plate := Node3D.new()
	_put(_trunk, plate, Vector3(0, 0.12, -0.445), Vector3(-14, 0, 0))
	var strokes := []
	for i in 7:
		var a := i * TAU / 7.0
		strokes.append([Vector2(cos(a), sin(a)) * 0.115, a + PI * 0.5, 0.085])
	strokes.append_array([[Vector2(0, 0.02), PI * 0.5, 0.17], [Vector2(0.03, 0.06), 0.7, 0.09], [Vector2(-0.03, -0.03), -0.7, 0.09]])
	for s: float in [-1.0, 1.0]:
		for i in 3:
			strokes.append([Vector2(s * (0.17 + 0.012 * i), 0.09 - 0.09 * i), s * 0.45, 0.075])
	for s: Array in strokes:
		var b := BoxMesh.new()
		b.size = Vector3(s[2], 0.024, 0.05)
		b.material = _paint(RUNE, 2.4)
		var n := MeshInstance3D.new()
		n.mesh = b
		var p: Vector2 = s[0]
		_put(plate, n, Vector3(p.x, p.y, 1.1 * p.length_squared()), Vector3(0, 0, rad_to_deg(s[1]))) # Follows the curve of the chest.
		_runes.append(n)
	# A long skull, most of it eye.
	_put(_trunk, _stick(0.09, 0.07, SHADE), Vector3(0, 0.42, -0.36), Vector3(-52, 0, 0)).scale.y = 0.34
	_put(_trunk, _head, Vector3(0, 0.56, -0.52))
	_put(_head, _ball(0.2, HIDE, Vector3(1.0, 0.95, 1.35)), Vector3(0, 0.06, 0.02))
	_put(_head, _ball(0.17, Color("efe6cf"), Vector3(1.05, 1.05, 0.7)), Vector3(0, 0.1, -0.2))
	_put(_head, _ball(0.105, EYE, Vector3(1.0, 1.0, 0.5), 0.9), Vector3(0, 0.1, -0.285))
	_pupil = _put(_head, _ball(0.05, Color.BLACK, Vector3(0.5, 1.5, 0.5)), Vector3(0, 0.1, -0.335))
	_put(_head, _ball(0.2, SHADE, Vector3(1.08, 0.36, 0.9)), Vector3(0, 0.25, -0.12), Vector3(16, 0, 0)) # Heavy lid.
	_put(_head, _ball(0.13, GUM, Vector3(1.2, 0.35, 1.2)), Vector3(0, -0.09, -0.17))
	_put(_head, _jaw, Vector3(0, -0.1, 0.0))
	_put(_jaw, _ball(0.15, HIDE, Vector3(1.05, 0.42, 1.5)), Vector3(0, -0.05, -0.17))
	for i in 7:
		var a := deg_to_rad(lerpf(-75, 75, i / 6.0))
		var where := Vector3(sin(a) * 0.14, 0, -0.17 - cos(a) * 0.17)
		_put(_head, _stick(0.022, 0.0, BONE, 4), where + Vector3(0, -0.13, 0), Vector3(180, 0, 0)).scale.y = 0.11 if i % 2 else 0.15
		_put(_jaw, _stick(0.022, 0.0, BONE, 4), where + Vector3(0, 0.05, 0.02)).scale.y = 0.14 if i % 2 else 0.1
	for s: float in [-1.0, 1.0]: # Horns: out, back, and up again.
		var at := Vector3(s * 0.13, 0.22, 0.03)
		var way := Vector3(s * 0.9, 0.55, 0.35)
		for i in 7:
			var next := at + way.normalized() * (0.125 - 0.008 * i)
			var bit := _stick(0.062 - 0.0085 * i, 0.054 - 0.0085 * i, HORN if i < 5 else BONE)
			_head.add_child(bit)
			_span(bit, at, next)
			at = next
			way += Vector3(-s * 0.2, 0.3, -0.16 if i > 2 else 0.14)
	# His quills, swept back from the skull: three down the middle, two on each side. [root, way, length, thickness]
	for q: Array in [[Vector3(0, 0.17, 0.08), Vector3(0, 0.75, 1.0), 0.66, 0.115], [Vector3(0, 0.09, 0.17), Vector3(0, 0.3, 1.0), 0.72, 0.12], [Vector3(0, -0.01, 0.16), Vector3(0, -0.05, 1.0), 0.5, 0.095],
			[Vector3(0.12, 0.11, 0.12), Vector3(0.6, 0.42, 1.0), 0.62, 0.1], [Vector3(-0.12, 0.11, 0.12), Vector3(-0.6, 0.42, 1.0), 0.62, 0.1],
			[Vector3(0.13, 0.0, 0.1), Vector3(0.8, 0.02, 1.0), 0.5, 0.085], [Vector3(-0.13, 0.0, 0.1), Vector3(-0.8, 0.02, 1.0), 0.5, 0.085]]:
		_quills.append(_put(_head, _quill(q[1], q[2], q[3]), q[0]))
	for s: float in [-1.0, 1.0]:
		_limbs.append(_limb(s, true))
	for s: float in [-1.0, 1.0]:
		_limbs.append(_limb(s, false))


## Thick at the root, a point at the end, and it hangs a little on the way there.
func _quill(way: Vector3, long: float, thick: float) -> Node3D:
	var quill := Node3D.new()
	var at := Vector3.ZERO
	const PARTS := 6
	for i in PARTS:
		var next := at + way.normalized() * long / PARTS
		var bit := _stick(thick * (1.0 - pow(i / float(PARTS), 1.5)), thick * (1.0 - pow((i + 1) / float(PARTS), 1.5)), HORN, 8)
		quill.add_child(bit)
		_span(bit, at, next)
		at = next
		way = way.normalized() + Vector3(0, -0.1, 0)
	return quill


func _limb(side: float, arm: bool) -> Dictionary:
	var l := {"side": side, "arm": arm, "a": _stick(0.05, 0.036, HIDE), "b": _stick(0.036, 0.028, SHADE), "c": _stick(0.03, 0.036, SHADE), "k": _ball(0.058, BONE), "w": _ball(0.045, BONE), "end": Node3D.new()}
	for n: String in ["a", "b", "c", "k", "w", "end"]:
		add_child(l[n])
	var fingers := 4 if arm else 3
	for i in fingers:
		var spread := deg_to_rad(lerpf(-38, 38, i / float(fingers - 1)))
		var way := Vector3(sin(spread), 0, -cos(spread))
		var f := _stick(0.02, 0.016, SHADE, 4)
		var g := _stick(0.02, 0.0, BONE, 4)
		l.end.add_child(f)
		l.end.add_child(g)
		var long := 0.2 if arm else 0.13
		var knuckle := way * long + Vector3(0, 0.07, 0)
		_span(f, Vector3.ZERO, knuckle)
		_span(g, knuckle, way * long * 2.0 + Vector3(0, -0.05, 0))
	return l


## speed in m/s, grab: reaches out (0-1), eats: has somebody in its mouth.
func step(dt: float, speed: float, grounded: bool, grab: float, eats: bool) -> void:
	_t += dt
	_go = lerpf(_go, clampf(speed / 6.0, 0.0, 1.2), 1.0 - exp(-dt * 8.0))
	_step = fmod(_step + dt * (1.5 + speed * 1.55), TAU)
	_grab = lerpf(_grab, maxf(grab, 1.0 if eats else 0.0), 1.0 - exp(-dt * 20.0))
	_chew = lerpf(_chew, 1.0 if eats else 0.0, 1.0 - exp(-dt * 12.0))
	var breath := sin(_t * 2.6)
	var munch := absf(sin(_t * 13.0)) * _chew
	_trunk.position = Vector3(sin(_step) * 0.05 * _go, 1.12 + breath * 0.015 - 0.1 * _go + absf(cos(_step)) * 0.07 * _go, 0.0)
	_trunk.rotation = Vector3(-0.22 * _go - 0.2 * _grab, sin(_step) * 0.12 * _go, sin(_step) * 0.06 * _go)
	_head.rotation = Vector3(0.2 * _go + 0.14 * _grab + munch * 0.22, sin(_t * 0.9) * 0.22 * (1.0 - _go) * (1.0 - _grab), sin(_t * 1.7) * 0.1 + sin(_t * 21.0) * 0.12 * _chew)
	_jaw.rotation.x = 0.14 + 0.05 * breath + 0.5 * _grab * (1.0 - _chew) + munch * 0.7
	_pupil.position.x = sin(_t * 1.3) * 0.035 * (1.0 - _grab)
	for i in _runes.size():
		_runes[i].scale = Vector3.ONE * (1.0 + 0.16 * sin(_t * 5.0 - i * 0.6))
	for i in _quills.size(): # They bob with every stride, and stand up when it grabs somebody.
		_quills[i].rotation.x = 0.05 * sin(_t * 2.6 - i * 0.7) + 0.1 * sin(_step * 2.0 - i * 0.4) * _go - 0.2 * _grab
	for i in 4:
		var l := _limbs[i]
		var phase := _step + (0.0 if l.side > 0.0 == l.arm else PI)
		var swing := sin(phase)
		var up := maxf(cos(phase), 0.0) * _go
		var root: Vector3
		var goal: Vector3
		if l.arm:
			root = _trunk.transform * Vector3(l.side * 0.27, 0.27, -0.24)
			goal = Vector3(l.side * (0.62 - 0.1 * _go), 0.1 + up * 0.35, -0.62 - swing * 0.5 * _go)
			goal = goal.lerp(Vector3(l.side * (0.24 + 0.4 * (1.0 - grab) * (1.0 - _chew)), 1.05 + munch * 0.06, -1.15), _grab)
		else:
			root = _trunk.transform * Vector3(l.side * 0.13, -0.3, 0.22)
			goal = Vector3(l.side * 0.27, 0.06 + up * 0.3, 0.22 - swing * 0.55 * _go)
		if not grounded:
			goal += Vector3(l.side * 0.1, 0.25 + 0.08 * sin(_t * 9.0 + i), 0.15)
		_reach(l, root, goal)


## Three bones to a point: the last one stands on it, the other two bend to get there.
func _reach(l: Dictionary, root: Vector3, goal: Vector3) -> void:
	var a := 0.56 if l.arm else 0.52
	var b := 0.6 if l.arm else 0.5
	var wrist := goal + (Vector3(l.side * 0.03, 0.26, 0.1) if l.arm else Vector3(0, 0.24, 0.16)).lerp(Vector3(l.side * 0.1, 0.02, 0.26), _grab if l.arm else 0.0)
	var d := wrist - root
	var far := clampf(d.length(), 0.05, (a + b) * 0.995)
	d = d.normalized()
	wrist = root + d * far
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var pole := Vector3(l.side * 0.9, 0.7, 0.5) if l.arm else Vector3(l.side * 0.35, 0.2, -1.0)
	pole = (pole - d * pole.dot(d)).normalized()
	var knee := root + d * along + pole * sqrt(maxf(a * a - along * along, 0.0))
	_span(l.a, root, knee)
	_span(l.b, knee, wrist)
	_span(l.c, wrist, goal)
	l.k.position = knee
	l.w.position = wrist
	l.end.position = goal
	l.end.rotation = Vector3((0.9 if l.arm else 0.0) * _grab, -l.side * 0.7 * _grab if l.arm else 0.0, 0)
