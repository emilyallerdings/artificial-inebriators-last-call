extends RealPlace
## Scarlet Devil Mansion: our own gothic house of red brick on an island in a misty lake, under a red moon. Nothing in it comes from
## anybody else's map. 76 x 80 m inside its wall, x to the east, z to the south, where the gate is.
## Ground (y 0): the grand hall in the middle with its double stair, the library in the west (two storeys high), dining hall and kitchen in
## the east, the room with the clockwork in the north. Above (5.5): galleries round hall and library, ballroom with the throne, long gallery
## with portraits, bedroom, a balcony over the front door. Below (-5): the wine cellar, with a second way out into the back garden.
## On top (11): a terrace at the foot of the clock tower. Loops: every room has at least two ways out.
## Gimmick: when the clock strikes, the chandelier in the hall comes down.
## Bots' paths are in paths.res (memekit_paths.tscn -- --mansion).

const FOLDER := "res://assets/maps/scarlet_mansion/"
const YARD := -0.9 ## The ground outside.
const UP := 5.5
const ROOF := 11.0
const DEEP := -5.0 ## The cellar's floor.
const X := 27.0 ## Half the width of the house.
const N := -26.0 ## Its north side,
const S := 8.0 ## and its front.
const IN := 10.0 ## Where the middle part ends and the wings begin.
const Z := -12.0 ## The wall between the front rooms and those behind.
const TOWER := Vector3(0, ROOF, -19.5)
const WALL_X := 38.0
const WALL_N := -42.0
const WALL_S := 38.0
const NEAR_LAND := Rect2(-76, -80, 152, 156)
const LID := 46.0

const DROP := Vector3(0, 0, 2) ## Where the chandelier comes down.
const EVERY := 40.0
const STRIKE := 20.0 ## The clock, seconds into each round.
const FALL := 23.0
const DOWN := 0.35 ## How long it falls,
const LIES := 3.5 ## lies there,
const HOIST := 6.0 ## and goes up again.
const HANGS := 7.6
const LOW := 0.75
const WIDE := 3.1 ## How far from its middle it hits.

const GOLD := Color("ffc56b")
const RED := Color("ff3048")

var _brick: Material
var _trim: Material ## Pale stone.
var _slate: Material
var _wood: Material
var _panel: Material
var _gilt: Material
var _iron: Material
var _marble: Material
var _carpet: Material
var _plaster: Material
var _bark: Material
var _vault: Material
var _lit: Material ## A window seen from outside,
var _night: Material ## and from inside.
var _out := {}
var _books := [[], []]
var _leafy := [[], []]
var _roses := [[], []]
var _lights: Node3D ## The chandelier,
var _lights_lamp: OmniLight3D
var _chain: Node3D
var _mark: MeshInstance3D
var _hands: Array = []
var _gears: Array = []
var _pendulum: Node3D


func build() -> void:
	title = "Scarlet Devil Mansion"
	info = "A red house in a misty lake. Help yourself to the cellar. When the clock strikes, look up."
	size = 40.0
	kill_y = -24.0
	folder = FOLDER
	paths = FOLDER + "paths.res"
	edge = [Vector2(-WALL_X, WALL_N), Vector2(WALL_X, WALL_N), Vector2(WALL_X, WALL_S), Vector2(-WALL_X, WALL_S)]
	lid = LID
	stage = Rect2(-WALL_X, WALL_N, WALL_X * 2, WALL_S - WALL_N).grow(12.0)
	orbit = Vector3(17, 7.5, 35)
	middle = Vector3(0, 0.1, 2)
	roams = true
	spawns = [Vector3(-20, -0.8, 22.3), Vector3(13.4, -0.8, 22.6), Vector3(25, -0.8, 28.3), Vector3(23.7, -0.8, 16.4), Vector3(-31.6, -0.8, 20.3), Vector3(5, -0.8, 29.7), Vector3(-21.4, -0.8, 34.9), Vector3(-10.8, -0.8, 13), Vector3(12.2, -0.8, 10.5), Vector3(-6.2, -0.8, -34.5), Vector3(-25, -0.8, -35.5), Vector3(29, -0.8, -33), Vector3(31, -0.8, -9), Vector3(-31.5, -0.8, -20), Vector3(8.5, 11.1, -5.8), Vector3(-8.8, 11.1, 5.8), Vector3(2.1, 11.1, 6.2), Vector3(-8.6, 11.1, -24.6), Vector3(4.6, 0.1, 5.6), Vector3(-5.2, 0.1, 0.2), Vector3(-18, 0.1, -23), Vector3(-24.8, 0.1, -9.4), Vector3(-12.3, 0.1, 2.2), Vector3(-25, 5.6, -3), Vector3(-18, 5.6, -10.7), Vector3(13.8, 0.1, 2), Vector3(23.5, 0.1, -9.5), Vector3(13, 0.1, -17), Vector3(22.5, 0.1, -16.5), Vector3(-3, 0.1, -16.5), Vector3(5, 0.1, -22.5), Vector3(-5.5, -4.9, -19), Vector3(5.5, -4.9, -14.8), Vector3(0, -4.9, -23.6), Vector3(-3, 5.6, -15), Vector3(3.5, 5.6, -20), Vector3(16, 5.6, -15), Vector3(25, 5.6, -20), Vector3(16, 5.6, -2), Vector3(21.5, 5.6, 4), Vector3(0, 5.6, 10.3), Vector3(-8.5, 5.6, -10.5), Vector3(0, 4, 36.3)]
	looks = [-45, 30, 45, 75, -60, 15, -30, -105, 120, -105, -90, 90, 165, -165, 135, -60, 30, -75, 60, -135, -120, -75, -15, -105, -150, 0, 135, 60, 90, -90, 120, -105, 90, -180, -60, 150, 105, 105, 90, 45, 0, -150, 0]
	drink_spots = [Vector3(0, 0.1, 2), Vector3(-18.5, 0.1, -10.7), Vector3(0, UP + 0.1, -18), Vector3(0, DEEP + 0.1, -22), Vector3(0, ROOF + 0.1, 0), Vector3(-20, -0.3, -35)]
	king_spots = [Vector3(0, 0.1, 3), Vector3(0, UP + 0.1, -18), Vector3(-18.5, 0.1, -10.7), Vector3(0, ROOF + 0.1, 0), Vector3(0, YARD + 0.1, 17)]
	_brick = mat("Bricks104", Color("b8585a"), 2.6)
	_trim = mat("Concrete048", Color("c9b7ab"), 1.8)
	_steel = paint(Color("2a262b"), 0.45, 0.7)
	_stone = _trim
	_slate = mat("RoofingTiles013A", Color(1.9, 1.15, 1.45), 2.4)
	_wood = mat("WoodFloor064", Color("f0c8a0"), 2.6, {"roughness": 0.55})
	_panel = mat("Wood095", Color("84543c"), 1.8, {"roughness": 0.45})
	_gilt = paint(Color("dba94e"), 0.3, 1.0)
	_iron = paint(Color("26232a"), 0.45, 0.8)
	_marble = mat("Marble021", Color("d9cfcd"), 2.4, {"roughness": 0.25})
	_carpet = mat("Fabric085", Color("c41a30"), 0.6)
	_plaster = mat("Plaster003", Color("d8c8b8"), 3.0)
	_bark = mat("Ground103", Color("8d7b6c"), 0.7)
	_vault = mat("Bricks113A", Color("a8989c"), 2.4)
	_lit = mat("Concrete048", Color("ffb765"), 3.0, {"emission_enabled": true, "emission": Color("ff9a48"), "emission_energy_multiplier": 0.75})
	_night = mat("Concrete048", Color("4a3c66"), 3.0, {"roughness": 0.2, "emission_enabled": true, "emission": Color("6a3a6a"), "emission_energy_multiplier": 0.35})
	_out = {"m": _brick}
	_light()
	_land()
	_shell()
	_hall()
	_library()
	_dining()
	_kitchen()
	_clockwork()
	_cellar()
	_ballroom()
	_portraits()
	_bedroom()
	_porch()
	_roofs()
	_tower()
	_terrace()
	_front_garden()
	_back_garden()
	_boundary()
	_plants()
	_beyond()
	_chandelier()
	_shelve()
	pack()


# --- Light -----------------------------------------------------------------------------------------------------------

func _light() -> void:
	heavens(Color("1a0f2e"), Color("43204a"), Color("8a3a50"), {"stars": 0.8, "clouds": 0.55, "cloud_color": Color("3a1c38"), "moon_color": Color("ff4a3e"), "moon_dir": Vector3(-0.42, 0.52, -0.95), "moon_size": 0.15, "moon_glow": 0.55},
		{"volumetric_fog_enabled": false, "tonemap_exposure": 1.1, "adjustment_saturation": 0.94, "ssao_radius": 1.6, "ssao_intensity": 2.0, "glow_intensity": 0.45})
	ambient(Color("b4acba"), 1.15)
	env.fog_enabled = true
	env.fog_light_color = Color("6a3350")
	env.fog_density = 0.004
	env.fog_sky_affect = 0.0
	sun(-46, 148, Color("ff9f9a"), 0.75, 1.2) # The moon stands behind the house,
	var fill := DirectionalLight3D.new() # so its front gets the light of the lake and the sky.
	fill.rotation_degrees = Vector3(-38, 22, 0)
	fill.light_color = Color("b9a4e6")
	fill.light_energy = 0.5
	fill.shadow_enabled = false
	add_child(fill)


## A wall lamp. out: away from the wall.
func _sconce(p: Vector3, out: Vector3, energy := 2.6, reach := 8.5) -> void:
	var yaw := rad_to_deg(atan2(out.x, out.z))
	box(p + out * 0.04, Vector3(0.18, 0.5, 0.08), _gilt, yaw, Vector3.ZERO, false, 0.02)
	for s: float in [-0.16, 0.16]:
		var side := out.cross(Vector3.UP) * s
		cyl(p + out * 0.2 + side + Vector3.UP * 0.2, 0.035, 0.2, paint(Color("efe4cf"), 0.8), -1, false, 8)
		ball(p + out * 0.2 + side + Vector3.UP * 0.46, 0.05, glow(Color("ffc878"), 7.0))
	if energy > 0.0:
		lamp(p + out * 0.9 + Vector3.UP * 0.5, GOLD, energy, reach)


## A ring of candles on a chain.
func _ring_light(p: Vector3, r: float, up: float, energy := 3.2, reach := 10.0) -> void:
	lathe([Vector2(r - 0.05, 0), Vector2(r + 0.05, 0), Vector2(r + 0.05, 0.12), Vector2(r - 0.05, 0.12), Vector2(r - 0.05, 0)], p, _gilt, false, 28)
	for i in 8:
		var d := Vector3(r, 0, 0).rotated(Vector3.UP, TAU * i / 8.0)
		cyl(p + d + Vector3.UP * 0.12, 0.035, 0.2, paint(Color("efe4cf"), 0.8), -1, false, 8)
		ball(p + d + Vector3.UP * 0.38, 0.05, glow(Color("ffc878"), 7.0))
	for i in 4:
		bar(p + Vector3(r, 0.1, 0).rotated(Vector3.UP, TAU * i / 4.0), p + Vector3.UP * r, 0.015, _iron)
	bar(p + Vector3.UP * r, p + Vector3.UP * up, 0.02, _iron)
	lamp(p + Vector3.DOWN * 0.3, GOLD, energy, reach)


# --- The ground ------------------------------------------------------------------------------------------------------

func _lie(x: float, z: float) -> float:
	# Dug out for the cellar and its stair outside. What slopes round it is under floors.
	if (absf(x) <= 11.0 and z >= -27.0 and z <= -12.0) or (absf(x) <= 2.0 and z >= -34.0 and z <= -26.0):
		return DEEP - 0.6
	var off := Vector2(maxf(absf(x) - WALL_X - 7.0, 0.0), maxf(maxf(z - WALL_S - 7.0, WALL_N - 7.0 - z), 0.0)).length()
	return YARD - 7.0 * smoothstep(0.0, 17.0, off)


static func _line(p: Vector2, a: Vector2, b: Vector2, half: float) -> float:
	return smoothstep(half + 0.5, half - 0.5, Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p))


func _gravel(p: Vector2) -> float:
	var out := 0.0
	for w: Array in [[Vector2(0, 13), Vector2(0, 80), 3.0], [Vector2(-31, 24), Vector2(31, 24), 1.7], [Vector2(-31, 12), Vector2(31, 12), 1.8], [Vector2(-31, 12), Vector2(-31, -32), 1.7], [Vector2(31, 12), Vector2(31, -32), 1.7],
			[Vector2(-31, -32), Vector2(-3, -32), 1.7], [Vector2(3, -32), Vector2(31, -32), 1.7], [Vector2(-31, 12), Vector2(-31, 34), 1.5], [Vector2(31, 12), Vector2(31, 34), 1.5], [Vector2(-31, 34.5), Vector2(31, 34.5), 1.8], [Vector2(-31, -10), Vector2(-28, -10), 1.6], [Vector2(31, -2), Vector2(28, -2), 1.6], [Vector2(0, -33), Vector2(0, -38), 1.8]]:
		out = maxf(out, _line(p, w[0], w[1], w[2]))
	return maxf(out, smoothstep(7.8, 7.0, p.distance_to(Vector2(0, 24))))


func _land() -> void:
	_step = 1.0
	_corner = NEAR_LAND.position
	_nx = int(NEAR_LAND.size.x) + 1
	_heights.resize(_nx * (int(NEAR_LAND.size.y) + 1))
	for i in _heights.size():
		_heights[i] = _lie(_corner.x + i % _nx, _corner.y + i / _nx)
	const PX := 2
	var img := Image.create(92 * PX, 124 * PX, false, Image.FORMAT_RGBA8)
	for k in img.get_height():
		for i in img.get_width():
			img.set_pixel(i, k, Color(0, _gravel(Vector2(-46 + (i + 0.5) / PX, -46 + (k + 0.5) / PX)), 0, 1))
	_d = {"trees": [], "picture": [-46, -46, 46, 78]}
	for z: int in [-22, -14, -5, 3]:
		_d.trees.append([-34.8, z, 10.5, 0])
		_d.trees.append([34.8, z + 1, 10.5, 0])
	for p: Vector2 in [Vector2(-33, -38.5), Vector2(33, -38.5), Vector2(-9.5, -38.5), Vector2(10, -39), Vector2(-35, 19), Vector2(35, 19), Vector2(-35, 30), Vector2(35, 30)]:
		_d.trees.append([p.x, p.y, 11.0, 0])
	var own := RandomNumberGenerator.new()
	own.seed = 66
	for i in 170:
		var a := own.randf() * TAU
		var p := Vector2(cos(a) * own.randf_range(40.5, 54.0), sin(a) * own.randf_range(44.0, 58.0) - 2.0)
		if own.randf() < 0.6:
			p = Vector2(own.randf_range(40.5, 47.0) * signf(p.x), own.randf_range(-46, 42)) if own.randf() < 0.6 else Vector2(own.randf_range(-46, 46), own.randf_range(-52, -45))
		if Rect2(-WALL_X, WALL_N, WALL_X * 2, WALL_S - WALL_N).grow(1.8).has_point(p) or (absf(p.x) < 9.0 and p.y > 0.0) or _lie(p.x, p.y) < -4.5:
			continue
		_d.trees.append([p.x, p.y, own.randf_range(9.0, 15.0), int(own.randf() < 0.45)])
	_ground({"grass": "Grass005", "earth": "Ground103", "gravel": "Gravel043", "paving": "Concrete048", "asphalt": "Asphalt033"}, {"lush": 0.8, "where": ImageTexture.create_from_image(img)})


