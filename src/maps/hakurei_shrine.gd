extends RealPlace
## The Hakurei Shrine of Touhou Project on its hill at the eastern edge of Gensokyo, in cherry blossom time. The plan follows the bird's-eye
## views in the comics (the long stair, the gate at its top, the straight paved way, the hall on stilts with a veranda), the building the
## backgrounds of the fighting games: tile roof with a gable and a wave over the porch, rope, offering box, two stone lanterns, the storehouse
## on posts to its left. Behind it lie the pond of the old turtle and the hot spring, in the wood the white storehouse and the fairies' great
## oak. Bots' paths are in paths.res (memekit_paths.tscn -- --hakurei).

const FOLDER := "res://assets/maps/hakurei_shrine/"
## Clockwise from the north-west; the stair goes down to the south (+z).
const EDGE: Array[Vector2] = [Vector2(-30, -54), Vector2(30, -54), Vector2(34, -10), Vector2(34, 20), Vector2(12, 58), Vector2(-12, 58), Vector2(-34, 20), Vector2(-34, -10)]
const NEAR_LAND := Rect2(-100, -110, 200, 212)
const FL := 1.0 ## The floor of the hall.
const MID := Vector3(0, 0, -12) ## Its middle.
const TOP := 27.0 ## Where the stair begins (z),
const END := 49.0 ## where it ends,
const DOWN := 10.0 ## and how deep that is.
const POND := Vector3(3, -0.25, -37)
const SPRING := Vector3(-17, -0.12, -35)
const OAK := Vector2(18.5, -45)
const LAKE := Vector2(-135, 450)
const VILLAGE := Vector2(110, 330)
const EVERY := 16.0 ## Of the geyser.

var _noise := FastNoiseLite.new()
var _dark: Material
var _wood: Material
var _floor: Material
var _white: Material
var _granite: Material
var _tiles: Material
var _rope: Material
var _paper: Material
var _red: Material
var _bark: Material
var _jet: GPUParticles3D
var _mark: MeshInstance3D
var _blossoms := [] ## Cherry trees: x, z, height.


func build() -> void:
	title = "Hakurei Shrine"
	info = "Cherry blossoms at the edge of Gensokyo. Donations welcome. Mind the hot spring."
	size = 40.0
	kill_y = -22.0
	folder = FOLDER
	paths = FOLDER + "paths.res"
	edge = EDGE
	lid = 26.0
	foot = -14.0
	stage = Rect2(edge[0], Vector2.ZERO)
	for p in edge:
		stage = stage.expand(p)
	stage = stage.grow(12.0)
	_noise.seed = 9
	_noise.frequency = 0.02
	orbit = Vector3(15, 7.5, 21)
	_dark = mat("Wood095", Color("54493f"), 1.4, {"roughness": 0.85})
	_wood = mat("Planks040", Color("857262"), 1.8)
	_floor = mat("Planks040", Color(1.0, 0.86, 0.70), 2.6, {"normal_scale": 0.35, "metallic_specular": 0.25})
	_white = paint(Color("e6e1d4"), 0.95)
	_granite = mat("Concrete047A", Color(1.15, 1.2, 1.25), 1.5)
	_steel = paint(Color("33302c"), 0.6, 0.3)
	_stone = _granite
	_tiles = shader("kawara", {})
	_rope = paint(Color("cbb37c"), 0.95)
	_paper = paint(Color("f8f6f0"), 0.9)
	_red = mat("Wood095", Color("d8432c"), 1.8, {"roughness": 0.55})
	_bark = mat("Ground103", Color("8d7b6c"), 0.7)
	_light()
	_land()
	middle = Vector3(0, 0.1, -0.4)
	roams = true
	spawns = [Vector3(-0.9, 0.1, 9.6), Vector3(7.9, 0.1, -31.1), Vector3(-7.4, 0, 25.7), Vector3(20.4, 0.2, 5.4), Vector3(-8.1, 0.2, -36.1), Vector3(-17.6, 0.1, 15), Vector3(-18, 0.3, -0.2),
		Vector3(-18.8, -0.2, -25.5), Vector3(20.4, 0.1, -11.3), Vector3(7.9, 0.2, -45.3), Vector3(23.5, 0.4, 20.1), Vector3(2.1, 1.1, -18.3), Vector3(21, -0.2, -25.5), Vector3(8.7, 0.1, -2.7),
		Vector3(25.7, -0.1, -39.6), Vector3(4, -7.3, 43.3), Vector3(-8, 0.1, -50.8), Vector3(-10.1, -4.5, 37.1)]
	looks = [0, -165, -15, 105, -165, -45, -90, -120, 150, 165, 45, 75, 135, 135, 150, 90, -165, -105]
	for p: Vector2 in [Vector2(0, 13), Vector2(-9, -28), Vector2(0, 53)]:
		drink_spots.append(on(p.x, p.y, 0.1))
	drink_spots.append(_b(0, 0.1, 3.4))
	for p: Vector2 in [Vector2(0, 10), Vector2(-14, 9), Vector2(8, -30), Vector2(0, 53)]:
		king_spots.append(on(p.x, p.y, 0.1))
	_hall()
	_hall_roof()
	_front()
	_inside()
	_approach()
	_gate(Vector3(0, 0, 25), 1.0)
	_stores()
	_little_shrine()
	_pond()
	_spring()
	_oak()
	_plum()
	_party()
	_plants()
	_beyond()
	_close()
	pack()


# --- Light -----------------------------------------------------------------------------------------------------------

func _light() -> void:
	heavens(Color("2f74c4"), Color("7db4e4"), Color("dcebf2"), {"stars": 0.0, "clouds": 0.62, "cloud_color": Color.WHITE, "moon_size": 0.0, "moon_glow": 0.0},
		{"volumetric_fog_enabled": false, "tonemap_exposure": 0.92, "ssao_radius": 1.6, "ssao_intensity": 2.0, "glow_intensity": 0.3})
	ambient(Color("ccd9ea"), 0.85)
	env.fog_enabled = true
	env.fog_light_color = Color("c4dcec")
	env.fog_density = 0.0011
	env.fog_sky_affect = 0.0
	sun(-48, 38, Color("fff0d6"), 1.35, 1.2)


# --- The ground ------------------------------------------------------------------------------------------------------

static func _away(x: float, over: float) -> float:
	return 1.0 - exp(-maxf(x, 0.0) / over)


## How the land lies, near and far.
func _lie(x: float, z: float) -> float:
	var calm := smoothstep(12.0, 17.0, maxf(absf(x), absf(z + 12.0) - 1.0)) * smoothstep(3.5, 9.0, absf(x) + maxf(-z - 24.0, 0.0)) * smoothstep(9.0, 14.0, Vector2(x - POND.x, (z - POND.z) * 1.4).length()) * smoothstep(5.0, 9.0, Vector2(x - SPRING.x, z - SPRING.z).length())
	var y := _noise.get_noise_2d(x * 2.2, z * 2.2) * 0.7 * calm
	y -= DOWN * clampf((z - TOP) / (END - TOP), 0.0, 1.0)
	y -= 21.0 * smoothstep(58.0, 150.0, z)
	var south := smoothstep(100.0, 5.0, z)
	y += 26.0 * _away(absf(x) - 36.0, 60.0) * south
	y += 70.0 * _away(-z - 58.0, 110.0)
	# Hills farther off, flat in the valley.
	var far := Vector2(x, z).length()
	var valley := smoothstep(0.62, 0.86, Vector2(x, z).normalized().dot(Vector2.DOWN))
	y += smoothstep(60.0, 260.0, far) * (_noise.get_noise_2d(x * 0.35, z * 0.35) + 0.25) * lerpf(48.0, 7.0, valley)
	y += smoothstep(480.0, 760.0, far) * (110.0 + 190.0 * _noise.get_noise_2d(x * 0.3 + 70.0, z * 0.3) - 60.0 * absf(_noise.get_noise_2d(x * 0.8, z * 0.8)))
	# The mountain of the youkai.
	var peak := Vector2(x + 300.0, z - 760.0).length()
	y += 250.0 * pow(maxf(1.0 - peak / 330.0, 0.0), 1.5) * (1.0 + 0.25 * _noise.get_noise_2d(x * 1.3, z * 1.3))
	for flat: Array in [[LAKE, 110.0, -33.0], [VILLAGE, 62.0, -28.0]]:
		y = lerpf(flat[2], y, smoothstep(flat[1] * 0.6, flat[1] * 1.3, (flat[0] as Vector2).distance_to(Vector2(x, z))))
	# The pond and the hot spring.
	y -= 0.95 * smoothstep(1.12, 0.82, Vector2((x - POND.x) / 8.5, (z - POND.z) / 5.4).length())
	y -= 0.75 * smoothstep(4.4, 3.2, Vector2(x - SPRING.x, z - SPRING.z).length())
	return y


## Bare earth, 0 to 1.
func _worn(p: Vector2) -> float:
	var out := 0.0
	for way: Array in [[Vector2(-3, 0), Vector2(-15, -9), 2.4], [Vector2(-15, -9), Vector2(-15, -28), 1.4], [Vector2(3, -3), Vector2(12.5, -8), 1.3], [Vector2(12.5, -8), Vector2(12, -24), 1.2], [Vector2(12, -24), Vector2(18, -41), 1.2],
			[Vector2(12, -24), Vector2(-15, -28), 1.2], [Vector2(-15, -28), Vector2(-24, -43), 1.1], [Vector2(12, -20), Vector2(22, -18), 1.0], [Vector2(0, 49), Vector2(0, 53), 4.4], [Vector2(0, 53), Vector2(9, 72), 1.5]]:
		out = maxf(out, smoothstep(way[2] * 1.9, way[2] * 0.7, Geometry2D.get_closest_point_to_segment(p, way[0], way[1]).distance_to(p)))
	out = maxf(out, smoothstep(2.2, 0.6, Vector2(maxf(absf(p.x) - 9.4, 0.0), maxf(absf(p.y + 12.0) - 8.4, 0.0)).length()))
	return maxf(out, smoothstep(7.5, 5.0, p.distance_to(OAK)) * 0.8)


func _land() -> void:
	_step = 1.0
	_corner = NEAR_LAND.position
	_nx = int(NEAR_LAND.size.x) + 1
	_heights.resize(_nx * (int(NEAR_LAND.size.y) + 1))
	for i in _heights.size():
		_heights[i] = _lie(_corner.x + i % _nx, _corner.y + i / _nx)
	const PX := 2 # To the metre.
	var img := Image.create(80 * PX, 134 * PX, false, Image.FORMAT_RGBA8)
	for k in img.get_height():
		for i in img.get_width():
			img.set_pixel(i, k, Color(_worn(Vector2(-40 + (i + 0.5) / PX, -60 + (k + 0.5) / PX)), 0, 0, 1))
	_d = {"trees": [], "picture": [-40, -60, 40, 74]}
	_wood_list()
	_ground({"grass": "Grass005", "earth": "Ground103", "gravel": "Gravel043", "paving": "Concrete048", "asphalt": "Asphalt033"},
		{"lush": 0.85, "earth_tint": Vector3(0.40, 0.33, 0.23), "where": ImageTexture.create_from_image(img)})


