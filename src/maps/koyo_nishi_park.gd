extends RealPlace
## Koyo Nishi Park on Rokko Island in Kobe, as large as it is: the dry field, the pergola of brick pillars and wisteria beside it, gravel paths under
## the trees, the round thicket, the sunken square at the crossing. Heights, bare ground, paths, trees and houses come from public maps and an
## aerial photo (tools/import/koyo_nishi_park/README.md); the looks of the pergola, its bins and the watering can from the owner's video.
## Bots' paths are in paths.res (memekit_paths.tscn -- --park).

const FOLDER := "res://assets/maps/koyo_nishi_park/"
## The park's own edge without its smallest corners, a metre farther out. Clockwise from the north-west.
const EDGE: Array[Vector2] = [Vector2(-77.4, -52.9), Vector2(-54.8, -55.4), Vector2(90.2, -68.3), Vector2(105.1, 41.4), Vector2(100.1, 47.2), Vector2(68.3, 51.3), Vector2(-61.3, 68.2)]
const TURN := 8.0 ## Of the pergola and what goes with it, degrees.

var _brick: Material
var _white: Material
var _concrete: Material


func build() -> void:
	title = "Kōyō Nishi Park"
	info = "A quiet park in Kobe. Meet at the pergola. Someone left the bins out."
	size = 46.0
	kill_y = -14.0
	read(FOLDER, EDGE, 26.0)
	orbit = Vector3(48, 6.5, -20)
	middle = Vector3(46.2, 0, -29.9)
	roams = true
	spawns = [Vector3(23.5, -0.1, -28.7), Vector3(-43.3, -0.4, -26.4), Vector3(-46.4, -0.9, 19.3), Vector3(2, 0.2, 21.7), Vector3(61.3, 0.3, -7.8), Vector3(48.4, 0.1, 15.5), Vector3(29.1, 0.1, 6.7),
		Vector3(-18.3, -0.2, -25.3), Vector3(44.3, -0.2, -50.1), Vector3(-27.9, 0.3, 29.9), Vector3(50.7, -0.5, 36.3), Vector3(45.6, 0.1, -22.4), Vector3(13.6, -0.2, 39.8), Vector3(-50.9, -1.2, -6.6),
		Vector3(5.1, -0.3, -41.5), Vector3(-48.8, -1.3, 41.8), Vector3(82.8, -0.6, -13.2), Vector3(-59.8, -1.7, -40.3), Vector3(75.7, 0.4, 9.7), Vector3(72.4, 0, -53.5), Vector3(5.3, 0.1, -12.5),
		Vector3(-14.8, 0.2, 0.3), Vector3(75.3, -2.3, 38.1), Vector3(-15.1, -1.3, 48.7), Vector3(-22.2, -0.8, -47.1), Vector3(95.2, -2, 22.6)]
	looks = [135, -120, -60, 15, 90, 75, 75, -135, 135, -45, 60, 120, 15, -90, -180, -45, 105, -120, 90, 120, 150, -90, 60, -15, -150, 120]
	for p: Vector2 in [Vector2(40, -30), Vector2(79.3, 40), Vector2(24.6, 24)]:
		drink_spots.append(on(p.x, p.y, 0.1))
	for p: Vector2 in [Vector2(42, -28), Vector2(60, -30), Vector2(79.3, 40), Vector2(24.6, 24), Vector2(-46, -8)]:
		king_spots.append(on(p.x, p.y, 0.1))
	_brick = shader("long_brick")
	_steel = paint(Color("33302c"), 0.6, 0.3)
	_stone = mat("Concrete048", Color("d2cec4"), 2.2)
	_white = paint(Color("dedfda"), 0.6)
	_concrete = mat("Concrete047A", Color("c4beb2"), 2.6)
	_light()
	_ground({"grass": "Grass005", "earth": "Ground103", "gravel": "Gravel043", "paving": "Concrete048", "asphalt": "Asphalt033"})
	_plants()
	_pergola()
	_court()
	_plaza()
	_shelters()
	_furniture()
	_watering()
	_street()
	_houses()
	_bridge()
	_close()
	pack()


# --- Light -----------------------------------------------------------------------------------------------------------

## A bright day behind thin cloud.
func _light() -> void:
	env = sky(Color("a9bccb"), Color("e9ecea"), Color("8d8f86"), {"tonemap_exposure": 0.92, "volumetric_fog_enabled": false, "ssao_radius": 1.8, "ssao_intensity": 2.0, "glow_intensity": 0.25})
	(env.sky.sky_material as ProceduralSkyMaterial).sky_curve = 0.25
	ambient(Color("d3dbdc"), 0.95)
	env.fog_enabled = true
	env.fog_light_color = Color("dfe5e6")
	env.fog_density = 0.0007
	env.fog_sky_affect = 0.0
	sun(-56, 128, Color("fff3de"), 1.15, 1.8)