# --- Walls, floors, stairs -------------------------------------------------------------------------------------------

## A wall from a to b (x, z), along x or along z, from height y0 to y1. Looking from a to b, `left` and `right` are how its two sides look:
## m, and for rooms low (panelling), floor (where that stands). holes: [where along it (x or z), width, from, to, "door" | "window" | "none"].
func _wall_of(a: Vector2, b: Vector2, y0: float, y1: float, left: Dictionary, right: Dictionary, holes := [], thick := 0.5) -> void:
	var along_x := absf(b.x - a.x) > absf(b.y - a.y)
	var from := minf(a.x, b.x) if along_x else minf(a.y, b.y)
	var to := maxf(a.x, b.x) if along_x else maxf(a.y, b.y)
	var fixed_ := a.y if along_x else a.x
	var spot_ := func(c: float, y: float, off: float) -> Vector3: return Vector3(c, y, fixed_ + off) if along_x else Vector3(fixed_ + off, y, c)
	var dims := func(l: float, h_: float, t: float) -> Vector3: return Vector3(l, h_, t) if along_x else Vector3(t, h_, l)
	# Left of +x is north (-z), left of +z is east (+x).
	var sides := [[left, -1.0 if along_x else 1.0], [right, 1.0 if along_x else -1.0]]
	var piece := func(p: float, q: float, low: float, high: float) -> void:
		if q - p < 0.02 or high - low < 0.02:
			return
		for s: Array in sides:
			box(spot_.call((p + q) * 0.5, low, s[1] * thick * 0.25), dims.call(q - p, high - low, thick * 0.5), s[0].m, 0, Vector3.ZERO, true, 0.001)
			if s[0].has("low") and absf(low - minf(y0, s[0].floor)) < 0.05 or (s[0].has("low") and low < s[0].floor + 0.1):
				var f: float = s[0].floor
				var t := minf(high - f, 1.15)
				if t > 0.3:
					box(spot_.call((p + q) * 0.5, f, s[1] * (thick * 0.5 + 0.03)), dims.call(q - p, t, 0.06), s[0].low, 0, Vector3.ZERO, false, 0.005)
					box(spot_.call((p + q) * 0.5, f, s[1] * (thick * 0.5 + 0.06)), dims.call(q - p, 0.2, 0.12), s[0].low, 0, Vector3.ZERO, false, 0.02)
					box(spot_.call((p + q) * 0.5, f + t, s[1] * (thick * 0.5 + 0.05)), dims.call(q - p, 0.07, 0.1), _gilt, 0, Vector3.ZERO, false, 0.02)
			elif not s[0].has("low") and s[0].m == _brick and low < 0.0:
				box(spot_.call((p + q) * 0.5, low, s[1] * (thick * 0.5 + 0.08)), dims.call(q - p, minf(high, -0.1) - low, 0.16), _trim, 0, Vector3.ZERO, false, 0.03)
	holes.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var at_ := from
	for o: Array in holes:
		var p: float = o[0] - o[1] * 0.5
		var q: float = o[0] + o[1] * 0.5
		piece.call(at_, p, y0, y1)
		piece.call(p, q, y0, o[2])
		piece.call(p, q, o[3], y1)
		at_ = q
		if o[4] == "none":
			continue
		var tall: float = o[3] - o[2]
		for s: Array in sides:
			var face: float = s[1] * (thick * 0.5 + 0.02)
			var fr: Material = _trim if s[0].m == _brick or s[0].m == _vault else _panel
			for e: float in [p, q]:
				box(spot_.call(e, o[2], face), dims.call(0.24, tall, 0.2), fr, 0, Vector3.ZERO, false, 0.03)
			box(spot_.call(o[0], o[3], face), dims.call(o[1] + 0.5, 0.26, 0.26), fr, 0, Vector3.ZERO, false, 0.04)
			if o[4] == "door":
				box(spot_.call(o[0], o[3] + 0.26, face), dims.call(o[1] + 0.8, 0.1, 0.34), _gilt if fr == _panel else _trim, 0, Vector3.ZERO, false, 0.02)
				continue
			box(spot_.call(o[0], o[2] - 0.12, face * 1.15), dims.call(o[1] + 0.5, 0.14, 0.34), fr, 0, Vector3.ZERO, false, 0.03)
			var pane: Material = _lit if s[0].m == _brick else _night
			box(spot_.call(o[0], o[2], s[1] * 0.05), dims.call(o[1], tall, 0.1), pane, 0, Vector3.ZERO, false, 0.001)
			for i in range(1, 3):
				box(spot_.call(lerpf(p, q, i / 3.0), o[2], s[1] * 0.11), dims.call(0.05, tall, 0.05), _iron, 0, Vector3.ZERO, false, 0.005)
			for i in range(1, 4):
				box(spot_.call(o[0], o[2] + tall * i / 4.0, s[1] * 0.11), dims.call(o[1], 0.05, 0.05), _iron, 0, Vector3.ZERO, false, 0.005)
			_spandrel(spot_.call(o[0], o[3], s[1] * 0.17), o[1], 0.0 if along_x else 90.0, fr)
		if o[4] == "window":
			unseen(spot_.call(o[0], o[2], 0.0), dims.call(o[1], tall, thick))
	piece.call(at_, to, y0, y1)
	for s: Array in sides:
		if s[0].has("low") and s[0].m != _vault:
			box(spot_.call((from + to) * 0.5, y1 - 0.5, s[1] * (thick * 0.5 + 0.1)), dims.call(to - from, 0.24, 0.2), _panel, 0, Vector3.ZERO, false, 0.05)


static var _spandrels := {}

## The stone over a pointed arch: fills the corners above it. at_: the middle of the opening's upper edge.
func _spandrel(at_: Vector3, wide: float, yaw: float, m: Material) -> void:
	if not _spandrels.has(wide):
		var half := wide * 0.5
		var tall := half * 1.25
		var line := PackedVector2Array([Vector2(-half, 0.02)])
		for i in 9: # The left side up to the point,
			var t := i / 8.0 * PI / 2.0
			line.append(Vector2(-half * pow(cos(t), 1.25), -tall + (tall - 0.03) * sin(t)))
		for i in range(7, -1, -1): # and down the right one.
			var t := i / 8.0 * PI / 2.0
			line.append(Vector2(half * pow(cos(t), 1.25), -tall + (tall - 0.03) * sin(t)))
		line.append(Vector2(half, 0.02))
		_spandrels[wide] = extrusion(line, 0.1)
	_place(_spandrels[wide], at_, Vector3(0, yaw, 0), m, null)


static func _room_style(m: Material, low: Material, floor_ := 0.0) -> Dictionary:
	return {"m": m, "low": low, "floor": floor_}


static func _win(c: float, floor_: float, wide := 1.9) -> Array:
	return [c, wide, floor_ + 1.25, floor_ + 4.4, "window"]


static func _gap(c: float, wide: float, floor_ := 0.0, tall := 4.2) -> Array:
	return [c, wide, floor_, floor_ + tall, "door"]


## Steps with a runner of carpet on them.
func _flight(from: Vector3, to: Vector3, wide: float, m: Material, carpet := 0.0) -> void:
	stairs(from, to, wide, m)
	if carpet <= 0.0:
		return
	var n := maxi(int(absf(to.y - from.y) / 0.22), 1)
	var go := Vector3(to.x - from.x, 0, to.z - from.z) / n
	var yaw := rad_to_deg(atan2(go.x, go.z))
	for i in n:
		var tall := (to.y - from.y) * (i + 1) / n
		box(from + go * (i + 0.5) - go.normalized() * 0.012 + Vector3.UP * (tall - (to.y - from.y) / n), Vector3(carpet, (to.y - from.y) / n + 0.014, go.length() + 0.04), _carpet, yaw, Vector3.ZERO, false, 0.01)


var _balusters := []

func _banister(a: Vector3, b: Vector3, posts := true) -> void:
	var d := b - a
	var yaw := rad_to_deg(atan2(d.x, d.z))
	var tilt := -rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
	box((a + b) * 0.5 + Vector3.UP * 0.94, Vector3(0.14, 0.1, d.length()), _panel, yaw, Vector3(tilt, 0, 0), false, 0.04)
	box((a + b) * 0.5 + Vector3.UP * 0.02, Vector3(0.12, 0.08, d.length()), _panel, yaw, Vector3(tilt, 0, 0), false, 0.02)
	var n := maxi(int(d.length() / 0.34), 1)
	for i in range(1, n):
		_balusters.append(Transform3D(Basis(), a + d * i / n + Vector3.UP * 0.5))
	if posts:
		for p: Vector3 in [a, b]:
			box(p, Vector3(0.24, 1.15, 0.24), _panel, yaw, Vector3.ZERO, false, 0.03)
			ball(p + Vector3.UP * 1.26, 0.13, _gilt)


func _ceiling(r: Rect2, y: float, holes: Array[Rect2] = [], beams := 4) -> void:
	holed_floor(r, y, 0.04, holes, _plaster)
	for i in beams:
		var x := r.position.x + r.size.x * (i + 0.5) / beams
		if holes.is_empty():
			box(Vector3(x, y - 0.24, r.get_center().y), Vector3(0.28, 0.22, r.size.y), _panel, 0, Vector3.ZERO, false, 0.03)


func _rug(c: Vector3, s: Vector2, yaw := 0.0) -> void:
	box(c, Vector3(s.x, 0.02, s.y), _gilt_cloth(), yaw, Vector3.ZERO, false, 0.005)
	box(c, Vector3(s.x - 0.3, 0.03, s.y - 0.3), _carpet, yaw, Vector3.ZERO, false, 0.005)


func _gilt_cloth() -> Material:
	return mat("Fabric085", Color("e0a850"), 0.6)


func _shell() -> void:
	var hall := _room_style(mat("Plaster003", Color("a83a44"), 3.0), _panel)
	var hall_up := _room_style(hall.m, _panel, UP)
	var books := _room_style(mat("Plaster003", Color("8a7a78"), 3.0), _panel)
	var dine := _room_style(mat("Plaster003", Color("c9a878"), 3.0), _panel)
	var cook := _room_style(mat("Plaster003", Color("cfc6bc"), 3.0), mat("Tiles141", Color("b8c4c4"), 1.4))
	var works := _room_style(mat("Bricks113A", Color("b49a94"), 2.6), _panel)
	var ball_ := _room_style(mat("Plaster003", Color("8c2438"), 3.0), _panel, UP)
	var long := _room_style(mat("Plaster003", Color("3f5f66"), 3.0), _panel, UP)
	var bed := _room_style(mat("Plaster003", Color("a8687c"), 3.0), _panel, UP)
	const A := -1.0
	const B := 5.1
	# The front, from west to east. Left of it is inside.
	_wall_of(Vector2(-X, S), Vector2(-IN, S), A, ROOF, books, _out, [_win(-23, UP), _win(-18.5, UP), _win(-14, UP)])
	_wall_of(Vector2(-IN, S), Vector2(IN, S), A, B, hall, _out, [_win(-7, 0), _gap(0, 4.4), _win(7, 0)])
	_wall_of(Vector2(-IN, S), Vector2(IN, S), B, ROOF, hall_up, _out, [_win(-7, UP), _gap(0, 3.4, UP, 4.0), _win(7, UP)])
	_wall_of(Vector2(IN, S), Vector2(X, S), A, B, dine, _out, [_win(14, 0), _win(18.5, 0), _win(23, 0)])
	_wall_of(Vector2(IN, S), Vector2(X, S), B, ROOF, bed, _out, [_win(14, UP), _win(18.5, UP), _win(23, UP)])
	# The back. Left of it is outside.
	_wall_of(Vector2(-X, N), Vector2(-IN, N), A, ROOF, _out, books, [_win(-23, 0), _win(-18.5, 0), _win(-14, 0), _win(-23, UP), _win(-18.5, UP), _win(-14, UP)].slice(3))
	_wall_of(Vector2(-IN, N), Vector2(IN, N), A, B, _out, works, [_gap(6.5, 3.2)])
	_wall_of(Vector2(-IN, N), Vector2(IN, N), B, ROOF, _out, ball_, [_win(-5.5, UP, 2.6), _win(0, UP, 2.6), _win(5.5, UP, 2.6)])
	_wall_of(Vector2(IN, N), Vector2(X, N), A, B, _out, cook, [_win(24.5, 0)])
	_wall_of(Vector2(IN, N), Vector2(X, N), B, ROOF, _out, long, [_win(13, UP), _win(18.5, UP), _win(24, UP)])
	# West side: left is inside. Two storeys of windows would have to share a wall, so the lower ones are only at the door.
	_wall_of(Vector2(-X, N), Vector2(-X, S), A, B, books, _out, [_win(-22, 0), _win(-16.5, 0), _gap(-10.7, 3.2), _win(-5, 0), _win(1, 0)])
	_wall_of(Vector2(-X, N), Vector2(-X, S), B, ROOF, _room_style(books.m, _panel, UP), _out, [_win(-22, UP), _win(-16.5, UP), _win(-10.7, UP), _win(-5, UP), _win(1, UP)])
	# East side: left is outside.
	_wall_of(Vector2(X, N), Vector2(X, Z), A, B, _out, cook, [_win(-21, 0), _win(-16, 0)])
	_wall_of(Vector2(X, Z), Vector2(X, S), A, B, _out, dine, [_win(-7.5, 0), _gap(-2, 3.2), _win(3.5, 0)])
	_wall_of(Vector2(X, N), Vector2(X, Z), B, ROOF, _out, long, [_win(-16, UP)])
	_wall_of(Vector2(X, Z), Vector2(X, S), B, ROOF, _out, bed, [_win(-7.5, UP), _win(-2, UP), _win(3.5, UP)])
	# Between the middle and the wings: left is east.
	_wall_of(Vector2(-IN, N), Vector2(-IN, Z), A, B, works, books, [_gap(-24, 3.0)])
	_wall_of(Vector2(-IN, N), Vector2(-IN, Z), B, ROOF, ball_, _room_style(books.m, _panel, UP), [_gap(-23.6, 3.2, UP, 4.0)])
	_wall_of(Vector2(-IN, Z), Vector2(-IN, S), A, B, hall, books, [_gap(-2, 3.4)])
	_wall_of(Vector2(-IN, Z), Vector2(-IN, S), B, ROOF, hall_up, _room_style(books.m, _panel, UP), [_gap(-2, 3.4, UP, 4.0)])
	_wall_of(Vector2(IN, N), Vector2(IN, Z), A, B, cook, works, [_gap(-19, 3.2)])
	_wall_of(Vector2(IN, N), Vector2(IN, Z), B, ROOF, long, ball_, [_gap(-13.85, 2.8, UP, 4.0)])
	_wall_of(Vector2(IN, Z), Vector2(IN, S), A, B, dine, hall, [_gap(-2, 3.4)])
	_wall_of(Vector2(IN, Z), Vector2(IN, S), B, ROOF, bed, hall_up, [_gap(-2, 3.4, UP, 4.0)])
	# Between front and back: left is north.
	_wall_of(Vector2(-IN, Z), Vector2(IN, Z), A, B, works, hall, [_gap(0, 4.0)])
	_wall_of(Vector2(-IN, Z), Vector2(IN, Z), B, ROOF, ball_, hall_up, [_gap(0, 4.0, UP, 4.0)])
	_wall_of(Vector2(IN, Z), Vector2(X, Z), A, B, cook, dine, [_gap(18.5, 3.4)])
	_wall_of(Vector2(IN, Z), Vector2(X, Z), B, ROOF, long, bed, [_gap(18.5, 3.4, UP, 4.0)])
	# Corners and bands of pale stone outside.
	for x: float in [-IN, IN]:
		box(Vector3(x, -1, S + 0.28), Vector3(1.0, 12.4, 0.5), _trim, 0, Vector3.ZERO, true, 0.06)
		box(Vector3(x, -1, N - 0.28), Vector3(1.0, 12.4, 0.5), _trim, 0, Vector3.ZERO, true, 0.06)
	for y: float in [5.05, ROOF - 0.35]:
		var t := 0.3 if y < 6.0 else 0.6
		for z: float in [S + 0.3, N - 0.3]:
			box(Vector3(0, y, z), Vector3(X * 2 + 1.2, t, 0.34 if y < 6.0 else 0.6), _trim, 0, Vector3.ZERO, false, 0.05)
		for x: float in [-X - 0.3, X + 0.3]:
			box(Vector3(x, y, (N + S) * 0.5), Vector3(0.34 if y < 6.0 else 0.6, t, S - N + 1.2), _trim, 0, Vector3.ZERO, false, 0.05)
	# The floors.
	var check := mat("Tiles141", Color("c8b4b0"), 3.0, {"roughness": 0.35})
	holed_floor(Rect2(-IN, Z, IN * 2, S - Z), 0, 0.5, [], _marble)
	holed_floor(Rect2(-X, N, X - IN, S - N), 0, 0.5, [], _wood)
	holed_floor(Rect2(IN, Z, X - IN, S - Z), 0, 0.5, [], _wood)
	holed_floor(Rect2(IN, N, X - IN, Z - N), 0, 0.5, [], check)
	holed_floor(Rect2(-IN, N, IN * 2, Z - N), 0, 0.5, [Rect2(-9.75, -22.0, 2.95, 8.0)], mat("Tiles139", Color("a08c88"), 2.4))
	holed_floor(Rect2(-IN, Z, IN * 2, S - Z), UP, 0.36, [Rect2(-7, -9, 14, 14)], _wood)
	_ceiling(Rect2(-IN, Z, IN * 2, S - Z), UP - 0.36, [Rect2(-7, -9, 14, 14)])
	holed_floor(Rect2(-IN, N, IN * 2, Z - N), UP, 0.36, [], mat("Marble021", Color("6e5a60"), 2.0, {"roughness": 0.25}))
	_ceiling(Rect2(-IN, N, IN * 2, Z - N), UP - 0.36)
	var back_stair: Array[Rect2] = [Rect2(13.4, -25.75, 8.6, 2.85)]
	holed_floor(Rect2(IN, N, X - IN, Z - N), UP, 0.36, back_stair, _wood)
	_ceiling(Rect2(IN, N, X - IN, Z - N), UP - 0.36, back_stair)
	holed_floor(Rect2(IN, Z, X - IN, S - Z), UP, 0.36, [], _wood)
	_ceiling(Rect2(IN, Z, X - IN, S - Z), UP - 0.36)
	# The roof over everything, with the way out of the ballroom.
	var hatch: Array[Rect2] = [Rect2(7.1, -24.2, 2.75, 8.7)]
	holed_floor(Rect2(-IN, N, IN * 2, S - N), ROOF, 0.4, hatch, mat("Tiles139", Color("8f7c80"), 2.4))
	_ceiling(Rect2(-IN, N, IN * 2, Z - N), ROOF - 0.4, hatch)
	_ceiling(Rect2(-IN, Z, IN * 2, S - Z), ROOF - 0.4, [], 5)
	for s: float in [-1.0, 1.0]:
		holed_floor(Rect2(s * (X + IN) * 0.5 - (X - IN) * 0.5, N, X - IN, S - N), ROOF, 0.4, [], _plaster)
		_ceiling(Rect2(s * (X + IN) * 0.5 - (X - IN) * 0.5, N, X - IN, S - N), ROOF - 0.4, [], 5)


