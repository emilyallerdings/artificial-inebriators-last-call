extends MapKit
## A funfair on stilts over the sea, at sunset, the last night of the season. A long deck with a carousel, a tea-room with a
## roof you can fight on, a ticket hall, a lower landing stage. Edges all round. Gimmick: the coaster train crosses the deck.

const SUN := Color("ff9550")
const CORAL := Color("ff6a5a")
const SEA := Color("34c9c0")
const GOLD := Color("ffc46a")
const UP := 4.6
const EVERY := 25.0
const SPEED := 21.0

var _track := Curve3D.new()
var _cars: Array[Node3D] = []
var _marks: Array[MeshInstance3D] = []
var _wheel: Node3D
var _horses: Array[Node3D] = []
var _turn: Node3D
var _lamps: Array[MeshInstance3D] = []
var _hit := {}


func build() -> void:
	title = "Last Ride Pier"
	info = "The funfair closes tonight. Listen for the coaster, and mind the sea."
	size = 23.0
	kill_y = -9.0
	orbit = Vector3(12, 9, 22)
	middle = Vector3(0.8, 1.2, -0.4)
	spawns = [Vector3(-10.6, 4.7, -9), Vector3(10.8, 4.7, 8.9), Vector3(19.3, 0.1, -9.6), Vector3(-19.2, 4.7, -8.8), Vector3(6.9, 0.1, -5.9), Vector3(-10.9, 0.1, 1.7), Vector3(-4.3, 0.1, 9.5),
		Vector3(2.6, 0.5, 3.1), Vector3(-11.2, -2.3, 16.4), Vector3(17.5, 0.1, 5.2), Vector3(8, 0.1, 10.8), Vector3(-19.5, 0.1, 2.1)]
	looks = [-135, 45, 120, -120, 150, -75, -30, 15, -30, 75, 30, -90]
	drink_spots = [Vector3(0, 0.5, 0), Vector3(-11, UP, -9.5), Vector3(13, UP, 9.5)]
	king_spots = [Vector3(0, 0.5, 0), Vector3(-11, UP, -9.5), Vector3(13, UP, 9.5), Vector3(-14, 0, 5)]
	# West loop, down over the deck south of the carousel, up to the east loop, back behind the scenery.
	for p: Array in [[Vector3(-34, 12, -6), Vector3(-2, 5, 8)], [Vector3(-29, 7, 5.6), Vector3(5, -4.5, 0)], [Vector3(-19, 0.35, 6.4), Vector3(4, 0, 0)],
			[Vector3(0, 0.35, 6.4), Vector3(8, 0, 0)], [Vector3(12, 0.35, 2.0), Vector3(3, 0, -3)], [Vector3(19, 0.35, -1.4), Vector3(4, 0, 0)],
			[Vector3(30, 8, -2), Vector3(5, 5, 0)], [Vector3(38, 13, -14), Vector3(0, 2, -8)]]:
		_track.add_point(p[0], -p[1], p[1])
	_light()
	_deck()
	_tea_room()
	_ticket_hall()
	_carousel()
	_rails()
	_beyond()
	pack()
	pack(_wheel)
	pack(_turn)


func _light() -> void:
	heavens(Color("1c2a63"), Color("b4567e"), Color("ff9d62"), {"moon_dir": Vector3(-0.55, 0.1, -0.85), "moon_color": Color("ffcf8a"), "moon_size": 0.085, "moon_glow": 1.1, "stars": 0.35,
		"clouds": 0.8, "cloud_color": Color("c4607a"), "cloud_speed": 0.005}, {"volumetric_fog_density": 0.006, "volumetric_fog_albedo": Color("ffc0a0")})
	ambient(Color("8290d8"), 1.0)
	sun(-13, -147, Color("ffbe94"), 2.0, 0.0)
	bounce(Vector3(0, 6, 0), Vector3(56, 26, 46))
	dust(Vector3(0, 3, 0), Vector3(42, 7, 26), Color(1, 0.8, 0.55, 0.5), 150)


