extends MapKit
## A mountain shrine that floats above the clouds at first light. A court with a great bell, two smaller islands on
## bridges, a hall with a roof to stand on. Edges everywhere. Gimmick: the bell tolls and rings of light run over the court.

const ROSE := Color("ff8fa8")
const GOLD := Color("ffc070")
const JADE := Color("58d8b8")
const RED := Color("b8392c")
const EVERY := 22.0
const RINGS := 3
const PACE := 9.0
const UP := 4.6

var _rings: Array[MeshInstance3D] = []
var _bell: Node3D
var _hit := {}


func build() -> void:
	title = "Lantern Shrine"
	info = "A shrine in the clouds. When the bell tolls, jump the light."
	size = 22.0
	kill_y = -14.0
	orbit = Vector3(12, 10, 21)
	spawns = [Vector3(-8, 0.1, 5), Vector3(8, 0.1, 5), Vector3(-19, 1.3, 2), Vector3(19, 2.5, -2), Vector3(-5, UP + 0.1, -10), Vector3(5, UP + 0.1, -10),
		Vector3(0, 0.1, 10), Vector3(17, 2.5, 2)]
	drink_spots = [Vector3(0, 0, 6.5), Vector3(-18.5, 1.2, 0), Vector3(18.5, 2.4, 0)]
	king_spots = [Vector3(0, 0, 6), Vector3(-18.5, 1.2, 0), Vector3(18.5, 2.4, 0), Vector3(0, UP, -10)]
	_light()
	_islands()
	_hall()
	_belfry()
	_garden()
	_beyond()
	pack()


func _light() -> void:
	heavens(Color("2a3f86"), Color("c98ab8"), Color("ffc9a0"), {"moon_dir": Vector3(0.75, 0.14, -0.65), "moon_color": Color("fff0c8"), "moon_size": 0.06, "moon_glow": 1.0, "stars": 0.4,
		"clouds": 0.6, "cloud_color": Color("f0a0b0"), "cloud_speed": 0.004}, {"volumetric_fog_density": 0.007, "volumetric_fog_albedo": Color("ffd0d0")})
	ambient(Color("9a90d0"), 0.85)
	sun(-20, 131, Color("ffd6b0"), 2.2, 0.0)
	bounce(Vector3(0, 6, 0), Vector3(56, 26, 44))
	dust(Vector3(0, 3, 0), Vector3(44, 7, 28), Color(1, 0.85, 0.75, 0.5), 120)
	weather("petals", Vector3(0, 7, 0), Vector3(46, 8, 30), 420, Color("f7a8bc"))


