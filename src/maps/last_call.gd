extends MapKit
## Last Call Bar, after midnight, under a cut-away roof, 50 x 36 m on three floors that all lead into each other.
## Ground: a horseshoe counter reaches out from the back bar into the room, with a tower of bottles inside it; south of it the sunken dance
## floor; pool tables in the south-west, a stage in the south-east, booths along the sides. Above (4 m): galleries on three sides and a round
## balcony hung over the dance floor, joined by bridges, one of them to the top of the tower. Below (-3.6 m): the keg cellar under the counter, with
## a stair on either side and a hatch behind the bar.
## Gimmick: the bell rings and trays race round the whole counter.
## Whoever hits the jukebox by the door chooses what it plays (JukeboxMenu).

const AMBER := Color("ffad4f")
const PINK := Color("ff3f9b")
const TEAL := Color("23d3ff")
const W := 25.0 ## Half width (x)
const D := 18.0 ## Half depth (z)
const UPPER := 4.0
const EDGE := 20.5 ## Where the side galleries end toward the room.
const SOUTH := 13.0 ## And the southern one.
const LOW := -3.6 ## The cellar's floor.
const PIT := -0.9 ## The dance floor.
const MIDDLE := Vector3(0, 0, 5.5) ## Of the dance floor and the round balcony.
const TOWER := Vector3(0, 0, -10)

const EVERY := 22.0
const RING := 16.0 ## The bell, seconds into each round.
const GO := 18.0
const SPEED := 25.0
const TRAYS := 4
const NEAR := 1.15 ## How far from the jukebox somebody may stand to hit it, from skin to wood.

var _round := -1
var _trays: Array[Node3D] = []
var _hit := {}
var _track := PackedVector3Array() ## The middle of the counter, from its western end to its eastern one.
var _far := PackedFloat32Array() ## How far along each of those points is.
var _edge: StandardMaterial3D ## The line of light along the counter.
var _bell: Node3D
var _mirror: Node3D
var _juke_light: OmniLight3D
var _juke_flash := 0.0
var _fought := {} ## seat -> when they last had somebody in front of them or hit somebody
var _swings := {} ## seat -> [which basic attack, since when, whether it has reached the jukebox]
var _bottles: Array = [[], [], [], [], [], []]

var _wood: Material
var _dark: Material
var _brick: Material
var _trim: Material
var _front: Material
var _brass: Material
var _leather: Material
var _iron: Material


func build() -> void:
	title = "Last Call Bar"
	info = "The bar where it all started. When the bell rings, stay off the counter."
	indoors = true
	size = 26.0
	orbit = Vector3(3, 7.6, 16.5)
	middle = Vector3(0, 2.1, 0.9)
	spawns = [Vector3(-3.2, 4.1, 1.1), Vector3(-9.7, 0.1, -1.7), Vector3(-3.4, -0.8, 6.6), Vector3(0.3, 4.1, -10.1), Vector3(9.1, 0.1, 7.4), Vector3(-13.1, 0.7, 9.1), Vector3(17.9, 0.1, -4.5),
		Vector3(-18.8, 0.1, -5.2), Vector3(-7.8, 0.1, -12.1), Vector3(9.9, 4.1, 14.2), Vector3(11.5, 0.1, -14.7), Vector3(-2.7, 4.1, 14.8), Vector3(22.2, 4.1, -0.9), Vector3(-22.4, 4.1, 2.1),
		Vector3(-12.6, 4.1, 15.7)]
	looks = [-75, -105, -60, -180, 45, -60, 105, -105, -150, 30, 135, -15, 90, -90, -45]
	drink_spots = [Vector3(0, PIT, 5.5), Vector3(0, UPPER, -10), Vector3(-5, LOW, -10.5)]
	king_spots = [Vector3(0, PIT, 5.5), Vector3(15.5, 1.0, 10.5), Vector3(-4, LOW, -10.5), Vector3(0, UPPER, 15.5), Vector3(-15, 0.6, 12.6)]
	_wood = mat("WoodFloor064", Color("a98468"), 2.6, {"roughness": 0.6})
	_dark = mat("WoodFloor064", Color("6b4634"), 2.2, {"roughness": 0.8})
	_brick = mat("Bricks113A", Color("a8705c"), 3.2)
	_trim = mat("Wood095", Color("6a4230"), 1.6, {"roughness": 0.5})
	_front = mat("Wood097", Color("7a4a30"), 1.8, {"roughness": 0.45})
	_brass = paint(Color("d8a24a"), 0.28, 1.0)
	_leather = mat("Leather037", Color("a02c34"), 0.8)
	_iron = paint(Color("2a2830"), 0.4, 0.8)
	_light()
	_room()
	_dance_floor()
	_upstairs()
	_counter()
	_back_bar()
	_tower()
	_cellar()
	_pool_corner()
	_stage()
	_lounge()
	_things()
	_pour()
	pack()


# --- Light -----------------------------------------------------------------------------------------------------------

func _light() -> void:
	var e := sky(Color("05060f"), Color("1a1430"), Color("07050c"), {"ambient_light_energy": 1.45, "volumetric_fog_density": 0.01, "tonemap_exposure": 1.08, "glow_intensity": 0.45})
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("7a6c8e")
	sun(-58, 34, Color("a9b6ff"), 0.8, 1.0)
	for x: float in [-1.0, 1.0]:
		spot(MIDDLE + Vector3(x * 3.0, 11.0, 0), MIDDLE + Vector3(x * 1.5, PIT, 0), Color("ffc48a"), 9.0, 36.0, 22.0, true, 2.0)
	for z: float in [-14.0, -6.0, 2.0, 11.0]:
		_sconce(Vector3(-W + 0.35, 6.3 if z > -6.0 else 2.6, z), 1.0)
		_sconce(Vector3(W - 0.35, 6.3 if z > -6.0 else 2.6, z), -1.0)
	for x: float in [-14.0, 0.0, 14.0]:
		lamp(Vector3(x, 6.4, 16.0), AMBER, 2.8, 9.0)
	for x: float in [-6.0, 6.0]:
		lamp(Vector3(x, 2.9, 15.5), AMBER, 3.0, 8.0)
	for x: float in [-15.5, 15.5]: # Over the stairs to the cellar.
		lamp(Vector3(x, 2.6, -10.9), AMBER, 3.0, 8.5)
	for x: float in [-14.0, 14.0]: # Under the bridges.
		lamp(Vector3(x, 3.0, 4.4), AMBER, 2.8, 8.0)
	lamp(Vector3(-17, 5.6, 5.5), TEAL, 2.6, 9.0)
	lamp(Vector3(17, 5.6, 5.5), PINK, 2.6, 9.0)
	bounce(Vector3(0, 4.4, 0), Vector3(W * 2, 10, D * 2))
	dust(Vector3(0, 4, 2), Vector3(36, 7, 26), Color(1, 0.8, 0.55, 0.4), 200)


func _pendant(at_: Vector3, up := 6.0) -> void:
	cyl(at_ + Vector3.UP * 0.25, 0.34, 0.28, paint(Color("2a5a48"), 0.35, 0.6), 0.08, false, 24)
	ball(at_ + Vector3.UP * 0.2, 0.1, glow(Color("ffd9a0"), 9.0))
	cyl(at_ + Vector3.UP * 0.5, 0.012, up, paint(Color("15131a")), -1, false, 6)
	lamp(at_, AMBER, 3.4, 6.5)