func _deck() -> void:
	var planks := ground("Planks040", Color("a8a4a6"), 2.6, {"damp": 0.4, "dirt": 0.6, "wet": 0.24, "stain": Color("5a5460")})
	var beam := mat("Wood095", Color("6a4c40"), 1.8)
	var post := mat("Wood095", Color("4a3834"), 1.6)
	var white := paint(Color("efe4d2"), 0.5)
	floor_at(Vector3(0, 0, 0), Vector3(42, 0.5, 25), planks)
	for z: float in [-12.5, 12.5]:
		box(Vector3(0, -0.62, z), Vector3(42.4, 0.6, 0.3), beam, 0, Vector3.ZERO, false)
	for x: float in [-21.0, 21.0]:
		box(Vector3(x, -0.62, 0), Vector3(0.3, 0.6, 25.3), beam, 0, Vector3.ZERO, false)
	var legs := []
	for i in 8:
		for z: float in [-11.0, -3.5, 3.5, 11.0]:
			legs.append(at(Vector3(-19.6 + i * 5.6, -5.4, z)))
	var c := CylinderMesh.new()
	c.top_radius = 0.28
	c.bottom_radius = 0.34
	c.height = 9.8
	c.radial_segments = 12
	many(c, post, legs)
	for i in 7:
		for z: float in [-11.0, 11.0]:
			bar(Vector3(-19.6 + i * 5.6, -4.6, z), Vector3(-14.0 + i * 5.6, -0.8, z), 0.09, post)
	# Rails with wide gaps: people do fly through them
	for r: Array in [[Vector3(-20.7, 0, 12.2), Vector3(-13, 0, 12.2)], [Vector3(-4, 0, 12.2), Vector3(3, 0, 12.2)], [Vector3(-3, 0, -12.2), Vector3(4.5, 0, -12.2)], [Vector3(13, 0, -12.2), Vector3(20.7, 0, -12.2)],
			[Vector3(-20.7, 0, -12.2), Vector3(-20.7, 0, -4)], [Vector3(20.7, 0, 4), Vector3(20.7, 0, 12.2)]]:
		rail(r[0], r[1], white, 1.05, 1.3)
	# The landing stage, lower down in the south-west, with a way up at both ends
	floor_at(Vector3(-8.5, -2.4, 16.0), Vector3(13, 0.4, 5.6), planks)
	for x: float in [-14.4, -8.5, -2.6]:
		cyl(Vector3(x, -10, 18.4), 0.24, 8.4, post, -1, true, 10)
	stairs(Vector3(-13.2, -2.4, 17.4), Vector3(-13.2, 0, 12.4), 2.4, beam)
	stairs(Vector3(-3.6, -2.4, 17.4), Vector3(-3.6, 0, 12.4), 2.4, beam)
	jump_pad(Vector3(-8.5, -2.4, 16.6), Vector3(-8.5, 0.0, 9.5), 3.0, SEA)
	# Lamps along the edge
	for p: Array in [[Vector3(-20.2, 0, 0), 90.0], [Vector3(20.2, 0, -8.6), -90.0], [Vector3(-1, 0, 11.9), 180.0], [Vector3(5.6, 0, -11.9), 0.0]]:
		street_lamp(p[0], p[1], 5.0, GOLD, 3.2, 11.0)
	lights_on_string(Vector3(-20.2, 5.2, 0), Vector3(-6, 6.4, -6.6), 0.8, [GOLD, CORAL, SEA], 8, 1.6, 7.0)
	lights_on_string(Vector3(8, 6.6, 7), Vector3(20.2, 5.2, -8.6), 1.0, [GOLD, CORAL, SEA], 8, 1.6, 7.0)
	lights_on_string(Vector3(-1, 5.2, 11.9), Vector3(8, 6.6, 7), 0.6, [GOLD, CORAL, SEA], 6, 1.4, 6.0)


func _panels(at_: Vector3, s: Vector3, color: Color) -> void:
	# A solid block faced with upright boards and white corner posts.
	box(at_, s, paint(color.darkened(0.2), 0.8), 0, Vector3.ZERO, true, 0.02)
	var white := paint(Color("efe4d2"), 0.5)
	var m := mat("Planks040", color.lightened(0.12), 1.4, {"roughness": 0.75})
	for face in 2:
		var long := s.x if face == 0 else s.z
		var deep := s.z if face == 0 else s.x
		var n := int(long / 0.5)
		var list := []
		for i in n:
			for sg: float in [-1.0, 1.0]:
				var off := Vector3((i + 0.5) * long / n - long * 0.5, s.y * 0.5, sg * (deep * 0.5 + 0.02))
				list.append(at(at_ + (off if face == 0 else Vector3(off.z, off.y, off.x)), 0.0 if face == 0 else 90.0))
		many(bevel_box(Vector3(long / n - 0.03, s.y, 0.07), 0.015), m, list)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			box(at_ + Vector3(x * s.x * 0.5, 0, z * s.z * 0.5), Vector3(0.26, s.y, 0.26), white, 0, Vector3.ZERO, false)
	box(at_, Vector3(s.x + 0.2, 0.3, s.z + 0.2), white, 0, Vector3.ZERO, false)