# --- Plants ----------------------------------------------------------------------------------------------------------


func _plants() -> void:
	var fine := _ball_of_leaves(400, 0.085, 0.15, 77)
	var coarse := _ball_of_leaves(110, 0.17, 0.30, 78)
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
		var green := Color(0.62, 0.86, 0.5).lerp(Color(1.12, 1.02, 0.5), rng.randf() * 0.7 + 0.3 * float(t[3])) * rng.randf_range(0.8, 1.1)
		trunks.append(at(foot, yaw, Vector3(0.8, 1.0, 0.8) * tall))
		woods.append(Color.WHITE * rng.randf_range(0.8, 1.1))
		var spin := Basis(Vector3.UP, deg_to_rad(yaw))
		for i in 4:
			var a := i * TAU / 4.0 + 0.4
			var s := tall * rng.randf_range(0.2, 0.27)
			crowns.append(at(foot + spin * Vector3(cos(a) * 0.2, rng.randf_range(0.55, 0.72), sin(a) * 0.2) * tall, yaw + i * 80.0, Vector3(s, s * 0.78, s)))
			tints.append(green * rng.randf_range(0.88, 1.08))
		crowns.append(at(foot + Vector3.UP * tall * 0.8, yaw, Vector3(0.25, 0.2, 0.25) * tall))
		tints.append(green)
		# Toward the streets, and here and there inside, leaves hang low.
		var edge := INF
		for n in EDGE.size():
			edge = minf(edge, Geometry2D.get_closest_point_to_segment(Vector2(t[0], t[1]), EDGE[n], EDGE[(n + 1) % EDGE.size()]).distance_to(Vector2(t[0], t[1])))
		if edge < 9.0 or rng.randf() < 0.18:
			for i in 3:
				var a := i * TAU / 3.0 + 1.0
				var s := tall * rng.randf_range(0.17, 0.23)
				crowns.append(at(foot + spin * Vector3(cos(a) * 0.19, rng.randf_range(0.27, 0.42), sin(a) * 0.19) * tall, yaw + i * 70.0, Vector3(s, s * 0.85, s)))
				tints.append(green * rng.randf_range(0.75, 0.95))
		if t[4] == 1:
			var c := CollisionShape3D.new()
			var s := CylinderShape3D.new()
			s.radius = 0.024 * tall
			s.height = tall * 0.4
			c.shape = s
			c.set_meta("looks", mat("Wood095", Color("6b5a4a"), 1.0))
			stems.add_child(c)
			c.position = foot + Vector3.UP * tall * 0.2
	var leaf := shader("leaves", {"tint": Color(0.33, 0.44, 0.19), "tint2": Color(0.50, 0.60, 0.29), "sway": 0.05, "thin_from": 3.5, "thin_to": 8.0})
	_scatter(fine, coarse, leaf, crowns, tints)
	_scatter(_trunk(), null, mat("Ground103", Color("a59a8c"), 0.7), trunks, woods)
	# Bushes: soft, people wade through them.
	var bushes := []
	var bush_tints := []
	for s: Array in _d.shrubs:
		var r: float = s[2]
		bushes.append(at(on(s[0], s[1], r * 0.42), rng.randf() * 360.0, Vector3(r, r * rng.randf_range(0.7, 0.95), r)))
		bush_tints.append(Color(0.75, 1.0, 0.55).lerp(Color(1.15, 1.25, 0.6), rng.randf()))
	_scatter(_ball_of_leaves(360, 0.06, 0.11, 5), _ball_of_leaves(90, 0.15, 0.26, 6), shader("leaves", {"tint": Color(0.31, 0.44, 0.18), "tint2": Color(0.48, 0.60, 0.28), "sway": 0.03, "thin_from": 1.2, "thin_to": 3.0}), bushes, bush_tints)
	# Grass: tufts, thin on the field, thicker at the feet of trees and walls.
	var blade := _tuft()
	var tufts := []
	var tuft_tints := []
	var img := (load(FOLDER + "ground.png") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var p: Array = _d.picture
	for i in 60000:
		var x := rng.randf_range(-76, 103)
		var z := rng.randf_range(-66, 66)
		if not Geometry2D.is_point_in_polygon(Vector2(x, z), PackedVector2Array(EDGE)):
			continue
		var c := img.get_pixel(clampi(int((x - p[0]) / (p[2] - p[0]) * img.get_width()), 0, img.get_width() - 1), clampi(int((z - p[1]) / (p[3] - p[1]) * img.get_height()), 0, img.get_height() - 1))
		var shade := _litter[int((z - _corner.y) / _step) * _nx + int((x - _corner.x) / _step)]
		if c.g > 0.3 or c.b > 0.25 or c.a < 0.8 or rng.randf() < c.r * 0.95 or rng.randf() < shade * 0.55:
			continue
		var tall := rng.randf_range(0.07, 0.17) * (1.6 if rng.randf() < 0.12 else 1.0)
		tufts.append(at(on(x, z, -0.01), rng.randf() * 360.0, Vector3(1.0, tall, 1.0)))
		tuft_tints.append(Color(1.25, 1.05, 0.65).lerp(Color(0.75, 1.0, 0.5), clampf(shade + rng.randf() * 0.6, 0.0, 1.0)))
	_scatter(blade, null, shader("leaves", {"tint": Color(0.42, 0.43, 0.23), "tint2": Color(0.56, 0.53, 0.32), "blade": 1.0, "sway": 0.03}), tufts, tuft_tints)


# --- The pergola -----------------------------------------------------------------------------------------------------

## Turns a place given along the pergola (x along it, z across) into the world's.
func _by(x: float, y: float, z: float, mid := Vector2(71.8, -37.6)) -> Vector3:
	return Vector3(mid.x, _d.level.yard, mid.y) + Basis(Vector3.UP, deg_to_rad(TURN)) * Vector3(x, y, z)


## Brick pillars a metre wide in two rows, dark steel across them, and wisteria over everything.
func _pergola() -> void:
	const LONG := 19.0
	const DEEP := 6.0
	const TALL := 2.75
	var paving := ground("PavingStones153", Color(1.0, 0.99, 1.3), 6.0, {"dirt": 0.3, "stain": Color(0.5, 0.52, 0.4)})
	box(_by(0, -0.5, 0.2), Vector3(21.5, 0.55, 8.4), paving, TURN, Vector3.ZERO, true, 0.02)
	for i in 5:
		for side: float in [-1.0, 1.0]:
			if i == 0 and side < 0.0:
				continue # The hut stands there.
			var x := -8.6 + i * 4.3
			box(_by(x, 0.0, side * 2.45), Vector3(0.95, TALL, 0.95), _brick, TURN, Vector3.ZERO, true, 0.015)
	# A small brick hut without windows, its iron door toward the paving.
	box(_by(-7.9, 0.0, -1.95), Vector3(2.6, TALL, 2.2), _brick, TURN, Vector3.ZERO, true, 0.015)
	box(_by(-7.9, 0.05, -0.84), Vector3(0.95, 2.05, 0.06), paint(Color("6f7a74"), 0.5, 0.4), TURN, Vector3.ZERO, false, 0.01)
	box(_by(-7.55, 1.0, -0.79), Vector3(0.05, 0.16, 0.05), _steel, TURN, Vector3.ZERO, false, 0.01)
	for z: float in [-2.95, -2.45, 2.45, 2.95]:
		box(_by(0, TALL, z), Vector3(LONG, 0.2, 0.09), _steel, TURN, Vector3.ZERO, false, 0.01)
	for i in 20:
		box(_by(-LONG * 0.5 + 0.1 + i * (LONG - 0.2) / 19.0, TALL + 0.2, 0), Vector3(0.07, 0.12, DEEP + 0.8), _steel, TURN, Vector3.ZERO, false, 0.01)
	for i in 7:
		box(_by(0, TALL + 0.32, -DEEP * 0.5 + i * DEEP / 6.0), Vector3(LONG + 0.4, 0.05, 0.05), _steel, TURN, Vector3.ZERO, false, 0.01)
	unseen(_by(0, TALL + 0.05, 0), Vector3(LONG + 0.4, 0.4, DEEP + 0.6), TURN) # What grows on it carries people.
	# Wisteria: thick on top, hanging over the edges, a stem up some of the pillars.
	var list := []
	var tints := []
	var turn := Basis(Vector3.UP, deg_to_rad(TURN))
	for i in 150:
		var x := rng.randf_range(-LONG * 0.5, LONG * 0.5)
		var z := rng.randf_range(-DEEP * 0.5 - 0.3, DEEP * 0.5 + 0.3)
		if rng.randf() < 0.16 and absf(z) < 2.0:
			continue
		list.append(Transform3D(turn * Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(rng.randf_range(0.7, 1.15), rng.randf_range(0.2, 0.34), rng.randf_range(0.7, 1.1))), _by(x, TALL + 0.42, z)))
	for i in 74:
		var end := i % 7 == 0
		var side := -1.0 if i % 2 else 1.0
		var pos := _by(side * (LONG * 0.5 + 0.2), TALL + rng.randf_range(-0.25, 0.25), rng.randf_range(-3, 3)) if end else _by(rng.randf_range(-LONG * 0.5, LONG * 0.5), TALL + rng.randf_range(-0.35, 0.3), side * (DEEP * 0.5 + 0.35))
		list.append(Transform3D(turn * Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(0.42, rng.randf_range(0.35, 0.75), 0.42)), pos))
	for i in list.size():
		tints.append(Color(0.8, 1.0, 0.55).lerp(Color(1.2, 1.3, 0.7), rng.randf()))
	_scatter(_ball_of_leaves(260, 0.07, 0.13, 9), _ball_of_leaves(70, 0.17, 0.3, 10), shader("leaves", {"tint": Color(0.31, 0.44, 0.17), "tint2": Color(0.52, 0.64, 0.28), "sway": 0.03, "thin_from": 1.5, "thin_to": 4.0}), list, tints)
	var bark := mat("Wood095", Color("5d5044"), 0.8)
	for c: Array in [[-4.3, 1.0], [0.0, -1.0], [4.3, 1.0], [8.6, -1.0]]:
		var a := _by(c[0] + 0.62, 0.0, c[1] * 2.45)
		var b := _by(c[0] + 0.5, 1.5, c[1] * 2.3)
		bar(a, b, 0.07, bark)
		bar(b, _by(c[0] + 0.9, TALL + 0.3, c[1] * 2.1), 0.055, bark)
	# Low stone walls to sit on, along the south side and round the corner in a curve.
	for x: float in [-4.6, 4.6]:
		_bench(_by(x, 0, 3.95), 6.2, TURN)
	for i in 5:
		var a := deg_to_rad(-80.0 + i * 24.0)
		_bench(_by(9.4 + cos(a) * 2.9, 0, 0.7 + sin(a) * 3.1), 1.45, TURN - rad_to_deg(a) + 90.0)
	loose("bin", _by(-4.3, 0.05, 1.5), 20)
	loose("bin", _by(0.2, 0.05, 1.5), -35)
	loose("bin", _by(4.2, 0.05, -1.5), 60)
	loose("bin", _by(-9.7, 0.05, -2.3), 10)


