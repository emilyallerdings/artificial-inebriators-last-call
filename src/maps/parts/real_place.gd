class_name RealPlace
extends MapKit
## A map of a real place at its true size, made from public height and map data (koyo_nishi_park, gorilla_world): ground, plants, houses round it,
## and the boundary. Its folder holds ground.png and park.json, which a script in tools/import makes; read() comes first in build().

const CELL := 24.0 ## Plants are drawn in squares of this size.
const NEAR := 34.0 ## Farther away than this, plants are drawn with fewer leaves.

var folder := ""
var edge: Array[Vector2] = [] ## Where people can be: corners, clockwise seen from above, no inward ones.
var stage := Rect2() ## Round that, with room to spare.
var lid := 26.0
var foot := -6.0 ## How deep the boundary goes.

var _d: Dictionary
var _step: float
var _corner: Vector2
var _nx: int
var _heights: PackedFloat32Array
var _litter := PackedFloat32Array() ## How much lies under the trees, for each height.
var _wall: SeeWall
var _steel: Material
var _stone: Material


func read(folder_: String, edge_: Array[Vector2], lid_: float) -> void:
	folder = folder_
	edge = edge_
	lid = lid_
	paths = folder + "paths.res"
	stage = Rect2(edge[0], Vector2.ZERO)
	for p in edge:
		stage = stage.expand(p)
	stage = stage.grow(12.0)
	_d = (load(folder + "park.json") as JSON).data
	_step = _d.step
	_corner = Vector2(_d.corner[0], _d.corner[1])
	_nx = int(_d.count[0])
	_heights = PackedFloat32Array(_d.heights)


func _raw(i: int, k: int) -> float:
	return _heights[clampi(k, 0, _heights.size() / _nx - 1) * _nx + clampi(i, 0, _nx - 1)]


## Height of the ground, exactly as its triangles have it.
func h(x: float, z: float) -> float:
	var u := (x - _corner.x) / _step
	var v := (z - _corner.y) / _step
	var i := floori(u)
	var k := floori(v)
	u -= i
	v -= k
	var a := _raw(i, k)
	var b := _raw(i + 1, k)
	var c := _raw(i, k + 1)
	var d := _raw(i + 1, k + 1)
	return a + (b - a) * u + (d - b) * v if u > v else a + (d - c) * u + (c - a) * v


func on(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, h(x, z) + up, z)