func _scallops(from: Vector3, to: Vector3, a: Color, b: Color) -> void:
	var d := to - from
	var n := int(d.length() / 0.7)
	var o := [Vector2(-0.34, 0), Vector2(0.34, 0)]
	for i in 9:
		var g := -PI * i / 8.0
		o.append(Vector2(cos(g) * 0.34, -0.25 + sin(g) * 0.3))
	var mesh := extrusion(PackedVector2Array(o), 0.05)
	var lists := [[], []]
	for i in n:
		lists[i % 2].append(at(from + d * (i + 0.5) / n, rad_to_deg(atan2(-d.z, d.x))))
	many(mesh, paint(a, 0.75), lists[0])
	many(mesh, paint(b, 0.75), lists[1])


func _tea_room() -> void:
	# North-west: a block to slam into, a veranda round it, and its flat roof.
	var white := paint(Color("efe4d2"), 0.5)
	var roof := ground("Planks040", Color("9fb0b4"), 2.4, {"dirt": 0.5, "damp": 0.3})
	_panels(Vector3(-11, 0, -10.2), Vector3(11, UP - 0.3, 3.8), Color("3f8f92"))
	floor_at(Vector3(-11, UP, -9.4), Vector3(13.4, 0.3, 6.2), roof)
	box(Vector3(-11, UP - 0.34, -6.3), Vector3(13.6, 0.36, 0.2), white, 0, Vector3.ZERO, false)
	_scallops(Vector3(-17.7, UP - 0.32, -6.18), Vector3(-4.3, UP - 0.32, -6.18), CORAL, Color("f4e6cc"))
	for x: float in [-17.4, -13.1, -8.9, -4.6]:
		cyl(Vector3(x, 0, -6.6), 0.11, UP - 0.3, white, -1, true, 12)
	for x: float in [-14.4, -7.6]:
		window(Vector3(x, 1.1, -8.24), Vector2(2.2, 1.9), 0, white, glow(Color("ffc27a"), 1.1), Vector2i(4, 2))
		lamp(Vector3(x, 2.8, -7.2), GOLD, 2.4, 7.0)
	box(Vector3(-11, 0, -8.26), Vector3(1.5, 2.7, 0.12), paint(CORAL.darkened(0.25), 0.4), 0, Vector3.ZERO, false)
	sign_text("TEA & REGRET", Vector3(-11, 3.45, -8.1), 0, GOLD, 0.0052, 1.6)
	rail(Vector3(-17.5, UP, -12.3), Vector3(-9, UP, -12.3), white, 0.95, 1.0)
	stairs(Vector3(-19.2, 0, 1.6), Vector3(-19.2, UP, -7.0), 2.6, white)
	slab(Vector3(-18.9, UP, -8.8), Vector3(3.2, 0.3, 3.8), roof)
	jump_pad(Vector3(-3.0, 0, -8.6), Vector3(-7.5, UP, -9.6), 2.0, CORAL)