# --- Inside ----------------------------------------------------------------------------------------------------------

func _column(p: Vector3, tall: float, r := 0.32, m: Material = null) -> void:
	cyl(p, r, tall, m if m else _marble, -1, true, 20)
	box(p, Vector3(r * 2.9, 0.3, r * 2.9), _trim, 0, Vector3.ZERO, false, 0.04)
	box(p + Vector3.UP * (tall - 0.3), Vector3(r * 2.9, 0.3, r * 2.9), _gilt, 0, Vector3.ZERO, false, 0.04)


func _hall() -> void:
	# A diamond pattern in the marble, and the carpet from the door up the stairs.
	var dark := mat("Marble021", Color("5a2a34"), 2.0, {"roughness": 0.25})
	for x in range(-4, 5):
		for z in range(0, 4):
			if absi(x) > 0:
				box(Vector3(x * 1.7, 0, -0.1 + z * 1.9), Vector3(0.85, 0.008, 0.85), dark, 45, Vector3.ZERO, false, 0.001)
	_rug(Vector3(0, 0, 3.1), Vector2(3.0, 9.2))
	# The stair: up the middle, then left and right.
	_flight(Vector3(0, 0, -1.5), Vector3(0, 2.75, -6), 5.0, _marble, 2.7)
	box(Vector3(0, 0, -7.5), Vector3(14, 2.74, 3), _panel, 0, Vector3.ZERO, true, 0.01)
	box(Vector3(0, 2.72, -7.5), Vector3(5.0, 0.03, 3), _carpet, 0, Vector3.ZERO, true, 0.005)
	for s: float in [-1.0, 1.0]:
		_flight(Vector3(s * 2.5, 2.75, -7.5), Vector3(s * 7.0, UP, -7.5), 3.0, _marble, 1.9)
		_banister(Vector3(s * 2.5, 0.1, -1.6), Vector3(s * 2.5, 2.75, -5.9))
		_banister(Vector3(s * 2.5, 2.75, -6.0), Vector3(s * 7.0, UP, -6.0))
		_banister(Vector3(s * 7.0, UP, -5.9), Vector3(s * 7.0, UP, 5.0))
		for z: float in [-5.9, -0.45, 5.0]:
			_column(Vector3(s * 7.35, 0, z + 0.3 * signf(z + 0.4) * float(z != -0.45)), UP - 0.36)
		box(Vector3(s * 6.95, UP - 0.5, -2), Vector3(0.14, 0.5, 14), _panel, 0, Vector3.ZERO, false, 0.02)
		_sconce(Vector3(s * 9.72, 2.3, 3.4), Vector3(-s, 0, 0))
		_sconce(Vector3(s * 9.72, 2.3, -8.5), Vector3(-s, 0, 0))
		_sconce(Vector3(s * 9.72, UP + 2.3, 2.5), Vector3(-s, 0, 0))
		_sconce(Vector3(s * 9.72, UP + 2.3, -8.5), Vector3(-s, 0, 0))
		_urn(Vector3(s * 3.6, 0, 7.0))
		_portrait(Vector3(s * 6.0, UP + 2.5, Z + 0.3), 0.0, ["suika", "flandre"][int(s > 0)], 2.2)
	_banister(Vector3(-7, UP, 5), Vector3(7, UP, 5), false)
	_banister(Vector3(-7, UP, -9), Vector3(7, UP, -9), false)
	for z: float in [5.05, -9.05]:
		box(Vector3(0, UP - 0.5, z), Vector3(14, 0.5, 0.14), _panel, 0, Vector3.ZERO, false, 0.02)
	lamp(Vector3(0, 3.6, -10.6), GOLD, 2.2, 7.0)
	bounce(Vector3(0, 5.4, -2), Vector3(20, 11, 20))


func _urn(p: Vector3) -> void:
	box(p, Vector3(0.7, 0.8, 0.7), _marble, 0, Vector3.ZERO, true, 0.04)
	lathe([Vector2(0.02, 0), Vector2(0.18, 0), Vector2(0.08, 0.12), Vector2(0.3, 0.45), Vector2(0.24, 0.7), Vector2(0.3, 0.76), Vector2(0.02, 0.7)], p + Vector3.UP * 0.8, _gilt, false, 20)
	for i in 5:
		_roses[0].append(at(p + Vector3(0.16, 1.66 + 0.06 * (i % 2), 0).rotated(Vector3.UP, i * 1.256), i * 50.0, Vector3.ONE * 0.16))
		_roses[1].append(Color.WHITE)


## Somebody who plays here, painted. yaw 0 looks south.
func _portrait(p: Vector3, yaw: float, who: String, tall := 1.9) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var wide := tall * 0.8
	box(p - Vector3.UP * tall * 0.5 - b.z * 0.04, Vector3(wide + 0.3, tall + 0.3, 0.08), _gilt, yaw, Vector3.ZERO, false, 0.03)
	box(p - Vector3.UP * (tall * 0.5 - 0.15) + b.z * 0.012, Vector3(wide, tall, 0.04), mat("Plaster003", Color("9a7a58"), 1.5), yaw, Vector3.ZERO, false, 0.005)
	var file := "res://assets/ui/faces/%s.png" % who
	if not ResourceLoader.exists(file):
		return
	var q := QuadMesh.new()
	q.size = Vector2(wide, wide)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(file)
	m.albedo_color = Color(0.95, 0.82, 0.68)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_place(q, p + Vector3.UP * (0.15 - (tall - wide) * 0.5) + b.z * 0.04, Vector3(0, yaw, 0), m, null)


## Books on a shelf: `long` metres of them from p along b.x, standing on p, backs to b.z.
func _row(p: Vector3, b: Basis, long: float, high := 0.52) -> void:
	var x := -long * 0.5
	while x < long * 0.5 - 0.1:
		var w := rng.randf_range(0.07, 0.17)
		var t := high * rng.randf_range(0.62, 0.9)
		if rng.randf() < 0.07:
			x += w * 2.0
			continue
		_books[0].append(Transform3D(b.scaled_local(Vector3(w * 0.94, t, 0.3)), p + b * Vector3(x + w * 0.5, t * 0.5, rng.randf_range(-0.03, 0.02))))
		_books[1].append([Color("7a2028"), Color("2d4a38"), Color("2c3560"), Color("8a6a34"), Color("54304e"), Color("3c2a20"), Color("a88c5c")][rng.randi() % 7] * rng.randf_range(0.75, 1.25))
		x += w


## A bookcase. Its middle on the floor, yaw 0 looks south.
func _bookcase(p: Vector3, long: float, tall: float, yaw: float, both := false) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var deep := 0.95 if both else 0.5
	unseen(p, Vector3(long, tall + 0.14, deep), yaw)
	box(p, Vector3(long - 0.1, tall, 0.1), _panel, yaw, Vector3.ZERO, false, 0.005)
	if not both:
		p += b.z * 0.0
	for s: float in [-0.5, 0.5]:
		box(p + b.x * s * (long - 0.1), Vector3(0.12, tall, deep), _panel, yaw, Vector3.ZERO, false, 0.01)
	box(p + Vector3.UP * tall, Vector3(long + 0.2, 0.14, deep + 0.16), _panel, yaw, Vector3.ZERO, false, 0.04)
	var rows := int(tall / 0.66)
	for i in rows:
		var y := 0.1 + i * (tall - 0.1) / rows
		box(p + Vector3.UP * (y - 0.06), Vector3(long - 0.1, 0.06, deep), _panel, yaw, Vector3.ZERO, false, 0.01)
		for s: float in ([-1.0, 1.0] if both else [1.0]):
			_row(p + Vector3.UP * y + b.z * s * (0.25 if both else 0.03), b if s > 0.0 else b * Basis(Vector3.UP, PI), long - 0.3)


func _library() -> void:
	var deck: Array[Rect2] = [Rect2(-X, N, X - IN, 5.0), Rect2(-X, -21, 4.0, 29), Rect2(-13.5, -21, 3.5, 21.5), Rect2(-23, -12, 9.5, 2.6)]
	for r in deck:
		holed_floor(r, UP, 0.36, [], _wood)
		_ceiling(r, UP - 0.36, [], 0)
	for l: Array in [[-23, -21, -13.5, -21], [-23, -21, -23, -12], [-23, -9.4, -23, 4.5], [-13.5, -21, -13.5, -12], [-13.5, -9.4, -13.5, 0.5], [-13.5, 0.5, -10.3, 0.5], [-23, -12, -13.5, -12], [-23, -9.4, -13.5, -9.4]]:
		_banister(Vector3(l[0], UP, l[1]), Vector3(l[2], UP, l[3]))
	for p: Vector2 in [Vector2(-22.8, -20.8), Vector2(-13.7, -20.8), Vector2(-22.8, -12.3), Vector2(-13.7, -12.3), Vector2(-22.8, -9.1), Vector2(-13.7, -9.1), Vector2(-22.8, 0.5), Vector2(-13.7, 0.2)]:
		_column(Vector3(p.x, 0, p.y), UP - 0.36, 0.2, _panel)
	_flight(Vector3(-12.4, 0, 6.15), Vector3(-23, UP, 6.15), 3.0, _panel, 1.7)
	_banister(Vector3(-12.6, 0.1, 4.6), Vector3(-23, UP, 4.6))
	for z: float in [-18.3, -15.0, -6.2, -2.9, 0.4]:
		_bookcase(Vector3(-18.25, 0, z), 7.6, 3.4, 0, true)
	# Along the walls, below and above.
	for z: float in [-19.2, -13.7, -7.85, -2.0, 3.6]:
		_bookcase(Vector3(-X + 0.52, 0, z), 2.6 if z != -13.7 and z != -7.85 else 1.6, 3.7, 90)
		_bookcase(Vector3(-X + 0.52, UP, z), 2.6, 3.7, 90)
	for x: float in [-23.0, -18.3, -13.8]:
		_bookcase(Vector3(x, 0, N + 0.52), 4.0, 3.7, 0)
	for x: float in [-20.75, -16.25]:
		_bookcase(Vector3(x, UP, N + 0.52), 2.3, 3.7, 0)
	for z: float in [-18.8, -12.5, -7.3]:
		_bookcase(Vector3(-IN - 0.52, 0, z), 4.6, 3.7, -90)
		_bookcase(Vector3(-IN - 0.52, UP, z), 4.6, 3.7, -90)
	# A place to read under the bridge.
	_rug(Vector3(-18.25, 0, -10.7), Vector2(7.5, 4.6))
	_table(Vector3(-16.2, 0, -10.7), Vector3(1.4, 0.8, 2.6))
	_armchair(Vector3(-20.6, 0, -9.6), 110)
	_armchair(Vector3(-20.6, 0, -11.9), 60)
	_globe(Vector3(-15.6, 0.0, -7.9))
	for i in 9: # Stacks nobody put back.
		var q := Vector3(rng.randf_range(-22, -14.4), 0, [-12.9, -4.5, -16.6][i % 3] + rng.randf_range(-0.3, 0.3))
		for k in 3 + i % 4:
			_books[0].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(0.34, 0.09, 0.46)), q + Vector3.UP * (0.045 + k * 0.09)))
			_books[1].append([Color("7a2028"), Color("2d4a38"), Color("2c3560"), Color("8a6a34")][rng.randi() % 4])
	for p: Vector3 in [Vector3(-18.25, 8.6, -16.5), Vector3(-18.25, 8.6, -3.4)]:
		_ring_light(p, 1.3, ROOF - 0.5 - p.y, 4.2, 13.0)
	for z: float in [-16.5, -4.4]:
		lamp(Vector3(-25.0, 3.4, z), GOLD, 2.0, 7.0)
		lamp(Vector3(-11.8, 3.4, z), GOLD, 2.0, 7.0)
	lamp(Vector3(-18.25, 3.9, -10.7), GOLD, 2.4, 8.0)
	lamp(Vector3(-25, UP + 3, 5.5), GOLD, 1.8, 7.0)
	lamp(Vector3(-18, 3.6, -23.6), GOLD, 2.2, 8.0)
	dust(Vector3(-18.5, 5, -9), Vector3(16, 9, 32), Color(1, 0.85, 0.65, 0.35), 90)
	bounce(Vector3(-18.5, 5.4, -9), Vector3(17, 11, 34))