## Which trees stand where: _d.trees (x, z, height, kind: 0 leaves, 1 cedar) and _blossoms.
func _wood_list() -> void:
	_blossoms = [[-9.6, 3.5, 10.5], [9.8, 2.6, 11.0], [-8.4, 17.5, 8.6], [8.6, 18.5, 9.0], [-15.5, 10.5, 9.0], [16, 9.5, 8.4], [-7.4, 31, 8.2], [7.6, 33, 8.6], [-8, 42, 8.4], [8.4, 44, 8.0], [-21, -2.5, 8.0], [21.5, -4, 9.0],
		[13.5, -36.5, 8.0], [-7.5, -43.5, 8.4], [-26, 17, 8.8], [26, 18, 8.6], [-16, 27, 8.0], [17, 29, 8.4]]
	_d.trees = [[-22.5, 5.5, 13.0, 0], [23.5, 4.5, 12.5, 0], [-28.5, -13, 14.0, 0], [28, -8, 13.5, 0], [-27, -31, 14.5, 1], [27.5, -31, 14.0, 0], [7, -49, 13.5, 1], [-12, -49.5, 14.5, 1], [-2.5, -50, 13.0, 0], [28, -48, 14.0, 1], [-29, 6, 13.0, 0], [30, 8, 13.5, 0],
		[-17, 37, 11.5, 0], [17.5, 39.5, 11.5, 0], [-24, 28, 12.0, 0], [25, 27, 11.0, 0], [-10.5, 52, 10.5, 0], [11, 53, 10.5, 0], [20.5, -28, 12.0, 0], [-23, -24, 12.5, 0]]
	var hull := PackedVector2Array(EDGE)
	var reach: PackedVector2Array = Geometry2D.offset_polygon(hull, 34.0)[0]
	var own := RandomNumberGenerator.new()
	own.seed = 41
	for k in range(-88, 95, 5):
		for i in range(-70, 71, 5):
			var p := Vector2(i + own.randf_range(-1.9, 1.9), k + own.randf_range(-1.9, 1.9))
			if Geometry2D.is_point_in_polygon(p, hull) or not Geometry2D.is_point_in_polygon(p, reach) or (p.y > 40.0 and absf(p.x) < 13.0 + (p.y - 50.0) * 0.4):
				continue
			var to_edge := INF
			for n in EDGE.size():
				to_edge = minf(to_edge, Geometry2D.get_closest_point_to_segment(p, EDGE[n], EDGE[(n + 1) % EDGE.size()]).distance_to(p))
			if to_edge < 2.0:
				continue
			if own.randf() < (0.22 if to_edge < 14.0 else 0.06):
				_blossoms.append([p.x, p.y, own.randf_range(7.5, 10.0)])
			else:
				_d.trees.append([p.x, p.y, own.randf_range(11.0, 16.0) * (0.72 if p.y > 45.0 else 1.0), int(own.randf() < (0.4 if p.y < -30.0 else 0.2))])


# --- Plants ----------------------------------------------------------------------------------------------------------

func _trunk_shape(body: StaticBody3D, at_: Vector3, r: float, tall: float) -> void:
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = tall
	c.shape = s
	c.set_meta("looks", _bark)
	body.add_child(c)
	c.position = at_ + Vector3.UP * tall * 0.5


func _plants() -> void:
	var fine := _ball_of_leaves(380, 0.085, 0.15, 77)
	var coarse := _ball_of_leaves(110, 0.17, 0.30, 78)
	var hull := PackedVector2Array(EDGE)
	var stems := StaticBody3D.new()
	stems.name = "Stems"
	add_child(stems)
	var crowns := [[], []]
	var tints := [[], []]
	var trunks := []
	var barks := []
	var fallen := []
	for t: Array in _blossoms:
		var tall: float = t[2]
		var at_ := on(t[0], t[1])
		var inside := Geometry2D.is_point_in_polygon(Vector2(t[0], t[1]), hull)
		var yaw := rng.randf() * 360.0
		var spin := Basis(Vector3.UP, deg_to_rad(yaw))
		trunks.append(at(at_, yaw, Vector3(1.05, 0.9, 1.05) * tall))
		barks.append(Color(0.62, 0.50, 0.48))
		var pink := Color(1.0, 0.86, 0.90).lerp(Color(1.0, 1.0, 1.0), rng.randf())
		for i in (6 if inside else 3):
			var a := i * TAU / (6.0 if inside else 3.0) + 0.4
			var s := tall * rng.randf_range(0.2, 0.25)
			crowns[0].append(at(at_ + spin * Vector3(cos(a) * 0.3, rng.randf_range(0.5, 0.64), sin(a) * 0.3) * tall, yaw + i * 80.0, Vector3(s, s * 0.62, s)))
			tints[0].append(pink * rng.randf_range(0.9, 1.05))
		crowns[0].append(at(at_ + Vector3.UP * tall * 0.72, yaw, Vector3(0.3, 0.19, 0.3) * tall))
		tints[0].append(pink)
		if inside:
			_trunk_shape(stems, at_, 0.028 * tall, tall * 0.35)
			for i in 110:
				var a := rng.randf() * TAU
				var r := sqrt(rng.randf()) * tall * 0.62
				var p := Vector2(t[0] + cos(a) * r, t[1] + sin(a) * r)
				if absf(p.x) < 9.6 and absf(p.y + 12.0) < 8.8 or p.distance_to(Vector2(POND.x, POND.z)) < 9.0 or (absf(p.x) < 3.4 and p.y > TOP and p.y < END):
					continue
				fallen.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), on(p.x, p.y, 0.05)))
	for t: Array in _d.trees:
		var tall: float = t[2]
		var at_ := on(t[0], t[1])
		var inside := Geometry2D.is_point_in_polygon(Vector2(t[0], t[1]), hull)
		var yaw := rng.randf() * 360.0
		var spin := Basis(Vector3.UP, deg_to_rad(yaw))
		if t[3] == 1:
			var cedar := Color(0.50, 0.66, 0.52) * rng.randf_range(0.85, 1.05)
			trunks.append(at(at_, yaw, Vector3(0.7, 1.15, 0.7) * tall))
			barks.append(Color(0.95, 0.74, 0.62))
			for i in 7:
				var k := i / 6.0
				var s := tall * lerpf(0.2, 0.05, k)
				crowns[1].append(at(at_ + Vector3.UP * tall * lerpf(0.26, 1.16, k), yaw + i * 50.0, Vector3(s, tall * 0.13, s)))
				tints[1].append(cedar * lerpf(0.8, 1.1, k))
		else:
			var green := Color(0.62, 0.92, 0.52).lerp(Color(1.05, 1.1, 0.55), rng.randf()) * rng.randf_range(0.8, 1.1)
			trunks.append(at(at_, yaw, Vector3(0.9, 1.0, 0.9) * tall))
			barks.append(Color.WHITE * rng.randf_range(0.8, 1.05))
			for i in (5 if inside else 3):
				var a := i * TAU / (5.0 if inside else 3.0) + 0.4
				var s := tall * rng.randf_range(0.2, 0.26)
				crowns[1].append(at(at_ + spin * Vector3(cos(a) * 0.21, rng.randf_range(0.52, 0.7), sin(a) * 0.21) * tall, yaw + i * 80.0, Vector3(s, s * 0.8, s)))
				tints[1].append(green * rng.randf_range(0.88, 1.08))
			crowns[1].append(at(at_ + Vector3.UP * tall * 0.8, yaw, Vector3(0.24, 0.2, 0.24) * tall))
			tints[1].append(green)
		if inside:
			_trunk_shape(stems, at_, 0.026 * tall, tall * 0.4)
	_scatter(_ball_of_leaves(620, 0.05, 0.09, 79), _ball_of_leaves(210, 0.11, 0.19, 80), shader("leaves", {"tint": Color("f3a0b8"), "tint2": Color("ffdfe7"), "sway": 0.05, "thin_from": 3.5, "thin_to": 8.0}), crowns[0], tints[0])
	_scatter(fine, coarse, shader("leaves", {"tint": Color(0.24, 0.42, 0.15), "tint2": Color(0.42, 0.60, 0.24), "sway": 0.05, "thin_from": 3.5, "thin_to": 8.0}), crowns[1], tints[1])
	_scatter(_trunk(), null, mat("Ground103", Color("a59a8c"), 0.7), trunks, barks)
	var petal := PlaneMesh.new()
	petal.size = Vector2(0.075, 0.055)
	var pink := StandardMaterial3D.new()
	pink.albedo_color = Color("ffc9d6")
	pink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_scatter(petal, null, pink, fallen, fallen.map(func(_t: Transform3D) -> Color: return Color.WHITE))
	weather("petals", Vector3(0, 7, 6), Vector3(56, 10, 70), 420, Color("ffc4d2"))
	# Grass, and bushes at the foot of the wood.
	var tufts := []
	var tuft_tints := []
	for i in 26000:
		var p := Vector2(rng.randf_range(-34, 34), rng.randf_range(-54, 58))
		if not Geometry2D.is_point_in_polygon(p, hull) or (absf(p.x) < 3.3 and p.y > -5.0 and p.y < END) or _worn(p) > 0.35 or Vector2((p.x - POND.x) / 8.6, (p.y - POND.z) / 5.6).length() < 1.05 or p.distance_to(Vector2(SPRING.x, SPRING.z)) < 4.8:
			continue
		tufts.append(at(on(p.x, p.y, -0.01), rng.randf() * 360.0, Vector3(1.0, rng.randf_range(0.08, 0.2) * (1.8 if rng.randf() < 0.1 else 1.0), 1.0)))
		tuft_tints.append(Color(0.85, 1.05, 0.55).lerp(Color(1.2, 1.2, 0.6), rng.randf()))
	_scatter(_tuft(), null, shader("leaves", {"tint": Color(0.24, 0.37, 0.12), "tint2": Color(0.40, 0.52, 0.20), "blade": 1.0, "sway": 0.03}), tufts, tuft_tints)
	var bushes := []
	var bush_tints := []
	for n in EDGE.size():
		var a := EDGE[n]
		var b := EDGE[(n + 1) % EDGE.size()]
		for i in int(a.distance_to(b) / 1.7):
			var p := a.lerp(b, rng.randf()) * rng.randf_range(0.97, 1.08)
			if absf(p.x) < 6.0 and p.y > 40.0:
				continue
			var r := rng.randf_range(0.6, 1.3)
			bushes.append(at(on(p.x, p.y, r * 0.4), rng.randf() * 360.0, Vector3(r, r * 0.8, r)))
			bush_tints.append(Color(0.75, 1.0, 0.6).lerp(Color(1.1, 1.15, 0.6), rng.randf()))
	_scatter(_ball_of_leaves(360, 0.06, 0.11, 5), _ball_of_leaves(90, 0.15, 0.26, 6), shader("leaves", {"tint": Color(0.22, 0.38, 0.14), "tint2": Color(0.38, 0.55, 0.22), "sway": 0.03, "thin_from": 1.2, "thin_to": 3.0}), bushes, bush_tints)


# --- The hall --------------------------------------------------------------------------------------------------------

## A place in the hall: x to the right and z to the front of its middle, y above its floor.
func _b(x: float, y: float, z: float) -> Vector3:
	return MID + Vector3(x, FL + y, z)