func _ticket_hall() -> void:
	# South-east: a round-ended hall with a stepped roof and the lighthouse lamp on it.
	var white := paint(Color("efe4d2"), 0.5)
	var roof := ground("Planks040", Color("9fb0b4"), 2.4, {"dirt": 0.5, "damp": 0.3})
	_panels(Vector3(13.4, 0, 10.0), Vector3(7.4, UP - 0.3, 4.0), Color("c9695c"))
	floor_at(Vector3(13.4, UP, 9.6), Vector3(9.8, 0.3, 5.8), roof)
	box(Vector3(13.4, UP - 0.34, 6.7), Vector3(10, 0.36, 0.2), white, 0, Vector3.ZERO, false)
	_scallops(Vector3(8.5, UP - 0.32, 6.58), Vector3(18.3, UP - 0.32, 6.58), SEA, Color("f4e6cc"))
	for x: float in [8.9, 17.9]:
		cyl(Vector3(x, 0, 7.0), 0.11, UP - 0.3, white, -1, true, 12)
	for x: float in [11.4, 15.4]:
		window(Vector3(x, 1.1, 7.94), Vector2(1.7, 1.5), 180, white, glow(Color("ffc27a"), 1.1), Vector2i(3, 1))
	sign_text("NO REFUNDS", Vector3(13.4, 3.3, 7.8), 180, GOLD, 0.0052, 1.6)
	lamp(Vector3(13.4, 2.8, 6.4), GOLD, 2.6, 8.0)
	rail(Vector3(9, UP, 12.3), Vector3(18, UP, 12.3), white, 0.95, 1.0)
	ramp(Vector3(1.6, 0, 10.4), Vector3(8.55, UP, 10.4), 2.8, mat("Planks040", Color("c09a78"), 1.6), 0.25)
	for x: float in [4.4, 6.8]:
		for z: float in [9.3, 11.5]:
			cyl(Vector3(x, 0, z), 0.09, (x - 1.6) / 6.95 * UP - 0.2, white, -1, true, 8)
	jump_pad(Vector3(19.4, 0, 3.0), Vector3(16, UP, 9.0), 2.0, SEA)


func _carousel() -> void:
	# The middle: a low turning floor under a striped crown.
	var white := paint(Color("efe4d2"), 0.4)
	var brass := paint(Color("d8a24a"), 0.25, 1.0)
	cyl(Vector3.ZERO, 4.7, 0.18, white, 4.6, true, 64)
	cyl(Vector3(0, 0.18, 0), 4.3, 0.24, ground("WoodFloor064", Color("c98a5c"), 2.0, {"damp": 0.4}), 4.25, true, 64)
	cyl(Vector3(0, 0.4, 0), 0.75, 4.9, mat("Metal049A", Color("d8a860"), 1.0), 0.6, true, 24)
	for i in 8:
		var a := i * TAU / 8.0
		box(Vector3(cos(a) * 0.74, 1.2, sin(a) * 0.74), Vector3(0.4, 1.6, 0.06), paint(Color("a8d8d8"), 0.04, 1.0), 90.0 - rad_to_deg(a), Vector3.ZERO, false)
	_turn = Node3D.new()
	add_child(_turn)
	var here := get_child_count()
	for i in 16:
		var a0 := i * TAU / 16.0
		var a1 := (i + 1) * TAU / 16.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Vector3 in [Vector3(0, 7.4, 0), Vector3(cos(a0) * 4.9, 5.4, sin(a0) * 4.9), Vector3(cos(a1) * 4.9, 5.4, sin(a1) * 4.9)]:
			st.add_vertex(v)
		st.generate_normals()
		var c := paint(CORAL if i % 2 else Color("f4e6cc"), 0.7).duplicate() as StandardMaterial3D
		c.cull_mode = BaseMaterial3D.CULL_DISABLED
		_place(st.commit(), Vector3.ZERO, Vector3.ZERO, c, null)
		var mid := (a0 + a1) * 0.5
		box(Vector3(cos(mid) * 4.85, 4.95, sin(mid) * 4.85), Vector3(1.95, 0.5, 0.1), brass if i % 2 else white, 90.0 - rad_to_deg(mid), Vector3.ZERO, false)
		ball(Vector3(cos(a0) * 4.95, 5.0, sin(a0) * 4.95), 0.11, glow(GOLD, 2.6))
	for i in 6:
		var a := i * TAU / 6.0
		var p := Vector3(cos(a), 0, sin(a)) * 3.2
		bar(p + Vector3.UP * 0.4, p + Vector3.UP * 5.3, 0.04, brass)
	ball(Vector3(0, 7.5, 0), 0.25, brass)
	for n in get_children().slice(here):
		n.reparent(_turn, false)
	# Mounts are fish, not horses: this is the seaside.
	for i in 6:
		var h := Node3D.new()
		_turn.add_child(h)
		var from := get_child_count()
		var c: Color = [SEA, CORAL, GOLD][i % 3]
		var o := [Vector2(-0.8, 0.05), Vector2(-0.3, -0.3), Vector2(0.35, -0.28), Vector2(0.8, 0.02), Vector2(0.4, 0.32), Vector2(-0.25, 0.34), Vector2(-0.6, 0.12), Vector2(-1.1, 0.42), Vector2(-0.95, 0.05), Vector2(-1.1, -0.32)]
		extrude(o, 0.34, Vector3.ZERO, paint(c, 0.3), 0, false)
		ball(Vector3(0.5, 0.08, 0.18), 0.05, paint(Color("101010"), 0.1))
		ball(Vector3(0.5, 0.08, -0.18), 0.05, paint(Color("101010"), 0.1))
		box(Vector3(0, 0.3, 0), Vector3(0.5, 0.1, 0.42), paint(Color("6a2430"), 0.5), 0, Vector3.ZERO, false)
		for n in get_children().slice(from):
			n.reparent(h, false)
		var a := i * TAU / 6.0
		h.position = Vector3(cos(a), 0, sin(a)) * 3.2
		h.rotation.y = -a - PI * 0.5
		_horses.append(h)
	lamp(Vector3(0, 4.2, 2.4), GOLD, 3.0, 8.0)
	lamp(Vector3(0, 4.2, -2.4), GOLD, 3.0, 8.0)