func _table(p: Vector3, s: Vector3, cloth: Material = null) -> void:
	box(p + Vector3.UP * (s.y - 0.1), Vector3(s.x, 0.1, s.z), _panel, 0, Vector3.ZERO, false, 0.03)
	unseen(p, s)
	for x: float in [-0.42, 0.42]:
		for z: float in [-0.45, 0.45]:
			box(p + Vector3(x * s.x, 0, z * s.z), Vector3(0.14, s.y - 0.1, 0.14), _panel, 0, Vector3.ZERO, false, 0.03)
	if cloth:
		box(p + Vector3.UP * (s.y - 0.35), Vector3(s.x + 0.06, 0.37, s.z + 0.06), cloth, 0, Vector3.ZERO, false, 0.02)


func _armchair(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var hide := mat("Leather037", Color("9c2836"), 0.8)
	box(p, Vector3(0.9, 0.46, 0.85), hide, yaw, Vector3.ZERO, true, 0.08)
	box(p - b.z * 0.38, Vector3(0.9, 1.25, 0.2), hide, yaw, Vector3.ZERO, true, 0.08)
	for s: float in [-0.42, 0.42]:
		box(p + b.x * s, Vector3(0.18, 0.72, 0.85), hide, yaw, Vector3.ZERO, false, 0.07)


func _globe(p: Vector3) -> void:
	cyl(p, 0.3, 0.1, _panel, 0.1, false, 16)
	cyl(p, 0.05, 0.6, _gilt, -1, false, 10)
	ball(p + Vector3.UP * 1.05, 0.5, mat("Marble021", Color("3f7a80"), 1.0, {"roughness": 0.35}), true)
	lathe([Vector2(0.53, -0.04), Vector2(0.6, -0.04), Vector2(0.6, 0.04), Vector2(0.53, 0.04), Vector2(0.53, -0.04)], p + Vector3.UP * 1.05, _gilt, false, 28)


## A chair at a table, looking along yaw.
func _chair(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	box(p + Vector3.UP * 0.42, Vector3(0.5, 0.09, 0.5), _carpet, yaw, Vector3.ZERO, false, 0.03)
	box(p + Vector3.UP * 0.45 - b.z * 0.24, Vector3(0.48, 0.75, 0.06), _panel, yaw, Vector3.ZERO, false, 0.02)
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.2, 0.2]:
			box(p + b * Vector3(x, 0, z), Vector3(0.06, 0.43, 0.06), _panel, yaw, Vector3.ZERO, false, 0.01)


## A fireplace with a mirror over it. yaw 0 looks south.
func _fire(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for s: float in [-1.0, 1.0]:
		box(p + b.x * s * 1.05, Vector3(0.5, 1.7, 0.7), _marble, yaw, Vector3.ZERO, true, 0.04)
	box(p + Vector3.UP * 1.35, Vector3(2.6, 0.45, 0.7), _marble, yaw, Vector3.ZERO, true, 0.03)
	box(p + Vector3.UP * 1.8, Vector3(2.9, 0.12, 0.9), _trim, yaw, Vector3.ZERO, true, 0.03)
	box(p - b.z * 0.2, Vector3(1.7, 1.4, 0.2), paint(Color("140e0e"), 1.0), yaw, Vector3.ZERO, true, 0.01)
	for i in 3:
		box(p + b * Vector3(-0.3 + i * 0.3, 0.02, 0.1), Vector3(0.16, 0.16, 0.9), mat("Wood095", Color("4a3024"), 0.6), yaw + 70 + i * 20, Vector3.ZERO, false, 0.04)
		ball(p + b * Vector3(-0.35 + i * 0.35, 0.3, 0.12), 0.16 + 0.05 * (i % 2), glow(Color("ff7a28"), 3.0))
	lamp(p + b.z * 1.0 + Vector3.UP * 0.9, Color("ff8a3c"), 3.0, 7.5)


func _dining() -> void:
	_rug(Vector3(18.5, 0, -2), Vector2(6.4, 16.0))
	_table(Vector3(18.5, 0, -2), Vector3(2.4, 0.95, 12.0), paint(Color("efe6dc"), 0.9))
	box(Vector3(18.5, 0.97, -2), Vector3(0.8, 0.01, 12.1), _carpet, 0, Vector3.ZERO, false, 0.001)
	for i in 7:
		var z := -7.1 + i * 1.7
		for s: float in [-1.0, 1.0]:
			_chair(Vector3(18.5 + s * 1.75, 0, z), -90.0 * s)
			cyl(Vector3(18.5 + s * 0.85, 0.97, z), 0.2, 0.02, paint(Color("f4efe6"), 0.3), -1, false, 18)
			lathe([Vector2(0.06, 0), Vector2(0.01, 0.02), Vector2(0.012, 0.12), Vector2(0.06, 0.18), Vector2(0.065, 0.28)], Vector3(18.5 + s * 0.6, 0.97, z + 0.3), paint(Color("a01830"), 0.15, 0.3), false, 10)
		if i % 3 == 0:
			for k: float in [-0.18, 0.0, 0.18]:
				cyl(Vector3(18.5 + k, 0.98, z + 0.8), 0.03, 0.34 - absf(k) * 0.6, paint(Color("efe4cf"), 0.8), -1, false, 8)
				ball(Vector3(18.5 + k, 1.38 - absf(k) * 0.6, z + 0.8), 0.045, glow(Color("ffc878"), 7.0))
	for z: float in [-7.0, 3.0]:
		_ring_light(Vector3(18.5, 3.7, z), 0.9, 1.4, 3.6, 10.5)
	_fire(Vector3(10.6, 0, -7.8), 90)
	_portrait(Vector3(10.3, 3.2, -7.8), 90, "grand_dad", 1.8)
	_portrait(Vector3(10.3, 2.9, 3.6), 90, "zangief")
	for x: float in [12.6, 24.6]: # Sideboards
		box(Vector3(x, 0, Z + 0.7), Vector3(3.0, 1.1, 0.8), _panel, 0, Vector3.ZERO, true, 0.04)
		for k in 5:
			_bottle(Vector3(x - 1.1 + k * 0.5, 1.1, Z + 0.65), k)
	bounce(Vector3(18.5, 2.6, -2), Vector3(17, 5.2, 20))


func _bottle(p: Vector3, kind: int) -> void:
	lathe([Vector2(0.05, 0), Vector2(0.055, 0.22), Vector2(0.02, 0.3), Vector2(0.022, 0.4), Vector2(0.002, 0.4)], p, paint([Color("3a5a30"), Color("7a1a26"), Color("b8803a"), Color("2a3a5a")][kind % 4], 0.12, 0.2), false, 12)


func _kitchen() -> void:
	# The servants' stair up to the long gallery.
	_flight(Vector3(12, 0, -24.35), Vector3(22, UP, -24.35), 2.7, _panel)
	_banister(Vector3(12, 0.1, -22.95), Vector3(20.5, 4.7, -22.95), false)
	var top := mat("Marble021", Color("b8b0aa"), 1.6, {"roughness": 0.3})
	for c: Array in [[Vector3(18.5, 0, -18.2), Vector3(5.0, 0.95, 1.6)], [Vector3(25.9, 0, -18.5), Vector3(1.4, 0.95, 9.0)], [Vector3(13.6, 0, -13.0), Vector3(5.0, 0.95, 1.3)]]:
		box(c[0], c[1] - Vector3(0.1, 0.1, 0.1), _panel, 0, Vector3.ZERO, true, 0.02)
		box(c[0] + Vector3.UP * 0.87, Vector3(c[1].x, 0.08, c[1].z), top, 0, Vector3.ZERO, true, 0.02)
	# The range, under its hood.
	box(Vector3(23.6, 0, -13.1), Vector3(3.6, 1.0, 1.4), paint(Color("4a444c"), 0.6, 0.2), 0, Vector3.ZERO, true, 0.04)
	box(Vector3(23.6, 2.9, -12.9), Vector3(3.8, 0.5, 1.6), paint(Color("b0733c"), 0.45, 0.4), 0, Vector3.ZERO, true, 0.05)
	box(Vector3(23.6, 3.4, -12.75), Vector3(1.6, 1.74, 1.0), paint(Color("b0733c"), 0.45, 0.4), 0, Vector3.ZERO, true, 0.05)
	for i in 3:
		box(Vector3(22.5 + i * 1.1, 0.3, -13.82), Vector3(0.8, 0.45, 0.04), glow(Color("ff6a24"), 1.6), 0, Vector3.ZERO, false, 0.01)
		lathe([Vector2(0.02, 0), Vector2(0.3, 0), Vector2(0.32, 0.36), Vector2(0.28, 0.36), Vector2(0.27, 0.3), Vector2(0.01, 0.3)], Vector3(22.5 + i * 1.1, 1.0, -13.1), paint(Color("b8763c"), 0.3, 1.0), false, 20)
	bar(Vector3(16.2, 3.0, -18.2), Vector3(20.8, 3.0, -18.2), 0.03, _iron) # Pans on a rail
	for i in 7:
		var p := Vector3(16.5 + i * 0.66, 2.35, -18.2)
		bar(p + Vector3.UP * 0.2, p + Vector3.UP * 0.62, 0.015, _iron)
		cyl(p, 0.2 + 0.05 * (i % 3), 0.1, paint(Color("b8763c"), 0.3, 1.0), -1, false, 18)
	for s: float in [16.3, 20.7]:
		bar(Vector3(s, 3.0, -18.2), Vector3(s, 5.1, -18.2), 0.02, _iron)
	for x: float in [14.5, 22.0]:
		_ring_light(Vector3(x, 3.7, -16.5 if x < 20.0 else -19.5), 0.7, 1.4, 3.4, 10.0)
	lamp(Vector3(23.6, 1.6, -14.6), Color("ff8a3c"), 1.8, 5.0)
	loose("crate", Vector3(11.3, 0, -21.6), 12)
	loose("crate", Vector3(24.4, 0, -25.0), 30)


static func _gear(teeth: int, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in teeth:
		for k: Array in [[0.0, 0.88], [0.22, 1.0], [0.5, 1.0], [0.72, 0.88]]:
			var a: float = TAU * (i + k[0]) / teeth
			out.append(Vector2(cos(a), sin(a)) * r * k[1])
	return out


func _clockwork() -> void:
	# Wheels on the north wall, driven by the same clock as the tower's hands.
	for g: Array in [[-1.6, 2.6, 24, 1.75, 1.0], [1.5, 3.55, 16, 1.17, -1.5], [-3.95, 1.35, 12, 0.88, -2.0], [-3.9, 3.9, 10, 0.75, -2.4], [2.95, 2.05, 9, 0.68, 2.67]]:
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(g[0], g[1], N + 0.6)
		var brass := paint([Color("c08f42"), Color("a8643a")][int(g[2]) % 4 / 2], 0.35, 1.0)
		var disc := extrusion(_gear(g[2], g[3]), 0.16)
		for part: Array in [[disc, brass, 0.0, 1.0], [disc, _iron, 0.07, 0.72]]:
			var mi := MeshInstance3D.new()
			mi.mesh = part[0]
			mi.material_override = part[1]
			mi.position.z = part[2]
			mi.scale = Vector3(part[3], part[3], 1)
			n.add_child(mi)
		for i in 3:
			var spoke := MeshInstance3D.new()
			spoke.mesh = bevel_box(Vector3(g[3] * 1.3, 0.14, 0.06), 0.02)
			spoke.material_override = brass
			spoke.position.z = 0.17
			spoke.rotation.z = PI * i / 3.0
			n.add_child(spoke)
		_gears.append([n, g[4]])
	unseen(Vector3(-0.8, 0, N + 0.55), Vector3(8.2, 5.0, 0.6))
	_pendulum = Node3D.new()
	add_child(_pendulum)
	_pendulum.position = Vector3(-0.2, 5.0, N + 1.05)
	var rod := MeshInstance3D.new()
	rod.mesh = bevel_box(Vector3(0.08, 3.4, 0.05), 0.02)
	rod.material_override = _gilt
	rod.position.y = -1.7
	var bob := MeshInstance3D.new()
	var disc2 := CylinderMesh.new()
	disc2.top_radius = 0.5
	disc2.bottom_radius = 0.5
	disc2.height = 0.14
	bob.mesh = disc2
	bob.material_override = _gilt
	bob.rotation_degrees.x = 90.0
	bob.position.y = -3.5
	_pendulum.add_child(rod)
	_pendulum.add_child(bob)
	# Clocks that all show another time.
	for p: Array in [[Vector3(9.35, 0, -23.6), -90], [Vector3(9.35, 0, -14.9), -90], [Vector3(6.2, 0, Z - 0.65), 180], [Vector3(-4.6, 0, Z - 0.65), 180], [Vector3(4.2, 0, Z - 0.65), 180]]:
		_long_clock(p[0], p[1])
	_banister(Vector3(-6.75, 0, -21.9), Vector3(-6.75, 0, -14.1))
	_banister(Vector3(-9.7, 0, -22.0), Vector3(-6.8, 0, -22.0))
	_table(Vector3(2.2, 0, -18.6), Vector3(2.6, 0.9, 1.4))
	for i in 4:
		box(Vector3(1.3 + i * 0.5, 0.9, -18.6 + 0.2 * (i % 2)), Vector3(0.24, 0.3, 0.2), [_gilt, _panel][i % 2], i * 25, Vector3.ZERO, false, 0.04)
	_ring_light(Vector3(-1.5, 3.9, -18.5), 1.0, 1.2, 3.6, 11.0)
	_sconce(Vector3(9.72, 2.3, -22.0), Vector3(-1, 0, 0), 2.0)
	lamp(Vector3(-8.2, 3.2, -15.5), GOLD, 2.2, 7.0)


func _long_clock(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	box(p, Vector3(0.75, 0.6, 0.5), _panel, yaw, Vector3.ZERO, true, 0.04)
	box(p + Vector3.UP * 0.6, Vector3(0.52, 1.2, 0.38), _panel, yaw, Vector3.ZERO, true, 0.02)
	box(p + Vector3.UP * 1.8, Vector3(0.72, 0.75, 0.46), _panel, yaw, Vector3.ZERO, true, 0.04)
	box(p + Vector3.UP * 0.75 + b.z * 0.18, Vector3(0.34, 0.9, 0.04), paint(Color("1a1210"), 0.1), yaw, Vector3.ZERO, false, 0.005)
	box(p + Vector3.UP * 0.9 + b.z * 0.21, Vector3(0.16, 0.16, 0.02), _gilt, yaw, Vector3(0, 0, 45), false, 0.005)
	box(p + Vector3.UP * 1.9 + b.z * 0.23, Vector3(0.54, 0.54, 0.02), paint(Color("efe6d0"), 0.5), yaw, Vector3.ZERO, false, 0.005)
	var t := rng.randf() * TAU
	for h_: Array in [[t, 0.2, 0.03], [t * 3.0, 0.14, 0.045]]:
		var n := box(Vector3.ZERO, Vector3(h_[2], h_[1], 0.01), _iron, 0, Vector3.ZERO, false, 0.001)
		n.transform = Transform3D(b * Basis(Vector3.BACK, h_[0]), p + Vector3.UP * 2.17 + b.z * 0.25) * Transform3D(Basis(), Vector3(0, h_[1] * 0.5, 0))
	box(p + Vector3.UP * 2.55, Vector3(0.85, 0.12, 0.56), _panel, yaw, Vector3.ZERO, false, 0.04)


func _cellar() -> void:
	var rock_ := {"m": _vault}
	const A := DEEP - 0.3
	const B := -0.5
	floor_at(Vector3(0, DEEP, -19), Vector3(21, 0.5, 15), mat("PavingStones151", Color("8a7c80"), 2.4))
	_wall_of(Vector2(-IN, N), Vector2(-IN, Z), A, B, rock_, rock_)
	_wall_of(Vector2(IN, N), Vector2(IN, Z), A, B, rock_, rock_)
	_wall_of(Vector2(-IN, Z), Vector2(IN, Z), A, B, rock_, rock_)
	_wall_of(Vector2(-IN, N), Vector2(IN, N), A, B, rock_, rock_, [[0, 3.2, DEEP, -1.0, "door"]])
	_flight(Vector3(-8.25, DEEP, -22.0), Vector3(-8.25, 0, -14.0), 2.9, _vault)
	box(Vector3(-6.72, DEEP, -17.0), Vector3(0.12, 0.9, 6.0), _panel, 0, Vector3.ZERO, false, 0.02)
	# Out into the garden.
	floor_at(Vector3(0, DEEP, -26.6), Vector3(3.2, 0.5, 1.4), mat("PavingStones151", Color("8a7c80"), 2.4))
	_flight(Vector3(0, DEEP, -26.9), Vector3(0, YARD, -33.4), 3.2, _trim)
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 1.85, DEEP - 0.3, -30.0), Vector3(0.5, 5.0, 7.6), _vault, 0, Vector3.ZERO, true, 0.02)
		box(Vector3(s * 1.85, -0.3, -30.0), Vector3(0.66, 0.14, 7.7), _trim, 0, Vector3.ZERO, true, 0.03)
		lamp(Vector3(s * 5.4, -2.0, -15.5), GOLD, 2.8, 8.5)
		_street_light(Vector3(s * 2.6, YARD, -34.2))
	lamp(Vector3(0, -2.2, -28.5), GOLD, 2.2, 7.0)
	lamp(Vector3(2, -2.0, -22.5), GOLD, 2.8, 8.5)
	lamp(Vector3(-8.2, -1.8, -22.8), GOLD, 2.2, 7.0)
	# Arches between pillars.
	for x: float in [-3.6, 3.6]:
		for z: float in [-22.4, -15.8]:
			box(Vector3(x, DEEP, z), Vector3(0.8, 4.5, 0.8), _vault, 0, Vector3.ZERO, true, 0.05)
			box(Vector3(x, DEEP + 3.6, z), Vector3(1.5, 0.9, 1.5), _vault, 0, Vector3.ZERO, false, 0.3)
		box(Vector3(x, -0.95, -19), Vector3(0.6, 0.45, 14), _vault, 0, Vector3.ZERO, false, 0.05)
	# Casks along the east wall, bottles along the south one.
	for i in 4:
		_cask(Vector3(8.6, DEEP, -24.0 + i * 2.5), 1.0)
	for i in 3:
		_cask(Vector3(8.6, DEEP + 1.95, -22.75 + i * 2.5), 0.9)
	var glassy := StandardMaterial3D.new()
	glassy.vertex_color_use_as_albedo = true
	glassy.roughness = 0.15
	var list := []
	var tints := []
	for x: float in [-2.8, 0.0, 2.8]:
		box(Vector3(x, DEEP, Z - 0.55), Vector3(2.5, 2.7, 0.5), _panel, 0, Vector3.ZERO, true, 0.03)
		for row in 7:
			for k in 10:
				if rng.randf() < 0.15:
					continue
				list.append(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x - 1.08 + k * 0.24, DEEP + 0.3 + row * 0.35, Z - 0.85)))
				tints.append([Color("2f5030"), Color("5a1420"), Color("8a5a24"), Color("20304a")][rng.randi() % 4])
	many(turned(PackedVector2Array([Vector2(0.002, -0.2), Vector2(0.06, -0.2), Vector2(0.06, 0.04), Vector2(0.025, 0.12), Vector2(0.025, 0.22), Vector2(0.002, 0.22)]), 10), glassy, list, tints, false)
	_table(Vector3(0, DEEP, -19.2), Vector3(1.6, 0.9, 1.6))
	for i in 4:
		_bottle(Vector3(-0.5 + i * 0.33, DEEP + 0.9, -19.2 + 0.25 * (i % 2)), i)
	loose("keg", Vector3(4.9, DEEP, -18.3))
	loose("keg", Vector3(5.2, DEEP, -20.0))
	loose("keg", Vector3(-5.0, DEEP, -24.6))
	loose("stool", Vector3(1.4, DEEP, -18.4))
	loose("stool", Vector3(-1.4, DEEP, -19.6))