func _sconce(at_: Vector3, side: float) -> void:
	box(at_, Vector3(0.1, 0.5, 0.22), _brass, 0, Vector3.ZERO, false, 0.02)
	cyl(at_ + Vector3(side * 0.18, 0.1, 0), 0.11, 0.3, glow(Color("ffcf8f"), 2.6), 0.15, false, 20)
	lamp(at_ + Vector3(side * 0.7, 0.3, 0), AMBER, 3.0, 7.5)


# --- The room --------------------------------------------------------------------------------------------------------

## A floor with rectangular holes in it. Its top is at y; x and z in the Rect2s.
func _floor(area: Rect2, y: float, thick: float, holes: Array[Rect2], m: Material) -> void:
	var xs := [area.position.x, area.end.x]
	var zs := [area.position.y, area.end.y]
	for h in holes:
		xs.append_array([h.position.x, h.end.x])
		zs.append_array([h.position.y, h.end.y])
	xs.sort()
	zs.sort()
	for k in zs.size() - 1:
		if zs[k + 1] - zs[k] < 0.01:
			continue
		var from := INF
		for i in xs.size():
			var mid := Vector2((xs[i] + xs[mini(i + 1, xs.size() - 1)]) * 0.5, (zs[k] + zs[k + 1]) * 0.5)
			var there := i < xs.size() - 1 and not holes.any(func(h: Rect2) -> bool: return h.has_point(mid))
			if i < xs.size() - 1 and xs[i + 1] - xs[i] < 0.01:
				continue
			if there and from == INF:
				from = xs[i]
			elif not there and from != INF:
				floor_at(Vector3((from + xs[i]) * 0.5, y, mid.y), Vector3(xs[i] - from, thick, zs[k + 1] - zs[k]), m)
				from = INF


func _room() -> void:
	_floor(Rect2(-W, -D, W * 2, D - 5), 0, 0.4, [Rect2(-18.6, -12.2, 6.2, 2.6), Rect2(12.4, -12.2, 6.2, 2.6), Rect2(2.6, -13.9, 4.8, 2.9)], _wood)
	_floor(Rect2(-W, -5, W * 2, D + 5), 0, 1.6, [Rect2(-8.5, 0.5, 17, 10)], _wood)
	# Walls, with a dado of panelling and brass rail so nothing is a bare box
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * (W + 0.4), -1, 0), Vector3(0.8, 10, D * 2 + 1.6), _brick)
		box(Vector3(s * (W - 0.08), 0, 0), Vector3(0.16, 1.15, D * 2), _trim, 0, Vector3.ZERO, false)
		box(Vector3(s * (W - 0.12), 1.15, 0), Vector3(0.24, 0.08, D * 2), _brass, 0, Vector3.ZERO, false, 0.02)
		for z: float in [-17.6, -8.0, -3.75, 4.0, 13.0]:
			box(Vector3(s * (W - 0.2), 0, z), Vector3(0.4, 9, 0.55), _trim, 0, Vector3.ZERO, false)
	box(Vector3(0, -1, -D - 0.4), Vector3(W * 2 + 1.6, 10, 0.8), _brick)
	box(Vector3(0, -1, D + 0.4), Vector3(W * 2 + 1.6, 10, 0.8), _brick)
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 13.25, 0, D - 0.08), Vector3(23.5, 1.15, 0.16), _trim, 0, Vector3.ZERO, false)
		box(Vector3(s * 18.8, 0, -D + 0.08), Vector3(12.4, 1.15, 0.16), _trim, 0, Vector3.ZERO, false)
		box(Vector3(s * 18.8, 1.15, -D + 0.12), Vector3(12.4, 0.08, 0.24), _brass, 0, Vector3.ZERO, false, 0.02)
		# Unseen walls above, so nobody leaves over the roof
		unseen(Vector3(s * (W + 0.4), 8, 0), Vector3(0.8, 18, D * 2))
		unseen(Vector3(0, 8, s * (D + 0.4)), Vector3(W * 2, 18, 0.8))
	unseen(Vector3(0, 21, 0), Vector3(W * 2, 0.5, D * 2))
	# Roof beams, open to the night
	for x: float in [-20.0, -12.0, -4.0, 4.0, 12.0, 20.0]:
		box(Vector3(x, 9.1, 0), Vector3(0.4, 0.55, D * 2), _dark, 0, Vector3.ZERO, false)
	box(Vector3(0, 8.8, MIDDLE.z), Vector3(W * 2, 0.4, 0.4), _dark, 0, Vector3.ZERO, false)
	# Neon on the walls: a cocktail glass in the west.
	sign_text("MIND THE TRAYS", Vector3(0, 6.9, D - 0.15), 180, AMBER, 0.009, 2.0)
	var o := Vector3(-W + 0.2, 6.0, -0.9)
	for l: Array in [[Vector2(-1.2, 2.2), Vector2(1.2, 2.2), TEAL], [Vector2(-1.2, 2.2), Vector2(0, 0.95), TEAL], [Vector2(1.2, 2.2), Vector2(0, 0.95), TEAL], [Vector2(0, 0.95), Vector2(0, 0), TEAL], [Vector2(-0.65, 0), Vector2(0.65, 0), TEAL],
		[Vector2(0.15, 1.25), Vector2(0.95, 2.75), PINK]]:
		bar(o + Vector3(0, l[0].y, -l[0].x), o + Vector3(0, l[1].y, -l[1].x), 0.045, glow(l[2], 3.5))
	ball(o + Vector3(0.02, 1.75, 0.15), 0.17, glow(Color("7dff5a"), 3.0))
	lamp(o + Vector3(1.0, 1.4, 0), TEAL, 2.6, 7.0)