func _rails() -> void:
	# Two rails and sleepers along the whole curve; trestles where it leaves the pier.
	var red := paint(Color("d8483e"), 0.35, 0.3)
	var long := _track.get_baked_length()
	var ties := []
	var last := [Vector3.ZERO, Vector3.ZERO]
	var s := 0.0
	while s < long:
		var x := _track.sample_baked_with_rotation(s)
		var on_deck := absf(x.origin.x) < 20.6
		for k in 2:
			var p := x.origin + x.basis.x * (0.55 if k else -0.55) - Vector3.UP * (0.31 if on_deck else 0.2)
			if s > 0.0:
				bar(last[k], p, 0.055, red)
			last[k] = p
		s += 0.8
	s = 0.0
	while s < long:
		var x := _track.sample_baked_with_rotation(s)
		ties.append(Transform3D(x.basis, x.origin - Vector3.UP * 0.34))
		if absf(x.origin.x) > 21.5 and int(s / 0.7) % 7 == 0:
			for sg: float in [-1.0, 1.0]:
				bar(x.origin + x.basis.x * sg * 0.5 - Vector3.UP * 0.4, Vector3(x.origin.x, -9, x.origin.z) + x.basis.x * sg * 1.8, 0.13, paint(Color("efe4d2"), 0.5))
		s += 0.7
	many(bevel_box(Vector3(1.5, 0.05, 0.2), 0.01), mat("Wood095", Color("4a3834"), 1.0), ties)
	# Lamps beside the crossing that blink before the train
	for p: Vector3 in [Vector3(-19.8, 0, 8.2), Vector3(-8.6, 0, 8.0), Vector3(6.4, 0, 8.0) - Vector3(0, 0, 3.8), Vector3(16.6, 0, 1.0)]:
		cyl(p, 0.07, 1.9, paint(Color("efe4d2"), 0.5), -1, true, 10)
		cyl(p, 0.16, 0.25, paint(Color("22242a"), 0.5), -1, false, 12)
		_lamps.append((ball(p + Vector3.UP * 2.0, 0.17, glow(Color("ff3020"), 6.0)).get_child(0)) as MeshInstance3D)


