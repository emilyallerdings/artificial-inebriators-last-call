extends RealPlace
## Gorilla World in the Cincinnati Zoo, as large as it is: the hill where the gorillas live, with rocks, logs, a stream and a waterfall; the moat that curves
## round it, almost five metres deep; the visitors' paths on the other side; and the house, with the thatched way in, the hall and the indoor habitat.
## Heights, paths, house and outlines come from public maps (tools/import/gorilla_world/README.md), the looks from photos and a panorama.
## Ours: ways across for everybody, that is, two fallen trunks over the moat, ramps out of it at both ends, a door in the glass, and the cave leads through.
## Bots' paths are in paths.res (memekit_paths.tscn -- --gorilla).
## Gimmick: a child runs about now and then, and whoever hits him is out (parts/zoo_child.gd).

const FOLDER := "res://assets/maps/gorilla_world/"
const EDGE: Array[Vector2] = [Vector2(-19.5, -8), Vector2(0.8, -28.8), Vector2(14, -31), Vector2(61, 0.5), Vector2(62.5, 22), Vector2(54, 34), Vector2(40, 38.5), Vector2(20, 38.5), Vector2(-6.5, 9.6), Vector2(-10, 4)]
const HOUSE_YAW := 44.5
const FLOOR := 4.42 ## Of the house.
const HUT := Vector2(3.6, -4.0) ## Middle of the thatched way in.
const RAMPS := [[Vector2(12.4, 8.2), Vector2(9, 9.6), Vector2(5.2, 11.6)], [Vector2(29.6, 28), Vector2(26.6, 30.6), Vector2(22.6, 30.3)]]
const TRUNKS := [Vector2(25.4, 12.1), Vector2(16.2, 21.1)] ## The bridge.

var _rock_look: ShaderMaterial
var _rocks := [] ## Variant, transform, tint.
var _bark: Material
var _log: Material
var _moat: Array[Vector2] = []
var _stream: Array[Vector2] = []


func build() -> void:
	title = "Gorilla World"
	info = "The gorilla habitat of the Cincinnati Zoo. Mind the moat."
	size = 34.0
	kill_y = -16.0
	read(FOLDER, EDGE, 21.0)
	for p: Array in _d.moat:
		_moat.append(Vector2(p[0], p[1]))
	for p: Array in _d.stream:
		_stream.append(Vector2(p[0], p[1]))
	orbit = Vector3(30, 11, 6)
	middle = Vector3(17.1, 4.7, 14)
	roams = true
	spawns = [Vector3(23.7, 5.8, -4.1), Vector3(48.4, 6.3, 19.5), Vector3(41.3, 6.8, 7.6), Vector3(35.5, 4.8, 23.4), Vector3(21.5, 4.4, 9.5), Vector3(17.7, 6, -16.5), Vector3(21.3, 4.5, 22.6),
		Vector3(54.5, 6.9, 6.8), Vector3(8.9, 5.1, 15.4), Vector3(51.4, 6.1, 32.4), Vector3(1.1, 4.8, 4), Vector3(38.9, 5, 36.4), Vector3(9, 6.1, -26.2), Vector3(-2.6, 4.5, -15.8),
		Vector3(-10.4, 4.5, -4.9)]
	looks = [75, 75, 45, 60, 75, 165, 45, 90, 30, 60, -90, 30, -105, 135, -30]
	for p: Vector2 in [Vector2(12, 21.5), Vector2(26.6, 12.2), Vector2(14, 10.2)]:
		drink_spots.append(on(p.x, p.y, 0.1))
	for p: Vector2 in [Vector2(12, 21.5), Vector2(28, 14), Vector2(3.2, 7), Vector2(22, -11.5)]:
		king_spots.append(on(p.x, p.y, 0.1))
	king_spots.append(_in(12, 0.1, 11.2))
	_bark = mat("Ground103", Color("a59a8c"), 0.7)
	_log = mat("Wood095", Color(0.74, 0.80, 0.52), 1.9, {"roughness": 0.75})
	_steel = paint(Color("33302c"), 0.6, 0.3)
	_stone = mat("Concrete048", Color("c9bfae"), 2.2)
	_rock_look = shader("rockwork", {"grain": load(DIR + "Concrete048_color.jpg"), "grain_nm": load(DIR + "Concrete048_normal.jpg")})
	_light()
	_ground({"grass": "Grass005", "earth": "Ground103", "gravel": "Gravel043", "paving": "Concrete048", "asphalt": "Asphalt033"}, {"lush": 1.0, "paving_tint": Vector3(0.80, 0.74, 0.68), "earth_tint": Vector3(0.24, 0.165, 0.105)})
	_plants()
	_moat_sides()
	_hill()
	_entrance()
	_house()
	_water()
	_visitors()
	_round_about()
	_border()
	_lay_rocks()
	_close()
	pack()


## A little boy gets loose now and then.
func start() -> void:
	ZooChild.let_in(arena)


# --- Light -----------------------------------------------------------------------------------------------------------

## A clear morning in May, as in the panorama: the sun in the south-east.
func _light() -> void:
	env = sky(Color("3f8fd6"), Color("bfe0f2"), Color("7f8a78"), {"tonemap_exposure": 1.0, "volumetric_fog_enabled": false, "ssao_radius": 1.6, "ssao_intensity": 2.2, "glow_intensity": 0.3})
	(env.sky.sky_material as ProceduralSkyMaterial).sky_curve = 0.2
	ambient(Color("c3d6de"), 0.72)
	env.fog_enabled = true
	env.fog_light_color = Color("c9dde2")
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.0
	sun(-52, 52, Color("fff0d2"), 1.75, 0.8)


# --- Rocks -----------------------------------------------------------------------------------------------------------

static var _blocks := []

## Six lumps of rock that fill a box one metre wide: rounded corners, bulges, a groove here and there.
static func _block(i: int) -> ArrayMesh:
	if _blocks.is_empty():
		for k in 6:
			var b := BoxMesh.new()
			b.subdivide_width = 7
			b.subdivide_height = 7
			b.subdivide_depth = 7
			var arr := b.get_mesh_arrays()
			var n := FastNoiseLite.new()
			n.seed = k * 17 + 3
			n.frequency = 0.8
			n.fractal_octaves = 3
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for v: Vector3 in (func() -> Array: return Array(arr[Mesh.ARRAY_INDEX]).map(func(x: int) -> Vector3: return arr[Mesh.ARRAY_VERTEX][x])).call():
				var p := v * 2.0
				var ball := p.normalized() * maxf(absf(p.x), maxf(absf(p.y), absf(p.z))) * 1.12
				p = p.lerp(ball, 0.34)
				p *= 1.0 + n.get_noise_3dv(p * 1.1) * 0.24
				st.set_smooth_group(0)
				st.set_color(Color.WHITE)
				st.add_vertex((p * 0.5).snapped(Vector3.ONE * 0.0005))
			st.index()
			st.generate_normals()
			_blocks.append(st.commit())
	return _blocks[i % 6]