## textures: which of assets/materials for grass, earth, gravel, paving, asphalt. fields: anything on park_ground.gdshader.
func _ground(textures: Dictionary, fields := {}) -> void:
	var nz := _heights.size() / _nx
	# Leaves lie under trees.
	_litter.resize(_heights.size())
	for t: Array in _d.trees:
		var ci := int((t[0] - _corner.x) / _step)
		var ck := int((t[1] - _corner.y) / _step)
		for k in range(maxi(ck - 2, 0), mini(ck + 4, nz)):
			for i in range(maxi(ci - 2, 0), mini(ci + 4, _nx)):
				var far := Vector2(_corner.x + i * _step - t[0], _corner.y + k * _step - t[1]).length()
				_litter[k * _nx + i] = minf(_litter[k * _nx + i] + clampf(1.15 - far / 4.6, 0.0, 0.8), 1.0)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for k in nz:
		for i in _nx:
			points.append(Vector3(_corner.x + i * _step, _raw(i, k), _corner.y + k * _step))
			normals.append(Vector3(_raw(i - 1, k) - _raw(i + 1, k), _step * 2.0, _raw(i, k - 1) - _raw(i, k + 1)).normalized())
			colors.append(Color(_litter[k * _nx + i], 0, 0))
	var all := PackedInt32Array()
	var walked := PackedVector3Array()
	var reach: PackedVector2Array = Geometry2D.offset_polygon(PackedVector2Array(edge), 4.0)[0]
	for k in nz - 1:
		for i in _nx - 1:
			var a := k * _nx + i
			var six := [a, a + 1, a + _nx + 1, a, a + _nx + 1, a + _nx]
			all.append_array(PackedInt32Array(six))
			if Geometry2D.is_point_in_polygon(Vector2(points[a].x, points[a].z), reach):
				for n: int in six:
					walked.append(points[n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = all
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var p: Array = _d.picture
	var look := shader("park_ground", {"where": null if fields.has("where") else load(folder + "ground.png"), "area": Vector4(p[0], p[1], p[2] - p[0], p[3] - p[1])})
	for t: String in textures:
		look.set_shader_parameter(t + "_tex", load(DIR + textures[t] + "_color.jpg"))
	look.set_shader_parameter("grass_nm", load(DIR + textures.grass + "_normal.jpg"))
	look.set_shader_parameter("earth_nm", load(DIR + textures.earth + "_normal.jpg"))
	for f: String in fields:
		look.set_shader_parameter(f, fields[f])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(walked)
	var body := _place(m, Vector3.ZERO, Vector3.ZERO, look, shape)
	body.name = "Ground"
	(body.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A ball of leaf quads like canopy_mesh(), of as many and as large leaves as wanted.
static func _ball_of_leaves(leaves: int, small: float, large: float, seed_: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in leaves:
		var d := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized()
		var p := d * lerpf(0.5, 1.0, sqrt(r.randf()))
		var b := Basis(Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(), r.randf() * TAU) * r.randf_range(small, large)
		var shade := lerpf(0.36, 1.0, clampf(p.length() * 0.45 + d.y * 0.55, 0.0, 1.0))
		var q := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal((d + Vector3.UP * 0.25).normalized())
			st.set_uv(q[k] * 0.5 + Vector2(0.5, 0.5))
			st.set_color(Color(shade, shade, shade))
			st.add_vertex(p + b * Vector3(q[k].x, q[k].y, 0))
	return st.commit()


## A trunk that leans a little and forks into limbs. One metre stands for the whole height of the tree.
static func _trunk() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tube := func(a: Vector3, b: Vector3, ra: float, rb: float) -> void:
		var up := (b - a).normalized()
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var other := side.cross(up)
		for k in 8:
			var d := [k, k + 1].map(func(n: int) -> Vector3: return side * cos(TAU * n / 8.0) + other * sin(TAU * n / 8.0))
			for v: Array in [[a, 0, ra], [b, 1, rb], [a, 1, ra], [a, 0, ra], [b, 0, rb], [b, 1, rb]]:
				st.set_normal(d[v[1]])
				st.set_uv(Vector2.ZERO)
				st.add_vertex(v[0] + d[v[1]] * v[2])
	var fork := Vector3(0.012, 0.34, -0.01)
	tube.call(Vector3(0, -0.05, 0), Vector3(0, 0.03, 0), 0.034, 0.024)
	tube.call(Vector3(0, 0.03, 0), fork, 0.024, 0.018)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		tube.call(fork - Vector3.UP * 0.05 * (i % 2), fork + Vector3(cos(a) * 0.2, 0.28 + 0.04 * (i % 3), sin(a) * 0.2), 0.013, 0.005)
	tube.call(fork, Vector3(0, 0.85, 0), 0.015, 0.004)
	return st.commit()


## Things of one kind, drawn square by square: `fine` near by, `coarse` farther off, and only the coarse ones cast shadows.
func _scatter(fine: Mesh, coarse: Mesh, look: Material, list: Array, colors: Array, shadows := true) -> void:
	var cells := {}
	for i in list.size():
		var o: Vector3 = (list[i] as Transform3D).origin
		var key := Vector2i(floori(o.x / CELL), floori(o.z / CELL))
		if not cells.has(key):
			cells[key] = [[], [], Vector3.ZERO]
		cells[key][0].append(list[i])
		cells[key][1].append(colors[i])
		cells[key][2] += o
	for key: Vector2i in cells:
		var c: Array = cells[key]
		var mid: Vector3 = c[2] / c[0].size()
		var local := (c[0] as Array).map(func(t: Transform3D) -> Transform3D: return Transform3D(t.basis, t.origin - mid))
		var reachable := stage.has_point(Vector2(mid.x, mid.z))
		var near: MultiMeshInstance3D = null
		if reachable and fine:
			near = many(fine, look, local, c[1], false)
			near.visibility_range_end = NEAR
			near.visibility_range_end_margin = 4.0
			near.position = mid
		if coarse == null and not reachable:
			many(fine, look, local, c[1], false).position = mid
		if coarse:
			var far := many(coarse, look, local, c[1], false)
			far.position = mid
			if near:
				far.visibility_range_begin = NEAR
				far.visibility_range_begin_margin = 4.0
			if shadows and reachable:
				var shade := many(coarse, look, local, c[1], true)
				shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				shade.position = mid


static func _tuft() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var foot := Vector3(r.randf_range(-0.34, 0.34), 0, r.randf_range(-0.34, 0.34))
		var side := Vector3.RIGHT.rotated(Vector3.UP, r.randf() * TAU) * 0.022
		var top := Vector3(r.randf_range(-0.14, 0.14), r.randf_range(0.6, 1.1), r.randf_range(-0.14, 0.14))
		for v: Array in [[-side, Vector2(0, 1)], [side, Vector2(1, 1)], [side + top, Vector2(1, 0)], [-side, Vector2(0, 1)], [side + top, Vector2(1, 0)], [-side + top, Vector2(0, 0)]]:
			st.set_normal(Vector3.UP)
			st.set_color(Color.WHITE)
			st.set_uv(v[1])
			st.add_vertex(foot + v[0])
	return st.commit()


## A park bench.
func _seat(p: Vector3, yaw: float, wood: Material, long := 1.7, back := true) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	for x: float in [-0.36, 0.36]:
		box(p + turn * Vector3(x * long, -0.1, 0), Vector3(0.12, 0.5, 0.36), _stone, yaw, Vector3.ZERO, false, 0.02)
	for z: float in [-0.14, 0.0, 0.14]:
		box(p + turn * Vector3(0, 0.4, z), Vector3(long, 0.05, 0.12), wood, yaw, Vector3.ZERO, false, 0.012)
	unseen(p, Vector3(long, 0.45, 0.42), yaw)
	if back:
		for y: float in [0.6, 0.76]:
			box(p + turn * Vector3(0, y, -0.22), Vector3(long, 0.11, 0.04), wood, yaw, Vector3.ZERO, false, 0.012)
		for x: float in [-0.36, 0.36]:
			box(p + turn * Vector3(x * long, 0.35, -0.2), Vector3(0.05, 0.52, 0.04), _steel, yaw, Vector3.ZERO, false, 0.01)


## A wall above the line between two points at its foot. The outlines run clockwise as seen from above (x right, z down).
static func _quad(st: SurfaceTool, foot: Array, tall: float, c: Color) -> void:
	var a: Vector3 = foot[0]
	var b: Vector3 = foot[1]
	var long := a.distance_to(b)
	var out := (b - a).cross(Vector3.UP).normalized()
	for v: Array in [[a, 0.0, 0.0], [b, long, tall], [b, long, 0.0], [a, 0.0, 0.0], [a, 0.0, tall], [b, long, tall]]:
		st.set_color(c)
		st.set_normal(out)
		st.set_uv(Vector2(v[1], v[2]))
		st.set_uv2(Vector2(long, tall))
		st.add_vertex(v[0] + Vector3.UP * v[2])


static func _face(st: SurfaceTool, p: Array, c: Color, deep: float) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	n *= signf(n.y) if n.y != 0.0 else 1.0
	var uv := [Vector2(0, 0), Vector2(p[0].distance_to(p[1]), 0), Vector2(1, deep), Vector2(0, deep)]
	for k: int in [0, 2, 1, 0, 3, 2]:
		st.set_color(c)
		st.set_normal(n)
		st.set_uv(uv[k])
		st.set_uv2(Vector2.ONE)
		st.add_vertex(p[k])


static func _flat(st: SurfaceTool, line: PackedVector2Array, y: float, c: Color) -> void:
	var t := Geometry2D.triangulate_polygon(line)
	for i in range(0, t.size(), 3):
		var three := [line[t[i]], line[t[i + 1]], line[t[i + 2]]]
		if (three[1] - three[0]).cross(three[2] - three[0]) < 0.0:
			three.reverse()
		for v: Vector2 in three:
			st.set_color(c)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0, 0.25))
			st.set_uv2(Vector2.ONE)
			st.add_vertex(Vector3(v.x, y, v.y))


func _close() -> void:
	unseen(Vector3(stage.get_center().x, lid, stage.get_center().y), Vector3(stage.size.x, 2, stage.size.y)).name = "lid" # memekit_paths.gd looks for that.
	var ends := []
	for i in edge.size():
		var a := edge[i]
		var b := edge[(i + 1) % edge.size()]
		var d := (b - a).normalized()
		var mid := (a + b) * 0.5 - Vector2(-d.y, d.x)
		unseen(Vector3(mid.x, foot, mid.y), Vector3(a.distance_to(b) + 3.0, lid + 2.0 - foot, 2.0), rad_to_deg(-d.angle()))
		ends.append([a, b])
	_wall = SeeWall.new(ends, foot, lid, func(p: Vector2) -> float: return h(p.x, p.y))
	add_child(_wall)


func tick(_dt: float) -> void:
	_wall.show_round(arena)
