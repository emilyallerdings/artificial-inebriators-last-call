extends "res://src/roster/parts/rope.gd"
## A rope with one smooth skin instead of links: a soft tube of a single colour, without seams where it bends.
## Open where it is held, closed by half a ball at the loose end.
##   var r := Hose.tube(13, 0.075, 0.08, 0.058, rubber)

const AROUND := 18
const FINE := 3 ## Rings for each piece of the rope.
const LIP := 4 ## Steps around the rounded edge of an opening.
const DOME := 8 ## Steps from the rim of the half ball to its tip.
const DOME_WIDE := 1.08 ## Its radius, in those of the tube.

const PLUG_WIDE := 2.0 ## Radius of the half ball where it is stuck to somebody, in those of the tube...
const PLUG_OUT := 0.05 ## ...and how far along the tube it starts, to sit on them and not in them.

var way: Callable ## -> Vector3, the direction it sticks out in. Leave empty to let it hang.
var sag := 0.42 ## How far its loose end points down when it is at rest, in radians. With `way` it bends all at once, mostly up and down.

var _bend := Vector2(0, 0.1) ## Of the loose end: sideways, down.
var _swing := Vector2.ZERO
var _speed := Vector3.ZERO
var _fresh := true

var _skin: MeshInstance3D
var _plug: MeshInstance3D
var _wide := 0.08 ## Radius outside...
var _bore := 0.058 ## ...and of the hole.
var _rubber: Material
var _round := PackedVector2Array()
var _index := PackedInt32Array()


static func tube(count: int, gap: float, wide: float, bore: float, rubber: Material) -> MultiMeshInstance3D:
	var r: MultiMeshInstance3D = new()
	r.spacing = gap
	r.thick = wide
	r._wide = wide
	r._bore = bore
	r._rubber = rubber
	r.multimesh = MultiMesh.new() # Only says how many pieces there are.
	r.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	r.multimesh.instance_count = count
	r.multimesh.visible_instance_count = 0
	r.top_level = true
	r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	r._skin = MeshInstance3D.new()
	r._skin.mesh = ArrayMesh.new()
	r._skin.layers = 2
	r._skin.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	r.add_child(r._skin)
	for j in AROUND + 1:
		r._round.append(Vector2.from_angle(TAU * j / AROUND))
	return r


func _process(dt: float) -> void:
	if not way.is_valid() or not from.is_valid():
		super(dt)
		return
	if dt <= 0.0:
		return
	var a: Vector3 = from.call()
	var d: Vector3 = way.call()
	var n := multimesh.instance_count
	var size := body.global_basis.get_scale().y if body else 1.0
	if _p.size() != n + 1 or _p[0].distance_to(a) > 2.5:
		_p.resize(n + 1)
		_p.fill(a)
		_speed = Vector3.ZERO
		_fresh = true
	var across := d.cross(Vector3.UP)
	across = across.normalized() if across.length() > 0.05 else Vector3.RIGHT
	# Whoever it is on jerks it along, and the loose end comes after.
	var speed := (a - _p[0]) / dt
	var jerk := (speed - _speed).limit_length(5.0) if not _fresh else Vector3.ZERO
	_speed = speed
	_fresh = false
	_swing += Vector2(-jerk.dot(across) * 0.35, jerk.y * 1.6) / (spacing * n * size)
	_left = minf(_left + dt, 0.05)
	while _left >= STEP:
		_left -= STEP
		_swing += Vector2(-260.0 * _bend.x - 18.0 * _swing.x, -95.0 * (_bend.y - sag) - 2.4 * _swing.y) * STEP
		_bend = (_bend + _swing * STEP).clamp(Vector2(-0.25, -0.9), Vector2(0.25, 1.3))
	_p[0] = a
	for i in n:
		var s := (i + 0.5) / n
		var much := s * (2.0 - s) # As a beam held at one end bends: one curve, steepest at the tip.
		var run := d.rotated(Vector3.UP, -_bend.x * much).rotated(across, -_bend.y * much)
		_p[i + 1] = _p[i] + run * spacing * size
		_p[i + 1].y = maxf(_p[i + 1].y, _floor + thick * size)
	_draw(size)


## Sets it bobbing. Radians a second, down.
func kick(much: float) -> void:
	_swing.y += much


