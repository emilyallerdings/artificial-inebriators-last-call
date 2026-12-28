extends "res://src/roster/parts/rope.gd"
## Suika's fighting chain. Hanging and dragging it is a chain like the others. Thrown, the weight is exactly where the blow is:
## the links run out of her fist to it, a little slack and wavy, and what isn't needed yet stays gathered in her hand.

const CATCH := 0.4 ## How much of the way to the thrown place the weight makes up every step.
const CALM := 0.965 ## What is left of a link's swing after one step: heavy iron, it doesn't whip about by itself.

var wave := 0.12 ## Metres the thrown chain snakes to either side.
var _t := 0.0


static func make_flail(body_: Body, bone: String, at: Vector3, link: Mesh, count: int, gap: float) -> MultiMeshInstance3D:
	var r: MultiMeshInstance3D = new()
	var plain := make(link, count, gap)
	r.spacing = gap
	r.multimesh = plain.multimesh
	r.top_level = true
	r.layers = 2
	r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	r.custom_aabb = plain.custom_aabb
	plain.free()
	r.rigid = true
	r.body = body_
	r.from = follow(body_, bone, at)
	body_.add_child(r)
	return r


func _step(a: Vector3, _z: Variant, gap: float, size: float) -> void:
	_t += STEP
	if pull.is_finite():
		_throw(a, gap, size)
	else:
		_hang(a, gap, size)


## The weight goes where it is thrown, and the links lie between it and the fist.
func _throw(a: Vector3, gap: float, size: float) -> void:
	var n := _p.size() - 1
	var end := _p[n].lerp(a + (pull - a).limit_length(gap * n * 0.99), CATCH)
	var way := end - a
	var far := way.length()
	var dir := way / far if far > 0.01 else Vector3.DOWN
	var side := dir.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
	var out := clampi(ceili(far / gap * 1.04), 2, n) # So many links are on their way, the rest is still in her hand.
	var slack := clampf(1.0 - far / (gap * n), 0.0, 1.0)
	for i in n + 1:
		var was := _p[i]
		var k := i - (n - out)
		if k <= 0: # Loops round her fist.
			var turn := float(i) * 0.9
			_p[i] = a + (Vector3.DOWN * (0.05 + 0.05 * cos(turn)) + side * 0.045 * sin(turn)) * size if i > 0 else a
		else:
			var x := float(k) / out
			var bow := sin(PI * x)
			_p[i] = a + way * x + side * sin(x * 9.0 - _t * 30.0) * bow * wave * slack * size + Vector3.DOWN * bow * 0.1 * size
		_was[i] = _p[i] - (_p[i] - was).limit_length(0.05 * size) # Goes on from here on its own when it is let go.
	_p[n] = end
	_floor_out(size)


## Falls, swings, drags. Links pull but never push, so a chain that lies in a heap stays in it.
func _hang(a: Vector3, gap: float, size: float) -> void:
	var n := _p.size() - 1
	for i in range(1, n + 1):
		var now := _p[i]
		_p[i] = now + ((now - _was[i]) * CALM).limit_length(0.2 * maxf(size, 1.0)) + Vector3.DOWN * 22.0 * STEP * STEP
		_was[i] = now
	_p[0] = a
	for k in 6:
		for i in n:
			var d := _p[i + 1] - _p[i]
			var l := d.length()
			if l <= gap:
				continue
			var fix := d * ((l - gap) / l)
			var share := 1.0 if i == 0 else (0.75 if i == n - 1 else 0.5)
			if i > 0:
				_p[i] += fix * share
				_p[i + 1] -= fix * (1.0 - share)
			else:
				_p[1] -= fix
	_floor_out(size)
	for i in n: # Never longer than it is; what is pulled in here doesn't count as speed.
		var d := _p[i + 1] - _p[i]
		if d.length_squared() > gap * gap:
			var to_ := _p[i] + d.normalized() * gap
			_was[i + 1] += to_ - _p[i + 1]
			_p[i + 1] = to_


## Out of her skirt and out of the floor.
func _floor_out(size: float) -> void:
	if body == null:
		return
	var n := _p.size() - 1
	var wear := body.turner.global_transform
	var back := wear.affine_inverse()
	for i in range(1, n + 1):
		var fat := weight_size * size if i == n else 0.012 * size
		var q := back * _p[i]
		var edge := _outline(q.y)
		var flat := Vector2(q.x, q.z)
		if edge > 0.0 and not pull.is_finite() and flat.length() < edge + fat / size:
			flat = flat.normalized() * (edge + fat / size) if flat.length() > 0.001 else Vector2(0, -edge)
			_p[i] = wear * Vector3(flat.x, q.y, flat.y)
		if _p[i].y < _floor + fat:
			var deep := _floor + fat - _p[i].y
			_p[i].y = _floor + fat
			_was[i] = _was[i].lerp(_p[i], 0.35) if deep < 0.08 else _p[i] # Drags. Out of the deep (she has only just appeared) it doesn't jump.