## A stretch of wall between two places on the floor (x, z). what: plaster, lattice, shoji or open (only the beam above).
func _bay(p: Vector2, q: Vector2, what: String, from := 0.0) -> void:
	const HIGH := 3.6
	var mid := (p + q) * 0.5
	var long := p.distance_to(q)
	var yaw := rad_to_deg(-(q - p).angle())
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	box(_b(mid.x, 2.62, mid.y), Vector3(long, HIGH - 2.62, 0.14), _white, yaw, Vector3.ZERO, what == "open", 0.005)
	box(_b(mid.x, 2.5, mid.y), Vector3(long, 0.2, 0.24), _dark, yaw, Vector3.ZERO, false, 0.02)
	if what == "open":
		return
	unseen(_b(mid.x, from, mid.y), Vector3(long, HIGH - from, 0.16), yaw)
	box(_b(mid.x, from, mid.y), Vector3(long, 0.14 - from, 0.22), _dark, yaw, Vector3.ZERO, false, 0.02)
	var inner := long - 0.3
	match what:
		"plaster":
			box(_b(mid.x, 0.1, mid.y), Vector3(inner, 1.0, 0.1), _wood, yaw, Vector3.ZERO, false, 0.005)
			box(_b(mid.x, 1.08, mid.y), Vector3(long, 0.12, 0.2), _dark, yaw, Vector3.ZERO, false, 0.02)
			box(_b(mid.x, 1.18, mid.y), Vector3(inner, 1.36, 0.1), _white, yaw, Vector3.ZERO, false, 0.005)
		"lattice":
			box(_b(mid.x, 0.1, mid.y), Vector3(inner, 1.0, 0.08), mat("Planks040", Color("a27a56"), 1.2), yaw, Vector3.ZERO, false, 0.005)
			box(_b(mid.x, 1.08, mid.y), Vector3(long, 0.1, 0.18), _dark, yaw, Vector3.ZERO, false, 0.02)
			box(_b(mid.x, 1.18, mid.y), Vector3(inner, 1.36, 0.03), paint(Color("1d1713"), 0.9), yaw, Vector3.ZERO, false, 0.002)
			var list := []
			var n := int(inner / 0.13)
			for i in n + 1:
				list.append(Transform3D(turn.scaled_local(Vector3(0.035, 1.36, 0.09)), _b(mid.x, 1.86, mid.y) + turn * Vector3(lerpf(-inner, inner, float(i) / n) * 0.5, 0, 0)))
			for i in 11:
				list.append(Transform3D(turn.scaled_local(Vector3(inner, 0.035, 0.07)), _b(mid.x, 1.2 + i * 0.132, mid.y)))
			many(_unit(), _wood, list)
		"shoji":
			var n := maxi(int(round(long / 1.15)), 1)
			for i in n:
				var c := _b(mid.x, 0.12, mid.y) + turn * Vector3((i + 0.5) / n * long - long * 0.5, 0, 0.03 * (i % 2 * 2 - 1))
				window(c, Vector2(long / n, 2.4), yaw, _dark, paint(Color("f4f0e4"), 0.95), Vector2i(3, 6))


static var _one: BoxMesh

static func _unit() -> BoxMesh:
	if _one == null:
		_one = BoxMesh.new()
	return _one


func _post(x: float, z: float, from := 0.0, tall := 3.6, wide := 0.3) -> void:
	box(_b(x, from, z), Vector3(wide, tall - from, wide), _dark, 0, Vector3.ZERO, true, 0.03)


func _hall() -> void:
	# The floor on its stilts, in three pieces: the kitchen at the back left has a floor of earth.
	for r: Rect2 in [Rect2(-8.8, 0.5, 17.6, 7.3), Rect2(-1.5, -7.8, 10.3, 8.3)]:
		var c := r.get_center()
		floor_at(_b(c.x, 0, c.y), Vector3(r.size.x, 0.16, r.size.y), _floor)
		box(_b(c.x, -0.34, c.y), Vector3(r.size.x - 0.1, 0.18, r.size.y - 0.1), _dark, 0, Vector3.ZERO, false, 0.02)
		box(_b(c.x, -FL - 0.3, c.y), Vector3(r.size.x - 0.9, FL + 0.14, r.size.y - 0.9), mat("Ground103", Color("4b4138"), 1.6), 0, Vector3.ZERO, true, 0.01)
	var short := []
	for x in 9:
		for z: float in [7.6, -7.6]:
			if z > 0.0 or x > 3:
				short.append(Transform3D(Basis().scaled(Vector3(0.2, 0.9, 0.2)), _b(-8.6 + x * 2.15, -0.6, z)))
	for z in 7:
		for x: float in [-8.6, 8.6]:
			if x > 0.0 or z > 3:
				short.append(Transform3D(Basis().scaled(Vector3(0.2, 0.9, 0.2)), _b(x, -0.6, -7.6 + z * 2.5)))
	many(_unit(), _dark, short)
	floor_at(MID + Vector3(-4.25, 0.05, -2.75), Vector3(5.5, 0.4, 6.5), mat("Ground103", Color("a08c74"), 2.0))
	box(MID + Vector3(-4.25, -0.35, -6.0), Vector3(5.7, 0.5, 0.4), _granite, 0, Vector3.ZERO, true, 0.03)
	for z: float in [-5.2, -0.65]:
		box(MID + Vector3(-7, -0.35, z), Vector3(0.4, 0.5, 1.6 if z < -1.0 else 2.3), _granite, 0, Vector3.ZERO, true, 0.03)
	# Posts
	for x: float in [-7.0, -3.4, 3.4, 7.0]:
		_post(x, 6.0)
	for x: float in [-2.2, 2.2]:
		_post(x, 6.0, 0.0, 2.6, 0.2)
	for z: float in [-4.4, -1.8]:
		_post(-7, z, -0.95)
	for p: Vector2 in [Vector2(-7, 0.5), Vector2(7, 0.5), Vector2(-1.5, 0.5), Vector2(7, -6), Vector2(7, -4), Vector2(7, -1.2), Vector2(1, -6), Vector2(4, -6)]:
		_post(p.x, p.y)
	for p: Vector2 in [Vector2(-7, -6), Vector2(-1.5, -6)]:
		_post(p.x, p.y, -0.95)
	# Walls: front, sides, back, and the one between hall and rooms
	for w: Array in [[-7, 6, -3.4, 6, "plaster"], [-3.4, 6, -2.2, 6, "lattice"], [-2.2, 6, 2.2, 6, "open"], [2.2, 6, 3.4, 6, "lattice"], [3.4, 6, 7, 6, "plaster"],
			[-7, 0.5, -7, 6, "plaster"], [7, 6, 7, 0.5, "plaster"], [7, 0.5, 7, -1.2, "shoji"], [7, -1.2, 7, -4, "open"], [7, -4, 7, -6, "shoji"],
			[7, -6, 4, -6, "shoji"], [4, -6, 1, -6, "open"], [1, -6, -1.5, -6, "shoji"],
			[-7, 0.5, -5.4, 0.5, "plaster"], [-5.4, 0.5, -3, 0.5, "open"], [-3, 0.5, 1.6, 0.5, "plaster"], [1.6, 0.5, 4.4, 0.5, "open"], [4.4, 0.5, 7, 0.5, "plaster"]]:
		_bay(Vector2(w[0], w[1]), Vector2(w[2], w[3]), w[4])
	for w: Array in [[-1.5, -6, -7, -6, "plaster"], [-7, -6, -7, -4.4, "plaster"], [-7, -4.4, -7, -1.8, "open"], [-7, -1.8, -7, 0.5, "plaster"]]:
		_bay(Vector2(w[0], w[1]), Vector2(w[2], w[3]), w[4], -0.9)
	_bay(Vector2(-1.5, -6), Vector2(-1.5, 0.5), "open")
	box(_b(0, 3.5, 0), Vector3(14.2, 0.1, 12.2), _wood, 0, Vector3.ZERO, true, 0.005)
	# Ways up: the front, the living room's garden side, the back, and inside from the kitchen
	stairs(MID + Vector3(0, 0, 9.5), _b(0, 0, 7.8), 3.4, _wood)
	stairs(MID + Vector3(10.4, 0, -2.6), _b(8.8, 0, -2.6), 2.4, _granite)
	stairs(MID + Vector3(2.5, 0, -9.4), _b(2.5, 0, -7.8), 2.4, _granite)
	stairs(MID + Vector3(-4.2, 0.05, -1.2), _b(-4.2, 0, 0.5), 2.2, _wood)
	stairs(MID + Vector3(-3.1, 0.05, -3.2), _b(-1.5, 0, -3.2), 2.4, _granite)
	# Rails round the veranda, open where people sit and drink tea
	for r: Array in [[-8.7, 7.7, -1.9, 7.7], [1.9, 7.7, 8.7, 7.7], [-8.7, 7.7, -8.7, 0.6], [8.7, 7.7, 8.7, 0.6]]:
		_low_rail(_b(r[0], 0, r[1]), _b(r[2], 0, r[3]))


func _low_rail(p: Vector3, q: Vector3) -> void:
	var yaw := rad_to_deg(atan2(-(q - p).z, (q - p).x))
	var long := p.distance_to(q)
	for y: float in [0.14, 0.42, 0.72]:
		box((p + q) * 0.5 + Vector3.UP * y, Vector3(long + (0.5 if y > 0.7 else 0.1), 0.08, 0.08 if y < 0.7 else 0.11), _dark, yaw, Vector3.ZERO, false, 0.015)
	for i in int(long / 1.7) + 1:
		box(p.lerp(q, i / floorf(long / 1.7)), Vector3(0.12, 0.8, 0.12), _dark, yaw, Vector3.ZERO, false, 0.015)
	unseen((p + q) * 0.5, Vector3(long, 0.8, 0.12), yaw)


func _hall_roof() -> void:
	var r := ShrineRoof.new(10.7, 9.8, 6.3, 5.0, Vector3(3.3, 1.25, 3.4))
	var eaves := _b(0, 3.6, 0)
	_place(r.tiles(), eaves, Vector3.ZERO, _tiles, null)
	var under := mat("Wood095", Color("62554a"), 1.6, {"cull_mode": BaseMaterial3D.CULL_DISABLED})
	_place(r.boards(), eaves, Vector3.ZERO, under, null)
	var solid := StaticBody3D.new()
	add_child(solid)
	solid.position = eaves
	for s in r.shapes():
		var c := CollisionShape3D.new()
		c.shape = s
		c.set_meta("looks", _dark)
		solid.add_child(c)
	many(_unit(), _dark, r.rafters().map(func(t: Transform3D) -> Transform3D: return Transform3D(t.basis, t.origin + eaves)), [], false)
	# Ridges, with a tile like a face at every end
	var clay := paint(Color("6f767f"), 0.55)
	_ridge(eaves + Vector3(-6.5, 5.0, 0), eaves + Vector3(6.5, 5.0, 0), 0.42, 0.62, clay)
	for x: float in [-1.0, 1.0]:
		_face_tile(eaves + Vector3(x * 6.6, 5.0, 0), 90, 1.0, clay)
		for z: float in [-1.0, 1.0]:
			for i in 7: # Down the gable's edge
				var t0 := lerpf(9.4, 4.4, i / 7.0)
				var t1 := lerpf(9.4, 4.4, (i + 1) / 7.0)
				_ridge(eaves + r.point(x * 5.95, z * (r.b - t0), t0), eaves + r.point(x * 5.95, z * (r.b - t1), t1), 0.3, 0.3, clay)
			_face_tile(eaves + r.point(x * 5.95, z * (r.b - 4.3), 4.3), 0, 0.6, clay)
			for i in 9: # and along the hip
				var t0 := lerpf(4.5, 0.35, i / 9.0)
				var t1 := lerpf(4.5, 0.35, (i + 1) / 9.0)
				_ridge(eaves + r.point(x * (r.a - t0), z * (r.b - t0), t0), eaves + r.point(x * (r.a - t1), z * (r.b - t1), t1), 0.3, 0.3, clay)
			_face_tile(eaves + r.point(x * (r.a - 0.3), z * (r.b - 0.3), 0.3), 45.0 * x * z, 0.6, clay)
		# The gable ends
		var tri: Array[Vector2] = []
		for i in 9:
			var t := lerpf(4.2, r.b, i / 8.0)
			tri.append(Vector2(r.b - t, r.up(t) - 0.1))
		for i in range(7, -1, -1):
			var t := lerpf(4.2, r.b, i / 8.0)
			tri.append(Vector2(t - r.b, r.up(t) - 0.1))
		extrude(tri, 0.1, eaves + Vector3(x * 5.7, 0, 0), _white, 90, false)
		for y: float in [2.0, 2.9]:
			var half := 5.0 - (y - 1.3) * 1.35
			box(eaves + Vector3(x * 5.78, y, 0), Vector3(0.12, 0.2, half * 2.0), _dark, 0, Vector3.ZERO, false, 0.02)
		box(eaves + Vector3(x * 5.78, 2.1, 0), Vector3(0.12, 2.6, 0.24), _dark, 0, Vector3.ZERO, false, 0.02)
	_dormer(eaves, r, clay)
	# What fills the wave in the eaves, with its carving
	var fill: Array[Vector2] = []
	for i in 21:
		var x := lerpf(-3.2, 3.2, i / 20.0)
		fill.append(Vector2(x, r.wave.y * r.bell(x) - 0.12))
	fill.append(Vector2(3.2, -0.35))
	fill.append(Vector2(-3.2, -0.35))
	extrude(fill, 0.08, eaves + Vector3(0, 0, 9.2), _dark, 0, false)
	var carved := mat("Wood095", Color("b08a62"), 1.0)
	for s: Vector3 in [Vector3(0, 0.45, 0.34), Vector3(-0.32, 0.5, 0.22), Vector3(0.32, 0.5, 0.22), Vector3(0, 0.2, 0.2), Vector3(-0.6, 0.38, 0.14), Vector3(0.6, 0.38, 0.14)]:
		var o := ball(eaves + Vector3(s.x, s.y, 9.3), s.z, carved)
		o.scale.z = 0.4