func _islands() -> void:
	var stone := ground("PavingStones153", Color("c4c6d2"), 3.4, {"dirt": 0.6, "stain": Color("66785c"), "damp": 0.3, "wet": 0.2})
	var cliff := ground("Rock063", Color("a08a88"), 4.0, {"dirt": 0.5})
	var moss := ground("Grass005", Color("83a05e"), 2.6, {"dirt": 0.4})
	var edge := mat("Concrete047A", Color("cfc4bc"), 1.6)
	# The court: an eight-sided plate, a kerb stone at each side, wild rock below
	cyl(Vector3(0, -1.2, 0), 14.6, 1.2, stone, -1, true, 8).rotation_degrees.y = 22.5
	lathe([Vector2(14.3, -0.02), Vector2(14.95, 0.0), Vector2(14.95, 0.16), Vector2(14.3, 0.16)], Vector3.ZERO, edge, false, 8).rotation_degrees.y = 0
	crag(Vector3(0, -1.15, 0), 14.4, 15, cliff, 26)
	for i in 10:
		var a := i * TAU / 10.0 + 0.3
		rock(Vector3(cos(a) * 13.6, -2.4, sin(a) * 13.6), Vector3(5, 3.4, 4.4), cliff, rng.randf() * 360, false)
	# Concentric paving: where the rings of light will run
	for r: float in [4.4, 8.6, 12.4]:
		lathe([Vector2(r, 0.0), Vector2(r + 0.05, 0.02), Vector2(r + 0.34, 0.02), Vector2(r + 0.4, 0.0)], Vector3.ZERO, edge, false, 72)
	# West island: garden. East island: shrine of lanterns, a step higher.
	cyl(Vector3(-18.9, 0, 0), 5.6, 1.2, moss, -1, true, 28)
	crag(Vector3(-18.9, 0.1, 0), 5.5, 9, cliff, 18)
	cyl(Vector3(18.9, 1.2, 0), 5.6, 1.2, stone, -1, true, 28)
	lathe([Vector2(5.5, 2.38), Vector2(5.8, 2.4), Vector2(5.8, 2.54), Vector2(5.5, 2.54)], Vector3(18.9, 0, 0), edge, false, 28)
	crag(Vector3(18.9, 1.25, 0), 5.5, 10, cliff, 18)
	# Bridges: two to each island, so there is always another way
	for z: float in [-4.6, 4.6]:
		_bridge(Vector3(-11.9, 0, z * 1.25), Vector3(-15.6, 1.2, z * 0.7), 2.6)
		_bridge(Vector3(11.9, 0, z * 1.25), Vector3(15.6, 2.4, z * 0.7), 2.6)
	jump_pad(Vector3(-21.4, 1.2, 0), Vector3(-7, 0, 4), 5.0, JADE)
	jump_pad(Vector3(21.4, 2.4, 0), Vector3(7, 0, 4), 4.0, JADE)


func _bridge(a: Vector3, b: Vector3, wide: float) -> void:
	var red := mat("Wood095", RED, 1.4, {"roughness": 0.45})
	var plank := mat("Planks040", Color("b0805e"), 1.4)
	ramp(a, b, wide, plank, 0.22)
	var d := (b - a)
	var side := d.cross(Vector3.UP).normalized() * wide * 0.5
	for s: float in [-1.0, 1.0]:
		var p := a + side * s
		var q := b + side * s
		bar(p + Vector3.UP * 0.95, q + Vector3.UP * 0.95, 0.07, red)
		bar(p + Vector3.UP * 0.5, q + Vector3.UP * 0.5, 0.045, red)
		bar(p - Vector3.UP * 0.12, q - Vector3.UP * 0.12, 0.12, red)
		for i in 4:
			var o := p.lerp(q, i / 3.0)
			box(o - Vector3.UP * 0.1, Vector3(0.16, 1.2, 0.16), red, 0, Vector3.ZERO, false)
			if i % 3 == 0:
				lathe([Vector2(0.02, 0), Vector2(0.11, 0.02), Vector2(0.12, 0.12), Vector2(0.02, 0.26)], o + Vector3.UP * 1.1, paint(Color("d8a24a"), 0.25, 1.0), false, 14)