func _things() -> void:
	for p: Vector3 in [Vector3(-19.6, 0, 10.8), Vector3(19.6, 0, 10.8), Vector3(8.6, 0, -11.2), Vector3(-5.2, UP, -11.4), Vector3(17.4, UP, 11.4), Vector3(-10.6, -2.4, 14.2)]:
		loose("keg", p)
	for p: Vector3 in [Vector3(-14.8, 0, 10.8), Vector3(12, 0, -11), Vector3(20, 0, -3.8), Vector3(-16.6, UP, -11.2), Vector3(-6.4, -2.4, 14.4), Vector3(1.0, 0, -7.4)]:
		loose("crate", p, rng.randf() * 60)
	for x: float in [10.6, 12.4, 14.2]:
		loose("stool", Vector3(x, 0, -6.4))
	# A shooting gallery counter in the north-east: striped awning, prizes
	var white := paint(Color("efe4d2"), 0.5)
	_panels(Vector3(12.4, 0, -9.0), Vector3(7.0, 1.0, 1.2), Color("e0a83e"))
	box(Vector3(12.4, 1.0, -9.0), Vector3(7.4, 0.1, 1.6), white)
	for x: float in [8.9, 15.9]:
		for z: float in [-9.8, -8.0]:
			cyl(Vector3(x, 0, z), 0.07, 3.6, white, -1, true, 8)
	for i in 14:
		box(Vector3(9.15 + i * 0.5, 3.5, -8.9), Vector3(0.5, 0.06, 2.9), paint(CORAL if i % 2 else Color("f4e6cc"), 0.75), 0, Vector3(10, 0, 0), false, 0.01)
	_scallops(Vector3(8.9, 3.3, -7.45), Vector3(15.9, 3.3, -7.45), CORAL, Color("f4e6cc"))
	lamp(Vector3(12.4, 2.9, -8.2), GOLD, 3.0, 7.5)
	for i in 7:
		ball(Vector3(9.8 + i * 0.86, 1.32, -9.2), 0.22, paint([SEA, CORAL, GOLD, Color("8a6ad0")][i % 4], 0.6))
		ball(Vector3(9.8 + i * 0.86, 1.62, -9.2), 0.14, paint([SEA, CORAL, GOLD, Color("8a6ad0")][i % 4], 0.6))


func _beyond() -> void:
	_things()
	# Sea, the big wheel standing in it, the lit shore, headlands.
	var p := PlaneMesh.new()
	p.size = Vector2(420, 420)
	p.subdivide_width = 60
	p.subdivide_depth = 60
	_place(p, Vector3(0, -7.0, 0), Vector3.ZERO, shader("water", {"deep": Color("0c2440"), "shallow": Color("2a5a78"), "foam": Color("ffd0b0"), "flow": Vector2(0.2, 0.5), "speed": 0.7, "size": 0.45, "foamy": 0.25, "alpha": 0.97, "wave": 0.25}), null)
	var white := paint(Color("e8dccb"), 0.4, 0.3)
	var hub := Vector3(9, 15.5, -31)
	for sg: float in [-1.0, 1.0]:
		for x: float in [-7.5, 7.5]:
			bar(hub + Vector3(0, 0, sg * 1.8), Vector3(hub.x + x, -9, hub.z + sg * 4.0), 0.42, white)
	_wheel = Node3D.new()
	add_child(_wheel)
	_wheel.position = hub
	var from := get_child_count()
	for z: float in [-1.2, 1.2]:
		for r: float in [14.0, 11.5]:
			var t := TorusMesh.new()
			t.inner_radius = r - 0.16
			t.outer_radius = r + 0.16
			t.rings = 72
			t.ring_segments = 8
			_place(t, Vector3(0, 0, z), Vector3(90, 0, 0), white, null)
	var bulbs := []
	for i in 16:
		var d := Vector3(cos(i * TAU / 16), sin(i * TAU / 16), 0)
		for z: float in [-1.2, 1.2]:
			bar(Vector3(0, 0, z), d * 14.0 + Vector3(0, 0, z), 0.07, white)
		for k in 9:
			bulbs.append(at(d * (3.0 + k * 1.35) + Vector3(0, 0, 1.35)))
	for i in 80:
		bulbs.append(at(Vector3(cos(i * TAU / 80), sin(i * TAU / 80), 0) * 14.0 + Vector3(0, 0, 1.45)))
	var s := SphereMesh.new()
	s.radius = 0.16
	s.height = 0.32
	s.radial_segments = 8
	s.rings = 4
	many(s, glow(Color("ffb050"), 2.4), bulbs, [], false)
	for n in get_children().slice(from):
		n.reparent(_wheel, false)
	for i in 16:
		var c := Node3D.new()
		c.name = "Cabin%d" % i
		_wheel.add_child(c)
		var b := MeshInstance3D.new()
		b.mesh = bevel_box(Vector3(1.9, 1.8, 1.9), 0.3)
		b.material_override = paint([CORAL, SEA, GOLD, Color("efe4d2")][i % 4], 0.35)
		c.add_child(b)
		c.position = Vector3(cos(i * TAU / 16), sin(i * TAU / 16), 0) * 14.0
		b.position.y = -1.3
	skyline(95, 125, 46, 5, 20, -9, {"wall": Color("3a2c4c"), "haze": Color("b0607a"), "energy": 1.5, "far": 190.0}, 20, 150)
	mountains(150, 24, -9, Color("6d4470"), 4)
	mountains(190, 40, -9, Color("b8637a"), 9)
	for i in 3:
		var g := mat("Rock063", Color("6a5660"), 4.0)
		rock(Vector3(-46 + i * 7, -7, 38 + i * 5), Vector3(13, 13 - i * 3, 11), g, i * 70.0, false)