func _ridge(p: Vector3, q: Vector3, wide: float, tall: float, m: Material) -> void:
	var way := (q - p).normalized()
	var side := way.cross(Vector3.UP).normalized()
	var up := side.cross(way)
	for k: Array in [[0.0, wide, tall * 0.72], [tall * 0.66, wide * 0.72, tall * 0.34]]:
		var n := _place(bevel_box(Vector3(wide if k[0] == 0.0 else k[1], k[2], snappedf(p.distance_to(q), 0.01) + 0.06), 0.04 if k[0] == 0.0 else 0.09), Vector3.ZERO, Vector3.ZERO, m, null)
		n.transform = Transform3D(Basis(side, up, -way), (p + q) * 0.5 + up * (k[0] + k[2] * 0.5 - 0.05))


func _face_tile(p: Vector3, yaw: float, s: float, m: Material) -> void:
	extrude([Vector2(-0.45, -0.1), Vector2(0.45, -0.1), Vector2(0.5, 0.3), Vector2(0.3, 0.75), Vector2(0.12, 0.95), Vector2(-0.12, 0.95), Vector2(-0.3, 0.75), Vector2(-0.5, 0.3)].map(func(v: Vector2) -> Vector2: return v * s), 0.16 * s, p, m, yaw, false)


## The small gable in the middle of the front slope.
func _dormer(eaves: Vector3, r: ShrineRoof, clay: Material) -> void:
	const WIDE := 2.9
	const HIGH := 2.5
	var front := 5.9
	var foot_ := r.up(r.b - front) + 0.1
	var line := func(u: float) -> float: return HIGH * (0.55 * (1.0 - u) + 0.45 * (1.0 - u) * (1.0 - u)) # u from the ridge outward.
	for s: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 11:
			for k in 2:
				st.set_uv(Vector2(k * 5.0, (1.0 - i / 10.0) * 3.6))
				st.add_vertex(Vector3(s * WIDE * i / 10.0, line.call(i / 10.0), 0.5 - k * 5.0))
		for i in 10:
			var q := i * 2
			for n: int in ([q, q + 1, q + 2, q + 1, q + 3, q + 2] if s < 0.0 else [q, q + 2, q + 1, q + 1, q + 2, q + 3]):
				st.add_index(n)
		st.generate_normals()
		st.generate_tangents()
		_place(st.commit(), eaves + Vector3(0, foot_, front), Vector3.ZERO, _tiles, null)
		for i in 8:
			var a := Vector3(s * WIDE * i / 8.0, line.call(i / 8.0), 0.42)
			var b := Vector3(s * WIDE * (i + 1) / 8.0, line.call((i + 1) / 8.0), 0.42)
			var board := bar(eaves + Vector3(0, foot_ - 0.2, front) + a, eaves + Vector3(0, foot_ - 0.2, front) + b, 0.14, _dark)
			board.scale = Vector3.ONE
			_ridge(eaves + Vector3(0, foot_, front - 0.1) + a, eaves + Vector3(0, foot_, front - 0.1) + b, 0.3, 0.16, clay)
	var tri: Array[Vector2] = []
	for i in range(-8, 9):
		tri.append(Vector2(WIDE * i / 8.0, line.call(absf(i) / 8.0) - 0.12))
	extrude(tri, 0.1, eaves + Vector3(0, foot_, front - 0.15), _dark, 0, false)
	var grid := []
	for i in range(-6, 7):
		var tall_: float = line.call(absf(i) / 8.5) - 0.35
		if tall_ > 0.1:
			grid.append(Transform3D(Basis().scaled(Vector3(0.06, tall_, 0.06)), eaves + Vector3(i * WIDE / 8.5, foot_ + tall_ * 0.5, front - 0.06)))
	many(_unit(), mat("Wood095", Color("b08a62"), 1.0), grid, [], false)
	_ridge(eaves + Vector3(0, foot_ + HIGH, front + 0.5), eaves + Vector3(0, foot_ + HIGH, front - 4.0), 0.34, 0.4, clay)
	_face_tile(eaves + Vector3(0, foot_ + HIGH, front + 0.55), 0, 0.8, clay)
	var c := ConvexPolygonShape3D.new()
	c.points = PackedVector3Array([Vector3(-WIDE, 0, 0.4), Vector3(WIDE, 0, 0.4), Vector3(0, HIGH, 0.4), Vector3(-WIDE, 0, -3), Vector3(WIDE, 0, -3), Vector3(0, HIGH, -3)])
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = c
	body.add_child(cs)
	add_child(body)
	body.position = eaves + Vector3(0, foot_, front)


## A picture on a flat board, facing +z before `yaw`.
func _sign(file: String, p: Vector3, s: Vector2, yaw := 0.0) -> void:
	var q := QuadMesh.new()
	q.size = s
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(FOLDER + file)
	m.roughness = 0.6
	_place(q, p, Vector3(0, yaw, 0), m, null)


## A rope of straw between two points, thick in the middle, with zigzags of paper.
func _straw(p: Vector3, q: Vector3, sag: float, thick: float, papers: int) -> void:
	var at_ := func(t: float) -> Vector3: return p.lerp(q, t) - Vector3.UP * sag * (1.0 - pow(2.0 * t - 1.0, 2.0))
	for i in 16:
		var t := i / 16.0
		bar(at_.call(t), at_.call(t + 1.0 / 16.0), thick * lerpf(0.55, 1.0, 1.0 - absf(2.0 * t + 0.06 - 1.0)), _rope)
	var yaw := rad_to_deg(atan2(-(q - p).z, (q - p).x))
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	for i in papers:
		var from: Vector3 = at_.call((i + 1.0) / (papers + 1.0))
		for k in 4:
			box(from + turn * Vector3(0.07 * (k % 2 * 2 - 1), -thick - 0.2 * (k + 1), 0), Vector3(0.17, 0.2, 0.012), _paper, yaw, Vector3.ZERO, false, 0.002)


func _front() -> void:
	# The porch: two posts on stones, a beam, the great rope, the bell and the offering box
	for x: float in [-2.5, 2.5]:
		box(_b(x, -FL, 9.0), Vector3(0.7, 0.16, 0.7), _granite, 0, Vector3.ZERO, true, 0.03)
		_post(x, 9.0, -FL + 0.1, 3.5, 0.36)
		box(_b(x, 2.9, 7.5), Vector3(0.2, 0.3, 3.2), _dark, 0, Vector3.ZERO, false, 0.03)
	box(_b(0, 2.75, 9.0), Vector3(6.0, 0.42, 0.28), _dark, 0, Vector3.ZERO, false, 0.05)
	box(_b(0, 3.3, 9.0), Vector3(5.6, 0.22, 0.24), _dark, 0, Vector3.ZERO, false, 0.04)
	for x: float in [-1.4, 0.0, 1.4]:
		box(_b(x, 3.12, 9.0), Vector3(0.5, 0.2, 0.3), _dark, 0, Vector3.ZERO, false, 0.05)
	_straw(_b(-2.9, 2.85, 9.24), _b(2.9, 2.85, 9.24), 0.5, 0.11, 2)
	ball(_b(0, 2.35, 7.5), 0.2, paint(Color("c8a040"), 0.3, 0.9))
	bar(_b(0, 2.2, 7.5), _b(0, 0.95, 7.5), 0.05, _red)
	_offering_box(_b(0, 0, 7.05))
	# The two stone lanterns on their plates
	for x: float in [-6.2, 6.2]:
		floor_at(MID + Vector3(x * 0.93, 0.1, 9.9), Vector3(5.2, 0.5, 1.9), _granite)
		_lantern(MID + Vector3(x, 0.1, 10.1), 1.0)


func _offering_box(p: Vector3) -> void:
	var wood := mat("Wood095", Color("9a7350"), 1.0)
	box(p, Vector3(1.5, 0.62, 0.7), wood, 0, Vector3.ZERO, true, 0.02)
	for z: float in [-0.33, 0.33]:
		box(p + Vector3(0, 0.6, z), Vector3(1.62, 0.12, 0.08), _dark, 0, Vector3.ZERO, false, 0.015)
	for x: float in [-0.77, 0.77]:
		box(p + Vector3(x, 0, 0), Vector3(0.09, 0.72, 0.74), _dark, 0, Vector3.ZERO, false, 0.015)
	for i in 9:
		box(p + Vector3(-0.64 + i * 0.16, 0.64, 0), Vector3(0.06, 0.05, 0.6), _dark, 0, Vector3.ZERO, false, 0.01)
	_sign("offerings.png", p + Vector3(0, 0.33, 0.356), Vector2(0.86, 0.43))


## Bottle-shaped, as in the fighting games.
func _lantern(p: Vector3, s: float) -> void:
	lathe([Vector2(0.02, 0), Vector2(0.48, 0), Vector2(0.48, 0.16), Vector2(0.4, 0.2), Vector2(0.36, 0.5), Vector2(0.2, 1.0), Vector2(0.17, 1.25), Vector2(0.34, 1.36), Vector2(0.34, 1.44), Vector2(0.02, 1.44)].map(func(v: Vector2) -> Vector2: return v * s), p, _granite, false, 24)
	for i in 4:
		box(p + Vector3(0.17 * (i % 2 * 2 - 1), 1.44, 0.17 * (i / 2 * 2 - 1)) * s, Vector3(0.09, 0.34, 0.09) * s, _granite, 0, Vector3.ZERO, false, 0.01)
	box(p + Vector3.UP * 1.5 * s, Vector3(0.2, 0.2, 0.2) * s, glow(Color("ffd9a0"), 0.8), 0, Vector3.ZERO, false, 0.02)
	lathe([Vector2(0.44, 1.76), Vector2(0.46, 1.82), Vector2(0.26, 1.96), Vector2(0.12, 2.08), Vector2(0.09, 2.14), Vector2(0.13, 2.24), Vector2(0.02, 2.4)].map(func(v: Vector2) -> Vector2: return v * s), p, _granite, false, 6)
	unseen(p, Vector3(0.6, 2.1, 0.6) * s)