## A cask lying on its side, its lid to the west.
func _cask(p: Vector3, r: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.name = "Cask"
	n.transform = Transform3D(Basis(Vector3.BACK, PI / 2), p + Vector3(1.1, r, 0))
	var shape: Array = [[0.0, 0.84], [0.2, 0.92], [0.5, 0.98], [1.1, 1.0], [1.7, 0.98], [2.0, 0.92], [2.2, 0.84]]
	var line := PackedVector2Array([Vector2(0.002, 0.06)])
	for s: Array in shape:
		line.append(Vector2(s[1] * r, s[0]))
	line.append(Vector2(0.84 * r - 0.06, 2.2))
	line.append(Vector2(0.84 * r - 0.06, 2.12))
	line.append(Vector2(0.002, 2.12))
	for part: Array in [[turned(line, 24), mat("Wood095", Color("8a5636"), 1.2), 1.0], [turned(PackedVector2Array([Vector2(r * 0.94, 0.3), Vector2(r * 1.0, 0.3), Vector2(r * 1.01, 0.42), Vector2(r * 0.94, 0.42)]), 24), _iron, 1.0], [turned(PackedVector2Array([Vector2(r * 0.94, 1.78), Vector2(r * 1.01, 1.78), Vector2(r * 1.0, 1.9), Vector2(r * 0.94, 1.9)]), 24), _iron, 1.0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = part[0]
		mi.material_override = part[1]
		n.add_child(mi)
	cyl(p + Vector3(-1.2, r * 0.45, 0), 0.05, 0.14, _gilt, -1, false, 10)
	var c := CylinderShape3D.new()
	c.radius = r * 0.98
	c.height = 2.2
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = c
	body.add_child(cs)
	n.add_child(body)
	body.position.y = 1.1


func _ballroom() -> void:
	_rug(Vector3(0, UP, -17.2), Vector2(3.0, 9.6))
	# The throne.
	for i in 3:
		box(Vector3(0, UP + i * 0.2, -23.9 - i * 0.15), Vector3(7.0 - i * 1.2, 0.2, 3.6 - i * 0.5), _marble, 0, Vector3.ZERO, true, 0.03)
	var seat_ := Vector3(0, UP + 0.6, -24.5)
	box(seat_, Vector3(1.6, 0.6, 1.2), _panel, 0, Vector3.ZERO, true, 0.05)
	box(seat_ + Vector3(0, 0.6, 0.02), Vector3(1.3, 0.12, 1.1), _carpet, 0, Vector3.ZERO, false, 0.05)
	box(seat_ + Vector3(0, 0, -0.55), Vector3(1.7, 2.6, 0.2), _panel, 0, Vector3.ZERO, true, 0.05)
	box(seat_ + Vector3(0, 0.75, -0.43), Vector3(1.2, 1.6, 0.06), _carpet, 0, Vector3.ZERO, false, 0.03)
	for s: float in [-0.75, 0.75]:
		box(seat_ + Vector3(s, 0.6, 0), Vector3(0.18, 0.4, 1.15), _gilt, 0, Vector3.ZERO, false, 0.05)
		lathe([Vector2(0.1, 0), Vector2(0.14, 0.15), Vector2(0.02, 0.75)], seat_ + Vector3(s, 2.6, -0.55), _gilt, false, 12)
	for x: float in [-5.2, 5.2]:
		for z: float in [-21.5, -14.8]:
			_column(Vector3(x, UP, z), ROOF - UP - 0.4, 0.34)
	# A piano in the corner.
	var black := paint(Color("151216"), 0.12, 0.2)
	extrude([Vector2(-0.8, -1.0), Vector2(0.8, -1.0), Vector2(0.8, 0.1), Vector2(0.35, 0.7), Vector2(0.1, 1.2), Vector2(-0.8, 1.2)], 0.4, Vector3(-7.6, UP + 0.95, -14.4), black, 0, false).rotation_degrees = Vector3(90, 0, 0)
	unseen(Vector3(-7.6, UP, -14.3), Vector3(1.6, 1.15, 2.2))
	box(Vector3(-7.6, UP + 0.72, -15.55), Vector3(1.5, 0.12, 0.4), paint(Color("f0ebe0"), 0.3), 0, Vector3.ZERO, false, 0.01)
	for p: Vector2 in [Vector2(-8.2, -15.2), Vector2(-7.0, -15.2), Vector2(-8.0, -13.5)]:
		cyl(Vector3(p.x, UP, p.y), 0.06, 0.8, black, -1, false, 10)
	_ring_light(Vector3(-1.2, UP + 3.9, -17.5), 1.4, 1.1, 4.4, 12.0)
	_sconce(Vector3(-9.72, UP + 2.3, -18.5), Vector3(1, 0, 0), 2.2)
	_sconce(Vector3(-9.72, UP + 2.3, -20.5), Vector3(1, 0, 0), 0.0)
	lamp(Vector3(0, UP + 3.2, -23.0), RED, 2.0, 7.0)
	# Up onto the roof.
	_flight(Vector3(8.45, UP, -24.5), Vector3(8.45, ROOF, -15.5), 2.6, _panel, 1.5)
	_banister(Vector3(7.1, UP + 0.1, -24.4), Vector3(7.1, ROOF - 0.1, -15.6), false)
	bounce(Vector3(0, UP + 2.6, -19), Vector3(20, 5.2, 14))


func _portraits() -> void:
	var who := ["jotaro", "miku", "dedede", "harambe", "koishi", "vergil", "spy", "steve", "master_chief", "josuke", "yoda", "lowtiergod", "tyler1", "kira"]
	var i := 0
	for x: float in [11.6, 13.9, 21.6, 24.0]:
		_portrait(Vector3(x, UP + 2.5, Z - 0.3), 180, who[i])
		i += 1
	for x: float in [15.6, 21.2]:
		_portrait(Vector3(x, UP + 2.7, N + 0.3), 0, who[i])
		i += 1
	for z: float in [-24.0, -18.6]:
		_portrait(Vector3(X - 0.3, UP + 2.5, z), -90, who[i])
		i += 1
	for z: float in [-23.5, -20.8, -18.1]:
		_portrait(Vector3(IN + 0.3, UP + 2.5, z), 90, who[i])
		i += 1
	_rug(Vector3(18.5, UP, -17.4), Vector2(13.5, 3.0))
	_banister(Vector3(13.4, UP, -22.85), Vector3(22.0, UP, -22.85))
	_banister(Vector3(13.35, UP, -25.7), Vector3(13.35, UP, -22.9), false)
	for x: float in [14.5, 22.5]: # Statues of bottles, on plinths.
		box(Vector3(x, UP, -20.6), Vector3(0.9, 1.0, 0.9), _marble, 0, Vector3.ZERO, true, 0.05)
		lathe([Vector2(0.3, 0), Vector2(0.32, 0.9), Vector2(0.12, 1.25), Vector2(0.13, 1.7), Vector2(0.01, 1.7)], Vector3(x, UP + 1.0, -20.6), _gilt, true, 24)
	_ring_light(Vector3(14.0, UP + 3.8, -17.4), 0.9, 1.2, 3.4, 10.0)
	_ring_light(Vector3(23.0, UP + 3.8, -17.4), 0.9, 1.2, 3.4, 10.0)


func _bedroom() -> void:
	_rug(Vector3(20.2, UP, -2), Vector2(8.0, 7.0))
	var p := Vector3(24.6, UP, -4.8)
	box(p + Vector3.UP * 0.1, Vector3(4.0, 0.5, 3.2), _panel, 0, Vector3.ZERO, true, 0.05)
	box(p + Vector3.UP * 0.55, Vector3(3.8, 0.35, 3.0), _carpet, 0, Vector3.ZERO, true, 0.12)
	box(p + Vector3(1.9, 0, 0), Vector3(0.2, 2.0, 3.2), _panel, 0, Vector3.ZERO, true, 0.05)
	for z: float in [-0.75, 0.75]:
		box(p + Vector3(1.3, 0.85, z), Vector3(0.7, 0.2, 1.1), paint(Color("efe2e2"), 0.9), 0, Vector3.ZERO, false, 0.09)
	for x: float in [-1.9, 1.9]:
		for z: float in [-1.5, 1.5]:
			cyl(p + Vector3(x, 0, z), 0.09, 3.3, _panel, -1, true, 12)
			box(p + Vector3(x * 0.96, 0.6, z * 0.99), Vector3(0.45, 2.6, 0.1), _carpet, 0, Vector3.ZERO, false, 0.04)
	box(p + Vector3.UP * 3.25, Vector3(4.1, 0.2, 3.3), _carpet, 0, Vector3.ZERO, true, 0.06)
	box(p + Vector3.UP * 3.05, Vector3(4.15, 0.22, 3.35), _gilt_cloth(), 0, Vector3.ZERO, false, 0.03)
	_fire(Vector3(10.6, UP, 3.6), 90)
	_portrait(Vector3(10.3, UP + 3.1, 3.6), 90, "marisa_bot", 1.7)
	box(Vector3(12.8, UP, Z + 0.75), Vector3(3.0, 2.6, 0.9), _panel, 0, Vector3.ZERO, true, 0.05) # Wardrobe
	box(Vector3(12.8, UP + 0.2, Z + 1.21), Vector3(0.04, 2.2, 0.02), _gilt, 0, Vector3.ZERO, false, 0.002)
	box(Vector3(24.2, UP, Z + 0.7), Vector3(2.4, 0.85, 0.8), _panel, 0, Vector3.ZERO, true, 0.04) # Dressing table
	box(Vector3(24.2, UP + 1.0, Z + 0.4), Vector3(1.4, 1.5, 0.06), paint(Color("c8ccd8"), 0.05, 1.0), 0, Vector3.ZERO, false, 0.01)
	_armchair(Vector3(13.6, UP, 2.0), -60)
	_armchair(Vector3(13.6, UP, 5.2), -120)
	_table(Vector3(18.5, UP, 5.2), Vector3(1.5, 0.8, 1.5))
	_ring_light(Vector3(18.5, UP + 3.9, -2), 1.2, 1.1, 4.2, 12.0)
	_sconce(Vector3(15.2, UP + 2.3, Z + 0.28), Vector3(0, 0, 1), 2.0)


# --- Outside of the house --------------------------------------------------------------------------------------------

func _porch() -> void:
	floor_at(Vector3(0, 0, S + 2.25), Vector3(12, 1.1, 4.5), _trim)
	_flight(Vector3(0, YARD, 14.4), Vector3(0, 0, 12.5), 8.0, _trim, 3.0)
	box(Vector3(0, 0, 10.3), Vector3(3.0, 0.025, 4.3), _carpet, 0, Vector3.ZERO, false, 0.005)
	floor_at(Vector3(0, UP, S + 2.25), Vector3(12, 0.4, 4.5), _trim)
	box(Vector3(0, UP - 0.75, 12.3), Vector3(12.2, 0.4, 0.5), _trim, 0, Vector3.ZERO, false, 0.05)
	for x: float in [-5.5, -2.9, 2.9, 5.5]:
		_column(Vector3(x, 0, 12.0), UP - 0.4, 0.34, _trim)
	_stone_rail(Vector3(-5.9, UP, 12.3), Vector3(5.9, UP, 12.3))
	for s: float in [-1.0, 1.0]:
		_stone_rail(Vector3(s * 5.85, UP, 8.6), Vector3(s * 5.85, UP, 12.3))
		# The leaves of the front door stand open.
		box(Vector3(s * 2.9, 0, 8.55), Vector3(1.9, 4.1, 0.14), _panel, -s * 12, Vector3.ZERO, false, 0.03)
		for y: float in [0.4, 2.2]:
			box(Vector3(s * 2.9, y, 8.64), Vector3(1.3, 1.4, 0.05), mat("Wood095", Color("7c4034"), 1.0), -s * 12, Vector3.ZERO, false, 0.03)
		_lantern(Vector3(s * 4.4, 2.5, 8.5))
		jump_pad(Vector3(s * 20, YARD, 16.5), Vector3(s * 3.6, UP, 10.4), 3.0, RED)
		jump_pad(Vector3(s * 8, YARD, -31.5), Vector3(-7.4, ROOF, -22) if s < 0 else Vector3(5.9, ROOF, -21), 3.4, RED)
	lamp(Vector3(0, 3.6, 10.4), GOLD, 3.0, 9.0)
	# The other doors.
	_flight(Vector3(6.5, YARD, -28.1), Vector3(6.5, 0, -26.2), 3.6, _trim)
	_flight(Vector3(-29.1, YARD, -10.7), Vector3(-27.2, 0, -10.7), 3.6, _trim)
	_flight(Vector3(29.1, YARD, -2), Vector3(27.2, 0, -2), 3.6, _trim)
	# Paving behind the house, round the hole of the cellar stair.
	var flags := mat("PavingStones151", Color("a8989a"), 2.4)
	for r: Rect2 in [Rect2(-X, -29, X - 1.9, 3.1), Rect2(1.9, -29, X - 1.9, 3.1), Rect2(-4.2, -35.4, 2.3, 6.4), Rect2(1.9, -35.4, 2.3, 6.4), Rect2(-1.9, -35.4, 3.8, 1.95)]:
		floor_at(Vector3(r.get_center().x, YARD + 0.05, r.get_center().y), Vector3(r.size.x, 0.3, r.size.y), flags)


func _lantern(p: Vector3) -> void:
	box(p, Vector3(0.3, 0.5, 0.3), glow(Color("ffb45c"), 2.2), 0, Vector3.ZERO, false, 0.02)
	for x: float in [-0.16, 0.16]:
		for z: float in [-0.16, 0.16]:
			box(p + Vector3(x, 0, z), Vector3(0.04, 0.52, 0.04), _iron, 0, Vector3.ZERO, false, 0.005)
	cyl(p + Vector3.UP * 0.5, 0.3, 0.22, _iron, 0.04, false, 4)
	box(p - Vector3.UP * 0.06, Vector3(0.4, 0.07, 0.4), _iron, 0, Vector3.ZERO, false, 0.01)


func _street_light(p: Vector3, energy := 2.6) -> void:
	cyl(p, 0.16, 0.5, _iron, 0.09, false, 10)
	cyl(p, 0.06, 2.7, _iron, -1, true, 10)
	_lantern(p + Vector3.UP * 2.75)
	if energy > 0.0:
		lamp(p + Vector3.UP * 3.0, GOLD, energy, 9.5)


func _stone_rail(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var yaw := rad_to_deg(atan2(d.x, d.z))
	var mid := (a + b) * 0.5
	box(mid + Vector3.UP * 0.8, Vector3(0.36, 0.16, d.length() + 0.3), _trim, yaw, Vector3.ZERO, false, 0.04)
	box(mid, Vector3(0.34, 0.14, d.length() + 0.3), _trim, yaw, Vector3.ZERO, false, 0.03)
	unseen(mid, Vector3(0.34, 0.95, d.length()), yaw)
	var n := maxi(int(d.length() / 0.42), 1)
	for i in n:
		_stones.append(Transform3D(Basis(), a + d * (i + 0.5) / n + Vector3.UP * 0.14))


var _stones := []

static func _slopes(r: Rect2, y: float, tall: float, in_x: float, in_z: float) -> ArrayMesh:
	var lo := [Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y)]
	var hi := [Vector3(r.position.x + in_x, y + tall, r.position.y + in_z), Vector3(r.end.x - in_x, y + tall, r.position.y + in_z), Vector3(r.end.x - in_x, y + tall, r.end.y - in_z), Vector3(r.position.x + in_x, y + tall, r.end.y - in_z)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var k := (i + 1) % 4
		var n: Vector3 = (hi[i] - lo[i]).cross(lo[k] - lo[i]).normalized()
		if n.y < 0.0:
			n = -n
		for v: Vector3 in [lo[i], lo[k], hi[k], lo[i], hi[k], hi[i]]:
			st.set_normal(n)
			st.add_vertex(v)
	return st.commit()


func _roofs() -> void:
	for s: float in [-1.0, 1.0]:
		var r := Rect2(s * 18.5 - 8.9, N - 0.5, 17.8, S - N + 1.0)
		var mesh := _slopes(r, ROOF + 0.2, 10.4, 8.8, 9.0)
		_place(mesh, Vector3.ZERO, Vector3.ZERO, _slate, mesh.create_convex_shape())
		box(Vector3(s * 18.5, ROOF + 10.5, -9), Vector3(0.3, 0.3, 17.4), _gilt, 0, Vector3.ZERO, false, 0.05)
		for z: float in [-17.6, -0.4]:
			lathe([Vector2(0.12, 0), Vector2(0.2, 0.3), Vector2(0.05, 0.5), Vector2(0.01, 1.8)], Vector3(s * 18.5, ROOF + 10.5, z), _gilt, false, 10)
		# Dormers
		for d: Array in [[Vector3(s * 18.5, 0, 7.5), 0], [Vector3(s * 18.5, 0, -25.5), 180], [Vector3(s * 26.5, 0, -18), 90 * s], [Vector3(s * 26.5, 0, -9), 90 * s], [Vector3(s * 26.5, 0, 0), 90 * s]]:
			var b := Basis(Vector3.UP, deg_to_rad(d[1]))
			var p: Vector3 = d[0] + Vector3.UP * (ROOF + 0.6)
			box(p - b.z * 1.0, Vector3(2.2, 2.6, 3.2), _brick, d[1], Vector3.ZERO, false, 0.02)
			window(p + b.z * 0.62 + Vector3.UP * 0.5, Vector2(1.2, 1.7), d[1], _trim, _lit, Vector2i(2, 3))
			extrude([Vector2(-1.4, 0), Vector2(1.4, 0), Vector2(0, 1.7)], 3.6, p + Vector3.UP * 2.6 - b.z * 1.0, _slate, d[1], false)
		for p: Vector2 in [Vector2(14.2, -15), Vector2(22.6, -4)]:
			box(Vector3(s * p.x, ROOF + 2, p.y), Vector3(1.3, 9.2, 1.7), _brick, 0, Vector3.ZERO, true, 0.03)
			box(Vector3(s * p.x, ROOF + 11.1, p.y), Vector3(1.6, 0.35, 2.0), _trim, 0, Vector3.ZERO, false, 0.05)
			for z: float in [-0.45, 0.45]:
				cyl(Vector3(s * p.x, ROOF + 11.4, p.y + z), 0.26, 0.7, mat("Concrete048", Color("a05a44"), 1.0), 0.2, false, 12)
		# Round towers at the corners.
		for z: float in [S + 1.2, N - 1.2]:
			var c := Vector3(s * (X + 1.2), -1.0, z)
			cyl(c, 2.6, 15.2, _brick, -1, true, 24)
			cyl(c, 2.78, 0.9, _trim, -1, false, 24)
			for y: float in [5.9, 11.5, 14.9]:
				cyl(c + Vector3.UP * y, 2.8, 0.4, _trim, -1, false, 24)
			cyl(c + Vector3.UP * 15.3, 3.2, 8.5, _slate, 0.05, true, 24)
			lathe([Vector2(0.14, 0), Vector2(0.24, 0.3), Vector2(0.05, 0.5), Vector2(0.01, 2.2)], c + Vector3.UP * 23.6, _gilt, false, 10)
			for a: float in [0.0, 45.0, -45.0]:
				var yaw := (a + 45.0 * s) if z > 0.0 else (180.0 + a - 45.0 * s)
				var out := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(yaw))
				for y: float in [2.6, 8.0]:
					window(c + out * 2.58 + Vector3.UP * y, Vector2(0.9, 2.3), yaw, _trim, _lit, Vector2i(2, 4))


func _tower() -> void:
	const H := 4.5
	var base := TOWER
	box(base - Vector3.UP * 0.1, Vector3(H * 2, 18.1, H * 2), _brick, 0, Vector3.ZERO, true, 0.02)
	box(base, Vector3(H * 2 + 0.4, 0.9, H * 2 + 0.4), _trim, 0, Vector3.ZERO, false, 0.05)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			box(base + Vector3(x * H, 0, z * H), Vector3(1.1, 18, 1.1), _trim, 0, Vector3.ZERO, false, 0.06)
			box(base + Vector3(x * 3.9, 18.5, z * 3.9), Vector3(1.1, 4.2, 1.1), _trim, 0, Vector3.ZERO, true, 0.06)
			lathe([Vector2(0.5, 0), Vector2(0.3, 0.8), Vector2(0.02, 3.2)], base + Vector3(x * 4.6, 23.2, z * 4.6), _slate, false, 8)
	for y: float in [6.8, 17.9]:
		box(base + Vector3.UP * y, Vector3(H * 2 + 1.0, 0.6, H * 2 + 1.0), _trim, 0, Vector3.ZERO, true, 0.08)
	box(base + Vector3.UP * 22.7, Vector3(H * 2 + 1.2, 0.5, H * 2 + 1.2), _trim, 0, Vector3.ZERO, true, 0.08)
	var spire := _slopes(Rect2(-5.0, -5.0, 10, 10), 0, 10.5, 4.95, 4.95)
	_place(spire, base + Vector3.UP * 23.2, Vector3.ZERO, _slate, spire.create_convex_shape())
	lathe([Vector2(0.2, 0), Vector2(0.36, 0.4), Vector2(0.06, 0.7), Vector2(0.01, 3.2)], base + Vector3.UP * 33.5, _gilt, false, 12)
	# The bell, lit from below.
	lathe([Vector2(1.5, 0), Vector2(1.35, 0.25), Vector2(1.0, 1.0), Vector2(0.85, 1.9), Vector2(0.4, 2.3), Vector2(0.02, 2.35)], base + Vector3.UP * 19.7, paint(Color("b07a3a"), 0.35, 1.0), false, 32)
	bar(base + Vector3.UP * 22.0, base + Vector3.UP * 22.8, 0.1, _iron)
	lamp(base + Vector3.UP * 19.2, RED, 5.0, 9.0)
	# Four faces. The hands show how long the match has gone on.
	for i in 4:
		var yaw := i * 90.0
		var b := Basis(Vector3.UP, deg_to_rad(yaw))
		var c := base + Vector3.UP * 12.5 + b.z * (H + 0.02)
		for part: Array in [[3.35, 0.3, _trim], [3.05, 0.36, _gilt], [2.85, 0.4, mat("Concrete048", Color("ffe6bc"), 3.0, {"emission_enabled": true, "emission": Color("ffc880"), "emission_energy_multiplier": 0.55})]]:
			var d := CylinderMesh.new()
			d.top_radius = part[0]
			d.bottom_radius = part[0]
			d.height = part[1]
			d.radial_segments = 48
			_place(d, c, Vector3(90, yaw, 0), part[2], null)
		for k in 60:
			var big := k % 5 == 0
			var n := box(Vector3.ZERO, Vector3(0.16 if k % 15 == 0 else 0.1, 0.5, 0.03) if big else Vector3(0.035, 0.16, 0.03), _iron, 0, Vector3.ZERO, false, 0.002)
			n.transform = Transform3D(b * Basis(Vector3.BACK, -TAU * k / 60.0), c + b.z * 0.21) * Transform3D(Basis(), Vector3(0, 2.35 if big else 2.55, 0))
		for h_: Array in [[1.5, 0.22, 0.24, 720.0], [2.2, 0.14, 0.28, 60.0]]:
			var hand := Node3D.new()
			add_child(hand)
			hand.position = c + b.z * h_[2]
			var mi := MeshInstance3D.new()
			mi.mesh = bevel_box(Vector3(h_[1], h_[0] + 0.4, 0.04), 0.01)
			mi.material_override = paint(Color("8a1626"), 0.4, 0.3)
			mi.position.y = h_[0] * 0.5 - 0.2
			hand.add_child(mi)
			_hands.append([hand, b, h_[3]])
		window(base + Vector3.UP * 1.9 + b.z * (H + 0.02), Vector2(1.5, 3.6), yaw, _trim, _lit, Vector2i(3, 6))


func _terrace() -> void:
	_stone_rail(Vector3(-9.8, ROOF, S + 0.1), Vector3(9.8, ROOF, S + 0.1))
	_stone_rail(Vector3(-9.8, ROOF, N - 0.1), Vector3(9.8, ROOF, N - 0.1))
	_banister(Vector3(7.0, ROOF, -24.2), Vector3(7.0, ROOF, -15.5), false)
	_banister(Vector3(7.0, ROOF, -24.25), Vector3(9.8, ROOF, -24.25), false)
	for s: float in [-1.0, 1.0]:
		_street_light(Vector3(s * 9.0, ROOF, 6.8))
		_street_light(Vector3(s * 9.2, ROOF, -11.0), 2.2)
		for z: float in [-2.5, 2.5]:
			_planter(Vector3(s * 8.6, ROOF, z))
		_bench(Vector3(s * 6.6, ROOF, 6.6), 180)
	# A table under a parasol, to look at the moon from.
	_tea(Vector3(0, ROOF, -6.5))


func _planter(p: Vector3) -> void:
	box(p, Vector3(1.0, 0.7, 2.6), _trim, 0, Vector3.ZERO, true, 0.05)
	_hedge(p + Vector3(0, 0.5, -1.1), p + Vector3(0, 0.5, 1.1), 0.55, 0.45, true)


func _bench(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for x: float in [-0.8, 0.8]:
		box(p + b.x * x, Vector3(0.16, 0.42, 0.5), _trim, yaw, Vector3.ZERO, false, 0.03)
	box(p + Vector3.UP * 0.42, Vector3(2.1, 0.12, 0.6), _trim, yaw, Vector3.ZERO, false, 0.03)
	unseen(p, Vector3(2.1, 0.54, 0.6), yaw)


func _tea(p: Vector3) -> void:
	cyl(p + Vector3.UP * 0.72, 0.85, 0.06, paint(Color("efe8e2"), 0.5), -1, false, 28)
	cyl(p, 0.07, 0.75, _iron, -1, false, 10)
	var c := unseen(p, Vector3(1.3, 0.78, 1.3), 0.0)
	c.name = "tea"
	cyl(p + Vector3.UP * 0.78, 0.04, 2.1, _iron, -1, false, 8)
	cyl(p + Vector3.UP * 2.6, 2.0, 0.7, _carpet, 0.05, false, 10)
	for i in 4:
		var d := Vector3(1.35, 0, 0).rotated(Vector3.UP, i * PI / 2 + 0.5)
		_chair(p + d, rad_to_deg(atan2(-d.x, -d.z)))
		cyl(p + d * 0.42 + Vector3.UP * 0.78, 0.05, 0.07, paint(Color("f6f2ec"), 0.3), 0.07, false, 12)


# --- The gardens -----------------------------------------------------------------------------------------------------

## A clipped hedge from a to b. `tall` and `deep` are its size.
func _hedge(a: Vector3, b: Vector3, tall := 1.0, deep := 0.9, roses := false) -> void:
	var d := b - a
	var mid := (a + b) * 0.5
	var yaw := rad_to_deg(atan2(d.x, d.z))
	box(mid, Vector3(deep * 0.8, tall * 0.9, d.length()), mat("Grass005", Color("2c4430"), 1.2), yaw, Vector3.ZERO, false, 0.1)
	unseen(mid, Vector3(deep, tall, d.length() + 0.3), yaw)
	var side := d.normalized().cross(Vector3.UP)
	var n := maxi(int(d.length() / 0.42), 1)
	for i in n + 1:
		var p := a + d * i / n
		for s: float in [-0.28, 0.28]:
			_leafy[0].append(at(p + side * s * deep + Vector3.UP * tall * 0.52, rng.randf() * 360.0, Vector3(deep * 0.42, tall * 0.52, deep * 0.42) * rng.randf_range(0.95, 1.1)))
			_leafy[1].append(Color.WHITE * rng.randf_range(0.75, 1.1))
		if roses:
			for k in 2:
				_roses[0].append(at(p + side * rng.randf_range(-0.5, 0.5) * deep + Vector3.UP * tall * rng.randf_range(0.85, 1.06), rng.randf() * 360.0, Vector3.ONE * rng.randf_range(0.09, 0.15)))
				_roses[1].append(Color.WHITE if rng.randf() < 0.85 else Color(3.0, 4.0, 3.5))


func _front_garden() -> void:
	# The fountain.
	var c := Vector3(0, YARD, 24)
	lathe([Vector2(4.2, 0), Vector2(4.2, 0.55), Vector2(4.35, 0.6), Vector2(4.35, 0.75), Vector2(3.8, 0.75), Vector2(3.8, 0.1), Vector2(0.02, 0.1)], c, _trim, true, 48)
	lathe([Vector2(0.9, 0), Vector2(0.9, 0.3), Vector2(0.35, 0.6), Vector2(0.3, 1.5), Vector2(1.9, 1.9), Vector2(1.95, 2.05), Vector2(1.75, 2.05), Vector2(0.3, 1.85), Vector2(0.22, 2.8), Vector2(1.0, 3.05), Vector2(1.05, 3.15), Vector2(0.9, 3.15), Vector2(0.1, 3.0), Vector2(0.02, 3.5)], c + Vector3.UP * 0.1, _trim, true, 32)
	var wet := shader("water", {"deep": Color("2a0a18"), "shallow": Color("7a2438"), "foam": Color("ffb0b8"), "swirl": 0.25, "speed": 0.35, "foamy": 0.25, "wave": 0.0, "alpha": 0.9})
	for w: Array in [[3.8, 0.5], [1.75, 2.05], [0.9, 3.15]]:
		_place(_round_sheet(w[0]), c + Vector3.UP * w[1], Vector3.ZERO, wet, null)
	for w: Array in [[1.85, 2.1, 90], [0.98, 3.2, 60]]:
		_spray(c + Vector3.UP * w[1], w[0], w[2])
	lamp(c + Vector3.UP * 1.3, RED, 2.6, 8.0)
	# Beds with roses in the four quarters, open at the corners.
	for s: float in [-1.0, 1.0]:
		for z: Array in [[15.6, 20.6], [27.4, 32.2]]:
			var near: float = z[0]
			var far: float = z[1]
			_hedge(Vector3(s * 10.5, YARD, near), Vector3(s * 17.2, YARD, near), 1.0, 0.9, true)
			_hedge(Vector3(s * 10.5, YARD, far), Vector3(s * 24.5, YARD, far), 1.0, 0.9, true)
			_hedge(Vector3(s * 26.8, YARD, near + 0.4), Vector3(s * 26.8, YARD, far - 0.4), 1.0, 0.9, true)
			_hedge(Vector3(s * 14.0, YARD, (near + far) * 0.5), Vector3(s * 21.0, YARD, (near + far) * 0.5), 0.8, 1.3, true)
		_street_light(Vector3(s * 4.6, YARD, 15.6))
		_street_light(Vector3(s * 4.6, YARD, 32.4))
		_street_light(Vector3(s * 24.0, YARD, 24.0 - 2.6))
		_street_light(Vector3(s * 32.8, YARD, 8.5))
		_street_light(Vector3(s * 32.8, YARD, -15))
		_bench(Vector3(s * 9.0, YARD, 21.0), 90)
		_bench(Vector3(s * 9.0, YARD, 27.0), 90)
		_statue(Vector3(s * 29.0, YARD, 24), -90 * s)
		_hedge(Vector3(s * 29.0, YARD, -26), Vector3(s * 29.0, YARD, -15), 1.1, 0.9)
		_hedge(Vector3(s * 29.0, YARD, 2.4), Vector3(s * 29.0, YARD, 5.4), 1.1, 0.9)


## A heroic bottle with wings, on a plinth.
func _statue(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	box(p, Vector3(1.3, 1.2, 1.3), _trim, yaw, Vector3.ZERO, true, 0.06)
	box(p + Vector3.UP * 1.2, Vector3(1.5, 0.15, 1.5), _trim, yaw, Vector3.ZERO, true, 0.04)
	lathe([Vector2(0.36, 0), Vector2(0.38, 1.1), Vector2(0.14, 1.55), Vector2(0.14, 2.1), Vector2(0.18, 2.1), Vector2(0.18, 2.25), Vector2(0.01, 2.25)], p + Vector3.UP * 1.35, _trim, true, 20)
	for s: float in [-1.0, 1.0]:
		var wing := [Vector2(0.25, 0.0), Vector2(0.9, 0.3), Vector2(1.5, 1.2), Vector2(1.05, 0.95), Vector2(0.95, 1.25), Vector2(0.65, 0.9), Vector2(0.5, 1.05), Vector2(0.25, 0.7)].map(func(v: Vector2) -> Vector2: return Vector2(v.x * s, v.y))
		extrude(wing, 0.1, p + Vector3.UP * 2.0 - b.z * 0.2, _trim, yaw, false)


static func _round_sheet(r: float) -> ArrayMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.01
	c.radial_segments = 40
	c.rings = 1
	var st := SurfaceTool.new()
	st.create_from(c, 0)
	return st.commit()


func _spray(p: Vector3, r: float, count: int) -> void:
	var g := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = r
	m.emission_ring_inner_radius = r - 0.05
	m.emission_ring_height = 0.05
	m.direction = Vector3.DOWN
	m.spread = 12.0
	m.initial_velocity_min = 0.2
	m.initial_velocity_max = 0.6
	m.gravity = Vector3(0, -6, 0)
	m.scale_min = 0.5
	g.process_material = m
	g.amount = count
	g.lifetime = 0.7
	g.preprocess = 1.0
	g.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 4, 6))
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.28)
	var s := StandardMaterial3D.new()
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.albedo_texture = Fx.dot()
	s.albedo_color = Color(1.0, 0.62, 0.68, 0.55)
	q.material = s
	g.draw_pass_1 = q
	add_child(g)
	g.position = p


func _back_garden() -> void:
	# A round pavilion in the west.
	var c := Vector3(-20, YARD, -35.5)
	cyl(c, 4.6, 0.25, _trim, -1, true, 40)
	cyl(c, 4.2, 0.5, _trim, -1, true, 40)
	for i in 8:
		_column(c + Vector3(3.7, 0.5, 0).rotated(Vector3.UP, TAU * (i + 0.5) / 8.0), 4.3, 0.24, _trim)
	lathe([Vector2(3.3, 4.8), Vector2(4.3, 4.8), Vector2(4.35, 5.2), Vector2(4.1, 5.25), Vector2(3.4, 6.5), Vector2(2.0, 7.5), Vector2(0.02, 8.0)], c, _slate, true, 32)
	lathe([Vector2(0.02, 4.79), Vector2(3.4, 4.79)], c, _trim, false, 32)
	lathe([Vector2(0.12, 0), Vector2(0.2, 0.25), Vector2(0.02, 1.2)], c + Vector3.UP * 7.95, _gilt, false, 10)
	lamp(c + Vector3.UP * 3.9, GOLD, 3.0, 9.0)
	_lantern(c + Vector3.UP * 4.1)
	# A glasshouse in the east, open at both ends.
	var g := Vector3(20, YARD, -36)
	var frame := paint(Color("d8d2cc"), 0.5, 0.2)
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.75, 0.7, 0.95, 0.16)
	pane.roughness = 0.08
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.cull_mode = BaseMaterial3D.CULL_DISABLED
	for s: float in [-1.0, 1.0]:
		box(g + Vector3(0, 0, s * 3.5), Vector3(12, 0.7, 0.3), _brick, 0, Vector3.ZERO, true, 0.03)
		unseen(g + Vector3(0, 0.7, s * 3.5), Vector3(12, 2.9, 0.16))
		box(g + Vector3(0, 0.7, s * 3.5), Vector3(12, 2.8, 0.03), pane, 0, Vector3.ZERO, false, 0.001)
		ramp(g + Vector3(0, 3.5, s * 3.6), g + Vector3(0, 5.6, 0), 12.0, pane, 0.06)
		box(g + Vector3(0, 3.46, s * 3.5), Vector3(12.1, 0.12, 0.14), frame, 0, Vector3.ZERO, false, 0.02)
		for i in 7:
			var x := -6.0 + i * 2.0
			box(g + Vector3(x, 0.7, s * 3.5), Vector3(0.1, 2.8, 0.12), frame, 0, Vector3.ZERO, false, 0.02)
			bar(g + Vector3(x, 3.5, s * 3.55), g + Vector3(x, 5.62, 0), 0.05, frame)
		box(g + Vector3(0, 0, s * 2.6), Vector3(9.5, 0.75, 0.9), mat("Wood095", Color("7a5a44"), 1.2), 0, Vector3.ZERO, true, 0.03)
		_hedge(g + Vector3(-4.6, 0.7, s * 2.6), g + Vector3(4.6, 0.7, s * 2.6), 0.5, 0.7, true)
	box(g + Vector3(0, 5.56, 0), Vector3(12.1, 0.14, 0.14), frame, 0, Vector3.ZERO, false, 0.02)
	lamp(g + Vector3(0, 3.4, 0), GOLD, 2.8, 8.5)
	for s: float in [-1.0, 1.0]:
		_street_light(Vector3(s * 13.0, YARD, -31.0 + 1.6), 2.4)
	_street_light(Vector3(-29.0, YARD, -37.5))
	_street_light(Vector3(29.0, YARD, -37.5))
	_hedge(Vector3(-13.5, YARD, -40.2), Vector3(-5.5, YARD, -40.2), 1.1, 0.9, true)
	_hedge(Vector3(4.5, YARD, -40.2), Vector3(12.5, YARD, -40.2), 1.1, 0.9, true)
	loose("keg", Vector3(-5.2, YARD + 0.05, -30.2))
	loose("crate", Vector3(10.6, YARD + 0.05, -28.0), 20)


func _boundary() -> void:
	const H := 4.4
	# The wall stands just outside the line nobody gets past.
	for w: Array in [[0, WALL_N - 0.4, WALL_X * 2 + 1.6, 0], [-WALL_X - 0.4, (WALL_N + WALL_S) * 0.5, WALL_S - WALL_N, 90], [WALL_X + 0.4, (WALL_N + WALL_S) * 0.5, WALL_S - WALL_N, 90], [-21.1, WALL_S + 0.4, 35.4, 0], [21.1, WALL_S + 0.4, 35.4, 0]]:
		wall(Vector3(w[0], YARD - 0.5, w[1]), Vector3(w[2], H + 0.5, 0.8), w[3], _brick, _trim, 1.0)
	for i in 9:
		for s: float in [-1.0, 1.0]:
			var z := WALL_N + i * 10.0
			box(Vector3(s * (WALL_X + 0.3), YARD - 0.5, z), Vector3(1.3, H + 1.3, 1.3), _trim, 0, Vector3.ZERO, false, 0.06)
			cyl(Vector3(s * (WALL_X + 0.3), YARD + H + 0.8, z), 0.9, 0.8, _slate, 0.03, false, 4)
	for i in 8:
		box(Vector3(-33.25 + i * 9.5, YARD - 0.5, WALL_N - 0.3), Vector3(1.3, H + 1.3, 1.3), _trim, 0, Vector3.ZERO, false, 0.06)
	# The gate, shut, with a walk over it that stairs lead up to on both sides.
	const WALK := 3.9
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 3.6, YARD - 0.5, WALL_S + 0.5), Vector3(1.6, 8.6, 1.6), _trim, 0, Vector3.ZERO, true, 0.08)
		cyl(Vector3(s * 3.6, 7.2, WALL_S + 0.5), 1.3, 2.2, _slate, 0.04, false, 4)
		_lantern(Vector3(s * 3.6, 2.0, WALL_S - 0.6))
		box(Vector3(s * 9.0, YARD, 35.1), Vector3(0.6, WALK - YARD - 0.3, 0.6), _trim, 0, Vector3.ZERO, true, 0.05)
		box(Vector3(s * 3.8, YARD, 35.1), Vector3(0.6, WALK - YARD - 0.3, 0.6), _trim, 0, Vector3.ZERO, true, 0.05)
		_flight(Vector3(s * 17.2, YARD, 36.4), Vector3(s * 9.4, WALK, 36.4), 3.0, _trim)
		_stone_rail(Vector3(s * 9.2, WALK, 34.95), Vector3(s * 1.6, WALK, 34.95))
		for i in 7:
			bar(Vector3(s * (0.25 + i * 0.4), YARD, WALL_S + 0.3), Vector3(s * (0.25 + i * 0.4), 3.2 + 0.16 * i, WALL_S + 0.3), 0.035, _iron)
		for y: float in [-0.3, 1.4, 3.0]:
			box(Vector3(s * 1.45, y, WALL_S + 0.3), Vector3(2.8, 0.1, 0.08), _iron, 0, Vector3.ZERO, false, 0.01)
	floor_at(Vector3(0, WALK, 36.35), Vector3(18.8, 0.35, 3.2), _trim)
	unseen(Vector3(0, YARD, WALL_S + 0.3), Vector3(7, 5, 0.4))
	lamp(Vector3(0, 2.6, 36.0), GOLD, 2.6, 8.0)
	# What nobody gets past.
	var mid := Vector3(0, -7, (WALL_N + WALL_S) * 0.5)
	for s: float in [-1.0, 1.0]:
		unseen(mid + Vector3(s * (WALL_X + 1.0), 0, 0), Vector3(2, LID + 9, WALL_S - WALL_N + 4))
		unseen(mid + Vector3(0, 0, s * ((WALL_S - WALL_N) * 0.5 + 1.0)), Vector3(WALL_X * 2 + 4, LID + 9, 2))
	unseen(Vector3(0, LID, mid.z), Vector3(WALL_X * 2 + 4, 2, WALL_S - WALL_N + 4)).name = "lid"