func _dance_floor() -> void:
	floor_at(Vector3(0, PIT, MIDDLE.z), Vector3(17, 1.0, 10), mat("Marble021", Color("4a4258"), 2.0, {"roughness": 0.25}))
	for i in 7:
		for k in 3:
			if (i + k) % 2 == 0:
				var c: Color = [Color("c01060"), Color("0a7fae"), Color("b85a10"), Color("4a22c0")][(i * 2 + k) % 4]
				var p := MIDDLE + Vector3(-5.7 + i * 1.9, PIT, -1.9 + k * 1.9)
				var pane := mat("Marble021", c.darkened(0.35), 1.6, {"roughness": 0.34, "emission_enabled": true, "emission": c, "emission_energy_multiplier": 0.16})
				for q in 4:
					box(p + Vector3((q % 2) - 0.5, 0, (q / 2) - 0.5) * 0.9, Vector3(0.84, 0.02, 0.84), pane, 0, Vector3.ZERO, false, 0.0)
				if (i + k * 3) % 4 == 0:
					lamp(p + Vector3.UP * 0.5, c.lightened(0.15), 1.1, 3.4)
	for s: float in [-1.0, 1.0]:
		ramp(MIDDLE + Vector3(s * 6.8, PIT, 0), MIDDLE + Vector3(s * 8.55, 0, 0), 10.0, _trim, 0.2)
		ramp(MIDDLE + Vector3(0, PIT, s * 3.3), MIDDLE + Vector3(0, 0, s * 5.05), 17.0, _trim, 0.2)
		box(MIDDLE + Vector3(s * 8.62, -0.03, 0), Vector3(0.1, 0.05, 10.3), _brass, 0, Vector3.ZERO, false, 0.01)
		box(MIDDLE + Vector3(0, -0.03, s * 5.12), Vector3(17.3, 0.05, 0.1), _brass, 0, Vector3.ZERO, false, 0.01)
	# The mirror ball, with the lights it throws about.
	_mirror = Node3D.new()
	add_child(_mirror)
	_mirror.position = MIDDLE + Vector3.UP * 6.7
	var b := SphereMesh.new()
	b.radius = 0.75
	b.height = 1.5
	b.radial_segments = 26
	b.rings = 14
	var st := SurfaceTool.new() # Flat facets.
	st.create_from(b, 0)
	st.deindex()
	st.set_smooth_group(-1)
	st.generate_normals()
	var shell := MeshInstance3D.new()
	shell.mesh = st.commit()
	shell.material_override = paint(Color("e8ecff"), 0.12, 1.0)
	_mirror.add_child(shell)
	bar(_mirror.position, MIDDLE + Vector3.UP * 8.9, 0.03, _iron)
	for i in 4:
		var l := SpotLight3D.new()
		l.light_color = [PINK, TEAL, AMBER, Color("8a5cff")][i]
		l.light_energy = 7.0
		l.spot_angle = 11.0
		l.spot_range = 17.0
		l.light_volumetric_fog_energy = 2.0
		_mirror.add_child(l)
		l.rotation_degrees = Vector3(-34.0 - i * 9.0, i * 90.0, 0)


func _process(dt: float) -> void:
	if _mirror:
		_mirror.rotate_y(dt * 0.45)


# --- Upstairs --------------------------------------------------------------------------------------------------------

func _rail(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var yaw := rad_to_deg(atan2(d.x, d.z))
	box((a + b) * 0.5 + Vector3.UP * 0.95, Vector3(0.09, 0.09, d.length()), _brass, yaw, Vector3.ZERO, false, 0.03)
	box((a + b) * 0.5 + Vector3.UP * 0.5, Vector3(0.04, 0.04, d.length()), _brass, yaw, Vector3.ZERO, false, 0.01)
	var n := maxi(int(d.length() / 1.1), 1)
	for i in n + 1:
		cyl(a + d * i / n, 0.035, 0.95, _brass, -1, false, 8)


func _deck(at_: Vector3, s: Vector2) -> void:
	floor_at(at_, Vector3(s.x, 0.35, s.y), _dark)


func _upstairs() -> void:
	for s: float in [-1.0, 1.0]:
		_deck(Vector3(s * (W + EDGE) * 0.5, UPPER, 4.5), Vector2(W - EDGE, 27))
		box(Vector3(s * EDGE, UPPER - 0.5, 4.5), Vector3(0.18, 0.5, 27), _trim, 0, Vector3.ZERO, false)
		_rail(Vector3(s * (EDGE + 0.05), UPPER, -8.8), Vector3(s * (EDGE + 0.05), UPPER, 4.2))
		_rail(Vector3(s * (EDGE + 0.05), UPPER, 6.8), Vector3(s * (EDGE + 0.05), UPPER, SOUTH))
		for z: float in [-8.6, -3.75, 2.6, 8.6]:
			_post(Vector3(s * (EDGE + 0.2), 0, z))
		stairs(Vector3(s * 22.9, 0, -16.2), Vector3(s * 22.9, UPPER, -9.0), 3.6, _trim)
		_rail(Vector3(s * EDGE, UPPER, SOUTH + 0.05), Vector3(s * 1.6, UPPER, SOUTH + 0.05))
		for x: float in [18.6, 11.2, 4.4]:
			_post(Vector3(s * x, 0, SOUTH + 0.2))
		# Bridges to the round balcony, hung from the beam above them.
		_deck(Vector3(s * 13.4, UPPER, MIDDLE.z), Vector2(14.4, 2.4))
		for z: float in [-1.15, 1.15]:
			_rail(Vector3(s * (EDGE - 0.1), UPPER, MIDDLE.z + z), Vector3(s * 6.9, UPPER, MIDDLE.z + z))
			box(Vector3(s * 13.6, UPPER - 0.42, MIDDLE.z + z * 1.02), Vector3(13.8, 0.42, 0.12), _trim, 0, Vector3.ZERO, false)
			for x: float in [10.5, 16.5]:
				bar(Vector3(s * x, UPPER, MIDDLE.z + z), Vector3(s * x, 8.9, MIDDLE.z), 0.03, _brass)
		jump_pad(Vector3(s * 10.2, 0, 10.9), Vector3(s * 8.6, UPPER, 15.8), 2.4, AMBER)
	_deck(Vector3(0, UPPER, (D + SOUTH) * 0.5), Vector2(EDGE * 2, D - SOUTH))
	box(Vector3(0, UPPER - 0.5, SOUTH), Vector3(EDGE * 2, 0.5, 0.18), _trim, 0, Vector3.ZERO, false)
	_deck(Vector3(0, UPPER, 12.5), Vector2(3.0, 1.3))
	# To the tower of bottles.
	_deck(Vector3(0, UPPER, -4.5), Vector2(2.2, 7.4))
	for x: float in [-1.05, 1.05]:
		_rail(Vector3(x, UPPER, -7.9), Vector3(x, UPPER, -1.2))
		box(Vector3(x * 1.03, UPPER - 0.42, -4.5), Vector3(0.12, 0.42, 7.0), _trim, 0, Vector3.ZERO, false)
	# The round balcony over the dance floor, hanging like a chandelier.
	var n := 32
	for i in n:
		var a := TAU * (i + 0.5) / n
		var out := Vector3(cos(a), 0, sin(a))
		var yaw := rad_to_deg(-a)
		var p := MIDDLE + Vector3.UP * UPPER
		var long := 2.0 * tan(PI / n)
		floor_at(p + out * 5.5, Vector3(2.4, 0.35, 6.72 * long), _dark, yaw)
		box(p + out * 6.72 + Vector3.DOWN * 0.42, Vector3(0.1, 0.42, 6.78 * long), _trim, yaw, Vector3.ZERO, false, 0.01)
		box(p + out * 4.28 + Vector3.DOWN * 0.42, Vector3(0.1, 0.42, 4.3 * long), _trim, yaw, Vector3.ZERO, false, 0.01)
		box(p + out * 6.8 + Vector3.DOWN * 0.26, Vector3(0.05, 0.06, 6.84 * long), glow(PINK, 3.0), yaw, Vector3.ZERO, false, 0.0)
		box(p + out * 4.2 + Vector3.DOWN * 0.26, Vector3(0.05, 0.06, 4.24 * long), glow(TEAL, 3.0), yaw, Vector3.ZERO, false, 0.0)
		var from := Vector3(cos(TAU * i / n), 0, sin(TAU * i / n))
		var to := Vector3(cos(TAU * (i + 1) / n), 0, sin(TAU * (i + 1) / n))
		_rail(p + from * 4.35, p + to * 4.35)
		if absf(out.x) > 0.24 and absf(out.z) > 0.24:
			_rail(p + from * 6.65, p + to * 6.65)
	for i in 6:
		var out := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 0.5) / 6.0)
		bar(MIDDLE + out * 6.6 + Vector3.UP * UPPER, MIDDLE + out * 0.5 + Vector3.UP * 8.75, 0.03, _brass)
	cyl(MIDDLE + Vector3.UP * 8.6, 0.6, 0.2, _brass, -1, false)
	for i in 4:
		lamp(MIDDLE + Vector3(5.5, 0, 0).rotated(Vector3.UP, TAU * (i + 0.5) / 4.0) + Vector3.UP * 3.1, [PINK, TEAL][i % 2], 1.8, 6.0)