## A low wall of dark stone with a lighter top.
func _bench(pos: Vector3, long: float, yaw: float) -> void:
	box(pos, Vector3(long, 0.36, 0.42), mat("Concrete048", Color("6e6c66"), 1.7), yaw, Vector3.ZERO, true, 0.02)
	box(pos + Vector3.UP * 0.36, Vector3(long + 0.06, 0.1, 0.52), _stone, yaw, Vector3.ZERO, true, 0.025)


## North of the pergola: a square of trodden earth, with a low wall round one tree in it.
func _court() -> void:
	for w: Array in [[0.0, -2.6, 7.4, 0.0], [0.0, 2.6, 7.4, 0.0], [-3.7, 0.0, 4.9, 90.0], [3.7, 0.9, 3.1, 90.0]]:
		_bench(_by(w[0], 0.0, w[1], Vector2(70.4, -47.3)), w[2], TURN + w[3])
	var p := _by(-0.7, 0, -0.3, Vector2(70.4, -47.3))
	tree(p, 5.6, Color(0.10, 0.18, 0.04), Color(0.24, 0.36, 0.09))
	_bench(_by(-9.2, 0, -10.4), 4.2, TURN + 90)


## The sunken square at the crossing: dark slabs, a light round stage, a light strip.
func _plaza() -> void:
	var y: float = _d.level.plaza
	var dark := mat("PavingStones151", Color("87776c"), 2.8)
	box(Vector3(79.5, y - 0.6, 40), Vector3(17.6, 0.65, 17.6), dark, 7.5, Vector3.ZERO, true, 0.02)
	cyl(Vector3(79, y, 42), 4.3, 0.22, _concrete, 4.3, true, 56)
	cyl(Vector3(79, y, 42), 4.5, 0.12, _stone, 4.5, true, 56)
	var turn := Basis(Vector3.UP, deg_to_rad(7.5))
	box(Vector3(79.5, y - 0.5, 40) + turn * Vector3(6.4, 0, 0), Vector3(1.5, 0.57, 17.4), _concrete, 7.5, Vector3.ZERO, true, 0.01)
	for w: Array in [[-4.6, -8.9, 7.0, 0.0], [4.6, -8.9, 6.0, 0.0], [-8.9, -2.4, 11.0, 90.0]]:
		_bench(Vector3(79.5, y + 0.02, 40) + turn * Vector3(w[0], 0, w[1]), w[2], 7.5 + w[3])


