extends ArenaMap
## The bar itself, after midnight: a wide room under a cut-away roof. Long counter on the north side, gallery on three
## sides, a sunken dance floor in the middle. Gimmick: the bell rings and trays shoot along the counter.

const AMBER := Color("ffad4f")
const PINK := Color("ff3f9b")
const TEAL := Color("23d3ff")
const W := 19.0 ## Half width (x)
const D := 14.0 ## Half depth (z)
const UPPER := 4.0

var _bell := 0.0
var _trays: Array[Node3D] = []
var _hit := {}


func build() -> void:
	title = "The Last Call"
	info = "The bar where it all started. When the bell rings, stay off the counter."
	size = 20.0
	orbit = Vector3(3, 7.5, 13)
	spawns = [Vector3(-15, 0.1, 9), Vector3(15, 0.1, 9), Vector3(-15, 0.1, -4), Vector3(15, 0.1, -4), Vector3(-9, UPPER + 0.1, 11.8), Vector3(9, UPPER + 0.1, 11.8),
		Vector3(-17, UPPER + 0.1, 0), Vector3(17, UPPER + 0.1, 0)]
	drink_spots = [Vector3(0, -0.55, 2.5), Vector3(-17, UPPER, 5), Vector3(17, UPPER, 5)]
	king_spots = [Vector3(0, -0.6, 2.5), Vector3(-14.5, 0, 6), Vector3(14.5, 0, 6), Vector3(0, UPPER, 12)]
	_light()
	_room()
	_counter()
	_floor_things()


func _light() -> void:
	var e := sky(Color("05060f"), Color("1a1430"), Color("07050c"), {"ambient_light_energy": 1.0, "volumetric_fog_density": 0.012, "tonemap_exposure": 1.0, "glow_intensity": 0.45})
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("75688a")
	sun(-58, 34, Color("a9b6ff"), 0.8, 1.0)
	for x: float in [-7.0, 7.0]:
		spot(Vector3(x * 1.3, 10.5, 2.5), Vector3(x * 0.35, -0.6, 2.5), Color("ffc48a"), 9.0, 34.0, 20.0, true, 2.0)
	spot(Vector3(0, 11, 9), Vector3(0, -0.6, 1.5), PINK, 5.0, 30.0, 22.0, false, 1.5)
	for x: float in [-10.0, -5.0, 0.0, 5.0, 10.0]:
		_pendant(Vector3(x, 3.15, -8.7))
	for z: float in [-7.0, 1.5, 9.0]:
		_sconce(Vector3(-W + 0.35, 2.5, z), 1.0)
		_sconce(Vector3(W - 0.35, 2.5, z), -1.0)
	for x: float in [-10.0, 0.0, 10.0]:
		lamp(Vector3(x, 2.9, 11.0), AMBER, 3.0, 8.0)
	lamp(Vector3(-17, 6.4, 3), TEAL, 3.0, 9.0)
	lamp(Vector3(17, 6.4, 3), PINK, 3.0, 9.0)
	lamp(Vector3(-9, 6.6, 12), AMBER, 2.4, 9.0)
	lamp(Vector3(9, 6.6, 12), AMBER, 2.4, 9.0)
	bounce(Vector3(0, 4, 0), Vector3(W * 2, 12, D * 2))
	dust(Vector3(0, 4, 1), Vector3(26, 7, 20), Color(1, 0.8, 0.55, 0.4), 160)


func _pendant(at: Vector3) -> void:
	cyl(at + Vector3.UP * 0.25, 0.34, 0.28, paint(Color("2a5a48"), 0.35, 0.6), 0.08, false, 24)
	ball(at + Vector3.UP * 0.2, 0.1, glow(Color("ffd9a0"), 9.0))
	cyl(at + Vector3.UP * 0.5, 0.012, 4.0, paint(Color("15131a")), -1, false, 6)
	lamp(at, AMBER, 3.4, 6.5)


func _sconce(at: Vector3, side: float) -> void:
	box(at, Vector3(0.1, 0.5, 0.22), paint(Color("d8a24a"), 0.28, 1.0), 0, Vector3.ZERO, false, 0.02)
	cyl(at + Vector3(side * 0.18, 0.1, 0), 0.11, 0.3, glow(Color("ffcf8f"), 2.6), 0.15, false, 20)
	lamp(at + Vector3(side * 0.7, 0.3, 0), AMBER, 3.0, 7.5)