func _post(at_: Vector3) -> void:
	cyl(at_, 0.16, UPPER - 0.35, _trim)
	cyl(at_, 0.24, 0.25, _brass, -1, false)


# --- The bar ---------------------------------------------------------------------------------------------------------

func _lay_track() -> void:
	_track = [Vector3(-9.5, 0, -14.6), Vector3(-9.5, 0, -8.5)]
	for i in range(1, 9):
		_track.append(Vector3(-6, 0, -8.5) + Vector3(-cos(PI * i / 16.0), 0, sin(PI * i / 16.0)) * 3.5)
	for i in range(0, 9):
		_track.append(Vector3(6, 0, -8.5) + Vector3(sin(PI * i / 16.0), 0, cos(PI * i / 16.0)) * 3.5)
	_track.append(Vector3(9.5, 0, -14.6))
	_far = [0.0]
	for i in _track.size() - 1:
		_far.append(_far[i] + _track[i].distance_to(_track[i + 1]))


## The place so many metres along the counter, and which way it runs there. Goes on straight past both ends.
func _along(s: float) -> Array[Vector3]:
	var i := 0
	while i < _track.size() - 2 and _far[i + 1] < s:
		i += 1
	var way := (_track[i + 1] - _track[i]).normalized()
	return [_track[i] + way * (s - _far[i]), way]


## Away from the barkeeper's side.
func _outward(way: Vector3) -> Vector3:
	return Vector3(-way.z, 0, way.x)


func _counter() -> void:
	_lay_track()
	var top := mat("Marble021", Color("2c2630"), 2.4, {"roughness": 0.16})
	var panel := mat("Wood095", Color("5a3524"), 1.4, {"roughness": 0.45})
	_edge = glow(AMBER, 3.0).duplicate()
	for i in _track.size() - 1:
		var a := _track[i]
		var b := _track[i + 1]
		var way := (b - a).normalized()
		var out := _outward(way)
		var yaw := rad_to_deg(atan2(way.x, way.z))
		var mid := (a + b) * 0.5
		var long := a.distance_to(b) + (0.16 if a.distance_to(b) < 2.0 else 0.0)
		box(mid, Vector3(1.1, 1.0, long), _front, yaw, Vector3.ZERO, true, 0.01)
		box(mid + Vector3.UP, Vector3(1.6, 0.1, long), top, yaw, Vector3.ZERO, true, 0.012)
		box(mid + out * 0.81 + Vector3.UP * 1.0, Vector3(0.03, 0.06, long), _edge, yaw, Vector3.ZERO, false, 0.0)
		box(mid - out * 0.81 + Vector3.UP * 1.0, Vector3(0.03, 0.06, long), _edge, yaw, Vector3.ZERO, false, 0.0)
		box(mid + out * 0.75 + Vector3.UP * 0.2, Vector3(0.06, 0.06, long), _brass, yaw, Vector3.ZERO, false, 0.02)
	var whole := _far[-1]
	var n := int(whole / 1.35)
	for i in n:
		var p := _along((i + 0.5) * whole / n)
		box(p[0] + _outward(p[1]) * 0.575 + Vector3.UP * 0.12, Vector3(0.06, 0.72, 1.1), panel, rad_to_deg(atan2(p[1].x, p[1].z)), Vector3.ZERO, false, 0.025)
	for i in 8:
		var p := _along((i + 0.5) * whole / 8.0)
		_pendant(p[0] + Vector3.UP * 3.15)
	for i in 14:
		var p := _along((i + 0.5) * whole / 14.0)
		loose("stool", p[0] + _outward(p[1]) * 1.55)
	for s: float in [6.0, whole * 0.5 - 2.6, whole * 0.5 + 2.6, whole - 6.0]: # Beer taps, on the barkeeper's side.
		var p := _along(s)
		for t in 3:
			var q := p[0] - _outward(p[1]) * 0.45 + p[1] * (t - 1) * 0.18 + Vector3.UP * 1.1
			cyl(q, 0.022, 0.42, _brass, -1, false, 10)
			box(q + Vector3.UP * 0.4, Vector3(0.06, 0.16, 0.06), paint([Color("b0243c"), Color("e0b040"), Color("2f6f4a")][t], 0.3), 0, Vector3.ZERO, false, 0.015)


func _back_bar() -> void:
	box(Vector3(0, 0, -17.3), Vector3(25, 1.1, 1.0), _front)
	box(Vector3(0, 1.1, -17.86), Vector3(24, 4.0, 0.12), glow(Color("8a3208"), 0.6), 0, Vector3.ZERO, false, 0.0)
	for row in 3:
		box(Vector3(0, 1.75 + row * 1.15, -17.45), Vector3(24, 0.07, 0.75), _front, 0, Vector3.ZERO, false, 0.015)
		var x := -11.6
		while x < 11.6:
			_bottle(Vector3(x, 1.82 + row * 1.15, -17.4 + rng.randf_range(-0.1, 0.12)), rng.randf_range(0.8, 1.15))
			x += rng.randf_range(0.2, 0.42)
	for x: float in [-12.2, -4.1, 4.1, 12.2]:
		box(Vector3(x, 0, -17.4), Vector3(0.3, 5.4, 0.9), _front, 0, Vector3.ZERO, false)
	box(Vector3(0, 5.3, -17.35), Vector3(25.4, 0.4, 1.1), _front, 0, Vector3.ZERO, false)
	sign_text("LAST CALL", Vector3(0, 7.25, -17.5), 0, Color("ff0a5c"), 0.019, 2.2)
	lamp(Vector3(0, 6.8, -16.2), PINK, 5.0, 12.0)