## pos: the middle of its foot. s: width, height, depth.
func _rock(pos: Vector3, s: Vector3, yaw: float, tint := Color.WHITE, solid := true) -> void:
	_rocks.append([rng.randi() % 6, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled_local(s), pos + Vector3.UP * s.y * 0.5), tint * rng.randf_range(0.86, 1.1), solid])


## Rocks side by side along a line, from the ground (or `foot`) up to `tall` above it. skip: a point -> bool.
func _rock_row(line: Array, tall: Vector2, wide: float, deep: float, tint: Color, foot := NAN, skip := Callable()) -> void:
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var n := maxi(roundi(a.distance_to(b) / wide), 1)
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			if skip.is_valid() and skip.call(p):
				continue
			var y := h(p.x, p.y) if is_nan(foot) else foot
			var t := rng.randf_range(tall.x, tall.y)
			_rock(Vector3(p.x, y - 0.5, p.y), Vector3(a.distance_to(b) / n * 1.34, t + 0.5, deep * rng.randf_range(0.9, 1.2)), rad_to_deg(-(b - a).angle()) + rng.randf_range(-7, 7), tint)


func _lay_rocks() -> void:
	var by := {}
	for r: Array in _rocks:
		var o: Vector3 = r[1].origin
		var key := Vector3i(r[0], floori(o.x / 30.0), floori(o.z / 30.0))
		if not by.has(key):
			by[key] = [[], []]
		by[key][0].append(r[1])
		by[key][1].append(r[2])
		if not r[3]:
			continue
		var body := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		var s: Vector3 = (r[1] as Transform3D).basis.get_scale()
		var points := PackedVector3Array()
		var all: PackedVector3Array = _block(r[0]).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, all.size(), 3):
			points.append(all[i] * s)
		hull.points = points
		c.shape = hull
		c.set_meta("looks", mat("Concrete048", Color("8a7b6c"), 2.0))
		body.add_child(c)
		add_child(body)
		body.transform = Transform3D((r[1] as Transform3D).basis.orthonormalized(), o)
	for key: Vector3i in by:
		many(_block(key.x), _rock_look, by[key][0], by[key][1])


## A line beside another one, `by` metres to its left (seen from above, x right, z down).
static func _beside(line: Array[Vector2], by: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in line.size():
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		out.append(line[i] + Vector2(d.y, -d.x) * by)
	return out


static func _off(p: Vector2, line: Array) -> float:
	var best := INF
	for i in line.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]).distance_to(p))
	return best


const BROWN := Color(0.86, 0.70, 0.64)
const PALE := Color(1.22, 1.30, 1.34)

func _moat_sides() -> void:
	# The visitors' side: a wall straight up. The far end is closed too.
	var out := _beside(_moat, 2.95)
	out.append(Vector2(33.4, 32.4))
	out.append(Vector2(30.4, 33.2))
	_rock_row(out, Vector2(4.7, 4.95), 2.3, 1.5, PALE * 0.9, 0.0)
	_rock_row([Vector2(12.9, 0.4), Vector2(10.6, -1.0), Vector2(8.6, 0.6)], Vector2(4.3, 4.5), 1.9, 1.2, PALE * 0.9, 0.0)
	# The hill's side: ledges of all heights, open where ramps, stream and trunks are.
	var skip := func(p: Vector2) -> bool: return RAMPS.any(func(r: Array) -> bool: return _off(p, r) < 2.5) or _off(p, _stream) < 1.3 or _off(p, TRUNKS) < 2.2
	var in_ := _beside(_moat, -2.75)
	for i in in_.size() - 1:
		_rock_row([in_[i], in_[i + 1]], Vector2(4.2, 4.9) if i % 3 else Vector2(3.0, 3.6), 2.1, 1.5, PALE, 0.0, skip)
	for p: Array in [[14.7, 13.6, 1.5], [13.7, 12.6, 0.8], [24.4, 24.6, 2.3], [25.4, 25.4, 1.2]]: # Steps out of the water.
		_rock(Vector3(p[0], -0.4, p[1]), Vector3(1.7, p[2] + 0.4, 1.5), rng.randf() * 90.0, PALE)


# --- The hill --------------------------------------------------------------------------------------------------------

func _hill() -> void:
	# Behind it a wall of pale rock with cracks, taller than anybody jumps.
	_rock_row([Vector2(-7.6, 3.0), Vector2(-7.2, 6.4), Vector2(-5.2, 9.0), Vector2(0.8, 14.2), Vector2(5.2, 18.6)], Vector2(5.2, 6.6), 2.6, 2.4, PALE)
	_rock_row([Vector2(9.0, 21.8), Vector2(11.2, 25.0), Vector2(12.2, 29.4), Vector2(19.8, 36.4), Vector2(23.9, 34.2), Vector2(27.4, 35.4), Vector2(33.0, 33.0)], Vector2(5.0, 6.8), 2.6, 2.4, PALE)
	# The waterfall comes down between them over broad steps.
	_rock(on(7.0, 20.4, -0.4), Vector3(4.6, 6.2, 2.4), -44, PALE * 0.85)
	_rock(on(7.5, 19.3, -0.4), Vector3(3.4, 3.4, 1.8), -40, PALE * 0.8)
	# Flat rocks to sit on.
	for r: Array in [[13.0, 19.2, 3.0, 0.75, 2.2, 20], [11.6, 20.2, 2.2, 1.3, 1.8, 60], [19.6, 24.9, 3.4, 0.7, 2.6, -30], [18.0, 26.2, 2.4, 1.5, 2.0, 10], [3.8, 14.6, 2.6, 0.8, 2.0, 40], [22.4, 27.4, 2.4, 0.6, 2.0, 80], [2.6, 5.6, 2.8, 0.6, 2.2, 15], [8.6, 13.0, 1.8, 0.5, 1.4, 0], [16.2, 30.8, 2.6, 1.0, 1.9, 35]]:
		_rock(on(r[0], r[1], -0.3), Vector3(r[2], r[3] + 0.3, r[4]), r[5], PALE * 1.02)
	# Fallen trunks and poles with ropes between them.
	_trunk_at(on(14.4, 25.4, 0.28), on(18.6, 21.9, 0.42), 0.34)
	_trunk_at(on(0.0, 8.0, 0.25), on(4.4, 7.4, 0.3), 0.3)
	_trunk_at(on(20.6, 28.0, 0.2), on(17.6, 29.0, 1.7), 0.26)
	var poles := []
	for p: Vector2 in [Vector2(10.0, 24.6), Vector2(14.0, 29.0), Vector2(15.8, 24.0), Vector2(21.4, 32.4)]:
		var foot := on(p.x, p.y, -0.2)
		cyl(foot, 0.16, 5.0, _bark, 0.11, true, 10)
		poles.append(foot + Vector3.UP * rng.randf_range(4.0, 4.8))
	var rope := paint(Color("4a3f33"), 0.95)
	for l: Array in [[0, 2], [2, 1], [1, 3], [0, 1]]:
		_rope(poles[l[0]], poles[l[1]], 0.7, rope)
	_rope(poles[2], on(20.4, 21.6, 0.3), 0.2, rope)
	# Two trunks have come down across the moat.
	var d := (TRUNKS[1] - TRUNKS[0]).normalized()
	var side := Vector2(-d.y, d.x) * 0.5
	for s: float in [-1.0, 1.0]:
		var a := TRUNKS[0] + side * s - d * (0.8 if s > 0 else 0.2)
		var b := TRUNKS[1] + side * s + d * (0.2 if s > 0 else 0.9)
		_trunk_at(on(a.x, a.y, 0.08), on(b.x, b.y, 0.08), 0.52, false)
	var a3 := on(TRUNKS[0].x, TRUNKS[0].y, 0.5)
	var b3 := on(TRUNKS[1].x, TRUNKS[1].y, 0.5)
	var walk := unseen(Vector3.ZERO, Vector3(2.3, 0.5, a3.distance_to(b3) + 0.6))
	walk.transform = Transform3D(Basis.looking_at(b3 - a3), (a3 + b3) * 0.5)
	(walk.get_child(0) as CollisionShape3D).position.y = -0.22
	for e: Vector3 in [a3, b3]: # A lump of earth against each end, so that nobody needs to hop.
		var o := e + (e - (a3 + b3) * 0.5).normalized() * 0.75
		ramp(o + (o - e).normalized() * 1.6 + Vector3.DOWN * 0.62, e + Vector3.UP * 0.02, 2.3, mat("Ground103", Color("8f7a62"), 1.6), 0.5)