func _room() -> void:
	var wood := mat("WoodFloor064", Color("a98468"), 2.6, {"roughness": 0.6})
	var dark := mat("WoodFloor064", Color("6b4634"), 2.2, {"roughness": 0.8})
	var brick := mat("Bricks113A", Color("a8705c"), 3.2)
	var trim := mat("Wood095", Color("6a4230"), 1.6, {"roughness": 0.5})
	var brass := paint(Color("d8a24a"), 0.28, 1.0)
	# Main floor around the sunken dance floor (x -7..7, z -1.5..6.5)
	slab(Vector3(-(W + 7) * 0.5, 0, 0), Vector3(W - 7, 1.6, D * 2), wood)
	slab(Vector3((W + 7) * 0.5, 0, 0), Vector3(W - 7, 1.6, D * 2), wood)
	slab(Vector3(0, 0, -(D + 1.5) * 0.5), Vector3(14, 1.6, D - 1.5), wood)
	slab(Vector3(0, 0, (D + 6.5) * 0.5), Vector3(14, 1.6, D - 6.5), wood)
	slab(Vector3(0, -0.6, 2.5), Vector3(14, 1.0, 8), mat("Marble021", Color("4a4258"), 2.0, {"roughness": 0.25}))
	for i in 7:
		for k in 4:
			if (i + k) % 2 == 0:
				var c: Color = [Color("c01060"), Color("0a7fae"), Color("b85a10"), Color("4a22c0")][(i * 2 + k) % 4]
				var at := Vector3(-6 + i * 2.0, -0.6, -0.5 + k * 2.0)
				var pane := mat("Marble021", c.darkened(0.35), 1.6, {"roughness": 0.12, "emission_enabled": true, "emission": c, "emission_energy_multiplier": 0.1})
				for q in 4:
					box(at + Vector3((q % 2) - 0.5, 0, (q / 2) - 0.5) * 0.94, Vector3(0.88, 0.02, 0.88), pane, 0, Vector3.ZERO, false, 0.008)
				if (i + k * 3) % 4 == 0:
					lamp(at + Vector3.UP * 0.5, c.lightened(0.15), 0.9, 3.2)
	for s: float in [-1.0, 1.0]:
		ramp(Vector3(s * 5.6, -0.6, 2.5), Vector3(s * 7.05, 0, 2.5), 8.0, trim, 0.2)
		ramp(Vector3(0, -0.6, 2.5 + s * 2.8), Vector3(0, 0, 2.5 + s * 4.05), 14.0, trim, 0.2)
	# Walls, with a dado of panelling and brass rail so nothing is a bare box
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * (W + 0.4), -1, 0), Vector3(0.8, 10, D * 2 + 1.6), brick)
		box(Vector3(s * (W - 0.08), 0, 0), Vector3(0.16, 1.15, D * 2), trim, 0, Vector3.ZERO, false)
		box(Vector3(s * (W - 0.12), 1.15, 0), Vector3(0.24, 0.08, D * 2), brass, 0, Vector3.ZERO, false, 0.02)
		for z: float in [-10.5, -3.5, 3.5, 10.5]:
			box(Vector3(s * (W - 0.2), 0, z), Vector3(0.4, 9, 0.55), trim, 0, Vector3.ZERO, false)
	box(Vector3(0, -1, -D - 0.4), Vector3(W * 2 + 1.6, 10, 0.8), brick)
	box(Vector3(0, -1, D + 0.4), Vector3(W * 2 + 1.6, 10, 0.8), brick)
	box(Vector3(0, 0, D - 0.08), Vector3(W * 2, 1.15, 0.16), trim, 0, Vector3.ZERO, false)
	# Unseen walls above, so nobody leaves over the roof
	for s: float in [-1.0, 1.0]:
		_unseen(Vector3(s * (W + 0.4), 14, 0), Vector3(0.8, 12, D * 2))
		_unseen(Vector3(0, 14, s * (D + 0.4)), Vector3(W * 2, 12, 0.8))
	# Roof beams, open to the night
	for x: float in [-13.0, -6.5, 0.0, 6.5, 13.0]:
		box(Vector3(x, 9.1, 0), Vector3(0.4, 0.55, D * 2), dark, 0, Vector3.ZERO, false)
	# Gallery on three sides
	for s: float in [-1.0, 1.0]:
		slab(Vector3(s * (W - 2), UPPER, 1.5), Vector3(4, 0.35, 25), dark)
		box(Vector3(s * (W - 4), UPPER - 0.5, 1.5), Vector3(0.18, 0.5, 25), trim, 0, Vector3.ZERO, false)
		_rail(Vector3(s * (W - 3.95), UPPER, -11), Vector3(s * (W - 3.95), UPPER, -2.5), brass)
		_rail(Vector3(s * (W - 3.95), UPPER, 3.0), Vector3(s * (W - 3.95), UPPER, 9.9), brass)
		for z: float in [-6.0, 0.5, 7.0]:
			cyl(Vector3(s * (W - 3.8), 0, z), 0.16, UPPER - 0.35, trim)
			cyl(Vector3(s * (W - 3.8), 0, z), 0.24, 0.25, brass)
		stairs(Vector3(s * 9.0, 0, -2.6), Vector3(s * (W - 4), UPPER, -2.6 + 0.0), 2.6, trim)
	slab(Vector3(0, UPPER, D - 2), Vector3(W * 2 - 8, 0.35, 4), dark)
	box(Vector3(0, UPPER - 0.5, D - 4), Vector3(W * 2 - 8, 0.5, 0.18), trim, 0, Vector3.ZERO, false)
	_rail(Vector3(-14, UPPER, D - 3.95), Vector3(-3.5, UPPER, D - 3.95), brass)
	_rail(Vector3(3.5, UPPER, D - 3.95), Vector3(14, UPPER, D - 3.95), brass)
	jump_pad(Vector3(-11.5, 0, 9.0), Vector3(-9, UPPER, 12.0), 1.6, AMBER)
	jump_pad(Vector3(11.5, 0, 9.0), Vector3(9, UPPER, 12.0), 1.6, AMBER)