## Bottles stand all round it, and people on top.
func _tower() -> void:
	cyl(TOWER, 1.6, 0.8, _front)
	cyl(TOWER + Vector3.UP * 0.8, 1.66, 0.06, _brass, -1, false)
	cyl(TOWER + Vector3.UP * 0.8, 0.85, 2.85, glow(Color("b84a10"), 0.9), -1, false)
	var hull := unseen(TOWER, Vector3.ONE)
	var c := hull.get_child(0) as CollisionShape3D
	var s := CylinderShape3D.new()
	s.radius = 1.55
	s.height = 3.7
	c.shape = s
	hull.position = TOWER + Vector3.UP * 1.85
	for row in 4:
		var y := 0.86 + row * 0.7
		if row > 0:
			cyl(TOWER + Vector3.UP * (y - 0.05), 1.5, 0.05, _front, -1, false, 40)
			cyl(TOWER + Vector3.UP * (y - 0.045), 1.52, 0.035, _brass, -1, false, 40)
		for i in 30:
			var a := TAU * (i + rng.randf_range(-0.2, 0.2)) / 30.0
			_bottle(TOWER + Vector3(cos(a) * 1.28, y, sin(a) * 1.28), rng.randf_range(0.8, 1.0))
	for i in 6:
		var a := TAU * i / 6.0
		cyl(TOWER + Vector3(cos(a) * 1.52, 0.8, sin(a) * 1.52), 0.04, 2.9, _brass, -1, false, 10)
	cyl(TOWER + Vector3.UP * (UPPER - 0.35), 2.35, 0.35, _dark, -1, true, 40)
	cyl(TOWER + Vector3.UP * (UPPER - 0.28), 2.39, 0.1, glow(AMBER, 2.6), -1, false, 40)
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		if i != 2 and i != 3: # Where the bridge comes in.
			_rail(TOWER + Vector3(cos(a) * 2.28, UPPER, sin(a) * 2.28), TOWER + Vector3(cos(b) * 2.28, UPPER, sin(b) * 2.28))
	for x: float in [-2.6, 2.6]:
		lamp(TOWER + Vector3(x, 2.0, 0.6), Color("ff8a3c"), 2.4, 5.0)
	jump_pad(Vector3(-5.0, 0, -11.6), TOWER + Vector3.UP * UPPER, 2.4, AMBER)
	# The bell, under the bridge.
	_bell = Node3D.new()
	add_child(_bell)
	_bell.position = Vector3(0, 3.5, -6.9)
	var m := MeshInstance3D.new()
	m.mesh = turned(PackedVector2Array([Vector2(0.0, -0.62), Vector2(0.4, -0.62), Vector2(0.42, -0.56), Vector2(0.3, -0.38), Vector2(0.24, -0.14), Vector2(0.14, -0.02), Vector2(0.0, 0.0)]), 28)
	m.material_override = _brass
	_bell.add_child(m)


# --- The cellar ------------------------------------------------------------------------------------------------------

func _cellar() -> void:
	var stone := mat("PavingStones153", Color("8a7468"), 3.0)
	floor_at(Vector3(0, LOW, -10.5), Vector3(25.2, 0.6, 9.4), stone)
	box(Vector3(0, LOW, -15.2), Vector3(25.2, -LOW - 0.4, 0.4), _brick)
	box(Vector3(0, LOW, -5.8), Vector3(25.2, -LOW - 0.4, 0.4), _brick)
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 12.6, LOW, -13.8), Vector3(0.4, -LOW - 0.4, 3.2), _brick)
		box(Vector3(s * 12.6, LOW, -7.7), Vector3(0.4, -LOW - 0.4, 3.8), _brick)
		# The stairs down, between walls, with a rail round the hole.
		stairs(Vector3(s * 12.4, LOW, -10.9), Vector3(s * 18.6, 0, -10.9), 2.6, _trim)
		for z: float in [-12.4, -9.4]:
			box(Vector3(s * 15.7, LOW, z), Vector3(6.2, -LOW - 0.02, 0.4), _brick)
			_rail(Vector3(s * 18.6, 0, z), Vector3(s * 12.3, 0, z))
		box(Vector3(s * 18.8, LOW, -10.9), Vector3(0.4, -LOW - 0.4, 3.4), _brick)
		_rail(Vector3(s * 12.3, 0, -12.4), Vector3(s * 12.3, 0, -9.4))
		lamp(Vector3(s * 8.5, -1.1, -10.6), AMBER, 3.4, 8.0)
		ball(Vector3(s * 8.5, -0.72, -10.6), 0.11, glow(Color("ffd9a0"), 7.0))
		sign_text("CELLAR", Vector3(s * 12.38, -0.72 + 1.45, -10.9), s * 90.0, AMBER, 0.0035, 1.8)
	for x: float in [-10.0, -5.0, 0.0, 9.6]:
		box(Vector3(x, -0.72, -10.5), Vector3(0.3, 0.32, 9.0), _dark, 0, Vector3.ZERO, false)
	cyl(Vector3(0, LOW, -10), 0.75, -LOW - 0.4, _brick, -1, true, 20)
	cyl(Vector3(0, LOW, -10), 0.95, 0.3, _trim, -1, false, 20)
	for i in 6:
		var x := -10.6 + i * 1.75
		_barrel(Vector3(x, LOW + 0.8, -14.1))
		if i < 5:
			_barrel(Vector3(x + 0.87, LOW + 2.25, -14.2))
	for i in 5:
		_barrel(Vector3(3.6 + i * 1.75, LOW + 0.8, -6.9))
	for i in 3:
		_barrel(Vector3(-10.6 + i * 1.75, LOW + 0.8, -6.9))
	sign_text("KEGS", Vector3(0.6, LOW + 2.1, -6.05), 180, TEAL, 0.007, 2.6)
	lamp(Vector3(0.2, -1.8, -7.2), TEAL, 3.0, 6.5)
	lamp(Vector3(4.8, -1.4, -11.5), PINK, 1.8, 5.0)
	jump_pad(Vector3(6.35, LOW, -12.5), Vector3(1.2, 0, -14.4), 2.4, PINK) # Beside the way down: whoever drops in by the western half stays down. Out of the way between the stairs, too.
	# The hatch above it.
	for l: Array in [[Vector3(5.0, 0, -13.96), Vector3(5.0, 0.06, 0.12)], [Vector3(5.0, 0, -10.94), Vector3(5.0, 0.06, 0.12)], [Vector3(2.54, 0, -12.45), Vector3(0.12, 0.06, 2.9)], [Vector3(7.46, 0, -12.45), Vector3(0.12, 0.06, 2.9)]]:
		box(l[0], l[1], glow(PINK, 1.6), 0, Vector3.ZERO, false, 0.01)
	bounce(Vector3(0, LOW * 0.5 - 0.2, -10.5), Vector3(25, -LOW - 0.4, 9.2))


## Lying on its side, its lid toward the room.
func _barrel(at_: Vector3) -> void:
	var key := "bar_barrel"
	if not _meshes.has(key):
		_meshes[key] = turned(PackedVector2Array([Vector2(0, -0.72), Vector2(0.56, -0.72), Vector2(0.6, -0.8), Vector2(0.64, -0.78), Vector2(0.74, -0.3), Vector2(0.76, 0.0), Vector2(0.74, 0.3), Vector2(0.64, 0.78), Vector2(0.6, 0.8), Vector2(0.56, 0.72), Vector2(0, 0.72)]), 28)
		_meshes[key + "_hoop"] = turned(PackedVector2Array([Vector2(0.7, -0.05), Vector2(0.765, -0.05), Vector2(0.77, 0.05), Vector2(0.7, 0.05)]), 28)
	var s := CylinderShape3D.new()
	s.radius = 0.74
	s.height = 1.56
	_place(_meshes[key], at_, Vector3(90, 0, 0), mat("Planks040", Color("a8703c"), 1.1, {"roughness": 0.6}), s)
	for z: float in [-0.34, 0.34]:
		_place(_meshes[key + "_hoop"], at_ + Vector3(0, 0, z), Vector3(90, 0, 0), _iron, null)