func _gate(at_: Vector3, yaw: float, s: float) -> void:
	# A plain two-post gate with a curved top beam.
	var red := mat("Wood095", RED, 1.6, {"roughness": 0.42})
	var black := paint(Color("1c181e"), 0.35)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for x: float in [-1.0, 1.0]:
		cyl(at_ + b * Vector3(x * 2.3 * s, 0, 0), 0.24 * s, 4.7 * s, red, 0.2 * s, true, 18)
		cyl(at_ + b * Vector3(x * 2.3 * s, 0, 0), 0.32 * s, 0.5 * s, black, 0.3 * s, false, 18)
	box(at_ + Vector3.UP * 3.7 * s, Vector3(5.4 * s, 0.32 * s, 0.22 * s), red, yaw, Vector3.ZERO, false)
	var top: Array[Vector2] = []
	var under: Array[Vector2] = []
	for i in 13:
		var x := -1.0 + i / 6.0
		var y := pow(absf(x), 2.4) * 0.5
		top.append(Vector2(x * 3.4 * s, (4.95 + y) * s))
		under.append(Vector2(x * 3.2 * s, (4.55 + y * 0.9) * s))
	under.reverse()
	extrude(top + under, 0.5 * s, at_, red, yaw, false)
	var cap: Array[Vector2] = []
	for p in top:
		cap.append(p + Vector2(0, 0.22 * s))
	var low := top.duplicate()
	low.reverse()
	extrude(cap + low, 0.72 * s, at_, black, yaw, false)
	# Rope with paper streamers
	for i in 7:
		var x := (-0.75 + i * 0.25) * 2.2 * s
		box(at_ + b * Vector3(x, (3.05 - 0.25 * (1.0 - pow(x / (2.2 * s), 2))) * s, 0), Vector3(0.14, 0.5, 0.02) * s, paint(Color("f6efe2"), 0.9), yaw, Vector3(0, 0, 8.0 * (i % 2)), false, 0.005)
		if i < 6:
			var x2 := x + 0.55 * s
			bar(at_ + b * Vector3(x, (3.55 - 0.25 * (1.0 - pow(x / (2.2 * s), 2))) * s, 0), at_ + b * Vector3(x2, (3.55 - 0.25 * (1.0 - pow(x2 / (2.2 * s), 2))) * s, 0), 0.07 * s, mat("Fabric087", Color("d8c08a"), 0.5))


func _roof(at_: Vector3, wide: float, deep: float, tall: float, m: Material) -> void:
	# Sweeping eaves: a curved outline pushed along x.
	var o: Array[Vector2] = []
	var u: Array[Vector2] = []
	for i in 21:
		var z := -1.0 + i / 10.0
		var y := tall * pow(1.0 - absf(z), 1.7)
		o.append(Vector2(z * deep * 0.5, y))
		u.append(Vector2(z * deep * 0.5, y - 0.28))
	u.reverse()
	extrude(o + u, wide, at_, m, 90)
	bar(at_ + Vector3(-wide * 0.5 - 0.2, tall, 0), at_ + Vector3(wide * 0.5 + 0.2, tall, 0), 0.24, paint(Color("2a2a34"), 0.4))
	for x: float in [-1.0, 1.0]:
		for i in 10:
			var z0 := -1.0 + i / 5.0
			var z1 := z0 + 0.2
			bar(at_ + Vector3(x * wide * 0.5, tall * pow(1.0 - minf(absf(z0), 1.0), 1.7) - 0.1, z0 * deep * 0.5), at_ + Vector3(x * wide * 0.5, tall * pow(1.0 - minf(absf(z1), 1.0), 1.7) - 0.1, z1 * deep * 0.5), 0.13, mat("Wood095", RED, 1.4))


