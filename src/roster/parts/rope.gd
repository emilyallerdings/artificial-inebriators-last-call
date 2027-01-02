extends MultiMeshInstance3D
## A chain or cord with physics, drawn as links: it hangs, swings, trails behind and lies on the floor. Only looks: each
## machine works out its own, and nothing in the game depends on it.
##   var r := Rope.hang(body, "DEF-hand.R", Vector3(...), Rope.links(0.1, 0.05, 0.009, iron), 10, 0.085)
## Every tick: pins the start (and the end, if `to` is set), lets the rest fall, keeps links their length, then pushes them
## out of the floor and out of the person wearing it.

const STEP := 1.0 / 120.0

var body: Body
var from: Callable ## -> Vector3, where the first link is held.
var to: Callable ## -> Vector3, where the last one is. Leave empty to let it hang.
var spacing := 0.1
var weight: Node3D ## Something on the end.
var weight_size := 0.0
var taut := false ## As long as the distance between its ends, like a line being reeled in.
var rigid := false ## Iron: never stretches, not even while it is thrown. It gets as far as it is long.
var stiff := 0.0 ## 0: a cord, folds anywhere. Toward 1: a hose, springs back straight.
var thick := 0.012 ## Half as thick as it is, where it lies on things.
var pull := Vector3.INF ## The end is being thrown here (a swing). INF: nobody is throwing it.
var shell := PackedVector2Array() ## The wearer's outline: [height, radius] from the feet up, to keep the chain out of a skirt.

var _p := PackedVector3Array()
var _was := PackedVector3Array()
var _long := 1.0 ## How far the links are stretched while it is thrown.
var _left := 0.0
var _floor := -INF


## A chain held at a point of the T-pose, following a bone.
static func hang(body_: Body, bone: String, at: Vector3, link: Mesh, count: int, gap: float) -> MultiMeshInstance3D:
	var r := make(link, count, gap)
	r.body = body_
	r.from = follow(body_, bone, at)
	body_.add_child(r)
	return r


static func make(link: Mesh, count: int, gap: float) -> MultiMeshInstance3D:
	var r: MultiMeshInstance3D = new()
	r.spacing = gap
	r.multimesh = MultiMesh.new()
	r.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	r.multimesh.mesh = link
	r.multimesh.instance_count = count
	r.top_level = true
	r.layers = 2
	r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	r.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	return r


## Where a point of the T-pose is now.
static func follow(body_: Body, bone: String, at: Vector3) -> Callable:
	var sk := body_.poser.sk
	var b := body_.poser._find(bone)
	var local := sk.get_bone_global_rest(b).affine_inverse() * at
	return func() -> Vector3:
		return (sk.get_global_transform_interpolated() if sk.is_inside_tree() else sk.transform) * (sk.get_bone_global_pose(b) * local)


func throw_to(at: Vector3) -> void:
	pull = at


func _ready() -> void:
	global_transform = Transform3D.IDENTITY


func _physics_process(_dt: float) -> void:
	if body == null or not body.is_inside_tree():
		return
	var at := body.global_position + Vector3.UP * 0.8
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 9.0, 1))
	_floor = hit.position.y if not hit.is_empty() else (body.global_position.y if body.get_parent() is Doll else -INF)


func _process(dt: float) -> void:
	if not from.is_valid():
		return
	var a: Vector3 = from.call()
	var n := multimesh.instance_count
	var size := body.global_basis.get_scale().y if body else 1.0
	var gap := spacing * size
	var z: Variant = to.call() if to.is_valid() else null
	if _p.size() != n + 1 or _p[0].distance_to(a) > 2.5:
		_p.resize(n + 1)
		for i in n + 1:
			_p[i] = a.lerp(z, float(i) / n) if z != null else a + Vector3.DOWN * gap * i
		_was = _p.duplicate()
	if taut and z != null:
		gap = maxf(a.distance_to(z) / n * 1.01, 0.02)
	if not rigid: # A thrown cord runs out to its target and gathers itself again afterward.
		var need := a.distance_to(pull) / (gap * n) if pull.is_finite() else 1.0
		_long = maxf(need, 1.0) if need > _long else move_toward(_long, maxf(need, 1.0), dt * 6.0)
		gap *= _long
	_left = minf(_left + dt, 0.05)
	var steps := int(_left / STEP)
	_left -= steps * STEP
	var hold := _p[0]
	for s in steps:
		_step(hold.lerp(a, float(s + 1) / steps), z, gap, size)
	if steps == 0:
		_p[0] = a
		if rigid and z == null:
			_hold_together(gap)
	_draw(size)