# --- The corners -----------------------------------------------------------------------------------------------------

func _pool_corner() -> void:
	floor_at(Vector3(-18.5, 0.6, 12.75), Vector3(13, 0.6, 10.5), _wood)
	lamp(Vector3(-14.0, 3.0, 9.0), AMBER, 3.6, 8.0)
	lamp(Vector3(-23.2, 3.0, 12.8), Color("7dff5a"), 1.8, 6.0)
	box(Vector3(-18.5, 0.5, 7.46), Vector3(13, 0.1, 0.1), _brass, 0, Vector3.ZERO, false, 0.02)
	box(Vector3(-11.96, 0.5, 12.75), Vector3(0.1, 0.1, 10.5), _brass, 0, Vector3.ZERO, false, 0.02)
	ramp(Vector3(-15.5, 0, 6.1), Vector3(-15.5, 0.6, 7.52), 4.0, _trim, 0.2)
	ramp(Vector3(-10.6, 0, 15.6), Vector3(-12.02, 0.6, 15.6), 3.6, _trim, 0.2)
	var felt := mat("Fabric085", Color("1c7a4a"), 0.8)
	for p: Vector3 in [Vector3(-19.2, 0.6, 10.2), Vector3(-18.0, 0.6, 15.4)]:
		box(p + Vector3.UP * 0.5, Vector3(2.9, 0.32, 1.7), _front, 0, Vector3.ZERO, true, 0.06)
		box(p + Vector3.UP * 0.81, Vector3(2.5, 0.02, 1.3), felt, 0, Vector3.ZERO, false, 0.0)
		for x: float in [-1.2, 1.2]:
			for z: float in [-0.62, 0.62]:
				cyl(p + Vector3(x, 0, z), 0.07, 0.52, _front, 0.11, false, 14)
		for x: float in [-1.27, 0.0, 1.27]:
			for z: float in [-0.68, 0.68]:
				cyl(p + Vector3(x, 0.815, z), 0.075, 0.012, paint(Color("08070a"), 0.9), -1, false, 16)
		for i in 10:
			var row := int((sqrt(8.0 * i + 1.0) - 1.0) * 0.5)
			var k := i - row * (row + 1) / 2
			ball(p + Vector3(0.45 + row * 0.105, 0.87, (k - row * 0.5) * 0.12), 0.055, paint([Color("e8b820"), Color("2040c0"), Color("c02020"), Color("6020a0"), Color("f07018"), Color("107040"), Color("101014")][i % 7], 0.12))
		ball(p + Vector3(-0.7, 0.87, 0.08), 0.055, paint(Color("f4f0e4"), 0.12))
		box(p + Vector3.UP * 2.35, Vector3(1.7, 0.16, 0.5), paint(Color("2a5a48"), 0.35, 0.6), 0, Vector3.ZERO, false)
		box(p + Vector3.UP * 2.33, Vector3(1.55, 0.03, 0.38), glow(Color("ffe0a8"), 5.0), 0, Vector3.ZERO, false, 0.0)
		for x: float in [-0.7, 0.7]:
			bar(p + Vector3(x, 2.5, 0), p + Vector3(x, 8.4 if p.z < SOUTH else 3.05, 0), 0.012, _iron)
		lamp(p + Vector3.UP * 2.1, Color("ffd08a"), 3.6, 5.5)
	for i in 5: # Cues against the wall.
		bar(Vector3(-24.6, 0.6, 14.4 + i * 0.22), Vector3(-24.82, 2.1, 14.4 + i * 0.22), 0.018, _front)
	sign_text("8 BALL", Vector3(-W + 0.18, 6.9, 11.0), 90, Color("7dff5a"), 0.011, 1.8)
	loose("stool", Vector3(-22.6, 0.6, 12.6))
	loose("stool", Vector3(-15.2, 0.6, 16.8))