func _trunk_at(a: Vector3, b: Vector3, thick: float, solid := true) -> void:
	bar(a, b, thick, _bark, solid)
	var d := (b - a).normalized()
	for e: Array in [[a, -d], [b, d]]: # Sawn ends.
		bar(e[0], e[0] + e[1] * 0.02, thick * 0.93, mat("Wood095", Color("d8b98c"), 0.8))
	for i in 3:
		var p := a.lerp(b, rng.randf_range(0.2, 0.8))
		var up := Vector3.UP.rotated(d, rng.randf_range(-1.2, 1.2))
		bar(p, p + (up + d * 0.4).normalized() * thick * 2.3, thick * 0.2, _bark)


func _rope(a: Vector3, b: Vector3, sag: float, m: Material) -> void:
	var last := a
	for i in range(1, 11):
		var t := i / 10.0
		var p := a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		bar(last, p, 0.035, m)
		last = p


# --- The way in ------------------------------------------------------------------------------------------------------

func _entrance() -> void:
	# The brown rock wall of the panorama, with the low cave in it.
	for r: Array in [[13.9, -1.5, 2.2, 3.4, 2.0, 30], [12.2, -0.9, 2.6, 4.8, 2.2, 12], [10.4, -0.7, 2.4, 4.1, 1.9, -4], [5.9, -0.6, 2.2, 3.7, 1.9, 24], [4.3, 0.7, 2.4, 4.4, 2.0, 40], [2.3, 1.7, 2.6, 4.0, 1.8, 16], [0.3, 1.9, 2.4, 4.6, 1.8, -8], [11.6, 0.5, 2.6, 5.6, 1.6, 8], [13.6, -0.2, 2.0, 4.4, 1.5, 24]]:
		_rock(on(r[0], r[1], -0.4), Vector3(r[2], r[3] + 0.4, r[4]), r[5], BROWN)
	var top := on(8.1, -0.55, 2.35)
	_rock(top, Vector3(3.9, 1.7, 2.4), 6, BROWN)
	_rock(top + Vector3(0.5, 1.2, 0.6), Vector3(3.0, 1.3, 1.8), -10, BROWN * 1.1)
	# The hut: eight posts of yellow wood, rope round their feet, bamboo walls, a roof of grass.
	var mid := on(HUT.x, HUT.y)
	mid.y = FLOOR
	cyl(mid - Vector3.UP * 0.5, 4.5, 0.52, mat("Concrete047A", Color("d8cbb8"), 2.6), 4.5, true, 40)
	var posts := []
	for i in 9:
		var a := deg_to_rad(i * 40.0 + 6.0)
		var p := mid + Vector3(cos(a), 0, sin(a)) * 3.9
		posts.append(p)
		cyl(p, 0.2, 4.2, _log, 0.18, true, 14)
		cyl(p, 0.24, 0.36, paint(Color("cfc3a6"), 0.95), 0.24, false, 14)
	var canes := []
	var cane_tints := []
	for i in 9:
		var a: Vector3 = posts[i]
		var b: Vector3 = posts[(i + 1) % 9]
		var half := (a + b) * 0.5 - mid
		var low := 2.45
		var turn := rad_to_deg(atan2(half.z, half.x))
		# Open toward the yard (south-east), the cave and the house (north-west).
		if turn > 85.0 and turn < 125.0 or turn < -20.0 and turn > -100.0:
			low = 0.0
		var n := int(a.distance_to(b) / 0.085)
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			canes.append(Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.012, 0.012)).scaled_local(Vector3(1, 4.0 - low + rng.randf_range(-0.04, 0.04), 1)), p + Vector3.UP * (low + (4.0 - low) * 0.5)))
			cane_tints.append(Color(1, 1, 1) * rng.randf_range(0.72, 1.1))
		bar(a + Vector3.UP * maxf(low, 0.15), b + Vector3.UP * maxf(low, 0.15), 0.13, _log)
		bar(a + Vector3.UP * 3.3, b + Vector3.UP * 3.3, 0.09, _log)
		bar(a + Vector3.UP * 4.1, b + Vector3.UP * 4.1, 0.14, _log)
		var yaw := rad_to_deg(-atan2(b.z - a.z, b.x - a.x))
		unseen((a + b) * 0.5 + Vector3.UP * low, Vector3(a.distance_to(b), 4.1 - low, 0.16), yaw)
	_canes(canes, cane_tints)
	var roof := CylinderMesh.new()
	roof.bottom_radius = 5.5
	roof.top_radius = 0.25
	roof.height = 2.7
	roof.radial_segments = 48
	roof.rings = 6
	_place(roof, mid + Vector3.UP * 5.2, Vector3.ZERO, shader("thatch", {"wall": _behind_wall()}), roof.create_convex_shape()).name = "Thatch"
	for i in 9:
		var out: Vector3 = (posts[i] - mid).normalized()
		if _across(mid + out * 5.2) < 14.5:
			continue
		bar(mid + out * 5.2 + Vector3.UP * 4.0, mid + out * 0.4 + Vector3.UP * 6.35, 0.1, _log)
	var fringe := []
	var straw := []
	for i in 1500:
		var a := rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		if _across(mid + out * 5.5) < 14.5:
			continue
		var down := (out * rng.randf_range(0.5, 1.0) + Vector3.DOWN * rng.randf_range(0.55, 1.1) + out.cross(Vector3.UP) * rng.randf_range(-0.2, 0.2)).normalized()
		var long := rng.randf_range(0.3, 0.6)
		fringe.append(Transform3D(Basis(down.cross(out.cross(Vector3.UP)).cross(down).normalized(), down * long, down.cross(out.cross(Vector3.UP)).normalized()), mid + out * 5.38 + Vector3.UP * 3.93 + down * long * 0.4))
		straw.append(Color.WHITE * rng.randf_range(0.6, 1.1))
	var stalk := BoxMesh.new()
	stalk.size = Vector3(0.035, 1.0, 0.01)
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color("7d6240")
	yellow.vertex_color_use_as_albedo = true
	yellow.roughness = 1.0
	many(stalk, yellow, fringe, straw, false)
	lamp(mid + Vector3.UP * 3.2, Color("ffd9a0"), 2.0, 7.0)
	# The log fence north of the yard.
	_palisade(Vector2(6.9, -7.3), Vector2(12.0, -8.6), 2.6)
	_sign(on(10.6, -6.4), -20.0, "GORILLA WORLD", "Western lowland gorillas")