# --- Inside ----------------------------------------------------------------------------------------------------------

func _inside() -> void:
	# The hall in front: an altar with a mirror, and the junk that piles up there
	box(_b(-0.7, 0, 1.15), Vector3(3.4, 0.8, 0.9), _dark, 0, Vector3.ZERO, true, 0.03)
	box(_b(-0.7, 0.8, 0.95), Vector3(2.2, 0.3, 0.5), _dark, 0, Vector3.ZERO, false, 0.03)
	var mirror := cyl(_b(-0.7, 1.42, 0.95), 0.32, 0.05, paint(Color("e8ecee"), 0.08, 1.0), -1, false)
	mirror.rotation_degrees.x = 90
	for x: float in [-1.9, 0.5]:
		cyl(_b(x, 0.8, 1.2), 0.09, 0.26, _paper, 0.06, false, 16)
		ball(_b(x, 1.2, 1.2), 0.2, mat("Grass005", Color("4c7a34"), 0.3))
	_orb(_b(-0.7, 0.8, 1.42), 0.17)
	for c: Array in [[-6.1, 5.0, 1.1, 0.8, 10], [-6.2, 5.0, 0.7, 0.55, 25, 0.8], [-6.2, 3.4, 0.9, 0.9, -6], [6.1, 5.1, 1.2, 0.7, -8], [6.2, 3.9, 0.8, 1.0, 5], [6.0, 5.1, 0.8, 0.45, 12, 0.7]]:
		box(_b(c[0], c[5] if c.size() > 5 else 0.0, c[1]), Vector3(c[2], c[3], c[2] * 0.8), mat("Planks040", Color("b08c62"), 1.1), c[4], Vector3.ZERO, true, 0.02)
	for x: float in [5.2, 5.9]:
		lathe([Vector2(0.02, 0), Vector2(0.2, 0), Vector2(0.32, 0.3), Vector2(0.3, 0.55), Vector2(0.17, 0.7), Vector2(0.2, 0.76), Vector2(0.02, 0.76)], _b(x, 0, 1.2), paint(Color("5a3c2a"), 0.35), true, 24)
	bar(_b(-6.8, 0, 2.2), _b(-6.85, 1.7, 2.35), 0.02, _wood)
	cyl(_b(-6.8, 0.0, 2.2), 0.16, 0.45, mat("Fabric087", Color("c9a45c"), 0.3), 0.05, false, 12)
	lamp(_b(0, 2.9, 3.4), Color("ffd8a4"), 1.6, 8.0)
	# The living room: mats, a low table with tea, a chest, the house altar on the wall
	var straw := mat("Fabric087", Color("a9ab74"), 0.25, {"normal_scale": 0.4})
	for i in 4:
		for k in 3:
			var p := _b(-0.3 + i * 2.02, 0, -4.9 + k * 2.02)
			box(p, Vector3(1.96, 0.03, 1.96), straw, 0, Vector3.ZERO, false, 0.004)
			for x: float in [-0.96, 0.96]:
				box(p + Vector3(x, 0.002, 0), Vector3(0.07, 0.031, 1.98), paint(Color("2f4634"), 0.9), 0, Vector3.ZERO, false, 0.002)
	cyl(_b(2.8, 0.36, -2.9), 0.75, 0.06, _dark, -1, false, 36)
	unseen(_b(2.8, 0, -2.9), Vector3(1.1, 0.42, 1.1))
	for a in 4:
		var d := Vector3(cos(a * PI / 2 + 0.6), 0, sin(a * PI / 2 + 0.6))
		cyl(_b(2.8, 0.03, -2.9) + d * 0.5, 0.05, 0.34, _dark, -1, false, 8)
		box(_b(2.8, 0.03, -2.9) + d * 1.3, Vector3(0.62, 0.09, 0.62), mat("Fabric087", Color("b8423c"), 0.8), rad_to_deg(-a * PI / 2 - 0.6), Vector3.ZERO, false, 0.04)
		cyl(_b(2.8, 0.42, -2.9) + d * 0.42, 0.045, 0.08, paint(Color("e9e4d4"), 0.3), 0.055, false, 14)
	ball(_b(2.8, 0.52, -2.9), 0.12, paint(Color("4a5a48"), 0.3))
	box(_b(6.5, 0, -0.1), Vector3(0.7, 1.3, 1.0), _dark, 0, Vector3.ZERO, true, 0.03)
	for y in 4:
		box(_b(6.13, 0.08 + y * 0.31, -0.1), Vector3(0.03, 0.26, 0.9), mat("Wood095", Color("9a7350"), 1.0), 0, Vector3.ZERO, false, 0.01)
	box(_b(5.6, 1.9, 0.24), Vector3(1.4, 0.06, 0.4), _wood, 0, Vector3.ZERO, false, 0.01)
	_tiny_house(_b(5.6, 1.96, 0.24), 0.42, _wood, _dark)
	lamp(_b(2.8, 2.7, -2.9), Color("ffd8a4"), 1.4, 7.0)
	# The kitchen: pump, sink, board, stove, two jars along the back; bucket with a stone on it; vegetables on the wall
	var clay := mat("Plaster003", Color("b8a48c"), 1.6)
	var e := MID + Vector3(0, 0.05, 0)
	box(e + Vector3(-5.6, 0, -5.45), Vector3(1.3, 0.75, 0.8), _granite, 0, Vector3.ZERO, true, 0.03)
	box(e + Vector3(-5.6, 0.76, -5.45), Vector3(1.0, 0.01, 0.55), paint(Color("7fa0a8"), 0.1), 0, Vector3.ZERO, false, 0.002)
	cyl(e + Vector3(-6.55, 0, -5.4), 0.11, 1.0, _steel, -1, true, 14)
	bar(e + Vector3(-6.55, 0.85, -5.4), e + Vector3(-6.0, 0.78, -5.4), 0.04, _steel)
	bar(e + Vector3(-6.55, 1.05, -5.4), e + Vector3(-6.85, 1.25, -4.8), 0.025, _steel)
	box(e + Vector3(-3.7, 0, -5.4), Vector3(1.7, 0.72, 0.95), clay, 0, Vector3.ZERO, true, 0.12)
	for x: float in [-4.1, -3.3]:
		cyl(e + Vector3(x, 0.7, -5.4), 0.27, 0.16, _steel, 0.3, false, 20)
		cyl(e + Vector3(x, 0.86, -5.4), 0.31, 0.05, _wood, -1, false, 20)
		box(e + Vector3(x, 0.1, -4.93), Vector3(0.34, 0.3, 0.03), glow(Color("ff7a2c"), 0.9), 0, Vector3.ZERO, false, 0.002)
	for x: float in [-2.45, -1.85]:
		cyl(e + Vector3(x, 0, -5.5), 0.27, 0.62, paint(Color("6b4a34"), 0.3), 0.24, true, 20)
	for i in 5:
		bar(e + Vector3(-2.7 + i * 0.22, 2.0, -5.85), e + Vector3(-2.7 + i * 0.22, 1.6, -5.82), 0.035, paint(Color("f0ead8") if i % 2 == 0 else Color("d9822e"), 0.7))
		ball(e + Vector3(-2.7 + i * 0.22, 2.08, -5.85), 0.08, mat("Grass005", Color("4c7a34"), 0.3))
	cyl(e + Vector3(-6.3, 0, -0.4), 0.32, 0.5, _wood, 0.34, true, 20)
	rock(e + Vector3(-6.3, 0.58, -0.4), Vector3(0.45, 0.3, 0.4), _granite, 0, false)
	lamp(e + Vector3(-4.2, 2.9, -3.0), Color("ffc890"), 1.3, 6.5)


func _orb(p: Vector3, r: float) -> void:
	var red := paint(Color("c81e20"), 0.3)
	ball(p + Vector3.UP * r, r, _paper)
	var h_ := SphereMesh.new()
	h_.radius = r * 1.01
	h_.height = r * 1.01
	h_.is_hemisphere = true
	_place(h_, p + Vector3.UP * r, Vector3(0, 0, 90), red, null)


## A shrine as small as a cupboard: a gable roof over a box with two doors.
func _tiny_house(p: Vector3, s: float, wall_: Material, roof: Material) -> void:
	box(p, Vector3(1.0, 0.95, 0.8) * s, wall_, 0, Vector3.ZERO, false, 0.01)
	for x: float in [-0.22, 0.22]:
		box(p + Vector3(x, 0.1, 0.41) * s, Vector3(0.4, 0.75, 0.03) * s, _dark, 0, Vector3.ZERO, false, 0.005)
	var o: Array[Vector2] = [Vector2(-0.85, 0.86), Vector2(-0.4, 1.12), Vector2(0, 1.5), Vector2(0.4, 1.12), Vector2(0.85, 0.86), Vector2(0.82, 0.76), Vector2(0, 1.32), Vector2(-0.82, 0.76)]
	extrude(o.map(func(v: Vector2) -> Vector2: return v * s), 1.35 * s, p, roof, 90, false)
	bar(p + Vector3(-0.72, 1.5, 0) * s, p + Vector3(0.72, 1.5, 0) * s, 0.06 * s, roof)


# --- The way up ------------------------------------------------------------------------------------------------------

func _approach() -> void:
	# Slabs with grass in the gaps, kerbs along both sides
	var own := RandomNumberGenerator.new()
	own.seed = 5
	var slabs := []
	var shades := []
	const COLS := [0.86, 0.72, 0.94, 0.8, 0.9, 0.74]
	var x := -2.48
	for w: float in COLS:
		var z := -1.9 - own.randf() * 0.8
		while z < TOP - 0.2:
			var long := own.randf_range(0.85, 1.7)
			var to := minf(z + long, TOP)
			var from := maxf(z, -1.9)
			if to - from > 0.25:
				slabs.append(Transform3D(Basis(Vector3.UP, own.randf_range(-0.012, 0.012)).scaled_local(Vector3(w - 0.07, 0.16, to - from - 0.07)), Vector3(x + w * 0.5, -0.045 + own.randf_range(-0.012, 0.012), (from + to) * 0.5)))
				shades.append(Color.WHITE * own.randf_range(0.82, 1.06))
			z = to
		x += w
	for side: float in [-2.72, 2.72]:
		for i in 19:
			slabs.append(Transform3D(Basis().scaled_local(Vector3(0.36, 0.24, 1.46)), Vector3(side, -0.03, -1.1 + i * 1.5)))
			shades.append(Color.WHITE * own.randf_range(0.86, 1.02))
	var stone := mat("Concrete047A", Color(1.25, 1.32, 1.39), 1.5, {"vertex_color_use_as_albedo": true})
	var cube := bevel_box(Vector3.ONE, 0.03)
	many(cube, stone, slabs, shades)
	# The stair
	var steps := []
	var count := 46
	for i in count:
		var z := lerpf(TOP, END, (i + 0.5) / count)
		steps.append(Transform3D(Basis().scaled_local(Vector3(5.0, 0.5, (END - TOP) / count + 0.03)), Vector3(0, -DOWN * (i + 0.5) / count - 0.17, z)))
	many(cube, stone, steps, steps.map(func(_t: Transform3D) -> Color: return Color.WHITE * own.randf_range(0.82, 1.02)))
	var r := ramp(Vector3(0, -DOWN + 0.02, END), Vector3(0, 0.02, TOP), 5.0, _granite)
	r.get_child(0).queue_free()
	for side: float in [-2.75, 2.75]:
		var k := ramp(Vector3(side, -DOWN + 0.22, END + 0.3), Vector3(side, 0.22, TOP), 0.5, _granite, 0.7)
		k.name = "Kerb"
		for q: Array in [[TOP - 0.35, 0.0], [END + 0.5, -DOWN]]:
			box(Vector3(side, q[1] - 0.2, q[0]), Vector3(0.62, 0.75, 0.62), _granite, 0, Vector3.ZERO, true, 0.04)
	for side: float in [-4.4, 4.4]:
		_lantern(on(side, 22.6), 0.95)
		_lantern(on(side, END + 2.2), 0.95)
	# At the foot: a signpost, stones by the way
	for p: Vector2 in [Vector2(-6, 54), Vector2(5.4, 55.4), Vector2(-3.8, 56.4)]:
		rock(on(p.x, p.y, 0.15), Vector3(1.2, 0.9, 1.0), ground("Rock063", Color("a8a89c"), 1.8), p.x * 40.0)