func _hall() -> void:
	# North: the hall. Its front terrace is roofed by a deck you can stand on, reached from both sides.
	var red := mat("Wood095", RED, 1.6, {"roughness": 0.42})
	var wood := mat("WoodFloor064", Color("a87a58"), 2.0, {"roughness": 0.5})
	var paper := glow(Color("ffc987"), 0.85)
	var tiles := mat("RoofingTiles013A", Color("4a5a6e"), 1.8)
	box(Vector3(0, 0, -11.6), Vector3(11, UP - 0.3, 2.6), paint(Color("e8dccb"), 0.9))
	floor_at(Vector3(0, UP, -9.6), Vector3(13.6, 0.35, 6.6), wood)
	box(Vector3(0, UP - 0.62, -6.4), Vector3(13.8, 0.6, 0.26), red, 0, Vector3.ZERO, false)
	for x: float in [-6.5, -2.4, 2.4, 6.5]:
		cyl(Vector3(x, 0, -6.6), 0.22, UP - 0.3, red, -1, true, 16)
		cyl(Vector3(x, 0, -6.6), 0.34, 0.28, mat("Concrete047A", Color("b8aca4"), 1.0), 0.3, false, 16)
	for i in 4:
		window(Vector3(-3.9 + i * 2.6, 0.5, -10.25), Vector2(2.3, 2.8), 0, red, paper, Vector2i(4, 5))
	for x: float in [-4.4, 0.0, 4.4]:
		_lantern(Vector3(x, UP - 0.7, -7.6), 0.34, GOLD, 2.6)
	# The upper shrine and its roof stand on the deck's back edge
	box(Vector3(0, UP, -12.2), Vector3(7.0, 2.6, 1.2), paint(Color("e8dccb"), 0.9))
	for i in 3:
		window(Vector3(-2.0 + i * 2.0, UP + 0.3, -11.55), Vector2(1.6, 1.8), 0, red, paper, Vector2i(3, 4))
	_roof(Vector3(0, UP + 2.5, -12.4), 10.5, 5.6, 2.5, tiles)
	lamp(Vector3(0, UP + 2.2, -10.4), GOLD, 2.6, 8.0)
	rail(Vector3(-2.0, UP, -6.5), Vector3(2.0, UP, -6.5), red, 0.9, 0.7)
	for s: float in [-1.0, 1.0]:
		stairs(Vector3(s * 11.3, 0, -5.2), Vector3(s * 6.6, UP, -9.0), 2.8, wood)
		loose("keg", Vector3(s * 6.0, UP, -11.9))


func _lantern(at_: Vector3, r: float, c: Color, energy: float) -> void:
	bar(at_, at_ + Vector3.UP * 0.4, 0.015, paint(Color("1c181e")))
	lathe([Vector2(r * 0.5, -r * 2.2), Vector2(r * 0.9, -r * 1.8), Vector2(r, -r * 1.1), Vector2(r * 0.9, -r * 0.4), Vector2(r * 0.5, 0)], at_, glow(c, 1.5), false, 20)
	for y: float in [0.0, -r * 2.3]:
		cyl(at_ + Vector3.UP * (y - 0.02), r * 0.55, 0.07, paint(Color("1c181e"), 0.4), -1, false, 16)
	if energy > 0.0:
		lamp(at_ - Vector3.UP * r * 2.8, c, energy, 7.5)


func _belfry() -> void:
	# The great bell hangs in the middle of the court on four leaning posts, high enough to fight under.
	var red := mat("Wood095", RED, 1.6, {"roughness": 0.42})
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			bar(Vector3(x * 2.5, 0, z * 2.5), Vector3(x * 1.7, 7.2, z * 1.7), 0.2, red, true)
			cyl(Vector3(x * 2.5, 0, z * 2.5), 0.4, 0.3, mat("Concrete047A", Color("b8aca4"), 1.0), 0.32, false, 16)
	for s: float in [-1.0, 1.0]:
		box(Vector3(0, 7.0, s * 1.7), Vector3(4.6, 0.3, 0.26), red, 0, Vector3.ZERO, false)
		box(Vector3(s * 1.7, 7.0, 0), Vector3(0.26, 0.3, 4.6), red, 0, Vector3.ZERO, false)
	box(Vector3(0, 7.2, 0), Vector3(4.6, 0.3, 0.3), red, 0, Vector3.ZERO, false)
	_roof(Vector3(0, 7.4, 0), 6.6, 6.4, 2.0, mat("RoofingTiles013A", Color("4a5a6e"), 1.8))
	_bell = lathe([Vector2(1.12, -2.3), Vector2(1.2, -2.2), Vector2(1.05, -1.5), Vector2(0.95, -0.7), Vector2(0.7, -0.15), Vector2(0.02, 0.0)], Vector3(0, 7.0, 0), mat("Metal063", Color("6f8a6a"), 1.4), false, 40)
	for y: float in [-1.9, -1.1, -0.6]:
		var t := TorusMesh.new()
		t.outer_radius = 1.17 + (y + 1.0) * 0.12 * -1.0
		t.inner_radius = t.outer_radius - 0.12
		var m := MeshInstance3D.new()
		m.mesh = t
		m.material_override = paint(Color("c8a050"), 0.3, 1.0)
		_bell.add_child(m)
		m.position.y = y
	lamp(Vector3(0, 3.8, 0), GOLD, 2.6, 9.0)