# --- Small things ----------------------------------------------------------------------------------------------------

## Little shelters all over the park: four posts, a white frame with slats, a bench. The largest has a pointed white roof.
func _shelters() -> void:
	var wood := mat("Planks040", Color("9a7a58"), 1.4)
	for s: Array in _d.shelters:
		_shelter(Vector2(s[0], s[1]), Vector2(s[2], s[3]), s[4], wood)
	_shelter(Vector2(59.6, -35.9), Vector2(3.2, 3.2), 8.0, wood)
	# The gazebo at the south-western way in.
	var p := on(-44.8, 57.6)
	var y: float = _d.level.gazebo_yard
	p.y = y
	box(p - Vector3.UP * 0.4, Vector3(6.4, 0.5, 6.0), _concrete, 7, Vector3.ZERO, true, 0.03)
	var turn := Basis(Vector3.UP, deg_to_rad(7.0))
	for x: float in [-2.0, 2.0]:
		for z: float in [-1.9, 1.9]:
			box(p + turn * Vector3(x, 0, z), Vector3(0.26, 2.7, 0.26), _white, 7, Vector3.ZERO, true, 0.02)
	box(p + Vector3.UP * 2.6, Vector3(5.2, 0.18, 4.7), _white, 7, Vector3.ZERO, true, 0.03)
	var roof := CylinderMesh.new()
	roof.bottom_radius = 3.6
	roof.top_radius = 0.12
	roof.height = 1.5
	roof.radial_segments = 4
	roof.rings = 1
	var hat := _place(roof, p + Vector3.UP * 3.5, Vector3(0, 52, 0), _white, roof.create_convex_shape())
	hat.name = "Hat"
	box(p + Vector3.UP * 0.1, Vector3(1.7, 0.66, 0.8), wood, 7, Vector3.ZERO, true, 0.03)
	for z: float in [-1.25, 1.25]:
		_seat(p + turn * Vector3(0, 0.1, z), 7.0, wood, 2.0, false)