func _step(a: Vector3, z: Variant, gap: float, size: float) -> void:
	var n := _p.size() - 1
	for i in range(1, n + 1):
		var now := _p[i]
		_p[i] = now + ((now - _was[i]) * 0.985).limit_length(0.35 * (maxf(size, 1.0) if rigid else 1.0)) + Vector3.DOWN * 22.0 * STEP * STEP
		_was[i] = now
	if pull.is_finite():
		_p[n] = _p[n].lerp(a + (pull - a).limit_length(gap * n), 0.55) # No further than it is long.
	for k in 5:
		_p[0] = a
		if z != null:
			_p[n] = z
		for i in n:
			var d := _p[i + 1] - _p[i]
			var l := d.length()
			if l < 0.0001:
				continue
			var fix := d * ((l - gap) / l)
			# The weight on the end is heavier than the links: they follow it, not the other way round.
			var share := 1.0 if i == 0 else (0.75 if i == n - 1 and weight else 0.5)
			if share == 1.0:
				_p[1] -= fix
			else:
				_p[i] += fix * share
				_p[i + 1] -= fix * (1.0 - share)
		if stiff > 0.0: # Every other joint wants to be two links away.
			for i in n - 1:
				var d := _p[i + 2] - _p[i]
				var l := d.length()
				if l < 0.0001 or l >= gap * 2.0:
					continue
				var fix := d * ((gap * 2.0 - l) / l * stiff * 0.5)
				_p[i + 2] += fix
				if i > 0:
					_p[i] -= fix
	_p[0] = a
	if z != null:
		_p[n] = z
	if body == null:
		if rigid and z == null:
			_hold_together(gap)
		return
	var wear := body.turner.global_transform
	var back := wear.affine_inverse()
	for i in range(1, n + (0 if z != null else 1)):
		var fat := weight_size * size if i == n and weight else thick * size
		if not shell.is_empty():
			var q := back * _p[i]
			var r := _outline(q.y) + fat / size
			var flat := Vector2(q.x, q.z)
			if r > 0.0 and flat.length() < r and _outline(q.y) > 0.0:
				flat = flat.normalized() * r if flat.length() > 0.001 else Vector2(0, -r)
				_p[i] = wear * Vector3(flat.x, q.y, flat.y)
		if _p[i].y < _floor + fat:
			_p[i].y = _floor + fat
			_was[i] = _was[i].lerp(_p[i], 0.35) # Drags.
	if rigid and z == null:
		_hold_together(gap)


## From the hand outward, no link gets further from the last one than it is long.
func _hold_together(gap: float) -> void:
	for i in _p.size() - 1:
		var d := _p[i + 1] - _p[i]
		if d.length_squared() > gap * gap:
			_p[i + 1] = _p[i] + d.normalized() * gap


func _outline(y: float) -> float:
	for i in shell.size() - 1:
		if y >= shell[i].x and y <= shell[i + 1].x:
			return lerpf(shell[i].y, shell[i + 1].y, inverse_lerp(shell[i].x, shell[i + 1].x, y))
	return 0.0


func _draw(size: float) -> void:
	var n := _p.size() - 1
	var side := Vector3.RIGHT
	for i in n:
		var d := _p[i + 1] - _p[i]
		if d.length() < 0.0001:
			d = Vector3.DOWN * 0.001
		var z := d.normalized()
		side = side - z * side.dot(z)
		side = side.normalized() if side.length() > 0.05 else z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := z.cross(side)
		var b := Basis(side, up, z) if i % 2 == 0 else Basis(up, -side, z)
		multimesh.set_instance_transform(i, Transform3D(b.scaled_local(Vector3(size, size, maxf(d.length() / spacing, size if rigid else 0.05))), (_p[i] + _p[i + 1]) * 0.5))
	if weight:
		var way := (_p[n] - _p[n - 1]).normalized()
		var right := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
		weight.global_transform = Transform3D(Basis(right, right.cross(way) * -1.0, way).orthonormalized().scaled(Vector3.ONE * size), _p[n])
	if body:
		transparency = body._ghost
		visible = body.is_visible_in_tree()
		if weight:
			weight.visible = visible
			if weight is GeometryInstance3D:
				weight.transparency = transparency


## One link: an oval ring `long` by `wide`, lying along z.
static func links(long: float, wide: float, wire: float, m: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 16
	var thick := 6
	var r := wide * 0.5 - wire
	var half := long * 0.5 - wide * 0.5
	for i in around + 1:
		var a := TAU * i / around
		var out := Vector3(cos(a), 0, sin(a))
		var mid := out * r + Vector3(0, 0, half * signf(sin(a)) if absf(sin(a)) > 0.01 else 0.0)
		for j in thick + 1:
			var b := TAU * j / thick
			var normal := out * cos(b) + Vector3.UP * sin(b)
			st.set_normal(normal)
			st.set_uv(Vector2(float(i) / around, float(j) / thick))
			st.add_vertex(mid + normal * wire)
	for i in around:
		for j in thick:
			var k := i * (thick + 1) + j
			for v: int in [k, k + 1, k + thick + 1, k + 1, k + thick + 2, k + thick + 1]:
				st.add_index(v)
	st.set_material(m)
	return st.commit()