func _plants() -> void:
	var inside := Rect2(-WALL_X, WALL_N, WALL_X * 2, WALL_S - WALL_N)
	var stems := StaticBody3D.new()
	stems.name = "Stems"
	add_child(stems)
	var crowns := []
	var tints := []
	var trunks := []
	var barks := []
	for t: Array in _d.trees:
		var tall: float = t[2]
		var p := on(t[0], t[1])
		var near := inside.has_point(Vector2(t[0], t[1]))
		var yaw := rng.randf() * 360.0
		var spin := Basis(Vector3.UP, deg_to_rad(yaw))
		if t[3] == 1:
			trunks.append(at(p, yaw, Vector3(0.7, 1.15, 0.7) * tall))
			for i in 7:
				var s := tall * lerpf(0.2, 0.05, i / 6.0)
				crowns.append(at(p + Vector3.UP * tall * lerpf(0.26, 1.16, i / 6.0), yaw + i * 50.0, Vector3(s, tall * 0.13, s)))
				tints.append(Color(0.5, 0.62, 0.7) * lerpf(0.8, 1.1, i / 6.0))
		else:
			var green := Color(0.7, 0.85, 0.75).lerp(Color(1.3, 0.75, 0.7), rng.randf() * 0.7)
			trunks.append(at(p, yaw, Vector3(0.9, 1.0, 0.9) * tall))
			for i in (5 if near else 3):
				var a := i * TAU / (5.0 if near else 3.0) + 0.4
				var s := tall * rng.randf_range(0.2, 0.26)
				crowns.append(at(p + spin * Vector3(cos(a) * 0.21, rng.randf_range(0.52, 0.7), sin(a) * 0.21) * tall, yaw + i * 80.0, Vector3(s, s * 0.8, s)))
				tints.append(green * rng.randf_range(0.88, 1.08))
			crowns.append(at(p + Vector3.UP * tall * 0.8, yaw, Vector3(0.24, 0.2, 0.24) * tall))
			tints.append(green)
		barks.append(Color.WHITE * rng.randf_range(0.7, 0.95))
		if near:
			var c := CollisionShape3D.new()
			var s := CylinderShape3D.new()
			s.radius = 0.026 * tall
			s.height = tall * 0.4
			c.shape = s
			c.set_meta("looks", _bark)
			stems.add_child(c)
			c.position = p + Vector3.UP * tall * 0.2
	var leaf := shader("leaves", {"tint": Color(0.13, 0.25, 0.13), "tint2": Color(0.24, 0.36, 0.2), "sway": 0.05, "thin_from": 3.5, "thin_to": 8.0})
	_scatter(_ball_of_leaves(360, 0.085, 0.15, 77), _ball_of_leaves(110, 0.17, 0.30, 78), leaf, crowns, tints)
	_scatter(_trunk(), null, mat("Ground103", Color("8a7c78"), 0.7), trunks, barks)
	_scatter(_ball_of_leaves(90, 0.16, 0.28, 5), _ball_of_leaves(34, 0.3, 0.46, 6), shader("leaves", {"tint": Color(0.10, 0.22, 0.10), "tint2": Color(0.2, 0.33, 0.15), "sway": 0.01, "thin_from": 0.4, "thin_to": 1.2}), _leafy[0], _leafy[1], false)
	var bud := SphereMesh.new()
	bud.radial_segments = 8
	bud.rings = 4
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("c0142c")
	red.vertex_color_use_as_albedo = true
	red.roughness = 0.7
	red.emission_enabled = true
	red.emission = Color("50060e")
	_scatter(bud, null, red, _roses[0], _roses[1], false)
	# Grass, off the paths and not in the house.
	var tufts := []
	var tuft_tints := []
	for i in 15000:
		var p := Vector2(rng.randf_range(-WALL_X, WALL_X), rng.randf_range(WALL_N, WALL_S))
		if Rect2(-X - 2, N - 3.2, X * 2 + 4, S - N + 7.4).has_point(p) or _gravel(p) > 0.2 or (absf(p.x) < 4.4 and p.y < 0.0) or p.distance_to(Vector2(-20, -35.5)) < 4.9 or Rect2(13.5, -40, 13, 8).has_point(p):
			continue
		tufts.append(at(on(p.x, p.y, -0.01), rng.randf() * 360.0, Vector3(1.0, rng.randf_range(0.08, 0.2), 1.0)))
		tuft_tints.append(Color(0.8, 1.0, 0.75).lerp(Color(1.1, 1.0, 0.8), rng.randf()))
	_scatter(_tuft(), null, shader("leaves", {"tint": Color(0.15, 0.25, 0.11), "tint2": Color(0.26, 0.36, 0.17), "blade": 1.0, "sway": 0.03}), tufts, tuft_tints)
	weather("petals", Vector3(0, 5, 14), Vector3(70, 8, 50), 160, Color("d01830"))