func _garden() -> void:
	# Cherry trees stand on outcrops of their own, past the edge
	for p: Array in [[Vector3(-24.6, 0.6, -5.4), 8.0], [Vector3(-15.0, -0.6, -11.4), 9.0], [Vector3(14.6, -0.8, 12.6), 8.4]]:
		crag(p[0], 2.6, 6.0, ground("Rock063", Color("a08a88"), 4.0, {"dirt": 0.5}), 14)
		tree(p[0] - Vector3.UP * 0.2, p[1], Color("e0708e"), Color("ffc2d0"), "round", Color("4a3638"))
	_gate(Vector3(0, 0, 12.0), 0, 1.0)
	_gate(Vector3(18.9, 2.4, -3.4), 0, 0.85)
	# Stone lanterns in pairs
	var stone := ground("Concrete047A", Color("b8b0a6"), 1.4, {"dirt": 0.8, "stain": Color("5f7048")})
	for p: Vector3 in [Vector3(-3.4, 0, 12.2), Vector3(3.4, 0, 12.2), Vector3(-9.4, 0, 9.2), Vector3(12.4, 0, -4.6), Vector3(-12.4, 0, 2.2), Vector3(-17.4, 1.2, 4.3), Vector3(21.6, 2.4, 3.2), Vector3(16.2, 2.4, -0.2) + Vector3(5.6, 0, -3.0)]:
		lathe([Vector2(0.02, 0), Vector2(0.42, 0), Vector2(0.42, 0.2), Vector2(0.17, 0.32), Vector2(0.15, 1.0), Vector2(0.4, 1.12), Vector2(0.4, 1.22), Vector2(0.02, 1.22)], p, stone, true, 6)
		cyl(p + Vector3.UP * 1.22, 0.24, 0.38, glow(GOLD, 2.0), -1, false, 6)
		lathe([Vector2(0.62, 1.58), Vector2(0.6, 1.66), Vector2(0.2, 1.92), Vector2(0.1, 2.0), Vector2(0.12, 2.12), Vector2(0.02, 2.22)], p, stone, false, 6)
	for p: Vector3 in [Vector3(-9.0, 1.6, 9.0), Vector3(12.0, 1.6, -4.2), Vector3(21.2, 4.0, 2.8), Vector3(-17.4, 2.8, 3.8), Vector3(0, 1.6, 11.6)]:
		lamp(p, GOLD, 1.8, 6.5)
	lights_on_string(Vector3(-2.3, 4.6, 12), Vector3(-10.6, 4.4, -6.6), 0.5, [GOLD, ROSE], 0)
	lights_on_string(Vector3(2.3, 4.6, 12), Vector3(10.2, 4.4, 8.0), 0.4, [GOLD, ROSE], 0)
	grass(Vector3(-18.9, 1.2, 0), Vector2(11, 11), 1500, Color("5f8a45"), Color("b8c86a"), 0.22, func(p: Vector3) -> bool: return Vector2(p.x + 18.9, p.z).length() < 5.4)
	var g := ground("Rock063", Color("a89c98"), 1.8)
	rock(Vector3(-19.4, 1.4, 2.4), Vector3(1.6, 1.4, 1.3), g, 20)
	for p: Vector3 in [Vector3(-7.6, 0, 9.8), Vector3(12.8, 0, 2.4), Vector3(-16.4, 1.2, -3.8), Vector3(18.9, 2.4, 4.2)]:
		loose("keg", p)
	for p: Vector3 in [Vector3(-12.6, 0, -1.4), Vector3(7.4, 0, 10.0), Vector3(-7.6, 0, -5.4), Vector3(7.8, 0, -5.4), Vector3(21.8, 2.4, -2.6)]:
		loose("crate", p, rng.randf() * 60)