func _canes(list: Array, tints: Array) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.042
	c.bottom_radius = 0.042
	c.height = 1.0
	c.radial_segments = 7
	c.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("cdb07c")
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.55
	many(c, m, list, tints)


func _palisade(a: Vector2, b: Vector2, tall: float) -> void:
	var list := []
	var tints := []
	var n := int(a.distance_to(b) / 0.13)
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		list.append(Transform3D(Basis.IDENTITY.scaled_local(Vector3(1.6, tall + rng.randf_range(-0.12, 0.12), 1.6)), on(p.x, p.y, tall * 0.5 - 0.1)))
		tints.append(Color(0.72, 0.68, 0.64) * rng.randf_range(0.75, 1.1))
	_canes(list, tints)
	var d := (b - a).normalized()
	var out := Vector2(-d.y, d.x) * 0.12
	for y: float in [0.6, 1.9]:
		bar(on(a.x + out.x, a.y + out.y, y), on(b.x + out.x, b.y + out.y, y), 0.08, _log)
	var mid := (a + b) * 0.5
	unseen(on(mid.x, mid.y, -0.3), Vector3(a.distance_to(b), tall + 0.3, 0.3), rad_to_deg(-d.angle()))


## A board between two posts, under a little roof. The same on both sides.
func _sign(p: Vector3, yaw: float, big: String, small: String) -> void:
	const WIDE := 2.32 ## Between the posts.
	const LOW := 1.22
	const HIGH := 2.36
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var side := turn.x
	for x: float in [-1.25, 1.25]:
		cyl(p + turn * Vector3(x, -0.2, 0), 0.09, 2.78, _log, 0.08, true, 12)
		cyl(p + turn * Vector3(x, -0.05, 0), 0.15, 0.2, _stone, 0.12, false, 12)
	unseen(p + Vector3.UP * 1.25, Vector3(2.7, 0.85, 0.08), yaw)
	box(p + Vector3.UP * LOW, Vector3(WIDE + 0.06, HIGH - LOW, 0.07), paint(Color("2f4a2a"), 0.75), yaw, Vector3.ZERO, false, 0.01)
	for y: float in [LOW, HIGH]:
		bar(p + Vector3.UP * y - side * 1.3, p + Vector3.UP * y + side * 1.3, 0.055, _log)
	var planks := mat("Wood095", Color("8a6440"), 1.4)
	for z: float in [-1.0, 1.0]:
		box(p + Vector3.UP * 2.6 + turn * Vector3(0, 0, z * 0.17), Vector3(3.0, 0.05, 0.46), planks, yaw, Vector3(z * 32.0, 0, 0), false, 0.012)
	bar(p + Vector3.UP * 2.75 - side * 1.53, p + Vector3.UP * 2.75 + side * 1.53, 0.05, _log)
	var cream := paint(Color("e9dcb8"), 0.8)
	for f: float in [0.0, 180.0]:
		var face := Basis(Vector3.UP, deg_to_rad(yaw + f))
		for y: float in [LOW + 0.12, LOW + 0.44, HIGH - 0.12]: # Lines above, between and below.
			box(p + Vector3.UP * y + face * Vector3(0, 0, 0.037), Vector3(WIDE - 0.2, 0.014, 0.006), cream, yaw, Vector3.ZERO, false, 0.001)
		_line_of_text(big, p + face * Vector3(0, 1.955, 0.042), yaw + f, Vector2(WIDE - 0.34, 0.44), Color("f6ecd0"))
		_line_of_text(small, p + face * Vector3(0, 1.5, 0.042), yaw + f, Vector2(WIDE - 0.34, 0.2), Color("e3cf8c"))


## Text as large as it can be in a field so wide and high (metres).
func _line_of_text(text: String, at_: Vector3, yaw: float, field: Vector2, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://assets/fonts/BarlowCondensed-Bold.ttf")
	l.font_size = 128
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var is_ := l.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size)
	l.pixel_size = minf(field.x / is_.x, field.y / (l.font_size * 0.72)) # Capitals are 0.7 of the size high.
	l.modulate = color
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	add_child(l)
	l.position = at_
	l.rotation_degrees.y = yaw


# --- The house -------------------------------------------------------------------------------------------------------

## A place in the house: u along it from its south-western corner, v across it toward the visitors.
func _in(u: float, y: float, v: float) -> Vector3:
	return Vector3(-17.7, FLOOR, -7.9) + Basis(Vector3.UP, deg_to_rad(HOUSE_YAW)) * Vector3(u, y, v)


## How far across the house a place is, and the same as a plane for thatch.gdshader.
func _across(p: Vector3) -> float:
	return (p - _in(0, 0, 0)).dot(Basis(Vector3.UP, deg_to_rad(HOUSE_YAW)).z)


func _behind_wall() -> Vector4:
	var n := Basis(Vector3.UP, deg_to_rad(HOUSE_YAW)).z
	return Vector4(n.x, n.y, n.z, _in(0, 0, 14.3).dot(n))


## A box between two corners of the house's plan.
func _part(u0: float, u1: float, v0: float, v1: float, y0: float, y1: float, m: Material, solid := true) -> Node3D:
	return box(_in((u0 + u1) * 0.5, y0, (v0 + v1) * 0.5), Vector3(u1 - u0, y1 - y0, v1 - v0), m, HOUSE_YAW, Vector3.ZERO, solid, 0.02)