func _beyond() -> void:
	# The lake, its far shore, and the causeway to it.
	# In four pieces round the island: the cellar lies lower than the lake.
	var wet := shader("water", {"deep": Color("140a1e"), "shallow": Color("3a1c38"), "foam": Color("c87888"), "flow": Vector2(0.3, 0.2), "speed": 0.25, "size": 0.22, "foamy": 0.05, "wave": 0.0, "alpha": 1.0})
	for q: Array in [[Vector3(0, -4.2, -246), Vector2(900, 400)], [Vector3(0, -4.2, 242), Vector2(900, 400)], [Vector3(-246, -4.2, -2), Vector2(408, 88)], [Vector3(246, -4.2, -2), Vector2(408, 88)]]:
		var sea := PlaneMesh.new()
		sea.size = q[1]
		_place(sea, q[0], Vector3.ZERO, wet, null)
	mountains(300.0, 20.0, -6.0, Color("3c2c48"), 5, 0.5)
	mountains(420.0, 42.0, -6.0, Color("4e344f"), 9, 0.7)
	box(Vector3(0, -2.0, 125), Vector3(7, 1.1, 172), _trim, 0, Vector3.ZERO, false, 0.05)
	for i in 14:
		var z := 50.0 + i * 12.0
		box(Vector3(0, -7, z), Vector3(6.4, 5.2, 1.6), _vault, 0, Vector3.ZERO, false, 0.05)
		for s: float in [-1.0, 1.0]:
			box(Vector3(s * 3.3, -0.9, z), Vector3(0.5, 1.3, 0.5), _trim, 0, Vector3.ZERO, false, 0.04)
			ball(Vector3(s * 3.3, 0.6, z), 0.2, glow(Color("ffb45c"), 3.0))
	# Mist lying on the water.
	var mist := StandardMaterial3D.new()
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mist.billboard_keep_scale = true
	mist.albedo_texture = Fx.puff()
	mist.albedo_color = Color(0.62, 0.32, 0.46, 0.13)
	var q := QuadMesh.new()
	var list := []
	for i in 90:
		var a := rng.randf() * TAU
		var r := rng.randf_range(85.0, 210.0)
		var w := rng.randf_range(40.0, 90.0)
		list.append(at(Vector3(cos(a) * r, rng.randf_range(-2.0, 3.0), sin(a) * r), 0, Vector3(w, w * 0.22, 1)))
	many(q, mist, list, [], false)