## It is stuck to somebody: a half ball at that end, its flat side on them and its round side pointing out.
func plug() -> void:
	if _plug:
		return
	var ball := SphereMesh.new()
	ball.is_hemisphere = true
	ball.radius = _wide * PLUG_WIDE
	ball.height = ball.radius
	ball.material = _rubber
	_plug = MeshInstance3D.new()
	_plug.mesh = ball
	_plug.layers = 2
	_plug.top_level = true
	_plug.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_plug.visible = false # Until it is drawn in its place.
	add_child(_plug)


func _draw(size: float) -> void:
	var n := _p.size() - 1
	var last := n * FINE
	var at := PackedVector3Array()
	for i in last + 1:
		var k := mini(i / FINE, n - 1)
		var a := _p[k]
		var b := _p[k + 1]
		at.append(a.cubic_interpolate(b, _p[k - 1] if k > 0 else a * 2.0 - b, _p[k + 2] if k + 2 <= n else b * 2.0 - a, float(i - k * FINE) / FINE))
	# Which way it runs at each ring, and two directions across it that turn as little as possible on the way.
	var along := PackedVector3Array()
	var across := PackedVector3Array()
	var side := Vector3.RIGHT
	for i in last + 1:
		var z := at[mini(i + 1, last)] - at[maxi(i - 1, 0)]
		z = z.normalized() if z.length() > 0.0001 else (along[i - 1] if i else Vector3.DOWN)
		side -= z * side.dot(z)
		side = side.normalized() if side.length() > 0.05 else z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized()
		along.append(z)
		across.append(side)
	# Down the outside, over the half ball, back up the inside and around the other edge.
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var mid := (_wide + _bore) * 0.5
	var wall := (_wide - _bore) * 0.5
	for i in last + 1:
		_ring(points, normals, at[i], along[i], across[i], mid, wall, 0.0, size)
	var ball := _wide * DOME_WIDE
	for wide: float in [_wide, ball]: # The narrow step out to its rim, which faces back.
		_disc(points, normals, at[last], along[last], across[last], wide * size, 0.0, -PI * 0.5)
	for i in DOME + 1:
		var turn := PI * 0.5 * i / DOME
		_disc(points, normals, at[last], along[last], across[last], ball * cos(turn) * size, ball * sin(turn) * size, turn)
	for i in range(last, -1, -1):
		_ring(points, normals, at[i], along[i], across[i], mid, wall, PI, size)
	for i in range(1, LIP + 1):
		_ring(points, normals, at[0], along[0], across[0], mid, wall, PI + PI * i / LIP, size)
	if _index.is_empty():
		var row := AROUND + 1
		for i in points.size() / row - 1:
			for j in AROUND:
				var k := i * row + j
				_index.append_array([k, k + row, k + 1, k + 1, k + row, k + row + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = _index
	var mesh := _skin.mesh as ArrayMesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _rubber)
	if _plug:
		_plug.global_transform = Transform3D(Basis(across[0], along[0], across[0].cross(along[0])).scaled(Vector3.ONE * size), at[0] + along[0] * PLUG_OUT * size)
		_plug.visible = true
	if body:
		_skin.transparency = body._ghost
		if _plug:
			_plug.transparency = body._ghost
		visible = body.is_visible_in_tree()


## One ring of the skin. `turn`: where on the wall, 0 outside, half a turn inside.
func _ring(points: PackedVector3Array, normals: PackedVector3Array, at: Vector3, z: Vector3, side: Vector3, mid: float, wall: float, turn: float, size: float) -> void:
	var up := z.cross(side)
	var out := cos(turn)
	var on := z * sin(turn)
	for c in _round:
		var far := side * c.x + up * c.y
		var normal := far * out + on
		points.append(at + (far * mid + normal * wall) * size)
		normals.append(normal)


## One ring of the half ball. `ahead`: how far past the end of the tube; `turn`: where it faces, 0 sideways, a quarter turn forward.
func _disc(points: PackedVector3Array, normals: PackedVector3Array, at: Vector3, z: Vector3, side: Vector3, wide: float, ahead: float, turn: float) -> void:
	var up := z.cross(side)
	for c in _round:
		var far := side * c.x + up * c.y
		points.append(at + far * wide + z * ahead)
		normals.append(far * cos(turn) + z * sin(turn))