func _house() -> void:
	const TALL := 6.2
	var wall_ := mat("Plaster003", Color("b39a7c"), 2.4)
	var roof := mat("Plaster003", Color("cbb294"), 3.0)
	var floor_ := mat("Concrete047A", Color("a89c8c"), 2.6)
	var dark := paint(Color("2f3230"), 0.5, 0.4)
	_part(5.0, 28.0, 8.5, 14.0, -0.4, 0.02, floor_)
	_part(0.0, 22.0, 0.0, 8.5, -0.4, 0.02, mat("Ground103", Color("c98a68"), 1.3)) # Red-brown mulch.
	_part(0.0, 5.0, 8.5, 18.0, -0.4, 0.02, mat("Ground103", Color("c98a68"), 1.3))
	# Walls.
	_part(0.0, 28.0, -0.4, 0.0, -1.0, TALL, wall_)
	_part(-0.4, 0.0, -0.4, 18.0, -1.0, TALL, wall_)
	_part(28.0, 28.4, -0.4, 14.4, -1.0, TALL, wall_)
	_part(5.0, 5.4, 8.5, 18.0, -1.0, TALL, wall_) # Between hall and the gorillas' way out.
	_part(5.4, 10.6, 14.0, 14.4, -1.0, TALL, wall_)
	_part(14.2, 22.0, 14.0, 14.4, -1.0, TALL, wall_)
	_part(24.8, 28.0, 14.0, 14.4, -1.0, TALL, wall_)
	_part(10.6, 14.2, 14.0, 14.4, 2.9, TALL, wall_)
	_part(22.0, 24.8, 14.0, 14.4, 2.9, TALL, wall_)
	_part(0.0, 5.0, 17.7, 18.0, 2.9, TALL, wall_)
	_part(22.0, 28.0, 0.0, 8.5, -0.4, TALL, wall_) # The keepers' rooms, shut.
	_part(24.0, 25.1, 8.5, 8.56, 0.0, 2.1, paint(Color("5b6a5a"), 0.5, 0.3), false)
	# Roof, with a strip of glass along the back and four domes, as in the aerial photo.
	_part(-0.6, 28.6, 1.9, 14.6, TALL, TALL + 0.3, roof)
	_part(-0.6, 5.6, 14.6, 18.2, TALL, TALL + 0.3, roof)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.88, 0.9, 0.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.03
	glass.metallic_specular = 0.8
	_part(-0.4, 28.4, -0.4, 1.9, TALL + 0.05, TALL + 0.15, glass)
	for i in 15:
		_part(i * 2.0 - 0.05, i * 2.0 + 0.05, -0.4, 1.9, TALL, TALL + 0.25, dark, false)
	for i in 4:
		var dome := SphereMesh.new()
		dome.radius = 0.75
		dome.height = 0.75
		dome.is_hemisphere = true
		_place(dome, _in(4.0 + i * 6.0, TALL + 0.3, 5.0), Vector3.ZERO, paint(Color("e8ecec"), 0.25), dome.create_convex_shape())
		lamp(_in(4.0 + i * 5.2, TALL - 0.6, 4.6), Color("fff3dc"), 3.2, 9.5)
	for u: float in [8.0, 13.0, 18.0, 24.0]:
		_part(u - 0.6, u + 0.6, 11.0, 11.3, TALL - 0.12, TALL - 0.04, glow(Color("ffe8c4"), 2.2), false)
		lamp(_in(u, TALL - 1.2, 11.2), Color("ffe2b8"), 2.4, 8.0)
	lamp(_in(2.5, 3.6, 13.5), Color("ffe2b8"), 1.6, 7.0)
	# Glass from floor to ceiling between hall and habitat; one pane has a door that stands open.
	for i in 5:
		var u0 := 5.4 + i * 2.8
		_part(u0, u0 + 2.8, 8.45, 8.55, 0.3, 4.6, glass)
		_part(u0 - 0.09, u0 + 0.09, 8.38, 8.62, 0.0, 4.6, dark)
	_part(19.4 - 0.09, 19.4 + 0.09, 8.38, 8.62, 0.0, 4.6, dark)
	_part(21.8, 22.0, 8.3, 8.7, 0.0, 4.6, dark)
	_part(5.4, 19.4, 8.35, 8.65, 0.0, 0.3, dark)
	_part(5.0, 22.0, 8.3, 8.7, 4.6, TALL, wall_)
	_part(19.4, 21.8, 8.42, 8.58, 2.7, 4.6, glass)
	# A rail before the glass, benches along the wall.
	for x: float in [7.6, 16.4]:
		_seat(_in(x, 0.02, 13.4), HOUSE_YAW + 180.0, _log, 2.4)
	# Indoors: rock in the corners, great trees made of concrete, ropes.
	for r: Array in [[1.6, 1.4, 3.2, 4.6, 2.6, 0], [4.4, 1.0, 3.0, 3.2, 2.0, 12], [7.2, 0.9, 2.6, 2.0, 1.7, -8], [2.9, 3.0, 2.6, 1.7, 2.0, 30], [20.6, 1.4, 2.8, 5.2, 2.6, 0], [18.2, 1.0, 2.6, 3.4, 1.9, 10], [16.0, 1.0, 2.6, 1.4, 1.8, -14], [20.9, 4.0, 2.0, 2.4, 2.6, 0], [11.0, 6.0, 2.6, 0.7, 1.9, 20]]:
		_rock(_in(r[0], -0.3, r[1]), Vector3(r[2], r[3] + 0.3, r[4]), HOUSE_YAW + r[5], Color(1.0, 0.94, 0.80))
	var red := mat("Ground103", Color("c98055"), 0.9)
	var giant := mat("Ground103", Color("8f8a80"), 1.1)
	cyl(_in(13.4, -0.2, 3.4), 0.75, TALL + 0.2, giant, 0.55, true, 18)
	for l: Array in [[Vector3(13.4, 2.6, 3.4), Vector3(8.4, 3.5, 4.6), 0.34], [Vector3(8.4, 3.5, 4.6), Vector3(4.6, 1.5, 3.2), 0.28], [Vector3(13.4, 3.4, 3.4), Vector3(18.0, 3.6, 4.4), 0.3], [Vector3(8.4, 3.5, 4.6), Vector3(7.0, 5.4, 6.2), 0.18], [Vector3(18.0, 3.6, 4.4), Vector3(20.4, 2.4, 4.2), 0.24]]:
		bar(_in(l[0].x, l[0].y, l[0].z), _in(l[1].x, l[1].y, l[1].z), l[2], red, true)
	var rope := paint(Color("2e2a26"), 0.95)
	_rope(_in(7.0, 5.3, 6.2), _in(13.4, 4.6, 3.9), 0.9, rope)
	_rope(_in(13.4, 4.9, 3.9), _in(20.6, 5.0, 2.6), 1.1, rope)
	bar(_in(16.0, 5.9, 5.8), _in(16.0, 1.4, 5.8), 0.04, rope)


# --- Water -----------------------------------------------------------------------------------------------------------