func _shelter(mid: Vector2, s: Vector2, yaw: float, wood: Material) -> void:
	var p := on(mid.x, mid.y)
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var low := p.y
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var c := p + turn * Vector3(x * (s.x * 0.5 - 0.2), 0, z * (s.y * 0.5 - 0.2))
			low = minf(low, h(c.x, c.z))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var c := p + turn * Vector3(x * (s.x * 0.5 - 0.2), 0, z * (s.y * 0.5 - 0.2))
			c.y = low - 0.2
			box(c, Vector3(0.14, p.y + 2.6 - c.y, 0.14), _white, yaw, Vector3.ZERO, true, 0.01)
	var top := p + Vector3.UP * 2.5
	for z: float in [-1.0, 1.0]:
		box(top + turn * Vector3(0, 0, z * (s.y * 0.5 - 0.1)), Vector3(s.x, 0.2, 0.2), _white, yaw, Vector3.ZERO, false, 0.01)
		box(top + turn * Vector3(z * (s.x * 0.5 - 0.1), 0, 0), Vector3(0.2, 0.2, s.y), _white, yaw, Vector3.ZERO, false, 0.01)
	var n := int(s.x / 0.3)
	for i in n:
		box(top + turn * Vector3((i + 0.5 - n * 0.5) * 0.3, 0.06, 0), Vector3(0.09, 0.12, s.y - 0.2), wood, yaw, Vector3.ZERO, false, 0.01)
	unseen(top, Vector3(s.x, 0.2, s.y), yaw)
	_seat(p + turn * Vector3(0, 0, -s.y * 0.25), yaw, wood)


func _furniture() -> void:
	var wood := mat("Planks040", Color("9a7a58"), 1.4)
	for b: Array in [[10, -10.6, 160], [32, 8.6, 135], [-42.4, -14, 270], [-43.0, 4, 270], [41.6, 31, 270], [-9, 25.6, 0], [69.4, -10, 90], [61, 15.4, 120], [5, -46.6, 0], [24, -49.4, 8]]:
		_seat(on(b[0], b[1], 0.02), b[2], wood)
	# Lamps along the paths, off by day.
	var pole := paint(Color("4a4f4c"), 0.5, 0.5)
	for l: Array in [[13.8, -4.0], [42.2, 11.4], [-49.2, -18], [-43.8, 14.2], [-6, 31.2], [75.6, -6.6], [40.6, 28], [8.4, 32], [57.4, 18.4], [-26, -48.6], [62, -30.6], [66.5, 28], [-22, 52]]:
		var p := on(l[0], l[1])
		cyl(p - Vector3.UP * 0.2, 0.07, 4.2, pole, 0.05, true, 10)
		cyl(p + Vector3.UP * 3.9, 0.16, 0.42, paint(Color("eceae0"), 0.3), 0.2, false, 16)
		cyl(p + Vector3.UP * 4.32, 0.3, 0.1, pole, 0.05, false, 16)
	# A drinking fountain by the field, and the park's sign at the crossing.
	var d := on(56.8, -23.5)
	cyl(d, 0.2, 0.85, _stone, 0.17, true, 16)
	cyl(d + Vector3.UP * 0.85, 0.28, 0.1, _stone, 0.32, true, 20)
	bar(d + Vector3.UP * 0.95, d + Vector3(0.05, 1.1, 0), 0.025, paint(Color("c9ccce"), 0.2, 1.0))
	var s := on(90.4, 45.0)
	box(s - Vector3.UP * 0.2, Vector3(3.6, 1.35, 0.5), _stone, 45, Vector3.ZERO, true, 0.06)
	for f: float in [45.0, 225.0]:
		var out := Basis(Vector3.UP, deg_to_rad(f)) * Vector3(0, 0, 0.27)
		for t: Array in [["向洋西公園", 0.72, 110, 0.0042], ["KŌYŌ NISHI PARK", 0.3, 52, 0.0042]]:
			var l := Label3D.new()
			l.text = t[0]
			l.font_size = t[2]
			l.pixel_size = t[3]
			l.modulate = Color("2c2a28")
			l.outline_size = 0
			l.shaded = true
			l.double_sided = false
			add_child(l)
			l.position = s + out + Vector3.UP * t[1]
			l.rotation_degrees.y = f