func _gate(p: Vector3, s: float) -> void:
	var black := paint(Color("201c1c"), 0.5)
	for x: float in [-1.0, 1.0]:
		var foot_ := p + Vector3(x * 3.5 * s, 0, 0)
		var post := cyl(foot_, 0.34 * s, 6.3 * s, _red, 0.29 * s, true, 24)
		post.rotation_degrees.z = x * 1.2
		cyl(foot_, 0.42 * s, 0.7 * s, black, 0.38 * s, false, 24)
		cyl(foot_ - Vector3.UP * 0.2, 0.62 * s, 0.3 * s, _granite, -1, false, 24)
		cyl(p + Vector3(x * 3.42, 6.12, 0) * s, 0.4 * s, 0.16 * s, black, -1, false, 24)
	box(p + Vector3.UP * 4.75 * s, Vector3(8.7, 0.46, 0.3) * s, _red, 0, Vector3.ZERO, true, 0.03)
	for x: float in [-3.95, -2.9, 2.9, 3.95]:
		box(p + Vector3(x, 4.8, 0) * s, Vector3(0.12, 0.56, 0.42) * s, _red, 0, Vector3.ZERO, false, 0.03)
	var beam := func(half: float, low: float, high: float, bend: float, m: Material, deep: float) -> void:
		var o: Array[Vector2] = []
		for i in 13:
			var x := -1.0 + i / 6.0
			o.append(Vector2(x * half, high + bend * pow(absf(x), 2.4)) * s)
		for i in range(12, -1, -1):
			var x := -1.0 + i / 6.0
			o.append(Vector2(x * half * 0.965, low + bend * pow(absf(x), 2.4)) * s)
		extrude(o, deep * s, p, m, 0, false)
	beam.call(5.2, 6.26, 6.72, 0.42, _red, 0.46)
	beam.call(5.55, 6.72, 7.02, 0.46, black, 0.66)
	unseen(p + Vector3.UP * 6.3 * s, Vector3(10.4, 0.8, 0.6) * s)
	box(p + Vector3(0, 5.1, 0.0) * s, Vector3(0.95, 1.35, 0.34) * s, _dark, 0, Vector3.ZERO, false, 0.03)
	_sign("name.png", p + Vector3(0, 5.77, 0.18) * s, Vector2(0.4, 1.2) * s)
	_straw(p + Vector3(-3.3, 4.85, 0.24) * s, p + Vector3(3.3, 4.85, 0.24) * s, 0.55, 0.12, 4)


# --- Round about -----------------------------------------------------------------------------------------------------

## A roof with two slopes and gables, ridge along x (or z with yaw 90).
func _plain_roof(p: Vector3, wide: float, deep: float, tall: float, yaw: float) -> void:
	var o: Array[Vector2] = []
	for i in range(-6, 7):
		var u := absf(i) / 6.0
		o.append(Vector2(deep * 0.5 * i / 6.0, tall * (0.7 * (1.0 - u) + 0.3 * (1.0 - u) * (1.0 - u))))
	for i in range(6, -7, -1):
		var u := absf(i) / 6.0
		o.append(Vector2(deep * 0.5 * i / 6.0 * 0.985, tall * (0.7 * (1.0 - u) + 0.3 * (1.0 - u) * (1.0 - u)) - 0.24))
	extrude(o, wide, p, mat("Wood097", Color("7a4f3c"), 1.3), yaw + 90.0, false)
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	for s: float in [-1.0, 1.0]:
		var half := Vector2(deep * 0.5, tall).length()
		var n := unseen(Vector3.ZERO, Vector3(wide, 0.26, half), 0)
		n.basis = turn * Basis(Vector3.RIGHT, s * atan2(tall, deep * 0.5))
		n.position = p + turn * Vector3(0, tall * 0.44 - 0.16, s * deep * 0.25)
		n.get_child(0).position = Vector3.ZERO
	_ridge(p + turn * Vector3(-wide * 0.5, tall, 0), p + turn * Vector3(wide * 0.5, tall, 0), 0.32, 0.34, paint(Color("4a3a34"), 0.7))


func _stores() -> void:
	# The storehouse to the left of the hall, on posts
	var p := on(-17.5, -17.5) + Vector3.DOWN * 0.1
	for x: float in [-2.6, 2.6]:
		for z: float in [-2.1, 2.1]:
			box(p + Vector3(x, 0, z), Vector3(0.6, 0.2, 0.6), _granite, 0, Vector3.ZERO, false, 0.03)
			box(p + Vector3(x, 0.1, z), Vector3(0.34, 4.3, 0.34), _dark, 0, Vector3.ZERO, false, 0.03)
	for z: float in [-2.1, 2.1]:
		bar(p + Vector3(-2.6, 0.75, z), p + Vector3(2.6, 0.75, z), 0.06, _dark)
		bar(p + Vector3(-3.1, 1.62, z), p + Vector3(3.1, 1.62, z), 0.17, _dark)
	box(p + Vector3.UP * 1.72, Vector3(5.7, 0.14, 4.7), _wood, 0, Vector3.ZERO, false, 0.02)
	box(p + Vector3.UP * 1.86, Vector3(5.0, 2.5, 4.0), _white, 0, Vector3.ZERO, false, 0.01)
	for y: float in [1.86, 4.2]:
		box(p + Vector3.UP * y, Vector3(5.3, 0.2, 4.3), _dark, 0, Vector3.ZERO, false, 0.02)
	box(p + Vector3(0, 2.0, 2.02), Vector3(1.6, 2.1, 0.08), _wood, 0, Vector3.ZERO, false, 0.01)
	unseen(p, Vector3(5.5, 4.4, 4.5))
	stairs(p + Vector3(0, 0, 5.0), p + Vector3(0, 1.86, 2.3), 1.3, _wood)
	_plain_roof(p + Vector3.UP * 4.3, 7.0, 6.6, 2.0, 0)
	# The long building between the trees on the right: nobody knows what it is for
	p = on(26, -20) + Vector3.DOWN * 0.15
	box(p, Vector3(3.6, 0.3, 9.6), _granite, 0, Vector3.ZERO, false, 0.03)
	box(p + Vector3.UP * 0.3, Vector3(3.2, 2.6, 9.2), _wood, 0, Vector3.ZERO, false, 0.01)
	unseen(p, Vector3(3.5, 2.9, 9.4))
	for i in 6:
		for x: float in [-1.62, 1.62]:
			box(p + Vector3(x, 0.3, -4.5 + i * 1.8), Vector3(0.18, 2.6, 0.18), _dark, 0, Vector3.ZERO, false, 0.02)
	for i in 5:
		window(p + Vector3(-1.66, 1.3, -3.6 + i * 1.8), Vector2(1.2, 1.0), -90, _dark, paint(Color("2a2622"), 0.9), Vector2i(6, 1))
	_plain_roof(p + Vector3.UP * 2.85, 10.8, 5.0, 1.5, 90)
	# The white storehouse deep in the wood, for old newspapers
	p = on(-23.5, -46.5) + Vector3.DOWN * 0.2
	box(p, Vector3(6.4, 0.5, 5.4), _granite, 0, Vector3.ZERO, true, 0.04)
	box(p + Vector3.UP * 0.5, Vector3(6.0, 5.0, 5.0), _white, 0, Vector3.ZERO, true, 0.02)
	box(p + Vector3.UP * 0.5, Vector3(6.08, 1.7, 5.08), paint(Color("34383e"), 0.8), 0, Vector3.ZERO, false, 0.01)
	var cross := []
	for i in range(-5, 6):
		for d: float in [-1.0, 1.0]:
			for z: float in [-2.56, 2.56]:
				if absf(i * 0.6) > 1.2 or z < 0.0:
					cross.append(Transform3D(Basis(Vector3.BACK, d * PI / 4).scaled_local(Vector3(0.09, 2.3 if absf(i) < 5 else 1.3, 0.05)), p + Vector3(i * 0.52, 1.35, z)))
			for x: float in [-3.06, 3.06]:
				if absf(i) < 5:
					cross.append(Transform3D(Basis(Vector3.RIGHT, d * PI / 4).scaled_local(Vector3(0.05, 2.2 if absf(i) < 4 else 1.4, 0.09)), p + Vector3(x, 1.35, i * 0.5)))
	many(_unit(), _white, cross, [], false)
	for x: float in [-0.6, 0.6]:
		box(p + Vector3(x, 0.5, 2.56), Vector3(1.16, 2.5, 0.14), _dark, 0, Vector3.ZERO, false, 0.02)
	box(p + Vector3(0, 3.05, 2.9), Vector3(3.2, 0.16, 0.9), paint(Color("5b626a"), 0.6), 0, Vector3(14, 0, 0), false, 0.02)
	window(p + Vector3(0, 3.9, 2.56), Vector2(1.2, 1.1), 0, _dark, paint(Color("2a2622"), 0.9), Vector2i(4, 1))
	for y: float in [3.5, 3.9]:
		box(p + Vector3.UP * (y + 1.4), Vector3(6.2, 0.14, 5.2), _white, 0, Vector3.ZERO, false, 0.02)
	_plain_roof(p + Vector3.UP * 5.5, 7.4, 6.6, 1.9, 0)
	stairs(p + Vector3(0, 0.15, 3.5), p + Vector3(0, 0.5, 2.7), 2.4, _granite)


## The branch of the Moriya Shrine beside the hall, with its frog and its snake.
func _little_shrine() -> void:
	var p := on(14.6, -10.5)
	box(p + Vector3.DOWN * 0.3, Vector3(2.4, 0.6, 2.2), _granite, 0, Vector3.ZERO, true, 0.04)
	box(p + Vector3.UP * 0.3, Vector3(1.7, 0.35, 1.5), _granite, 0, Vector3.ZERO, false, 0.04)
	_tiny_house(p + Vector3.UP * 0.65, 1.25, mat("Wood095", Color("b08a62"), 1.0), mat("Wood097", Color("5d4a40"), 0.8))
	unseen(p + Vector3.UP * 0.3, Vector3(1.6, 2.0, 1.4))
	_straw(p + Vector3(-0.62, 1.62, 0.62), p + Vector3(0.62, 1.62, 0.62), 0.12, 0.05, 2)
	_sign("moriya.png", p + Vector3(0.95, 0.75, 0.95), Vector2(0.24, 0.8))
	box(p + Vector3(0.95, 0.3, 0.92), Vector3(0.28, 0.9, 0.04), _dark, 0, Vector3.ZERO, false, 0.01)
	var frog := paint(Color("6f9a4a"), 0.6)
	var f := p + Vector3(-0.8, 0.3, 0.8)
	ball(f + Vector3.UP * 0.1, 0.14, frog).scale.y = 0.8
	for x: float in [-0.07, 0.07]:
		ball(f + Vector3(x, 0.23, 0.06), 0.045, frog)
		ball(f + Vector3(x, 0.24, 0.095), 0.018, paint(Color("181614"), 0.2))
	var snake := paint(Color("eeeae0"), 0.4)
	for i in 22:
		var a := i * 0.62
		var r := 0.2 - i * 0.006
		ball(p + Vector3(0.35 + cos(a) * r, 0.34 + i * 0.016, 0.9 + sin(a) * r * 0.7), 0.045, snake)