func _stage() -> void:
	floor_at(Vector3(18.25, 1.0, 12.75), Vector3(13.5, 1.0, 10.5), mat("WoodFloor064", Color("c08a5c"), 2.2, {"roughness": 0.45}))
	lamp(Vector3(16.4, 3.6, 9.6), Color("ffd0a0"), 4.5, 8.0)
	lamp(Vector3(22.8, 3.0, 12.0), PINK, 2.6, 7.0)
	box(Vector3(18.25, 0.86, 7.44), Vector3(13.5, 0.06, 0.06), glow(PINK, 2.6), 0, Vector3.ZERO, false, 0.0)
	box(Vector3(11.44, 0.86, 12.75), Vector3(0.06, 0.06, 10.5), glow(PINK, 2.6), 0, Vector3.ZERO, false, 0.0)
	ramp(Vector3(22.7, 0, 5.2), Vector3(22.7, 1.0, 7.52), 3.4, _trim, 0.2)
	ramp(Vector3(9.2, 0, 15.6), Vector3(11.52, 1.0, 15.6), 3.4, _trim, 0.2)
	# Curtains hang from the balcony; anybody can go through them.
	var velvet := mat("Fabric085", Color("8a1026"), 1.2, {"roughness": 0.9, "cull_mode": BaseMaterial3D.CULL_DISABLED})
	for part: Vector2 in [Vector2(11.7, 14.2), Vector2(17.8, 20.3)]:
		var line := []
		var n := int((part.y - part.x) / 0.09)
		for i in n + 1:
			line.append(Vector2(lerpf(part.x, part.y, float(i) / n), sin(i * 1.05) * 0.11))
		for i in range(n, -1, -1):
			line.append(Vector2(lerpf(part.x, part.y, float(i) / n), sin(i * 1.05) * 0.11 + 0.05))
		_place(extrusion(PackedVector2Array(line), 2.5), Vector3(0, 2.25, SOUTH + 0.35), Vector3(90, 0, 0), velvet, null)
	box(Vector3(16, 3.32, SOUTH + 0.1), Vector3(9.0, 0.3, 0.1), velvet, 0, Vector3.ZERO, false)
	# A grand piano
	var black := paint(Color("17131c"), 0.38)
	var o := Vector3(18.6, 1.0, 10.6)
	var shape := [Vector2(-0.8, -1.0), Vector2(0.8, -1.0), Vector2(0.8, 0.0), Vector2(0.62, 0.55), Vector2(0.2, 0.85), Vector2(-0.05, 1.3), Vector2(-0.45, 1.5), Vector2(-0.8, 1.35)]
	var body := extrusion(PackedVector2Array(shape), 0.34)
	_place(body, o + Vector3.UP * 0.86, Vector3(90, 0, 0), black, body.create_convex_shape())
	var lid := _place(extrusion(PackedVector2Array(shape), 0.04), o + Vector3(-0.35, 1.5, 0), Vector3.ZERO, black, null)
	lid.basis = Basis(Vector3.BACK, 0.75) * Basis(Vector3.RIGHT, PI / 2)
	box(o + Vector3(0, 0.78, -1.14), Vector3(1.5, 0.1, 0.32), black, 0, Vector3.ZERO, false, 0.02)
	box(o + Vector3(0, 0.88, -1.14), Vector3(1.36, 0.02, 0.24), paint(Color("f2ecdc"), 0.2), 0, Vector3.ZERO, false, 0.0)
	for i in 14:
		if i % 7 != 2 and i % 7 != 6:
			box(o + Vector3(-0.62 + i * 0.095, 0.9, -1.09), Vector3(0.045, 0.02, 0.14), black, 0, Vector3.ZERO, false, 0.0)
	for p: Vector3 in [Vector3(-0.65, 0, -0.85), Vector3(0.65, 0, -0.85), Vector3(-0.45, 0, 1.15)]:
		cyl(o + p, 0.05, 0.7, black, 0.08, false, 14)
	loose("stool", o + Vector3(0, 0, -1.95))
	# Drums
	var red := paint(Color("a01830"), 0.2, 0.3)
	var skin := paint(Color("a89c86"), 0.8)
	var d := Vector3(14.6, 1.0, 11.4)
	for t: Array in [[Vector3(-0.6, 0.45, -0.35), 0.24, 0.22], [Vector3(0.55, 0.62, -0.42), 0.2, 0.2], [Vector3(-0.15, 0.72, -0.42), 0.18, 0.18], [Vector3(0.75, 0.0, 0.25), 0.3, 0.5]]:
		cyl(d + t[0], t[1], t[2], red, -1, false, 24)
		cyl(d + t[0] + Vector3.UP * t[2], t[1] * 0.98, 0.012, skin, -1, false, 24)
	var kick := _place(cyl(d, 0.42, 0.45, red, -1, false).get_child(0).mesh, d + Vector3(0.1, 0.42, -0.3), Vector3(90, 0, 0), skin, null)
	kick.name = "Kick"
	for p: Vector3 in [Vector3(-0.95, 1.05, -0.3), Vector3(0.95, 1.15, -0.35)]:
		cyl(d + p, 0.28, 0.02, _brass, 0.03, false, 24)
		cyl(d + Vector3(p.x, 0, p.z), 0.015, p.y, _iron, -1, false, 8)
	unseen(d + Vector3(0.1, 0, -0.1), Vector3(1.7, 0.9, 1.0))
	# Microphone and loudspeakers
	cyl(Vector3(16.3, 1.0, 8.6), 0.2, 0.03, _iron, -1, false)
	cyl(Vector3(16.3, 1.0, 8.6), 0.015, 1.45, _iron, -1, false, 8)
	ball(Vector3(16.3, 2.5, 8.6), 0.06, _brass)
	for p: Vector3 in [Vector3(12.3, 1.0, 8.3), Vector3(20.0, 1.0, 8.2)]:
		box(p, Vector3(0.9, 1.7, 0.75), paint(Color("16141a"), 0.7))
		for y: float in [0.5, 1.2]:
			var cone := cyl(p, 0.3, 0.04, _iron, 0.22, false, 24)
			cone.rotation_degrees.x = 90
			cone.position = p + Vector3(0, y, -0.385)
	sign_text("LIVE TONIGHT", Vector3(W - 0.18, 6.9, 11.0), -90, PINK, 0.009, 2.0)
	spot(Vector3(12.0, 8.6, 4.0), Vector3(16.5, 1.0, 10.5), Color("ffd9b0"), 11.0, 27.0, 18.0, false, 2.0)
	spot(Vector3(21.5, 8.6, 5.0), Vector3(17.0, 1.0, 11.0), PINK, 12.0, 27.0, 18.0, false, 2.0)
	lamp(Vector3(16.0, 3.0, 15.8), Color("ff6a50"), 2.2, 6.0)


## Booths along both sides, the way in with a jukebox, tables.
func _lounge() -> void:
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var c := Vector3(s * 23.7, 0, -5.6 + i * 3.5)
			for q: float in [-1.0, 1.0]:
				box(c + Vector3(0, 0, q * 1.05), Vector3(2.3, 0.5, 0.75), _leather, 0, Vector3.ZERO, true, 0.1)
				box(c + Vector3(0, 0, q * 1.5), Vector3(2.4, 1.35, 0.22), _leather, 0, Vector3.ZERO, true, 0.1)
				box(c + Vector3(-s * 1.2, 0, q * 1.5), Vector3(0.1, 1.42, 0.3), _brass, 0, Vector3.ZERO, false, 0.03)
			box(c + Vector3.UP * 0.78, Vector3(1.9, 0.08, 0.8), _front, 0, Vector3.ZERO, true, 0.03)
			cyl(c, 0.08, 0.78, _iron, -1, false, 14)
			ball(c + Vector3.UP * 0.93, 0.07, glow(Color("ffb060"), 7.0))
			_bottle(c + Vector3(-s * 0.4, 0.86, 0.15), 1.0)
			lamp(c + Vector3(-s * 0.3, 1.9, 0), AMBER, 2.2, 4.5)
	for x: float in [-0.75, 0.75]:
		box(Vector3(x, 0, D - 0.1), Vector3(1.45, 2.9, 0.16), _front, 0, Vector3.ZERO, false)
		box(Vector3(x, 1.5, D - 0.2), Vector3(0.9, 1.0, 0.04), glow(Color("16405a"), 0.8), 0, Vector3.ZERO, false, 0.0)
		cyl(Vector3(x * 0.2, 0.95, D - 0.26), 0.03, 0.5, _brass, -1, false, 10)
	box(Vector3(0, 2.9, D - 0.12), Vector3(3.3, 0.2, 0.28), _brass, 0, Vector3.ZERO, false, 0.03)
	sign_text("EXIT", Vector3(0, 3.36, D - 0.2), 180, Color("7dff5a"), 0.0035, 2.0)
	# Jukebox
	var j := Vector3(-4.6, 0, D - 0.55)
	jukebox = j
	var arch := func(w: float, h: float) -> Array:
		var l := [Vector2(-w, 0), Vector2(w, 0)]
		for i in 13:
			l.append(Vector2(cos(PI * i / 12.0) * w, h - w + sin(PI * i / 12.0) * w))
		return l
	extrude(arch.call(0.62, 1.75), 0.8, j, _front)
	extrude(arch.call(0.55, 1.66), 0.84, j, glow(PINK, 2.0), 0, false)
	extrude(arch.call(0.46, 1.56), 0.88, j, glow(TEAL, 2.0), 0, false)
	extrude(arch.call(0.38, 1.46), 0.92, j, mat("Wood095", Color("3a2018"), 1.0), 0, false)
	box(j + Vector3(0, 0.75, -0.46), Vector3(0.56, 0.3, 0.04), glow(AMBER, 2.4), 0, Vector3.ZERO, false, 0.0)
	for i in 5:
		box(j + Vector3(0, 0.16 + i * 0.1, -0.47), Vector3(0.56, 0.04, 0.03), _brass, 0, Vector3.ZERO, false, 0.01)
	_juke_light = lamp(j + Vector3(0, 1.3, -1.0), PINK, 2.4, 5.0)
	for p: Vector3 in [Vector3(6.6, 0, 15.8), Vector3(-19.0, 0, -1.0), Vector3(19.0, 0, -1.0), Vector3(-13.0, 0, -2.6), Vector3(13.0, 0, -2.6), Vector3(-15.0, UPPER, 16.4), Vector3(15.0, UPPER, 16.4)]:
		cyl(p + Vector3.UP * 0.95, 0.75, 0.08, mat("Wood097", Color("8a5638"), 1.2, {"roughness": 0.4}))
		cyl(p, 0.07, 0.95, _iron, -1, false)
		cyl(p, 0.4, 0.05, _iron, -1, false)
		ball(p + Vector3.UP * 1.13, 0.07, glow(Color("ffb060"), 7.0))
		lamp(p + Vector3.UP * 1.4, AMBER, 1.6, 4.0)