func _unseen(at: Vector3, s: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = _box_shape(s)
	b.add_child(c)
	add_child(b)
	b.position = at


func _rail(a: Vector3, b: Vector3, m: Material) -> void:
	var d := b - a
	var yaw := rad_to_deg(atan2(d.x, d.z))
	box((a + b) * 0.5 + Vector3.UP * 0.95, Vector3(0.09, 0.09, d.length()), m, yaw, Vector3.ZERO, false, 0.03)
	box((a + b) * 0.5 + Vector3.UP * 0.5, Vector3(0.04, 0.04, d.length()), m, yaw, Vector3.ZERO, false, 0.01)
	var n := int(d.length() / 1.1)
	for i in n + 1:
		cyl(a + d * i / n, 0.035, 0.95, m, -1, false, 10)


func _counter() -> void:
	var front := mat("Wood097", Color("7a4a30"), 1.8, {"roughness": 0.45})
	var top := mat("Marble021", Color("2c2630"), 2.4, {"roughness": 0.16})
	var brass := paint(Color("d8a24a"), 0.25, 1.0)
	box(Vector3(0, 0, -8.7), Vector3(24, 1.0, 1.1), front)
	box(Vector3(0, 1.0, -8.7), Vector3(24.5, 0.1, 1.6), top)
	box(Vector3(0, 0.98, -7.88), Vector3(24.5, 0.05, 0.03), glow(AMBER, 3.0), 0, Vector3.ZERO, false, 0.0)
	box(Vector3(0, 0.2, -7.95), Vector3(24, 0.06, 0.06), brass, 0, Vector3.ZERO, false, 0.02)
	for i in 16:
		box(Vector3(-11.25 + i * 1.5, 0.12, -8.12), Vector3(1.2, 0.72, 0.06), mat("Wood095", Color("5a3524"), 1.4, {"roughness": 0.45}), 0, Vector3.ZERO, false, 0.025)
	# Back bar: shelves of bottles with light behind them
	box(Vector3(0, 0, -13.3), Vector3(25, 1.1, 1.0), front)
	box(Vector3(0, 1.1, -13.86), Vector3(24, 4.0, 0.12), glow(Color("8a3208"), 0.6), 0, Vector3.ZERO, false, 0.0)
	var glass: Array[StandardMaterial3D] = []
	for c: String in ["2f8f4a", "8a4a1c", "c9d8e8", "3a5fd0", "b0243c", "e0b040"]:
		var g := paint(Color(c), 0.06).duplicate() as StandardMaterial3D
		g.albedo_color.a = 0.82
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		g.emission_enabled = true
		g.emission = Color(c)
		g.emission_energy_multiplier = 0.45
		glass.append(g)
	for row in 3:
		box(Vector3(0, 1.75 + row * 1.15, -13.45), Vector3(24, 0.07, 0.75), front, 0, Vector3.ZERO, false, 0.015)
		var x := -11.6
		while x < 11.6:
			_bottle(Vector3(x, 1.82 + row * 1.15, -13.4 + rng.randf_range(-0.1, 0.12)), glass[rng.randi() % glass.size()], rng.randf_range(0.8, 1.15))
			x += rng.randf_range(0.2, 0.42)
	for x: float in [-12.2, -4.1, 4.1, 12.2]:
		box(Vector3(x, 0, -13.4), Vector3(0.3, 5.4, 0.9), front, 0, Vector3.ZERO, false)
	box(Vector3(0, 5.3, -13.35), Vector3(25.4, 0.4, 1.1), front, 0, Vector3.ZERO, false)
	sign_text("LAST CALL", Vector3(0, 7.0, -13.5), 0, Color("ff0a5c"), 0.016, 2.2, "Bangers-Regular")
	lamp(Vector3(0, 6.6, -12.2), PINK, 5.0, 11.0)
	for x: float in [-3.0, 0.4, 3.4]:
		for t in 3:
			cyl(Vector3(x + t * 0.16, 1.1, -8.95), 0.022, 0.42, brass, -1, false, 10)
			box(Vector3(x + t * 0.16, 1.5, -8.95), Vector3(0.06, 0.16, 0.06), paint([Color("b0243c"), Color("e0b040"), Color("2f6f4a")][t], 0.3), 0, Vector3.ZERO, false, 0.015)


func _bottle(at: Vector3, m: Material, s: float) -> void:
	cyl(at, 0.075 * s, 0.34 * s, m, -1, false, 12)
	cyl(at + Vector3.UP * 0.34 * s, 0.075 * s, 0.1 * s, m, 0.028 * s, false, 12)
	cyl(at + Vector3.UP * 0.44 * s, 0.028 * s, 0.15 * s, m, -1, false, 8)


func _floor_things() -> void:
	for i in 8:
		loose("stool", Vector3(-10.5 + i * 3.0, 0, -7.1))
	for p: Vector3 in [Vector3(-17.5, 0, 11), Vector3(17.5, 0, 11), Vector3(-17.8, 0, -8), Vector3(17.8, 0, -8), Vector3(-2, UPPER, 13), Vector3(2, UPPER, 13)]:
		loose("keg", p)
	for p: Vector3 in [Vector3(-12, 0, -4.8), Vector3(12, 0, -4.8), Vector3(-17.8, 0, 12.2), Vector3(17.8, UPPER, 10)]:
		loose("crate", p, rng.randf() * 40.0)
	var table := mat("Wood097", Color("8a5638"), 1.2, {"roughness": 0.4})
	for p: Vector3 in [Vector3(-12.5, 0, 4.5), Vector3(12.5, 0, 4.5)]:
		cyl(p + Vector3.UP * 0.95, 0.75, 0.08, table)
		cyl(p, 0.07, 0.95, paint(Color("2a2830"), 0.4, 0.8), -1, false)
		cyl(p, 0.4, 0.05, paint(Color("2a2830"), 0.4, 0.8), -1, false)
		ball(p + Vector3.UP * 1.13, 0.07, glow(Color("ffb060"), 7.0))
		lamp(p + Vector3.UP * 1.4, AMBER, 1.6, 4.0)


func start() -> void:
	for i in 3:
		var t := cyl(Vector3(0, -30, 0), 0.62, 0.05, paint(Color("dfe3ea"), 0.18, 1.0), -1, false, 32)
		for a in 3:
			cyl(Vector3.ZERO, 0.09, 0.26, paint(Color("e8b04a"), 0.1), 0.11, false, 14).reparent(t, false)
			t.get_child(-1).position = Vector3(cos(a * 2.1) * 0.3, 0.14, sin(a * 2.1) * 0.3)
		_trays.append(t)


## Every 22 s: bell, 2 s, then three trays race along the counter.
func tick(_dt: float) -> void:
	if not Game.rules.hazards:
		return
	var t := fmod(time, 22.0)
	if t >= 16.0 and _bell != floorf(time / 22.0) + 1.0:
		_bell = floorf(time / 22.0) + 1.0
		_hit.clear()
		arena.announced.emit("TRAYS!", AMBER)
		Sfx.at("bell", Vector3(0, 2, -9))
	for i in 3:
		var go := t - 18.0 - i * 0.55
		var side := -1.0 if i == 1 else 1.0
		_trays[i].visible = go > 0.0 and go < 1.1
		if not _trays[i].visible:
			continue
		_trays[i].position = Vector3(side * (go * 25.0 - 13.0), 1.16, -8.7)
		for f in arena.fighters:
			if arena.host() and f.alive() and not _hit.has([i, f.seat]) and f.global_position.y > 0.5 and f.global_position.distance_to(_trays[i].position) < 1.5:
				_hit[[i, f.seat]] = true
				arena.map_hit(f, 12.0, Vector3(side * 17.0, 9.0, 5.0), "SERVED")