func _shore(mid: Vector3, r: Vector2, count: int, big: float) -> void:
	var stone := ground("Rock063", Color("b4b0a6"), 1.8)
	for i in count:
		var a := i * TAU / count + rng.randf_range(-0.08, 0.08)
		var s := big * rng.randf_range(0.65, 1.3)
		rock(Vector3(mid.x + cos(a) * r.x, mid.y + s * 0.08, mid.z + sin(a) * r.y), Vector3(s * 1.3, s * 0.75, s), stone, rad_to_deg(-a) + 90.0 + rng.randf_range(-20, 20), s > 0.55)


func _water(mid: Vector3, r: Vector2, deep: Color, shallow: Color, alpha: float) -> void:
	var p := _disc(1.0)
	_place(p, mid, Vector3.ZERO, shader("water", {"deep": deep, "shallow": shallow, "foam": Color(0.9, 0.96, 1.0), "flow": Vector2(0.2, 0.1), "speed": 0.25, "size": 0.7, "foamy": 0.0, "alpha": alpha, "wave": 0.0}), null).scale = Vector3(r.x, 0.1, r.y)


func _pond() -> void:
	_water(POND, Vector2(9.1, 5.9), Color("142c26"), Color("33534a"), 0.8)
	_shore(POND, Vector2(8.9, 5.7), 34, 0.85)
	var pad := mat("Grass005", Color("5f9a48"), 0.5)
	for i in 26:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var o := POND + Vector3(cos(a) * r * 6.6, 0.02, sin(a) * r * 3.8)
		if o.distance_to(POND + Vector3(2.6, 0, 0.4)) < 2.2:
			continue
		cyl(o, rng.randf_range(0.18, 0.4), 0.015, pad, -1, false, 14)
		if i % 4 == 0:
			lathe([Vector2(0.02, 0.02), Vector2(0.1, 0.04), Vector2(0.15, 0.16), Vector2(0.06, 0.1), Vector2(0.02, 0.06)], o, paint(Color("f2a9c4"), 0.6), false, 7)
	# Genjii, the old turtle, lets people stand on his back.
	var skin := paint(Color("8a8f62"), 0.7)
	var g := POND + Vector3(2.6, -0.12, 0.4)
	lathe([Vector2(1.3, 0.0), Vector2(1.36, 0.12), Vector2(1.2, 0.36), Vector2(0.8, 0.62), Vector2(0.35, 0.74), Vector2(0.02, 0.77)], g, ground("Rock063", Color("6f6a48"), 0.9), true, 12)
	lathe([Vector2(1.36, 0.02), Vector2(1.46, 0.1), Vector2(1.36, 0.16)], g, skin, false, 24)
	ball(g + Vector3(-1.75, 0.42, 0), 0.32, skin)
	bar(g + Vector3(-1.2, 0.15, 0), g + Vector3(-1.7, 0.36, 0), 0.2, skin)
	for z: float in [-0.15, 0.15]:
		ball(g + Vector3(-1.98, 0.5, z), 0.05, paint(Color("181614"), 0.2))
		bar(g + Vector3(-1.92, 0.6, z), g + Vector3(-2.04, 0.58, z * 1.6), 0.03, _paper)
	lathe([Vector2(0.02, -0.5), Vector2(0.06, -0.3), Vector2(0.13, 0.0), Vector2(0.02, 0.04)], g + Vector3(-1.98, 0.28, 0), _paper, false, 10)
	for x: float in [-0.95, 0.95]:
		for z: float in [-1.15, 1.15]:
			ball(g + Vector3(x, 0.04, z), 0.3, skin).scale.y = 0.5


func _spring() -> void:
	_water(SPRING, Vector2(4.5, 4.5), Color("5d9490"), Color("9cc8bd"), 0.8)
	_shore(SPRING, Vector2(4.35, 4.35), 22, 0.95)
	weather("steam", SPRING + Vector3.UP * 0.7, Vector3(6, 0.8, 6), 14, Color(1, 1, 1, 0.2))
	# A screen of bamboo on one side, a bench with tubs and towels
	var cane := []
	var shades := []
	for i in 44:
		var a := lerpf(2.4, 4.5, i / 43.0)
		cane.append(at(on(SPRING.x + cos(a) * 6.0, SPRING.z + sin(a) * 6.0, 1.0), 0, Vector3(1, rng.randf_range(0.97, 1.03), 1)))
		shades.append(Color.WHITE * rng.randf_range(0.8, 1.1))
	var c := CylinderMesh.new()
	c.top_radius = 0.13
	c.bottom_radius = 0.13
	c.height = 2.4
	c.radial_segments = 8
	many(c, mat("Wood097", Color("d0bf82"), 1.4, {"vertex_color_use_as_albedo": true}), cane, shades)
	for i in 8:
		var a := lerpf(2.4, 4.5, (i + 0.5) / 8.0)
		unseen(on(SPRING.x + cos(a) * 6.0, SPRING.z + sin(a) * 6.0, -0.3), Vector3(1.7, 2.5, 0.26), 90.0 - rad_to_deg(a))
	_seat(on(-11.4, -36.5), 90, _wood, 1.6, false)
	for z: float in [-37.0, -36.4]:
		cyl(on(-11.4, z, 0.45), 0.15, 0.17, _wood, 0.17, false, 16)
	box(on(-11.4, -35.9, 0.45), Vector3(0.3, 0.12, 0.36), _paper, 10, Vector3.ZERO, false, 0.04)


## Where the three fairies live: windows and a door in the trunk, a rope round it.
func _oak() -> void:
	var p := on(OAK.x, OAK.y)
	var profile: Array[Vector2] = [Vector2(3.0, -0.6), Vector2(2.5, 0.15), Vector2(2.05, 1.1), Vector2(1.8, 2.6), Vector2(1.7, 5.0), Vector2(1.75, 7.4), Vector2(2.0, 8.8), Vector2(0.02, 9.0)]
	lathe(profile, p, _bark, true, 26, 0.35)
	for i in 7:
		var a := i * TAU / 7.0 + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		bar(p + d * 1.6 + Vector3.UP * 0.7, p + d * 3.9 + Vector3.DOWN * 0.15, 0.32, _bark)
		bar(p + d * 0.9 + Vector3.UP * 7.8, p + d * 5.2 + Vector3.UP * (10.6 + 1.2 * (i % 3)), 0.55, _bark)
	var crowns := []
	var tints := []
	for i in 34:
		var a := i * 2.4
		var r := 7.6 * sqrt((i + 0.5) / 34.0)
		var s := rng.randf_range(2.2, 3.0)
		crowns.append(at(p + Vector3(cos(a) * r, 13.6 - r * r * 0.055 + rng.randf_range(-1.2, 1.2), sin(a) * r), a * 60.0, Vector3(s, s * 0.8, s)))
		tints.append(Color(0.75, 1.0, 0.55).lerp(Color(1.1, 1.1, 0.55), rng.randf()))
	_scatter(_ball_of_leaves(420, 0.075, 0.13, 7), _ball_of_leaves(130, 0.15, 0.26, 8), shader("leaves", {"tint": Color(0.22, 0.40, 0.13), "tint2": Color(0.42, 0.58, 0.22), "sway": 0.05, "thin_from": 3.5, "thin_to": 8.0}), crowns, tints)
	# The side toward the shrine
	var way := Vector3(-0.45, 0, 1).normalized()
	var yaw := rad_to_deg(atan2(way.x, way.z))
	var side := way.cross(Vector3.UP)
	var shine := glow(Color("ffdf9a"), 1.1)
	for w: Array in [[0.0, 1.3, 0.55, 2.0], [-0.75, 3.7, 0.3, 1.72], [0.7, 4.5, 0.34, 1.66], [-0.2, 6.1, 0.28, 1.7]]:
		var o := p + way * float(w[3]) + side * float(w[0]) + Vector3.UP * float(w[1])
		for k: Array in [[_dark, 1.25, 0.0], [shine if w[1] > 2.0 else _red, 1.0, 0.06]]:
			var disc := cyl(Vector3.ZERO, w[2] * k[1], 0.3, k[0], -1, false, 22)
			disc.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, PI / 2), o + way * float(k[2]))
		if w[1] > 2.0:
			box(o + way * 0.2 - Vector3.UP * w[2], Vector3(0.04, w[2] * 2.0, 0.06), _dark, yaw, Vector3.ZERO, false, 0.005)
			box(o + way * 0.2 - Vector3.UP * 0.02, Vector3(w[2] * 2.0, 0.04, 0.06), _dark, yaw, Vector3.ZERO, false, 0.005)
	for i in 3: # One lantern for each of them: sun, moon, stars
		var o := p + way * 2.6 + side * (i - 1) * 1.5 + Vector3.UP * 2.9
		ball(o, 0.16, glow([Color("ffb04a"), Color("fff2c0"), Color("8ab8ff")][i], 1.4))
		bar(o + Vector3.UP * 0.15, p + way * 1.5 + side * (i - 1) * 1.1 + Vector3.UP * 3.5, 0.02, _dark)
	lathe([Vector2(1.9, 0.0), Vector2(2.08, 0.12), Vector2(1.9, 0.26)], p + Vector3.UP * 2.2, _rope, false, 26)
	for i in 6:
		var a := i * TAU / 6.0 + 0.5
		for k in 4:
			box(p + Vector3(cos(a) * 2.1, 2.1 - 0.2 * k, sin(a) * 2.1), Vector3(0.17, 0.2, 0.012), _paper, 90.0 - rad_to_deg(a), Vector3.ZERO, false, 0.002)


## The plum tree that creeps along the ground, at the hall's back right.
func _plum() -> void:
	var p := on(12.4, -28.5)
	var bend := [Vector3(0, -0.2, 0), Vector3(0.5, 0.9, 0.1), Vector3(1.6, 1.25, 0.3), Vector3(2.8, 0.75, 0.2), Vector3(3.8, 0.95, -0.4), Vector3(4.8, 1.7, -0.6)]
	for i in 5:
		bar(p + bend[i], p + bend[i + 1], 0.3 - i * 0.035, _bark, true)
		ball(p + bend[i + 1], 0.3 - i * 0.035, _bark)
	var crowns := []
	var tints := []
	for i in 12:
		var from: Vector3 = p + bend[1 + i % 5]
		var to := from + Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(0.7, 1.7), rng.randf_range(-1.1, 1.1))
		bar(from, to, 0.06, _bark)
		crowns.append(at(to, i * 50.0, Vector3(0.75, 0.55, 0.75)))
		tints.append(Color.WHITE * rng.randf_range(0.9, 1.05))
	_scatter(_ball_of_leaves(150, 0.08, 0.13, 9), null, shader("leaves", {"tint": Color("d8486f"), "tint2": Color("f6a3b6"), "sway": 0.02, "thin_from": 1.0, "thin_to": 2.5}), crowns, tints)
	for x: float in [2.7, 3.9]:
		for z: float in [-0.35, 0.35]:
			bar(p + Vector3(x, -0.1, z), p + Vector3(x, 1.0, 0), 0.05, _wood)


