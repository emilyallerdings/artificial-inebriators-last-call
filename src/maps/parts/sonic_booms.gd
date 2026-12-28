extends Node3D
## What the speakers of Concrete Disco do on the drop: two cones of sound that race through the whole room and throw whoever
## is in them. Everything here follows from the map's clock, so it is the same on every machine; only the host's hits count.

const HALF := deg_to_rad(15.0) ## From the middle of a cone to its edge.
const SPEED := 46.0
const REACH := 42.0
const DEEP := 3.0 ## Metres behind the front that still hit.
const DAMAGE := 14.0
const FROM: Array[Vector3] = [Vector3(-8.0, 1.8, -14.8), Vector3(8.0, 1.8, -14.8)] ## A little behind the stacks, so they are wide when they leave them.
## Where they point, one after the other. There is always a way out: the middle, the sides, or beside the stage.
const AIMS: Array = [[Vector3(-9.0, 2.6, 18), Vector3(9.0, 2.6, 18)], [Vector3(9.0, 2.6, 18), Vector3(-9.0, 2.6, 18)], [Vector3(-1.5, 2.6, 18), Vector3(1.5, 2.6, 18)]]

var colors: Array[Color] = [Color("a8ff3a"), Color("ff2f7a")]
var _arena: Arena
var _zone: ShaderMaterial
var _room: MeshInstance3D
var _waves: Array = [] ## For each speaker: the fronts, one behind the other.
var _cones: Array[MeshInstance3D] = []
var _hit := {}
var _aimed := -1


func setup(arena: Arena) -> void:
	_arena = arena
	_zone = MapKit.shader("boom_zone", {"from": PackedVector3Array(FROM), "color": PackedColorArray(colors), "half_angle": HALF})
	var b := BoxMesh.new()
	b.size = Vector3(48, 40, 48)
	_room = _show(b, _zone)
	_room.position.y = 14.0
	var cap := _cap()
	var side := _side()
	for i in 2:
		var list: Array[MeshInstance3D] = []
		for k in 4:
			list.append(_show(cap, MapKit.shader("boom", {"color": colors[i]})))
		_waves.append(list)
		_cones.append(_show(side, MapKit.shader("boom_cone", {"color": colors[i], "reach": REACH})))


func _show(mesh: Mesh, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.layers = 2 # Not in the room's reflections.
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	add_child(n)
	return n


## A piece of a sphere with a radius of one, round +z.
static func _cap() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in 13:
		for s in 49:
			var a := HALF * r / 12.0
			var v := Vector3(sin(a) * cos(TAU * s / 48.0), sin(a) * sin(TAU * s / 48.0), cos(a))
			st.set_uv(Vector2(r / 12.0, s / 48.0))
			st.set_normal(v)
			st.add_vertex(v)
	_grid(st, 13, 49)
	return st.commit()


static func _side() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in 21:
		for s in 49:
			var a := TAU * s / 48.0
			st.set_uv(Vector2(s / 48.0, r / 20.0))
			st.set_normal(Vector3(cos(a), sin(a), 0))
			st.add_vertex(Vector3(sin(HALF) * cos(a), sin(HALF) * sin(a), cos(HALF)) * REACH * (r / 20.0))
	_grid(st, 21, 49)
	return st.commit()


static func _grid(st: SurfaceTool, rows: int, cols: int) -> void:
	for r in rows - 1:
		for s in cols - 1:
			var i := r * cols + s
			for k: int in [i, i + 1, i + cols, i + 1, i + cols + 1, i + cols]:
				st.add_index(k)


static func aim(turn: int, i: int) -> Vector3:
	return ((AIMS[posmod(turn, AIMS.size())][i] as Vector3) - FROM[i]).normalized()


## Whether a place is in the way of a cone, and how far out.
static func inside(p: Vector3, turn: int, i: int) -> float:
	var q := p - FROM[i]
	return q.length() if q.normalized().angle_to(aim(turn, i)) <= HALF else -1.0


## since: seconds after the drop, below zero before it. warn: 0..1 through the build-up. thrown: seats the floor has just thrown.
func run(turn: int, since: float, warn: float, thrown: Dictionary, dt: float) -> void:
	var front := 2.5 + since * SPEED if since >= 0.0 else -1.0
	var busy := front > 0.0 and front < REACH + 24.0
	_room.visible = warn > 0.0 or busy
	if since < 0.0 or not busy:
		_hit.clear()
	if _aimed != turn:
		_aimed = turn
		var d := PackedVector3Array([aim(turn, 0), aim(turn, 1)])
		_zone.set_shader_parameter("dir", d)
		for i in 2:
			var x := Transform3D(Basis.looking_at(-d[i], Vector3.UP), FROM[i])
			_cones[i].transform = x
			for w: MeshInstance3D in _waves[i]:
				w.transform = x
	if _room.visible:
		_zone.set_shader_parameter("warn", warn)
		_zone.set_shader_parameter("front", front if busy else -1.0)
	for i in 2:
		_cones[i].visible = busy
		(_cones[i].material_override as ShaderMaterial).set_shader_parameter("front", front)
		for k in 4:
			var w: MeshInstance3D = _waves[i][k]
			var at := front - k * 2.2
			w.visible = busy and at > 1.0 and at < REACH
			if w.visible:
				w.transform.basis = Basis.looking_at(-aim(turn, i), Vector3.UP).scaled(Vector3.ONE * at)
				(w.material_override as ShaderMaterial).set_shader_parameter("strong", (1.0 - 0.22 * k) * clampf((REACH - at) / 8.0, 0.0, 1.0))
	if not busy or not _arena.host():
		return
	for f in _arena.fighters:
		if not f.alive() or _hit.has(f.seat):
			continue
		for i in 2:
			var d := inside(f.center(), turn, i)
			if d >= 0.0 and d <= front and d >= front - maxf(DEEP, SPEED * dt * 2.0):
				_hit[f.seat] = true
				var to := (aim(turn, i) * Vector3(1, 0, 1)).normalized()
				# Whoever the floor has already thrown is only blown further.
				_arena.map_hit(f, 4.0 if thrown.has(f.seat) else DAMAGE, to * 28.0 + Vector3.UP * 10.0, "BOOM")
				break
