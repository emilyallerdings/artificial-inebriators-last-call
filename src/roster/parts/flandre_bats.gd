extends Node3D
## What Flandre is while she is not herself: a swarm of small bats that breaks up in one place and comes together in another. Only for show.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const FUR := Color("1c0610")
const SKIN := Color("5a1020")

static var _wing: ArrayMesh
static var _trunk: ArrayMesh
static var _fur: StandardMaterial3D
static var _skin: StandardMaterial3D

var _bats: Array[Dictionary] = []
var _to := Vector3.ZERO
var _secs := 0.1
var _age := 0.0


## Most fly from one place to the other in so many seconds and scatter there; every fourth stays behind and flutters away upward.
static func fly(c: Cast, from: Vector3, to: Vector3, secs: float, count := 16) -> void:
	var s := new()
	c.fx().add_child(s)
	s.global_position = from
	s._to = to - from
	s._secs = secs
	for i in count:
		s._add(c.rng, i % 4 == 3)


func _add(rng: RandomNumberGenerator, stays: bool) -> void:
	if _wing == null:
		_build()
	var n := Node3D.new()
	n.scale = Vector3.ONE * rng.randf_range(0.75, 1.25)
	n.add_child(Kit.shape(_trunk, _fur))
	var wings: Array[Node3D] = []
	for side: float in [1.0, -1.0]:
		var w := Kit.shape(_wing, _skin)
		w.scale.x = side
		n.add_child(w)
		wings.append(w)
	add_child(n)
	var out := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1.0), rng.randf_range(-1, 1)).normalized()
	_bats.append({"n": n, "wings": wings, "stays": stays, "out": out, "at": out * Vector3(0.4, 0.65, 0.4), "late": rng.randf_range(0.0, 0.05),
		"far": rng.randf_range(1.0, 2.2), "beat": rng.randf() * TAU, "size": n.scale.x})


func _process(dt: float) -> void:
	_age += dt
	if _age > 0.75:
		queue_free()
		return
	for b: Dictionary in _bats:
		var n: Node3D = b.n
		var there := 0.0 if b.stays else clampf((_age - float(b.late)) / _secs, 0.0, 1.0)
		var since := _age if b.stays else maxf(_age - _secs - float(b.late), 0.0)
		var away: Vector3 = b.out * float(b.far) * (1.0 - exp(-since * 5.0)) + Vector3.UP * since * since * 2.2
		var weave := Vector3(sin(_age * 21.0 + float(b.beat)), cos(_age * 17.0 + float(b.beat)), 0.0) * 0.12
		var at: Vector3 = _to * there + b.at + away + weave
		var way := at - n.position
		n.position = at
		if way.length() > 0.004 and absf(way.normalized().y) < 0.98:
			n.basis = Basis.looking_at(way.normalized(), Vector3.UP)
		n.scale = Vector3.ONE * float(b.size) * clampf((0.75 - _age) / 0.25, 0.01, 1.0)
		var up := sin(_age * 46.0 + float(b.beat)) * 0.9
		b.wings[0].rotation.z = up
		b.wings[1].rotation.z = -up


## One wing with its scalloped edge, and a body with ears. They fly toward -Z.
static func _build() -> void:
	_fur = _paint(FUR)
	_skin = _paint(SKIN)
	_wing = _mesh([Vector3(0.02, 0, -0.05), Vector3(0.13, 0.03, -0.1), Vector3(0.07, 0, 0.05),
		Vector3(0.13, 0.03, -0.1), Vector3(0.29, 0, -0.02), Vector3(0.18, 0, 0.05),
		Vector3(0.13, 0.03, -0.1), Vector3(0.18, 0, 0.05), Vector3(0.07, 0, 0.05), Vector3(0.02, 0, -0.05), Vector3(0.07, 0, 0.05), Vector3(0.02, 0, 0.07)])
	var tip := Vector3(0, 0, -0.11)
	var tail := Vector3(0, 0, 0.1)
	var round_: Array[Vector3] = [Vector3(0.04, 0, -0.03), Vector3(0, 0.045, -0.03), Vector3(-0.04, 0, -0.03), Vector3(0, -0.04, -0.03)]
	var v: Array[Vector3] = []
	for i in 4:
		v.append_array([tip, round_[i], round_[(i + 1) % 4], tail, round_[(i + 1) % 4], round_[i]])
	for x: float in [0.024, -0.024]:
		v.append_array([Vector3(x - 0.013, 0.025, -0.07), Vector3(x + 0.013, 0.025, -0.07), Vector3(x * 1.4, 0.075, -0.065)])
	_trunk = _mesh(v)


static func _paint(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	return m


static func _mesh(points: Array[Vector3]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in points:
		st.add_vertex(p)
	return st.commit()