## What was collected on the way, drawn in a few pieces.
func _shelve() -> void:
	var cover := StandardMaterial3D.new()
	cover.vertex_color_use_as_albedo = true
	cover.vertex_color_is_srgb = true
	cover.roughness = 0.75
	var parts := {}
	for i in _books[0].size():
		var o: Vector3 = _books[0][i].origin
		var key := Vector2i(int(o.y > UP), floori(o.z / 9.0))
		if not parts.has(key):
			parts[key] = [[], []]
		parts[key][0].append(_books[0][i])
		parts[key][1].append(_books[1][i])
	var one := BoxMesh.new()
	for key: Vector2i in parts:
		var at_ := Vector3(-18.5, 2, key.y * 9.0 + 4.5)
		var m := many(one, cover, (parts[key][0] as Array).map(func(t: Transform3D) -> Transform3D: return Transform3D(t.basis, t.origin - at_)), parts[key][1], false)
		m.position = at_
		m.visibility_range_end = 46.0
	var turned_ := turned(PackedVector2Array([Vector2(0.03, -0.45), Vector2(0.05, -0.3), Vector2(0.025, -0.15), Vector2(0.05, 0.05), Vector2(0.025, 0.25), Vector2(0.03, 0.45)]), 7)
	_scatter(turned_, null, _panel, _balusters, _balusters.map(func(_t: Transform3D) -> Color: return Color.WHITE), false)
	var stout := turned(PackedVector2Array([Vector2(0.1, 0), Vector2(0.07, 0.08), Vector2(0.13, 0.25), Vector2(0.06, 0.5), Vector2(0.1, 0.66)]), 8)
	_scatter(stout, null, _trim, _stones, _stones.map(func(_t: Transform3D) -> Color: return Color.WHITE), false)


# --- The clock and the chandelier ------------------------------------------------------------------------------------

func _chandelier() -> void:
	_lights = Node3D.new()
	_lights.name = "Chandelier"
	add_child(_lights)
	var from := get_child_count()
	for r: Array in [[2.3, 0.0, 16], [1.35, 0.9, 10]]:
		lathe([Vector2(r[0] - 0.07, 0), Vector2(r[0] + 0.09, 0), Vector2(r[0] + 0.09, 0.18), Vector2(r[0] - 0.07, 0.18), Vector2(r[0] - 0.07, 0)], Vector3.UP * r[1], _gilt, false, 40)
		for i in int(r[2]):
			var d := Vector3(r[0], r[1], 0).rotated(Vector3.UP, TAU * i / r[2])
			cyl(d + Vector3.UP * 0.18, 0.05, 0.28, paint(Color("efe4cf"), 0.8), -1, false, 8)
			ball(d + Vector3.UP * 0.55, 0.075, glow(Color("ffc878"), 7.0))
			ball(d - Vector3.UP * 0.16, 0.07, paint(Color("e8dcea"), 0.05, 0.4))
			ball(d - Vector3.UP * 0.32, 0.045, paint(Color("ff6a80"), 0.05, 0.4))
		for i in 6:
			bar(Vector3(r[0], r[1] + 0.1, 0).rotated(Vector3.UP, TAU * i / 6.0), Vector3.UP * (r[1] + 0.5), 0.04, _gilt)
	lathe([Vector2(0.02, -0.5), Vector2(0.3, -0.2), Vector2(0.14, 0.3), Vector2(0.32, 0.8), Vector2(0.1, 1.5), Vector2(0.16, 1.9), Vector2(0.01, 2.0)], Vector3.ZERO, _gilt, false, 20)
	for n in get_children().slice(from):
		n.reparent(_lights, false)
	pack_into(_lights)
	_lights_lamp = lamp(Vector3.ZERO, GOLD, 6.0, 15.0)
	_lights_lamp.reparent(_lights, false)
	_lights_lamp.position = Vector3.DOWN * 0.7
	_lights.position = DROP + Vector3.UP * HANGS
	_chain = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.05
	c.bottom_radius = 0.05
	c.height = 1.0
	c.radial_segments = 8
	(_chain as MeshInstance3D).mesh = c
	(_chain as MeshInstance3D).material_override = _iron
	add_child(_chain)
	_mark = danger(DROP + Vector3.UP * 0.02, Vector2(WIDE, WIDE) * 2.0, RED, true)
	_hang(0.0)


## Fewer pieces for something that moves as one: pack() for its children.
func pack_into(n: Node3D) -> void:
	pack(n)


## Where it is, t seconds into the round.
func _hang(t: float) -> void:
	var y := HANGS
	var since := t - FALL
	if since >= 0.0 and since < DOWN:
		y = lerpf(HANGS, LOW, pow(since / DOWN, 2.0))
	elif since >= DOWN and since < DOWN + LIES:
		y = LOW
	elif since >= DOWN + LIES and since < DOWN + LIES + HOIST:
		y = lerpf(LOW, HANGS, smoothstep(0.0, 1.0, (since - DOWN - LIES) / HOIST))
	var shake := 0.0
	if t > STRIKE and t < FALL:
		shake = sin(t * 17.0) * 2.2 * (t - STRIKE) / (FALL - STRIKE)
	elif since >= DOWN and since < DOWN + LIES:
		shake = 5.0
	_lights.position = DROP + Vector3.UP * y
	_lights.rotation_degrees = Vector3(shake, 0, shake * 0.6)
	_lights_lamp.light_energy = 6.0 if since < 0.0 or since > DOWN + LIES + HOIST else 2.0
	var top := ROOF - 0.45
	_chain.position = DROP + Vector3.UP * (top + y + 1.9) * 0.5
	_chain.scale.y = maxf(top - y - 1.9, 0.01)


func _process(_dt: float) -> void:
	for g: Array in _gears:
		g[0].rotation.z = time * 0.5 * g[1]
	for h_: Array in _hands:
		h_[0].basis = h_[1] * Basis(Vector3.BACK, -TAU * fmod(time / h_[2], 1.0))
	if _pendulum:
		_pendulum.rotation.z = sin(time * PI) * 0.22


func tick(_dt: float) -> void:
	if _lights == null or not Game.rules.hazards:
		return
	var t := fmod(time, EVERY)
	_hang(t)
	warn(_mark, clampf((t - STRIKE) / (FALL - STRIKE), 0.01, 1.0) if t > STRIKE and t < FALL + DOWN else 0.0)
	if now_is("strike", EVERY, STRIKE):
		arena.announced.emit("LOOK UP!", RED)
		Sfx.at("bell", DROP + Vector3.UP * 6.0, 2.0, 0.5)
		Sfx.at("bell", TOWER + Vector3.UP * 20.0, 6.0, 0.5)
	if now_is("land", EVERY, FALL + DOWN):
		Sfx.at("glass", DROP + Vector3.UP, 4.0, 0.8)
		Sfx.at("metal_hit", DROP + Vector3.UP, 4.0, 0.55)
		arena.fx.ring(DROP + Vector3.UP * 0.2, 5.0, GOLD)
		if not arena.host():
			return
		for f in arena.fighters:
			var d: Vector3 = f.global_position - DROP
			if f.alive() and d.y > -0.5 and d.y < 2.6 and Vector2(d.x, d.z).length() < WIDE:
				var away := (d * Vector3(1, 0, 1)).normalized() if Vector2(d.x, d.z).length() > 0.1 else Vector3.BACK
				arena.map_hit(f, 30.0, away * 16.0 + Vector3.UP * 11.0, "LIGHTS OUT")