## A green watering can on the wet gravel path at the edge of the field.
func _watering() -> void:
	var p := on(18.4, -4.9)
	var wet := StandardMaterial3D.new()
	wet.vertex_color_use_as_albedo = true
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.05
	wet.metallic_specular = 0.7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: Array in [[0.15, 0.1, 0.8, 0.5], [1.25, -0.2, 0.2, 0.12], [-0.95, 0.3, 0.17, 0.1], [0.5, 0.86, 0.24, 0.1], [1.5, 0.35, 0.09, 0.06], [-0.6, -0.5, 0.12, 0.08]]: # x, z, half length, half width.
		var ring := []
		for k in 28:
			var a := TAU * k / 28.0
			var far := 1.0 + 0.22 * sin(a * 3.0 + b[0] * 9.0) + 0.12 * sin(a * 5.0 + b[1] * 7.0) + 0.06 * sin(a * 9.0)
			ring.append(Vector2(cos(a) * b[2], sin(a) * b[3]) * far)
		for k in 28:
			var u: Vector2 = ring[k]
			var v: Vector2 = ring[(k + 1) % 28]
			for q: Array in [[Vector2.ZERO, 0.8], [u * 0.86, 0.8], [v * 0.86, 0.8], [u * 0.86, 0.8], [u, 0.0], [v, 0.0], [u * 0.86, 0.8], [v, 0.0], [v * 0.86, 0.8]]:
				st.set_color(Color(0.10, 0.085, 0.07, q[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(on(p.x + b[0] + q[0].x, p.z + b[1] + q[0].y, 0.015))
	wet.cull_mode = BaseMaterial3D.CULL_DISABLED
	(_place(st.commit(), Vector3.ZERO, Vector3.ZERO, wet, null).get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var green := paint(Color("2fc862"), 0.35)
	var o := p + Vector3(-0.1, 0.01, -0.12)
	cyl(o, 0.13, 0.22, green, 0.115, false, 20)
	cyl(o + Vector3.UP * 0.22, 0.115, 0.03, green, 0.07, false, 20)
	bar(o + Vector3(0.1, 0.06, 0), o + Vector3(0.34, 0.27, 0), 0.02, green)
	bar(o + Vector3(0.33, 0.26, 0), o + Vector3(0.38, 0.31, 0), 0.045, green)
	for i in 6:
		var a := deg_to_rad(-60.0 + i * 40.0)
		var b := deg_to_rad(-60.0 + (i + 1) * 40.0)
		bar(o + Vector3(-0.1 - cos(a) * 0.1, 0.17 + sin(a) * 0.11, 0), o + Vector3(-0.1 - cos(b) * 0.1, 0.17 + sin(b) * 0.11, 0), 0.014, green)


# --- Round the park --------------------------------------------------------------------------------------------------

## Markings, crossings and signals; the railing at the park's edge.
func _street() -> void:
	var stripes := []
	var line := BoxMesh.new()
	line.size = Vector3(1, 0.02, 1)
	for r: Array in _d.roads:
		var wide: float = r[-1]
		for i in r.size() - 2:
			var a := Vector2(r[i][0], r[i][1])
			var b := Vector2(r[i + 1][0], r[i + 1][1])
			var d := (b - a).normalized()
			var side := Vector2(-d.y, d.x)
			var yaw := rad_to_deg(-d.angle())
			for k in int(a.distance_to(b) / 5.0):
				var p := a + d * (k * 5.0 + 2.5)
				if absf(p.x) > 215 or absf(p.y) > 205 or (absf(p.x - 121) < 20 and absf(p.y - 54) < 14):
					continue
				stripes.append(at(on(p.x, p.y, 0.05), yaw, Vector3(3.0, 1, 0.14)))
				for s: float in [-1.0, 1.0]:
					var q := p + side * s * (wide * 0.5 - 0.4)
					stripes.append(at(on(q.x, q.y, 0.05), yaw, Vector3(5.0, 1, 0.13)))
	# The crossing at the south-eastern corner: walkways over both roads.
	for w: Array in [[Vector2(106.0, 49.4), Vector2(107.8, 62.4)], [Vector2(113.6, 44.0), Vector2(129.0, 42.0)]]:
		var a: Vector2 = w[0]
		var b: Vector2 = w[1]
		var d := (b - a).normalized()
		for k in int(a.distance_to(b) / 0.95):
			var p := a + d * k * 0.95
			stripes.append(at(on(p.x, p.y, 0.05), rad_to_deg(-d.angle()), Vector3(0.45, 1, 3.4)))
	many(line, paint(Color("d8d6ce"), 0.8), stripes, [], false)
	var grey_ := paint(Color("a8adb0"), 0.5, 0.4)
	for l: Array in [[107.0, 46.4, 250.0], [131.0, 60.0, 70.0], [109.6, 64.8, 340.0], [129.4, 43.0, 160.0]]:
		var p := on(l[0], l[1])
		var d := Basis(Vector3.UP, deg_to_rad(l[2])) * Vector3(0, 0, 1)
		cyl(p, 0.11, 6.4, grey_, 0.08, false, 10)
		bar(p + Vector3.UP * 5.9, p + Vector3.UP * 6.1 + d * 4.2, 0.05, grey_)
		box(p + Vector3.UP * 5.75 + d * 3.8, Vector3(1.25, 0.42, 0.2), paint(Color("e3e4e0"), 0.5), l[2] + 90.0, Vector3.ZERO, false, 0.05)
	# A low iron railing just inside, open where paths lead out.
	var gates := [Vector2(-73, -54), Vector2(-46, -56.5), Vector2(35, -63), Vector2(0, -60), Vector2(105, 32), Vector2(72, 51), Vector2(38.4, 55), Vector2(-42, 65.6), Vector2(102, 45), Vector2(88, 49)]
	var iron := paint(Color("4c4a3c"), 0.55, 0.5)
	var posts := []
	var rails := []
	for i in EDGE.size():
		var a := EDGE[i]
		var b := EDGE[(i + 1) % EDGE.size()]
		var d := (b - a).normalized()
		var in_ := Vector2(-d.y, d.x) * 0.9
		var n := int(a.distance_to(b) / 2.0)
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n) + in_
			if gates.any(func(g: Vector2) -> bool: return g.distance_to(p) < 3.6):
				continue
			var long := a.distance_to(b) / n
			var pa := p - d * long * 0.5
			var pb := p + d * long * 0.5
			posts.append(at(on(pa.x, pa.y, 0.45), 0, Vector3(0.06, 1.15, 0.06)))
			for y: float in [0.3, 0.95]:
				var va := on(pa.x, pa.y, y)
				var vb := on(pb.x, pb.y, y)
				rails.append(Transform3D(Basis.looking_at(vb - va).scaled_local(Vector3(0.045, 0.045, va.distance_to(vb))), (va + vb) * 0.5))
			for j in range(1, 13):
				var q := pa.lerp(pb, j / 13.0)
				posts.append(at(on(q.x, q.y, 0.62), 0, Vector3(0.022, 0.66, 0.022)))
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	many(unit, iron, posts, [], false)
	many(unit, iron, rails)


## Everything the map shows round the park, up to where it fades. Heights of the blocks as far as they are known.
func _houses() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var walls := {"flats": [Color("cdbfae"), Color("d8d2c6"), Color("b9a08e")], "house": [Color("cfc8ba"), Color("b8ab98"), Color("dcd9d0")], "school": [Color("cfc9bb"), Color("c7beac"), Color("d4cfc2")], "mart": [Color("d5d6d4"), Color("d5d6d4"), Color("d5d6d4")], "low": [Color("c2beb4"), Color("a8a49b"), Color("cbbfae")]}
	var kinds := {"flats": 0.0, "house": 0.25, "school": 0.5, "mart": 0.75, "low": 0.75}
	var each := {"flats": 2.95, "house": 2.8, "school": 3.5, "mart": 4.2, "low": 3.6}
	for b: Dictionary in _d.buildings:
		var line := PackedVector2Array()
		var mid := Vector2.ZERO
		for p: Array in b.line:
			line.append(Vector2(p[0], p[1]))
			mid += line[-1]
		mid /= line.size()
		var foot := INF
		for p in line:
			foot = minf(foot, h(p.x, p.y))
		foot -= 0.3
		var tall: float = b.floors * each[b.kind] + 0.9
		var c: Color = walls[b.kind][int(b.tone * 2.999)]
		c = c.darkened(0.08 * fposmod(b.tone * 7.0, 1.0)).srgb_to_linear()
		c.a = kinds[b.kind]
		var roof := (Color("5d6064") if b.kind == "house" else Color("9a9890")).darkened(0.2 * fposmod(b.tone * 13.0, 1.0)).srgb_to_linear()
		roof.a = 1.0
		for i in line.size():
			_quad(st, [Vector3(line[i].x, foot, line[i].y), Vector3(line[(i + 1) % line.size()].x, foot, line[(i + 1) % line.size()].y)], tall, c)
		var y := foot + tall
		if b.kind == "house":
			# Hipped roof: the outline pushed out for the eaves, then drawn in and up.
			var eaves := Geometry2D.offset_polygon(line, 0.6)
			var ridge := Geometry2D.offset_polygon(line, -2.6)
			var from: PackedVector2Array = eaves[0] if not eaves.is_empty() else line
			for i in from.size():
				var p := from[i]
				var q := from[(i + 1) % from.size()]
				var goal := func(v: Vector2) -> Vector2:
					if ridge.is_empty():
						return mid
					var best := INF
					var got := mid
					for r: PackedVector2Array in ridge:
						for n in r.size():
							var o := Geometry2D.get_closest_point_to_segment(v, r[n], r[(n + 1) % r.size()])
							if o.distance_to(v) < best:
								best = o.distance_to(v)
								got = o
					return got
				var g: Vector2 = goal.call(p)
				var e: Vector2 = goal.call(q)
				var four := [Vector3(p.x, y - 0.2, p.y), Vector3(q.x, y - 0.2, q.y), Vector3(e.x, y + 1.7, e.y), Vector3(g.x, y + 1.7, g.y)]
				_face(st, four, roof, 3.3)
			for r: PackedVector2Array in ridge:
				_flat(st, r, y + 1.7, roof)
		else:
			_flat(st, line, y - 0.7, roof)
			if b.kind == "flats" and b.floors > 6: # Lift houses on top.
				for i in 4:
					var o := [Vector2(-3, -2.5), Vector2(3, -2.5), Vector2(3, 2.5), Vector2(-3, 2.5)]
					var plain := Color(c, 0.75)
					_quad(st, [Vector3(mid.x + o[i].x, y - 0.7, mid.y + o[i].y), Vector3(mid.x + o[(i + 1) % 4].x, y - 0.7, mid.y + o[(i + 1) % 4].y)], 4.0, plain)
				_flat(st, PackedVector2Array([mid + Vector2(-3, -2.5), mid + Vector2(3, -2.5), mid + Vector2(3, 2.5), mid + Vector2(-3, 2.5)]), y + 3.3, roof)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = shader("facade")
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.name = "Houses"
	add_child(n)


## The pink footbridge that rises along the northern edge and crosses the street.
func _bridge() -> void:
	var pink := paint(Color("d9b3a6"), 0.7)
	var deck := mat("Concrete047A", Color("c9a398"), 2.4)
	var way := [Vector3(36, 0.1, -65.4), Vector3(60, 1.7, -68.7), Vector3(86.6, 3.3, -72.3), Vector3(85.6, 3.3, -79.2), Vector3(116.3, 3.4, -81.9), Vector3(115.1, 3.4, -92.8), Vector3(158.8, 3.4, -98.8)]
	for i in way.size() - 1:
		var a: Vector3 = way[i]
		var b: Vector3 = way[i + 1]
		var yaw := rad_to_deg(atan2(-(b.z - a.z), b.x - a.x))
		var tilt := rad_to_deg(asin((b.y - a.y) / a.distance_to(b)))
		var turn := Basis.from_euler(Vector3(0, deg_to_rad(yaw), deg_to_rad(tilt)))
		var mid := (a + b) * 0.5
		var long := a.distance_to(b) + 1.6
		box(mid - Vector3.UP * 0.35, Vector3(long, 0.4, 3.4), deck, yaw, Vector3(0, 0, tilt), false, 0.02)
		for s: float in [-1.0, 1.0]:
			box(mid + turn * Vector3(0, 0.05, s * 1.65), Vector3(long, 1.1, 0.14), pink, yaw, Vector3(0, 0, tilt), false, 0.02)
		for k in maxi(int(long / 13.0), 1):
			var p := a.lerp(b, (k + 0.5) / maxi(int(long / 13.0), 1))
			var foot := h(p.x, p.z) - 0.3
			if p.y - foot > 1.4 and not (p.x > 90 and p.x < 112):
				box(Vector3(p.x, foot, p.z), Vector3(0.8, p.y - foot - 0.3, 0.8), deck, yaw, Vector3.ZERO, false, 0.04)