func start() -> void:
	for i in 4:
		var c := Node3D.new()
		add_child(c)
		var from := get_child_count()
		var body := paint(CORAL if i else GOLD, 0.2, 0.3)
		extrude([Vector2(-1.1, 0.1), Vector2(1.1, 0.1), Vector2(1.3, 0.55), Vector2(0.95, 1.05), Vector2(-0.95, 0.8), Vector2(-1.2, 1.25), Vector2(-1.3, 0.6)], 1.4, Vector3.ZERO, body, 90, false)
		box(Vector3(0, 0.6, 0.1), Vector3(1.1, 0.35, 1.3), paint(Color("2a1a24"), 0.7), 0, Vector3.ZERO, false)
		box(Vector3(0, 0.35, 0), Vector3(1.46, 0.12, 2.3), paint(Color("f4e6cc"), 0.3), 0, Vector3.ZERO, false)
		if i == 0:
			for x: float in [-0.45, 0.45]:
				ball(Vector3(x, 0.62, -1.28), 0.15, glow(Color("fff0c8"), 5.0))
			lamp(Vector3(0, 1.0, -2.2), Color("ffe0a8"), 4.0, 9.0)
		for n in get_children().slice(from):
			n.reparent(c, false)
		c.visible = false
		_cars.append(c)
	var s := 0.0
	while s < _track.get_baked_length():
		var x := _track.sample_baked_with_rotation(s)
		if absf(x.origin.x) < 20.0 and x.origin.y < 0.6:
			var m := danger(x.origin - Vector3.UP * 0.33, Vector2(2.4, 2.6), Color("ff5a3a"))
			m.basis = x.basis
			_marks.append(m)
		s += 2.6


## Every 25 s: bell and blinking lamps at 14, the train at 15.2; it reaches the deck a good second later.
func tick(_dt: float) -> void:
	_wheel.rotation.z = time * 0.06
	for i in 16:
		(_wheel.get_node("Cabin%d" % i) as Node3D).rotation.z = -time * 0.06
	_turn.rotation.y = time * 0.35
	for i in _horses.size():
		_horses[i].position.y = 1.7 + sin(time * 1.8 + i * 2.1) * 0.35
	var t := fmod(time, EVERY)
	var on: bool = Game.rules.hazards and t > 14.0 and t < 20.0
	for l in _lamps:
		l.visible = on and fmod(t, 0.4) < 0.2
	if not Game.rules.hazards:
		return
	if now_is("warn", EVERY, 14.0):
		_hit.clear()
		arena.announced.emit("LAST RIDE!", CORAL)
		Sfx.at("bell", Vector3(-20, 3, 6), 3.0, 1.3)
	var head := (t - 15.2) * SPEED
	var long := _track.get_baked_length()
	for m in _marks:
		warn(m, clampf((t - 14.0) / 2.0, 0.0, 1.0) if t > 14.0 and _track.get_closest_offset(m.position) > head - 2.0 else 0.0)
	for i in _cars.size():
		var s := head - i * 2.8
		_cars[i].visible = t > 15.2 and s > 0.0 and s < long
		if not _cars[i].visible:
			continue
		var x := _track.sample_baked_with_rotation(s)
		_cars[i].transform = Transform3D(x.basis, x.origin - Vector3.UP * 0.2)
		if not arena.host():
			continue
		for f in arena.fighters:
			var d := x.affine_inverse() * f.global_position
			if f.alive() and not _hit.has(f.seat) and absf(d.x) < 1.25 and absf(d.z) < 1.8 and d.y < 1.6 and d.y > -2.0:
				_hit[f.seat] = true
				arena.map_hit(f, 14.0, -x.basis.z * 13.0 + x.basis.x * (7.0 if d.x >= 0.0 else -7.0) + Vector3.UP * 11.0, "ALL ABOARD")