## Blossom viewing: red mats, sake, dumplings. And what can be thrown.
func _party() -> void:
	var red := mat("Fabric087", Color("c8322e"), 1.2)
	for m: Array in [[-13.5, 6.5, 12.0], [13.6, 14.0, -18.0]]:
		var y := h(m[0], m[1])
		var turn := Basis(Vector3.UP, deg_to_rad(m[2]))
		var p := Vector3(m[0], y + 0.03, m[1])
		var n := box(p, Vector3(3.6, 0.03, 2.4), red, m[2], Vector3.ZERO, false, 0.005)
		n.basis = Basis(Quaternion(Vector3.UP, Vector3(h(m[0] - 1, m[1]) - h(m[0] + 1, m[1]), 2, h(m[0], m[1] - 1) - h(m[0], m[1] + 1)).normalized())) * turn
		for k: Array in [[-0.6, 0.2], [0.5, -0.4], [0.9, 0.5]]:
			lathe([Vector2(0.02, 0), Vector2(0.09, 0), Vector2(0.11, 0.12), Vector2(0.04, 0.24), Vector2(0.035, 0.3), Vector2(0.055, 0.33), Vector2(0.02, 0.33)], p + turn * Vector3(k[0], 0.06, k[1]), paint(Color("e9e6da"), 0.25), false, 16)
			cyl(p + turn * Vector3(k[0] + 0.25, 0.06, k[1] + 0.1), 0.05, 0.03, paint(Color("b8302c"), 0.3), 0.08, false, 14)
		box(p + turn * Vector3(-0.1, 0.05, -0.7), Vector3(0.6, 0.12, 0.4), paint(Color("201c1c"), 0.25), m[2], Vector3.ZERO, false, 0.02)
		for i in 9:
			ball(p + turn * Vector3(-0.3 + (i % 3) * 0.2, 0.2, -0.82 + (i / 3) * 0.12), 0.055, paint([Color("f3a8bc"), Color("f5f1e6"), Color("a9c47a")][i / 3], 0.6))
	for q: Array in [["keg", -11.2, 7.6], ["keg", 11.3, 13.2], ["keg", -13.6, -13.4], ["crate", -13.0, -20.6], ["crate", 22.4, -15.4], ["keg", -9.6, -33.6], ["crate", 9.6, 46.5], ["keg", -5.8, 51.5], ["crate", 15.5, -39.8]]:
		loose(q[0], on(q[1], q[2], 0.05), rng.randf() * 60.0)
	loose("keg", _b(4.4, 0.05, 4.6))
	# Tea on the veranda
	var t := _b(8.1, 0, -4.8)
	box(t, Vector3(0.5, 0.05, 0.36), _dark, 0, Vector3.ZERO, false, 0.01)
	ball(t + Vector3(-0.1, 0.14, 0), 0.09, paint(Color("4a5a48"), 0.3))
	cyl(t + Vector3(0.14, 0.05, 0.05), 0.04, 0.08, paint(Color("e9e4d4"), 0.3), 0.05, false, 14)


# --- Gensokyo --------------------------------------------------------------------------------------------------------

## The country below: woods, the village, the misty lake with the scarlet mansion, the mountain of the youkai.
func _beyond() -> void:
	const CELL_ := 13.0
	var nx := 116
	var nz := 122
	var from := Vector2(-754, -560)
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var hole := NEAR_LAND.grow(-9.0)
	for k in nz:
		for i in nx:
			var x := from.x + i * CELL_
			var z := from.y + k * CELL_
			var y := _lie(x, z)
			points.append(Vector3(x, y - (6.0 if hole.has_point(Vector2(x, z)) else 0.0), z))
			var c := Color("3f6a34").lerp(Color("6f9448"), clampf(_noise.get_noise_2d(x * 1.7 + 90, z * 1.7) + 0.5, 0.0, 1.0))
			c = c.lerp(Color("7f8a86"), smoothstep(90.0, 190.0, y))
			var near_town := VILLAGE.distance_to(Vector2(x, z))
			if near_town < 125.0:
				c = c.lerp([Color("b9b26a"), Color("8fae58"), Color("a5b877"), Color("9c8a5c")][absi(int(x / 26.0) * 3 + int(z / 26.0) * 5) % 4], smoothstep(125.0, 80.0, near_town))
			colors.append(c)
	var tri := PackedInt32Array()
	for k in nz - 1:
		for i in nx - 1:
			var a := k * nx + i
			tri.append_array(PackedInt32Array([a, a + 1, a + nx + 1, a, a + nx + 1, a + nx]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = tri
	var raw := ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var st := SurfaceTool.new()
	st.create_from(raw, 0)
	st.generate_normals()
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.roughness = 1.0
	var land := _place(st.commit(), Vector3.ZERO, Vector3.ZERO, look, null)
	(land.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Woods, as crowns seen from afar
	var list := []
	var tints := []
	for i in 7000:
		var a := rng.randf() * TAU
		var r := lerpf(75.0, 520.0, pow(rng.randf(), 0.75))
		var p := Vector2(cos(a) * r, sin(a) * r + (120.0 if r > 200.0 else 0.0))
		if NEAR_LAND.grow(-12.0).has_point(p) and Geometry2D.is_point_in_polygon(p, Geometry2D.offset_polygon(PackedVector2Array(EDGE), 33.0)[0]) or p.distance_to(LAKE) < 112.0 or p.distance_to(VILLAGE) < 105.0 or _noise.get_noise_2d(p.x * 0.9, p.y * 0.9) < -0.22 or (absf(p.x) < 20.0 + (p.y - 60.0) * 0.25 and p.y > 0.0 and p.y < 110.0):
			continue
		var s := rng.randf_range(3.2, 5.6) * (1.0 + r / 420.0)
		var y := _lie(p.x, p.y)
		if y > 110.0:
			continue
		list.append(at(Vector3(p.x, y + s * 0.25, p.y), rng.randf() * 360.0, Vector3(s, s * rng.randf_range(0.7, 1.15), s)))
		tints.append(Color(3.4, 1.7, 3.2) if rng.randf() < 0.03 else Color(0.62, 0.85, 0.62).lerp(Color(1.15, 1.1, 0.7), rng.randf()))
	many(_ball_of_leaves(44, 0.24, 0.42, 11), shader("leaves", {"tint": Color(0.20, 0.34, 0.14), "tint2": Color(0.32, 0.47, 0.20), "sway": 0.0}), list, tints, false)
	# The village
	var walls := []
	var roofs := []
	var shades := []
	var prism := PrismMesh.new()
	for i in 90:
		var p := VILLAGE + Vector2(rng.randfn(0, 24), rng.randfn(0, 17))
		var yaw := 90.0 * (rng.randi() % 2) + 8.0
		var y := _lie(p.x, p.y)
		var s := Vector3(rng.randf_range(6, 11), rng.randf_range(3, 4.5), rng.randf_range(5, 7))
		walls.append(at(Vector3(p.x, y + s.y * 0.5, p.y), yaw, s))
		roofs.append(Transform3D(Basis(Vector3.UP, deg_to_rad(yaw + 90.0)).scaled_local(Vector3(s.z * 1.35, 3.0, s.x * 1.12)), Vector3(p.x, y + s.y + 1.4, p.y)))
		shades.append([Color("5b5f66"), Color("6e5a48"), Color("8a7448")][rng.randi() % 3])
	many(_unit(), paint(Color("d8cdb8"), 0.9), walls, [], false)
	many(prism, look, roofs, shades, false)
	# The lake, the mansion on its shore, mist over it
	_place(_disc(108.0), Vector3(LAKE.x, -32.4, LAKE.y), Vector3.ZERO, paint(Color("6fa3bd"), 0.12, 0.2), null)
	var brick := paint(Color("9c2a2c"), 0.8)
	var slate := paint(Color("4a2026"), 0.7)
	var m := Vector3(LAKE.x + 38, -32.5, LAKE.y - 22)
	cyl(m - Vector3.UP * 3.0, 34.0, 4.0, mat("Grass005", Color("83a05e"), 6.0), 30.0, false, 24)
	for b: Array in [[Vector3(0, 1, 0), Vector3(36, 13, 12)], [Vector3(-15, 1, 6), Vector3(9, 16, 12)], [Vector3(15, 1, 6), Vector3(9, 16, 12)], [Vector3(0, 1, -1), Vector3(7, 28, 7)]]:
		box(m + b[0], b[1], brick, 200, Vector3.ZERO, false, 0.01)
		var top := cyl(m + b[0] + Vector3.UP * b[1].y, maxf(b[1].z, 6.0) * 0.75, 7.0, slate, 0.1, false, 4)
		top.rotation_degrees.y = 245
	ball(m + Vector3(0, 24, 0) + Vector3(0, 0, -5).rotated(Vector3.UP, deg_to_rad(200)), 2.2, _paper)
	weather("steam", Vector3(LAKE.x, -27, LAKE.y), Vector3(150, 6, 120), 36, Color(1, 1, 1, 0.16)).process_material.set("scale_min", 14.0)
	(get_child(-1) as GPUParticles3D).process_material.set("scale_max", 24.0)


static func _disc(r: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.1
	c.radial_segments = 48
	return c


# --- The geyser ------------------------------------------------------------------------------------------------------

func start() -> void:
	_jet = GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 6.0
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.7
	m.initial_velocity_min = 14.0
	m.initial_velocity_max = 22.0
	m.gravity = Vector3(0, -18, 0)
	m.scale_min = 0.6
	m.scale_max = 1.8
	_jet.process_material = m
	_jet.amount = 110
	_jet.lifetime = 1.5
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1)
	var s := StandardMaterial3D.new()
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.albedo_texture = Fx.puff()
	s.albedo_color = Color(0.93, 0.99, 1.0, 0.5)
	q.material = s
	_jet.draw_pass_1 = q
	_jet.emitting = false
	_jet.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 18, 12))
	add_child(_jet)
	_jet.position = SPRING
	_mark = danger(SPRING + Vector3.UP * 0.05, Vector2(5.6, 5.6), Color("7fe0d8"), true)


## Every 16 s the hot spring rumbles for 2 s, then blows for 1.5 s and throws whoever is in it onto the roofs.
func tick(dt: float) -> void:
	super(dt)
	if not Game.rules.hazards or _jet == null:
		return
	var t := fmod(time, EVERY)
	if now_is("warn", EVERY, 10.0):
		Sfx.at("rumble", SPRING, 2.0)
	if now_is("blow", EVERY, 12.0):
		Sfx.at("water", SPRING, 4.0, 0.8)
		arena.fx.ring(SPRING + Vector3.UP * 0.2, 4.5, Color("7fe0d8"))
	var blows := t > 12.0 and t < 13.5
	_jet.emitting = blows
	warn(_mark, clampf((t - 10.0) / 2.0, 0.0, 1.0) if t > 10.0 and t < 12.2 else 0.0)
	if not blows or not arena.host():
		return
	for f in arena.fighters:
		var d: Vector3 = f.global_position - SPRING
		if not f.alive() or Vector2(d.x, d.z).length() > 2.8 or d.y < -1.2 or d.y > 3.0 or f.mem.get("vent_t", -9.0) > arena.clock - 2.0:
			continue
		f.mem.vent_t = arena.clock
		arena.map_hit(f, 5.0, Vector3(7.0, 24.0, 9.0), "WHOOSH")