func _things() -> void:
	for p: Vector3 in [Vector3(-19.6, 0, -16.8), Vector3(19.6, 0, -16.8), Vector3(-3, UPPER, 17), Vector3(3, UPPER, 17), Vector3(-24, UPPER, 9), Vector3(24, UPPER, 9),
		Vector3(-9, LOW, -11.6), Vector3(9.6, LOW, -9.2), Vector3(3.2, LOW, -8.6), Vector3(12.8, 1.0, 16.8), Vector3(8.0, 0, -16.0)]:
		loose("keg", p)
	for p: Vector3 in [Vector3(-14, 0, -7.6), Vector3(14, 0, -7.6), Vector3(-20.0, 0, 5.2), Vector3(19.5, 1.0, 16.6), Vector3(24, UPPER, -6), Vector3(-24, UPPER, -6), Vector3(10.8, LOW, -13.6)]:
		loose("crate", p, rng.randf() * 40.0)


# --- Bottles ---------------------------------------------------------------------------------------------------------

func _bottle(at_: Vector3, s: float) -> void:
	_bottles[rng.randi() % _bottles.size()].append(at(at_, 0, Vector3.ONE * s))


## All bottles of a colour in one go.
func _pour() -> void:
	var shape := turned(PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.075, 0.34), Vector2(0.028, 0.44), Vector2(0.028, 0.59), Vector2(0, 0.59)]), 12)
	for i in _bottles.size():
		var c := Color(["2f8f4a", "8a4a1c", "c9d8e8", "3a5fd0", "b0243c", "e0b040"][i])
		var g := paint(c, 0.06).duplicate() as StandardMaterial3D
		g.albedo_color.a = 0.82
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		g.emission_enabled = true
		g.emission = c
		g.emission_energy_multiplier = 0.45
		many(shape, g, _bottles[i], [], false)


# --- The trays -------------------------------------------------------------------------------------------------------

func start() -> void:
	for i in TRAYS:
		var t := cyl(Vector3(0, -30, 0), 0.62, 0.05, paint(Color("dfe3ea"), 0.18, 1.0), -1, false, 32)
		for a in 3:
			cyl(Vector3.ZERO, 0.09, 0.26, paint(Color("e8b04a"), 0.1), 0.11, false, 14).reparent(t, false)
			t.get_child(-1).position = Vector3(cos(a * 2.1) * 0.3, 0.14, sin(a * 2.1) * 0.3)
		t.visible = false
		_trays.append(t)


## Every 22 s: the bell, 2 s in which the counter's edge flashes, then the trays race round it, one way and the next time the other.
# --- Jukebox ---------------------------------------------------------------------------------------------------------

## A basic attack counts for everybody, also for those who shoot: it is enough that they stand right in front of it.
func _watch_jukebox(dt: float) -> void:
	_juke_flash = move_toward(_juke_flash, 0.0, dt * 1.6)
	_juke_light.light_energy = 2.4 + 9.0 * _juke_flash
	for f in arena.fighters:
		if f.pad == null or f.cast == null:
			continue
		if f.cast.landed > 0 or _somebody_ahead(f): # From the start of the swing: the blow knocks them out of the way.
			_fought[f.seat] = time
		if f.cast.slot != 0:
			continue
		var s: Array = _swings.get(f.seat, [-1, 0.0, false])
		if s[0] != f.cast.id:
			s = [f.cast.id, time, false]
			_swings[f.seat] = s
		if not s[2] and time - float(s[1]) > 0.1:
			s[2] = true
			_knock(f)


## The other moves, if they are blows. Not ultimates: nobody wants a list of songs in the middle of one.
func struck(f: Fighter, at_: Vector3, reach: float) -> void:
	if f.cast and not f.cast.slot in [0, 3] and at_.distance_to(jukebox + Vector3.UP) < reach + 1.0:
		_knock(f)


## Opens it, if they stand right next to it, look at it and nobody is in between who the blow was meant for.
func _knock(f: Fighter) -> void:
	var to := jukebox - f.global_position
	if absf(to.y) > 1.2 or Vector2(maxf(absf(to.x) - 0.62, 0.0), maxf(absf(to.z) - 0.4, 0.0)).length() - f.radius() > NEAR or not _ahead(f, to):
		return
	if time - float(_fought.get(f.seat, -9.0)) < 1.5 or _somebody_ahead(f):
		return
	_juke_flash = 1.0
	Sfx.at("metal_hit", jukebox + Vector3.UP, -4.0, 0.8)
	arena.at_jukebox.emit(f)


func _somebody_ahead(f: Fighter) -> bool:
	return arena.targets(f).any(func(v: Fighter) -> bool:
		return v.global_position.distance_to(f.global_position) < 3.2 and _ahead(f, v.global_position - f.global_position))


func _ahead(f: Fighter, to: Vector3) -> bool:
	var a := f.aim().slide(Vector3.UP)
	to.y = 0.0
	return a.length() > 0.01 and a.angle_to(to) < deg_to_rad(60.0)


func tune_changed() -> void:
	_juke_flash = 1.0
	Sfx.at("pickup", jukebox + Vector3.UP)


func tick(dt: float) -> void:
	_watch_jukebox(dt)
	if not Game.rules.hazards:
		return
	var t := fmod(time, EVERY)
	var n := int(time / EVERY)
	if t >= RING and _round != n:
		_round = n
		_hit.clear()
		arena.announced.emit("TRAYS!", AMBER)
		Sfx.at("bell", _bell.global_position)
	var whole := _far[-1]
	var over := GO + (TRAYS - 1) * 0.5 + whole / SPEED
	var alarm := t >= RING and t < over
	_edge.emission = Color("ff2a18") if alarm and fmod(t, 0.3) < 0.15 else AMBER
	_edge.emission_energy_multiplier = 6.0 if alarm else 3.0
	_bell.rotation.x = sin((t - RING) * 14.0) * 0.6 * maxf(0.0, 1.0 - (t - RING) / 2.0) if t >= RING else 0.0
	for i in TRAYS:
		var gone := (t - GO - i * 0.5) * SPEED
		_trays[i].visible = gone > 0.0 and gone < whole
		if not _trays[i].visible:
			continue
		var back := n % 2 == 1
		var p := _along(whole - gone if back else gone)
		var way := -p[1] if back else p[1]
		_trays[i].position = p[0] + Vector3.UP * 1.16
		_trays[i].rotation.y += 0.2
		for f in arena.fighters:
			if arena.host() and f.alive() and not _hit.has([i, f.seat]) and f.global_position.y > 0.5 and f.global_position.distance_to(_trays[i].position) < 1.5:
				_hit[[i, f.seat]] = true
				arena.map_hit(f, 12.0, way * 17.0 + Vector3.UP * 9.0 + _outward(p[1]) * 5.0, "SERVED")
