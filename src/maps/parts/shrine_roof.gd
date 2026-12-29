class_name ShrineRoof
extends RefCounted
## The roof of a Japanese hall (irimoya): hips all round below, a gable at each end above, every slope hollow, the corners lifted, and in
## front a wave in the eaves (karahafu). The middle of the eaves is at the origin, the ridge runs along x.

var a: float ## Half the length of the eaves along x,
var b: float ## and along z.
var g: float ## Half the length of the ridge.
var tall: float
var wave := Vector3.ZERO ## Of the front eaves: half its width, how high, how far uphill it fades away.
var lift := 0.45


func _init(a_: float, b_: float, g_: float, tall_: float, wave_ := Vector3.ZERO) -> void:
	a = a_
	b = b_
	g = g_
	tall = tall_
	wave = wave_


## Height above the eaves `t` metres in from them.
func up(t: float) -> float:
	var u := t / b
	return tall * (0.5 * u + 0.5 * u * u)


func bell(x: float) -> float:
	return 0.5 + 0.5 * cos(PI * clampf(x / wave.x, -1.0, 1.0)) if wave.x > 0.0 else 0.0


func point(x: float, z: float, t: float) -> Vector3:
	var y := up(t) + lift * pow(absf(x) / a, 6.0) * pow(absf(z) / b, 6.0)
	if z > 0.0 and wave.x > 0.0:
		y += wave.y * bell(x) * pow(clampf(1.0 - t / wave.z, 0.0, 1.0), 1.3)
	return Vector3(x, y, z)


## s: -1 to 1 along the slope. side: 0 front, 1 right, 2 back, 3 left.
func on(side: int, s: float, t: float) -> Vector3:
	var flip := 1.0 if side < 2 else -1.0
	if side % 2 == 0:
		return point(s * flip * maxf(a - t, g), (b - t) * flip, t)
	return point((a - t) * flip, -s * (b - t) * flip, t)


func _sheet(st: SurfaceTool, side: int, down: float, under: bool, first: int) -> int:
	var rows := 18
	var cols := 60 if side % 2 == 0 else 40
	var deep := b if side % 2 == 0 else a - g + 0.45
	for i in rows + 1:
		var t := deep * i / rows
		for k in cols + 1:
			var s := -1.0 + 2.0 * k / cols
			var p := on(side, s, t)
			st.set_uv(Vector2((p.x if side % 2 == 0 else p.z), t * 1.12))
			st.add_vertex(p - Vector3.UP * down)
	for i in rows:
		for k in cols:
			var q := first + i * (cols + 1) + k
			var six := [q, q + cols + 1, q + 1, q + 1, q + cols + 1, q + cols + 2]
			if under:
				six.reverse()
			for n: int in six:
				st.add_index(n)
	return first + (rows + 1) * (cols + 1)


func tiles() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for side in 4:
		n = _sheet(st, side, 0.0, false, n)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## The boards below, and their edge.
func boards(thick := 0.2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for side in 4:
		n = _sheet(st, side, thick, true, n)
	st.generate_normals()
	var m := st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strip := func(p: Vector3, q: Vector3, wide: float) -> void:
		for v: Vector3 in [p, q, q - Vector3.UP * wide, p, q - Vector3.UP * wide, p - Vector3.UP * wide]:
			st.set_uv(Vector2.ZERO)
			st.add_vertex(v)
	for side in 4:
		for k in 60:
			strip.call(on(side, -1.0 + k / 30.0, 0.0), on(side, -1.0 + (k + 1) / 30.0, 0.0), thick + 0.02)
	for x: float in [-g, g]:
		for z: float in [-1.0, 1.0]:
			for i in 12:
				var t0 := lerpf(a - g, b, i / 12.0)
				var t1 := lerpf(a - g, b, (i + 1) / 12.0)
				for off: float in [0.0, -0.12 * signf(x)]:
					strip.call(point(x + off, z * (b - t0), t0) + Vector3.UP * 0.05, point(x + off, z * (b - t1), t1) + Vector3.UP * 0.05, 0.42)
	st.generate_normals()
	st.commit(m)
	return m


## Solid, in layers, each a block with four sloping sides.
func shapes() -> Array[ConvexPolygonShape3D]:
	var out: Array[ConvexPolygonShape3D] = []
	var cuts := [0.0, 1.2, 2.6, a - g, lerpf(a - g, b, 0.35), lerpf(a - g, b, 0.7), b - 0.02]
	for i in cuts.size() - 1:
		var pts := PackedVector3Array()
		for t: float in [cuts[i], cuts[i + 1]]:
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					pts.append(Vector3(x * maxf(a - t, g), up(t) - (0.2 if t == 0.0 else 0.0), z * (b - t)))
					if t == 0.0:
						pts.append(Vector3(x * a, 0.0, z * b))
		var c := ConvexPolygonShape3D.new()
		c.points = pts
		out.append(c)
	if wave.x > 0.0:
		for i in 8:
			var pts := PackedVector3Array()
			for e: int in [i, i + 1]:
				var x := lerpf(-wave.x, wave.x, e / 8.0)
				for t: float in [0.0, wave.z * 0.5, wave.z]:
					pts.append(point(x, b - t, t))
					pts.append(Vector3(x, maxf(wave.y * bell(x) - 0.3, 0.0) if t == 0.0 else up(t) - 0.1, b - t))
			var c := ConvexPolygonShape3D.new()
			c.points = pts
			out.append(c)
	return out


## The rafters whose ends show under the eaves, for a box of one metre.
func rafters(gap := 0.36, long := 2.0) -> Array:
	var list := []
	for side in 4:
		var half := (a if side % 2 == 0 else b) - 0.5
		var n := int(half * 2.0 / gap)
		for i in n + 1:
			var s := lerpf(-half, half, float(i) / n) / (a if side % 2 == 0 else b)
			var p := on(side, s, 0.12)
			var q := on(side, s, 0.12 + long)
			var flip := 1.0 if side < 2 else -1.0
			if side % 2 == 0: # Straight uphill, not toward the middle.
				q.x = p.x
				if side == 0:
					q.y = point(p.x, b - 0.12 - long, 0.12 + long).y
			else:
				q.z = p.z
			var way := (q - p).normalized()
			var across := Vector3.RIGHT * flip if side % 2 == 0 else Vector3.BACK * flip
			list.append(Transform3D(Basis(across * 0.09, way.cross(across).normalized() * 0.1, way * p.distance_to(q)), (p + q) * 0.5 - Vector3.UP * 0.27))
	return list