func _beyond() -> void:
	# A sea of cloud, other islands with lights on them, peaks.
	var cliff := ground("Rock063", Color("b08a96"), 7.0)
	for i in 9:
		var a := i * TAU / 9.0 + 0.35
		var r := rng.randf_range(44, 84)
		var s := rng.randf_range(4, 9)
		var p := Vector3(cos(a) * r, rng.randf_range(-8, 12), sin(a) * r)
		cyl(p, s, 0.8, ground("Grass005", Color("83a05e"), 4.0), -1, false, 20)
		crag(p, s, s * 1.8, cliff, 16)
		tree(p + Vector3(s * 0.3, 0.7, 0), s * 1.4, Color("e0708e"), Color("ffc2d0"), "round")
		_gate(p + Vector3(-s * 0.3, 0.8, 0), rad_to_deg(-a) + 90, 0.8)
		ball(p + Vector3(-s * 0.3, 2.4, 0.4), 0.3, glow(GOLD, 3.0))
	weather("steam", Vector3(0, -15, 0), Vector3(150, 5, 150), 90, Color(1, 0.86, 0.86, 0.3)).process_material.set("scale_min", 9.0)
	(get_child(-1) as GPUParticles3D).process_material.set("scale_max", 14.0)
	cloud_sea(-20, [Color("8f78b8"), Color("ffdcd4"), Color("ffc9a8")], Vector2(0.75, -0.65))
	mountains(120, 34, -22, Color("a07aa8"), 6)
	mountains(165, 60, -22, Color("d09ab0"), 13)


func start() -> void:
	for i in RINGS:
		var t := TorusMesh.new()
		t.inner_radius = 0.93
		t.outer_radius = 1.0
		t.rings = 96
		t.ring_segments = 8
		var n := MeshInstance3D.new()
		n.mesh = t
		n.material_override = glow(Color("ffb050") if i % 2 == 0 else JADE, 3.0)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)
		_rings.append(n)


## Every 22 s: a soft toll at 12, then three rings from 14, one every 1.1 s. They only reach people standing low.
func tick(_dt: float) -> void:
	if not Game.rules.hazards:
		return
	var t := fmod(time, EVERY)
	if now_is("warn", EVERY, 12.0):
		_hit.clear()
		arena.announced.emit("THE BELL TOLLS!", GOLD)
		Sfx.at("bell", Vector3(0, 6, 0), 4.0, 0.55)
	_bell.rotation.x = sin((t - 12.0) * 4.0) * 0.16 * exp(-maxf(t - 12.0, 0.0) * 0.35) if t > 12.0 else 0.0
	for i in RINGS:
		var go := t - 14.0 - i * 1.1
		var r := go * PACE
		_rings[i].visible = go > 0.0 and r < 14.2
		if now_is("ring%d" % i, EVERY, 14.0 + i * 1.1):
			Sfx.at("bell", Vector3(0, 5, 0), 2.0, 0.8 + i * 0.1)
			arena.fx.ring(Vector3(0, 0.2, 0), 4.0, GOLD)
		if not _rings[i].visible:
			continue
		_rings[i].scale = Vector3(r, minf(r, 5.0), r)
		_rings[i].position.y = 0.38
		if not arena.host():
			continue
		for f in arena.fighters:
			var flat := Vector2(f.global_position.x, f.global_position.z)
			if f.alive() and not _hit.has([i, f.seat]) and f.global_position.y < 0.62 and f.global_position.y > -0.5 and absf(flat.length() - r) < 0.45:
				_hit[[i, f.seat]] = true
				arena.map_hit(f, 7.0, Vector3(flat.x, 0, flat.y).normalized() * 9.0 + Vector3.UP * 8.0, "DONG")