## A strip of water along a line. level: a point -> its height. UV runs along it.
func _ribbon(line: Array[Vector2], wide: float, level: Callable, look: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left := _beside(line, wide * 0.5)
	var right := _beside(line, -wide * 0.5)
	var far := 0.0
	for i in line.size() - 1:
		var next := far + line[i].distance_to(line[i + 1])
		var a := [left[i], right[i], left[i + 1], right[i + 1]]
		var y: Array = [level.call(line[i]), level.call(line[i]), level.call(line[i + 1]), level.call(line[i + 1])]
		var uv := [Vector2(0, far), Vector2(wide, far), Vector2(0, next), Vector2(wide, next)]
		for k: int in [0, 3, 1, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[k])
			st.add_vertex(Vector3(a[k].x, y[k], a[k].y))
		far = next
	_place(st.commit(), Vector3.ZERO, Vector3.ZERO, look, null).get_child(0).set("cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _water() -> void:
	var still := shader("water", {"deep": Color("20281a"), "shallow": Color("39432b"), "foam": Color("7f8a72"), "flow": Vector2(0.05, 0.12), "speed": 0.25, "foamy": 0.03, "alpha": 0.86, "wave": 0.0, "size": 0.7})
	var quick := shader("water", {"deep": Color("50614f"), "shallow": Color("8fa392"), "foam": Color("eef6f4"), "flow": Vector2(0.0, 1.0), "speed": 1.2, "foamy": 0.5, "alpha": 0.75, "wave": 0.0})
	_ribbon(_moat, 5.6, func(_p: Vector2) -> float: return 0.34, still)
	_ribbon(_stream, 1.7, func(p: Vector2) -> float: return h(p.x, p.y) + 0.24, quick)
	# Two falls: from the wall into the stream, and from the stream into the moat.
	var white := shader("water", {"deep": Color("9fb8b8"), "shallow": Color("cfe2e2"), "foam": Color("ffffff"), "flow": Vector2(0.0, 1.0), "speed": 3.2, "foamy": 0.95, "alpha": 0.82, "wave": 0.0})
	var a := on(7.55, 18.3)
	_fall(a + Vector3(0.0, 3.0, 0.55), a + Vector3(0.12, 0.2, 0.0), 2.3, 46, white)
	_fall(a + Vector3(-0.75, 5.4, 1.75), a + Vector3(-0.25, 3.0, 1.0), 2.0, 46, white)
	var b := on(14.0, 12.9)
	_fall(Vector3(14.0, b.y + 0.3, 12.9), Vector3(14.75, 0.3, 11.95), 1.5, 141.0, white)


func _fall(from: Vector3, to: Vector3, wide: float, yaw: float, look: Material) -> void:
	var side := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(wide * 0.5, 0, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out := to - from
	for i in 8:
		var t0 := i / 8.0
		var t1 := (i + 1) / 8.0
		var p := func(t: float) -> Vector3: return from + Vector3(out.x * sqrt(t), out.y * t, out.z * sqrt(t))
		var four := [p.call(t0) - side, p.call(t0) + side, p.call(t1) - side, p.call(t1) + side]
		var uv := [Vector2(0, t0 * -out.y), Vector2(wide, t0 * -out.y), Vector2(0, t1 * -out.y), Vector2(wide, t1 * -out.y)]
		for order: Array in [[0, 1, 3, 0, 3, 2], [0, 3, 1, 0, 2, 3]]:
			for k: int in order:
				st.set_normal(Vector3(out.x, 0.3, out.z).normalized())
				st.set_uv(uv[k])
				st.add_vertex(four[k])
	_place(st.commit(), Vector3.ZERO, Vector3.ZERO, look, null).get_child(0).set("cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


# --- The visitors' side ----------------------------------------------------------------------------------------------

func _visitors() -> void:
	# A rail of round timber with netting along the moat, open where the trunks lie.
	var line := _beside(_moat, 3.75)
	line[0] = Vector2(14.6, -0.8)
	line.append(Vector2(35.0, 32.4))
	line.append(Vector2(34.4, 34.6))
	var net := StandardMaterial3D.new()
	net.albedo_color = Color(0.13, 0.13, 0.12, 0.5)
	net.albedo_texture = _netting()
	net.uv1_triplanar = true
	net.uv1_world_triplanar = true
	net.uv1_scale = Vector3.ONE * 8.0
	net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	net.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in line.size() - 1:
		var n := maxi(roundi(line[i].distance_to(line[i + 1]) / 1.9), 1)
		for k in n:
			var a := line[i].lerp(line[i + 1], float(k) / n)
			var b := line[i].lerp(line[i + 1], float(k + 1) / n)
			if _off((a + b) * 0.5, TRUNKS) < 1.9:
				continue
			var va := on(a.x, a.y)
			var vb := on(b.x, b.y)
			for p: Vector3 in [va, vb]:
				cyl(p - Vector3.UP * 0.3, 0.075, 1.45, _log, 0.07, false, 9)
			for y: float in [0.12, 1.07]:
				bar(va + Vector3.UP * y, vb + Vector3.UP * y, 0.06, _log)
			var yaw := rad_to_deg(-(b - a).angle())
			box((va + vb) * 0.5 + Vector3.UP * 0.14, Vector3(a.distance_to(b), 0.9, 0.01), net, yaw, Vector3.ZERO, false, 0.0005)
			unseen((va + vb) * 0.5 - Vector3.UP * 0.3, Vector3(a.distance_to(b) + 0.1, 1.42, 0.14), yaw)
	# An open shelter with a grass roof at the best view.
	var mid := on(29.6, 10.9)
	for i in 6:
		var a := i * TAU / 6.0
		var p := mid + Vector3(cos(a), 0, sin(a)) * 2.5
		cyl(on(p.x, p.z, -0.3), 0.14, mid.y + 2.9 - h(p.x, p.z), _log, 0.12, true, 12)
	var roof := CylinderMesh.new()
	roof.bottom_radius = 3.6
	roof.top_radius = 0.2
	roof.height = 1.7
	roof.radial_segments = 40
	roof.rings = 5
	_place(roof, mid + Vector3.UP * 3.35, Vector3.ZERO, shader("thatch"), roof.create_convex_shape()).name = "Thatch2"
	_sign(on(24.6, 9.0), 215.0, "PLEASE DO NOT FEED", "No food. No drinks. No drop kicks.")
	for b: Array in [[21.4, 4.2, 135], [37.8, 24.6, 230], [55.6, 14, 270], [31.2, -7.2, 205], [48.4, 33.4, 180]]:
		_seat(on(b[0], b[1], 0.02), b[2], _log)
	for b: Vector2 in [Vector2(31.4, 5.2), Vector2(9.4, -5.6), Vector2(38.4, -6.2), Vector2(41.4, 31.6)]:
		loose("bin", on(b.x, b.y), rng.randf() * 360.0)
	for c: Vector2 in [Vector2(22.6, 24.0), Vector2(4.6, 9.2)]: # Food for the gorillas.
		loose("crate", on(c.x, c.y), rng.randf() * 90.0)
	var pole := paint(Color("33392f"), 0.5, 0.5)
	for l: Vector2 in [Vector2(20.0, 4.9), Vector2(33.4, 14.4), Vector2(30.4, -9.6), Vector2(51.2, 2.4), Vector2(44.6, 34.2)]:
		var p := on(l.x, l.y)
		cyl(p - Vector3.UP * 0.2, 0.06, 3.7, pole, 0.05, true, 10)
		cyl(p + Vector3.UP * 3.4, 0.17, 0.4, paint(Color("f1ead6"), 0.3), 0.12, false, 14)
		cyl(p + Vector3.UP * 3.8, 0.26, 0.12, pole, 0.04, false, 14)
	_statue()


static func _netting() -> ImageTexture:
	var i := Image.create(32, 32, true, Image.FORMAT_RGBA8)
	for x in 32:
		for y in 32:
			i.set_pixel(x, y, Color(1, 1, 1, 1.0 if x % 16 < 2 or y % 16 < 2 else 0.0))
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


## The bronze gorilla that stands by the path.
func _statue() -> void:
	var p := on(16.8, -6.4)
	cyl(p - Vector3.UP * 0.5, 1.45, 0.85, mat("Concrete048", Color("8a7a6c"), 2.0), 1.3, true, 9)
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color("8a6c3e")
	bronze.metallic = 0.45
	bronze.roughness = 0.42
	var body := Body.new()
	add_child(body)
	body.setup(Game.def("harambe"))
	for i in 12:
		body.animate(0.05, Vector3.ZERO, "ground", 0.0)
	body.set_process(false)
	body.scale = Vector3.ONE * 1.2
	body.position = p + Vector3.UP * 0.35
	body.rotation_degrees.y = 215.0
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		m.material_override = bronze
		m.layers = 1
	unseen(p + Vector3.UP * 0.35, Vector3(1.1, 1.75, 1.5), 25.0)


# --- Plants ----------------------------------------------------------------------------------------------------------

func _plants() -> void:
	var crowns := []
	var tints := []
	var trunks := []
	var woods := []
	var stems := StaticBody3D.new()
	add_child(stems)
	for t: Array in _d.trees:
		var tall: float = t[2]
		var foot := on(t[0], t[1])
		var yaw := rng.randf() * 360.0
		var green := Color(0.62, 0.9, 0.5).lerp(Color(1.05, 1.1, 0.5), rng.randf() * 0.6 + float(t[3]) * 0.6) * rng.randf_range(0.8, 1.1)
		trunks.append(at(foot, yaw, Vector3(0.62, 1.0, 0.62) * tall))
		woods.append(Color.WHITE * rng.randf_range(0.8, 1.1))
		var spin := Basis(Vector3.UP, deg_to_rad(yaw))
		for i in 4:
			var a := i * TAU / 4.0 + 0.4
			var s := tall * rng.randf_range(0.17, 0.23)
			crowns.append(at(foot + spin * Vector3(cos(a) * 0.17, rng.randf_range(0.58, 0.76), sin(a) * 0.17) * tall, yaw + i * 80.0, Vector3(s, s * 0.8, s)))
			tints.append(green * rng.randf_range(0.88, 1.08))
		crowns.append(at(foot + Vector3.UP * tall * 0.85, yaw, Vector3(0.21, 0.18, 0.21) * tall))
		tints.append(green)
		if t[4] == 1:
			var c := CollisionShape3D.new()
			var s := CylinderShape3D.new()
			s.radius = 0.018 * tall
			s.height = tall * 0.45
			c.shape = s
			c.set_meta("looks", _bark)
			stems.add_child(c)
			c.position = foot + Vector3.UP * tall * 0.22
	_scatter(_ball_of_leaves(420, 0.07, 0.13, 77), _ball_of_leaves(120, 0.15, 0.27, 78), shader("leaves", {"tint": Color(0.27, 0.42, 0.13), "tint2": Color(0.46, 0.60, 0.22), "sway": 0.05, "thin_from": 3.5, "thin_to": 8.0}), crowns, tints)
	_scatter(_trunk(), null, _bark, trunks, woods)
	var bushes := []
	var bush_tints := []
	for s: Array in _d.shrubs:
		var r: float = s[2]
		var bush := at(on(s[0], s[1], r * 0.42), rng.randf() * 360.0, Vector3(r, r * rng.randf_range(0.7, 1.1), r))
		var bush_tint := Color(0.7, 1.0, 0.55).lerp(Color(1.15, 1.25, 0.6), rng.randf())
		if _off(Vector2(s[0], s[1]), EDGE + [EDGE[0]]) < r + 0.5: # The fence stands there.
			continue
		bushes.append(bush)
		bush_tints.append(bush_tint)
	_scatter(_ball_of_leaves(330, 0.07, 0.13, 5), _ball_of_leaves(80, 0.16, 0.28, 6), shader("leaves", {"tint": Color(0.24, 0.40, 0.13), "tint2": Color(0.42, 0.58, 0.22), "sway": 0.03, "thin_from": 1.2, "thin_to": 3.0}), bushes, bush_tints)
	# Bamboo east of the yard and by the house.
	var stalks := []
	var stalk_tints := []
	var tips := []
	var tip_tints := []
	for c: Vector2 in [Vector2(16.8, -1.2), Vector2(24.6, -5.4), Vector2(16.4, -20.6), Vector2(34.0, 27.6), Vector2(24.8, 0.2), Vector2(-7.0, 1.0)]:
		for i in 26:
			var o := Vector2(rng.randfn(), rng.randfn()) * 0.62
			var tall := rng.randf_range(3.2, 5.6)
			var lean := Basis(Vector3(o.y, 0, -o.x).normalized(), -rng.randf_range(0.02, 0.16))
			var p := on(c.x + o.x, c.y + o.y, -0.1)
			stalks.append(Transform3D(lean.scaled_local(Vector3(0.55, tall, 0.55)), p + lean * Vector3.UP * tall * 0.5))
			stalk_tints.append(Color(0.55, 0.85, 0.35) * rng.randf_range(0.7, 1.1))
			for y: float in [0.62, 0.85, 1.0]:
				tips.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(0.42, 0.36, 0.42)), p + lean * Vector3.UP * tall * y))
				tip_tints.append(Color(0.95, 1.2, 0.6) * rng.randf_range(0.8, 1.1))
	_canes(stalks, stalk_tints)
	_scatter(_ball_of_leaves(70, 0.10, 0.22, 21), null, shader("leaves", {"tint": Color(0.30, 0.46, 0.14), "tint2": Color(0.50, 0.64, 0.24), "sway": 0.06, "thin_from": 1.5, "thin_to": 4.0}), tips, tip_tints)
	# Grass: long on the hill, short elsewhere.
	var tufts := []
	var tuft_tints := []
	var img := (load(FOLDER + "ground.png") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var q: Array = _d.picture
	var hill := PackedVector2Array((_d.hill as Array).map(func(p: Array) -> Vector2: return Vector2(p[0], p[1])))
	for i in 26000:
		var x := rng.randf_range(-20, 62)
		var z := rng.randf_range(-30, 39)
		var p := Vector2(x, z)
		if not Geometry2D.is_point_in_polygon(p, PackedVector2Array(EDGE)):
			continue
		var on_hill := Geometry2D.is_point_in_polygon(p, hill)
		var c := img.get_pixel(clampi(int((x - q[0]) / (q[2] - q[0]) * img.get_width()), 0, img.get_width() - 1), clampi(int((z - q[1]) / (q[3] - q[1]) * img.get_height()), 0, img.get_height() - 1))
		var local := Basis(Vector3.UP, deg_to_rad(-HOUSE_YAW)) * Vector3(x + 17.7, 0, z + 7.9)
		if c.g > 0.3 or c.b > 0.2 or rng.randf() < c.r * 0.9 or (local.x > -0.5 and local.x < 28.5 and local.z > -0.5 and local.z < 18.2) or p.distance_to(HUT) < 4.6 or (not on_hill and rng.randf() < 0.45):
			continue
		tufts.append(at(on(x, z, -0.01), rng.randf() * 360.0, Vector3(1.0, rng.randf_range(0.18, 0.42) if on_hill else rng.randf_range(0.08, 0.2), 1.0)))
		tuft_tints.append(Color(1.0, 1.0, 0.6).lerp(Color(0.7, 1.0, 0.5), rng.randf()))
	_scatter(_tuft(), null, shader("leaves", {"tint": Color(0.24, 0.38, 0.12), "tint2": Color(0.42, 0.52, 0.2), "blade": 1.0, "sway": 0.03}), tufts, tuft_tints)


# --- Round about -----------------------------------------------------------------------------------------------------

## A fence of bamboo between posts all along where the map ends, to be seen from afar. What stops people is the same as before (_close), just inside it.
func _border() -> void:
	const RISE := 3.3
	const OVER_ROCKS := 8.2 ## Behind the hill's rock wall it has to look over that.
	var dice := RandomNumberGenerator.new() # Its own, so that the rest of the map stays as it is.
	dice.seed = 11
	var rocks := [[Vector2(-7.6, 3.0), Vector2(-7.2, 6.4), Vector2(-5.2, 9.0), Vector2(0.8, 14.2), Vector2(5.2, 18.6), Vector2(9.0, 21.8), Vector2(11.2, 25.0), Vector2(12.2, 29.4), Vector2(19.8, 36.4), Vector2(23.9, 34.2), Vector2(27.4, 35.4)]]
	for i in EDGE.size():
		var d := (EDGE[(i + 1) % EDGE.size()] - EDGE[i]).normalized()
		var out := Vector2(d.y, -d.x) * 0.12
		var a := EDGE[i] + out
		var b := EDGE[(i + 1) % EDGE.size()] + out
		var canes := []
		var tints := []
		var n := maxi(roundi(a.distance_to(b) / 3.4), 1)
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var q := a.lerp(b, float(k + 1) / n)
			if _in_house((p + q) * 0.5):
				continue
			var tall := OVER_ROCKS if _off((p + q) * 0.5, rocks[0]) < 6.5 else RISE
			for e: Vector2 in [p, q]:
				if e == q and k < n - 1 and not _in_house(a.lerp(b, (k + 1.5) / n)):
					continue # The next stretch sets that post.
				cyl(on(e.x, e.y, -0.4), 0.14, tall + 0.85, _log, 0.12, false, 12)
				cyl(on(e.x, e.y, tall + 0.45), 0.19, 0.12, _log, 0.03, false, 12)
			for y: float in [0.5, tall * 0.5, tall - 0.35]:
				bar(on(p.x, p.y, y) - Vector3(out.x, 0, out.y) * 0.6, on(q.x, q.y, y) - Vector3(out.x, 0, out.y) * 0.6, 0.065, _log)
			var m := maxi(int(p.distance_to(q) / 0.15), 1)
			for c in m:
				var at_ := p.lerp(q, (c + 0.5) / m)
				# Between the posts, not from the ground under each cane: the rails are straight too.
				var y := lerpf(h(p.x, p.y), h(q.x, q.y), (c + 0.5) / m)
				var foot_ := minf(y, h(at_.x, at_.y)) - 0.25
				var top := y + tall + dice.randf_range(-0.09, 0.09)
				canes.append(Transform3D(Basis.IDENTITY.scaled_local(Vector3(1.85, top - foot_, 1.85)), Vector3(at_.x, (foot_ + top) * 0.5, at_.y)))
				tints.append(Color(1.0, 0.95, 0.86) * dice.randf_range(0.82, 1.12))
		if not canes.is_empty():
			_canes(canes, tints)


func _in_house(p: Vector2) -> bool:
	var l := Basis(Vector3.UP, deg_to_rad(-HOUSE_YAW)) * (Vector3(p.x, 0, p.y) - Vector3(-17.7, 0, -7.9))
	return l.x > -0.4 and l.x < 28.4 and l.z > -0.4 and l.z < 14.4 or l.x > -0.4 and l.x < 5.4 and l.z >= 14.4 and l.z < 18.0


## The zoo's other houses near by: brick below, plaster and windows above, a flat roof that stands out a little.
func _round_about() -> void:
	const EAVES := 0.4
	const THICK := 0.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ours: PackedVector2Array = Geometry2D.offset_polygon(PackedVector2Array(EDGE), 1.2)[0]
	for b: Dictionary in _d.buildings:
		var whole := PackedVector2Array((b.line as Array).map(func(p: Array) -> Vector2: return Vector2(p[0], p[1])))
		var foot_ := INF
		var high := -INF
		for p in whole:
			foot_ = minf(foot_, h(p.x, p.y))
			high = maxf(high, h(p.x, p.y))
		foot_ -= 0.4
		var top: float = high + b.tall
		var c := Color("b09a7c").lerp(Color("c9bda6"), b.tone).srgb_to_linear()
		var trim := Color("5b4a3a").srgb_to_linear()
		var roof := Color("8f8c86").srgb_to_linear()
		c.a = 0.0
		trim.a = 0.5
		roof.a = 1.0
		for line in Geometry2D.clip_polygons(whole, ours): # None of them reaches over the fence.
			_ring(st, line, foot_, top - THICK, c)
			for wide in Geometry2D.offset_polygon(line, EAVES):
				_ring(st, wide, top - THICK, top, trim)
				_lid(st, wide, top, roof, true)
				_lid(st, wide, top - THICK, trim, false)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = shader("zoo_house", {"plaster": load(DIR + "Plaster003_color.jpg"), "brick": load(DIR + "Bricks104_color.jpg"), "gravel": load(DIR + "Gravel043_color.jpg")})
	n.name = "Houses"
	add_child(n)


## Walls round an outline, to be seen from outside, whichever way round it goes.
static func _ring(st: SurfaceTool, line: PackedVector2Array, low: float, top: float, c: Color) -> void:
	var twice := 0.0
	for i in line.size():
		twice += line[i].cross(line[(i + 1) % line.size()])
	for i in line.size():
		var p := line[i]
		var q := line[(i + 1) % line.size()]
		if twice > 0.0: # _quad() shows its face to the right of the way from p to q.
			var x := p
			p = q
			q = x
		_quad(st, [Vector3(p.x, low, p.y), Vector3(q.x, low, q.y)], top - low, c)


## A flat piece in an outline, seen from above or from below. UV in metres.
static func _lid(st: SurfaceTool, line: PackedVector2Array, y: float, c: Color, up: bool) -> void:
	var t := Geometry2D.triangulate_polygon(line)
	for i in range(0, t.size(), 3):
		var three := [line[t[i]], line[t[i + 1]], line[t[i + 2]]]
		if ((three[1] - three[0]).cross(three[2] - three[0]) < 0.0) == up:
			three.reverse()
		for v: Vector2 in three:
			st.set_color(c)
			st.set_normal(Vector3.UP if up else Vector3.DOWN)
			st.set_uv(v)
			st.set_uv2(Vector2.ONE)
			st.add_vertex(Vector3(v.x, y, v.y))
