extends MapKit
## A duelling floor hung on chains in the throat of an old foundry. A round middle, eight outer plates, four little ledges
## higher up. Molten metal far below. Gimmick: outer plates glow, shake and drop away, a few at a time, then swing back.

const HEAT := Color("ff6a24")
const STEEL := Color("7ab0ff")
const PLATES := 8
const EVERY := 14.0
const R0 := 7.6
const R1 := 14.6
const UP := 4.7

var _plates: Array = [] ## [body, shape, middle, glow material]
var _hooks: Array[Node3D] = []


func build() -> void:
	title = "The Drop"
	info = "A floor on chains over a furnace. Red plates are about to leave."
	indoors = true
	size = 17.0
	kill_y = -13.0
	orbit = Vector3(8, 9, 17)
	middle = Vector3(0, 0.1, 0)
	spawns = [Vector3(0.6, 0.1, -1.6), Vector3(-5.9, 0.1, -1.3), Vector3(3.6, 0.1, 4.5), Vector3(-4, 0.1, 4), Vector3(6.3, 0.1, -0.9), Vector3(3.4, 4.8, -12.9), Vector3(-3.4, 4.8, 12.9),
		Vector3(-1.6, 4.8, -13.6), Vector3(1.6, 4.8, 13.6)]
	looks = [165, -105, 45, -30, 105, 180, 0, 180, 0]
	drink_spots = [Vector3(0, 0.0, 0), Vector3(0, UP, -13.4), Vector3(0, UP, 13.4)]
	king_spots = [Vector3(0, 0, 0), Vector3(0, UP, -13.4), Vector3(0, UP, 13.4)]
	_light()
	_middle()
	_make_plates()
	_ledges()
	_shaft()
	pack()


func _light() -> void:
	heavens(Color("04050a"), Color("0a0a12"), Color("1a0c0a"), {"stars": 0.0, "clouds": 0.0, "moon_glow": 0.0, "moon_size": 0.0}, {"volumetric_fog_density": 0.022, "volumetric_fog_albedo": Color("ffc0a0")})
	ambient(Color("8488b0"), 1.9)
	for i in 6:
		var b := i * TAU / 6.0
		lamp(Vector3(cos(b) * 19.5, 5.0, sin(b) * 19.5), HEAT if i % 2 else STEEL, 9.0, 15.0)
	var l := spot(Vector3(0, 17, 0), Vector3.ZERO, Color("dce6ff"), 22.0, 46.0, 26.0, true, 2.0)
	l.spot_attenuation = 0.6
	for i in 4:
		var a := i * TAU / 4.0 + 0.78
		lamp(Vector3(cos(a) * 12, -5.5, sin(a) * 12), HEAT, 9.0, 15.0)
	for s: float in [-1.0, 1.0]:
		spot(Vector3(s * 15, 11, s * 6), Vector3(0, 0, 0), HEAT if s < 0 else STEEL, 7.0, 34.0, 30.0, s < 0, 1.4)
	bounce(Vector3(0, 3, 0), Vector3(44, 24, 44))
	weather("embers", Vector3(0, -7, 0), Vector3(36, 3, 36), 260, Color(1, 0.5, 0.2, 0.9)).lifetime = 10.0


func _middle() -> void:
	var iron := ground("MetalPlates013", Color("c0c4d0"), 2.4, {"dirt": 0.7, "stain": Color("6a3a24"), "damp": 0.3})
	var rim := mat("Metal063", Color("5a5e6a"), 1.6)
	cyl(Vector3(0, -0.7, 0), 7.3, 0.7, iron, -1, true, 48)
	lathe([Vector2(5.0, -3.2), Vector2(6.4, -1.6), Vector2(7.5, -0.7), Vector2(7.5, 0.03), Vector2(7.1, 0.03)], Vector3.ZERO, rim, false, 48)
	lathe([Vector2(0.02, -5.5), Vector2(1.2, -5.0), Vector2(2.4, -3.8), Vector2(5.0, -3.2)], Vector3.ZERO, rim, false, 48)
	for r: float in [2.4, 6.4]:
		lathe([Vector2(r, 0.0), Vector2(r + 0.03, 0.02), Vector2(r + 0.13, 0.02), Vector2(r + 0.16, 0.0)], Vector3.ZERO, glow(HEAT, 1.8), false, 64)
	# A tankard worked into the floor: the house's crest
	var brass := paint(Color("c8923a"), 0.3, 1.0)
	var mug := [Vector2(-0.8, -1.0), Vector2(0.55, -1.0), Vector2(0.6, 0.6), Vector2(-0.85, 0.6)]
	var m := extrude(mug, 0.02, Vector3(0, 0.012, 0), brass, 0, false)
	m.rotation_degrees.x = -90
	for x: float in [-0.62, -0.12, 0.38]:
		cyl(Vector3(x, 0.012, -0.72), 0.36, 0.022, paint(Color("e8dcc8"), 0.5), -1, false, 24)
	var h := TorusMesh.new()
	h.inner_radius = 0.3
	h.outer_radius = 0.46
	_place(h, Vector3(0.72, 0.0, 0.2), Vector3.ZERO, brass, null).scale = Vector3(1, 0.12, 1)
	# Rivets, and four chains going up into the dark
	var rivets := []
	for i in 48:
		var a := i * TAU / 48.0
		rivets.append(at(Vector3(cos(a), 0, sin(a)) * 6.9 + Vector3.UP * 0.03))
	many(bevel_box(Vector3(0.13, 0.07, 0.13), 0.03), rim, rivets, [], false)
	for i in 4:
		var a := i * TAU / 4.0 + 0.785
		var d := Vector3(cos(a), 0, sin(a))
		_chain(d * 7.1, d * 9.0 + Vector3.UP * 26, 0.2)
		cyl(d * 7.1 - Vector3.UP * 0.1, 0.4, 0.5, rim, 0.28, true, 16)


func _chain(a: Vector3, b: Vector3, s: float) -> MultiMeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = s * 0.7
	t.outer_radius = s * 1.25
	t.rings = 14
	t.ring_segments = 7
	var up := (b - a).normalized()
	var n := int(a.distance_to(b) / (s * 2.6))
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	var list := []
	for i in n:
		var face := side.rotated(up, (i % 2) * PI * 0.5)
		list.append(Transform3D(Basis(up * 1.5, face, up.cross(face)), a.lerp(b, (i + 0.5) / n)))
	return many(t, mat("Metal063", Color("6a6660"), 1.0), list)


func _ledges() -> void:
	# Two crane cabins' worth of walkway, north and south, above the outer plates; pads take you there and back.
	var iron := mat("MetalPlates013", Color("9a8a78"), 1.6)
	var yellow := paint(Color("e0a030"), 0.5, 0.3)
	for s: float in [-1.0, 1.0]:
		slab(Vector3(0, UP, s * 13.6), Vector3(11, 0.3, 3.8), iron)
		box(Vector3(0, UP - 0.5, s * 11.75), Vector3(11.1, 0.42, 0.14), yellow, 0, Vector3.ZERO, false)
		var marks := []
		for i in 9:
			marks.append(Transform3D(Basis(Vector3.BACK, 0.6), Vector3(-4.8 + i * 1.2, UP - 0.29, s * 11.67)))
		many(bevel_box(Vector3(0.26, 0.44, 0.02), 0.004), paint(Color("1a1a20"), 0.6), marks, [], false)
		for x: float in [-5.2, 5.2]:
			_chain(Vector3(x, UP, s * 15.2), Vector3(x * 1.2, 26, s * 17), 0.14)
			bar(Vector3(x, UP - 0.2, s * 15.4), Vector3(x * 0.9, UP - 3.6, s * 19.5), 0.14, yellow)
			ball(Vector3(x, UP + 1.2, s * 15.2), 0.12, glow(STEEL, 4.0))
		rail(Vector3(-5.3, UP, s * 15.35), Vector3(5.3, UP, s * 15.35), yellow, 1.0, 1.2)
		lamp(Vector3(0, UP + 2.4, s * 13.8), STEEL, 3.4, 8.0)
		jump_pad(Vector3(0, 0, s * 5.6), Vector3(0, UP, s * 13.6), 2.4, STEEL)
		jump_pad(Vector3(s * 4.4, UP, s * 13.6), Vector3(s * 4.0, 0, s * 1.6), 2.0, HEAT)
		loose("keg", Vector3(-4.6 * s, UP, s * 14.4))
		loose("crate", Vector3(-2.6 * s, UP, s * 14.6), 20)
	for i in 4:
		var a := i * TAU / 4.0 + 0.4
		loose(["keg", "crate"][i % 2], Vector3(cos(a), 0, sin(a)) * 4.6, i * 25.0)
	for s: float in [-1.0, 1.0]:
		loose("stool", Vector3(s * 5.4, 0, 1.0))


func _shaft() -> void:
	# The round brick throat, iron bands, windows of fire, girders overhead, the melt at the bottom.
	var brick := ground("Bricks104", Color("8a6a62"), 3.4, {"dirt": 0.9, "stain": Color("2a1c1a")})
	var iron := mat("Metal063", Color("4a4a54"), 2.0)
	lathe([Vector2(23, 30), Vector2(23.5, 16), Vector2(24, 0), Vector2(22, -10), Vector2(19, -20)], Vector3.ZERO, brick, true, 64)
	for y: float in [-6.0, 1.5, 9.5, 17.0]:
		lathe([Vector2(23.8, y + 0.9), Vector2(23.0, y + 0.8), Vector2(23.0, y + 0.1), Vector2(23.8, y)], Vector3.ZERO, iron, false, 64)
	for i in 16:
		var a := i * TAU / 16.0
		var d := Vector3(cos(a), 0, sin(a))
		bar(d * 23.3 - Vector3.UP * 14, d * 22.7 + Vector3.UP * 30, 0.34, iron)
		if i % 2 == 0:
			var b := Basis(Vector3.UP, -a - PI * 0.5)
			var g := box(d.rotated(Vector3.UP, 0.196) * 23.2 + Vector3.UP * 3.6, Vector3(2.2, 3.4, 0.4), glow(HEAT, 1.1), 0, Vector3.ZERO, false, 0.1)
			g.basis = b * Basis(Vector3.UP, 0.196)
			for x: float in [-0.7, 0.0, 0.7]:
				bar(g.position + g.basis * Vector3(x, -1.7, 0.3), g.position + g.basis * Vector3(x, 1.7, 0.3), 0.07, iron)
	for x: float in [-9.0, 9.0]:
		box(Vector3(x, 21, 0), Vector3(0.8, 1.2, 46), iron, 0, Vector3.ZERO, false)
		box(Vector3(0, 22, x), Vector3(46, 1.2, 0.8), iron, 0, Vector3.ZERO, false)
	# Great ladle hanging at one side
	lathe([Vector2(0.02, 0), Vector2(1.9, 0.1), Vector2(2.3, 0.8), Vector2(2.6, 3.4), Vector2(2.8, 3.5), Vector2(2.8, 3.8), Vector2(2.4, 3.8), Vector2(2.2, 3.2), Vector2(0.02, 3.2)], Vector3(-17.4, 6.5, -3), iron, false, 36)
	cyl(Vector3(-17.4, 9.7, -3), 2.25, 0.08, glow(Color("ffa040"), 2.6), -1, false, 32)
	lamp(Vector3(-16.6, 11.4, -3), HEAT, 6.0, 12.0)
	for z: float in [-5.6, -0.4]:
		_chain(Vector3(-17.4, 10.0, z), Vector3(-17.4, 26, -3), 0.2)
	var melt := PlaneMesh.new()
	melt.size = Vector2(50, 50)
	var m := shader("water", {"deep": Color("ff5a14"), "shallow": Color("ffb040"), "foam": Color("2a0e08"), "flow": Vector2(0.1, 0.2), "speed": 0.35, "size": 0.35, "foamy": 0.9, "alpha": 1.0, "wave": 0.0})
	_place(melt, Vector3(0, -16, 0), Vector3.ZERO, m, null)
	var hot := PlaneMesh.new()
	hot.size = Vector2(50, 50)
	var g2 := StandardMaterial3D.new()
	g2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g2.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	g2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g2.albedo_color = Color(0.85, 0.2, 0.03, 0.9)
	_place(hot, Vector3(0, -15.9, 0), Vector3.ZERO, g2, null)
	for i in 7:
		var a := i * 0.9
		rock(Vector3(cos(a) * 16, -15.5, sin(a) * 16), Vector3(5, 4, 5), paint(Color("1a1210"), 0.9), i * 40.0, false)


## Made in build, so bots know the way over them.
func _make_plates() -> void:
	var iron := ground("MetalPlates013", Color("c4c6d0"), 2.0, {"dirt": 0.8, "stain": Color("6a3a24"), "damp": 0.2})
	for i in PLATES:
		var a0 := TAU * i / PLATES + 0.022
		var a1 := TAU * (i + 1) / PLATES - 0.022
		var o := PackedVector2Array()
		for k in 7:
			var a := lerpf(a0, a1, k / 6.0)
			o.append(Vector2(cos(a), sin(a)) * R1)
		for k in 7:
			var a := lerpf(a1, a0, k / 6.0)
			o.append(Vector2(cos(a), sin(a)) * R0)
		var mesh := extrusion(o, 0.4)
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = iron
		mi.rotation_degrees.x = 90
		body.add_child(mi)
		var c := CollisionShape3D.new()
		c.shape = mesh.create_trimesh_shape()
		c.rotation_degrees.x = 90
		body.add_child(c)
		add_child(body)
		body.position.y = -0.2
		# A lit inlay that says how safe the plate is
		var g := StandardMaterial3D.new()
		g.albedo_color = Color("20242c")
		g.emission_enabled = true
		g.emission = STEEL
		g.emission_energy_multiplier = 0.9
		var mid := (a0 + a1) * 0.5
		for r: float in [R0 + 0.35, R1 - 0.45]:
			var strip := PackedVector2Array()
			for k in 7:
				var a := lerpf(a0 + 0.04, a1 - 0.04, k / 6.0)
				strip.append(Vector2(cos(a), sin(a)) * (r + 0.14))
			for k in 7:
				var a := lerpf(a1 - 0.04, a0 + 0.04, k / 6.0)
				strip.append(Vector2(cos(a), sin(a)) * r)
			var s := MeshInstance3D.new()
			s.mesh = extrusion(strip, 0.03)
			s.material_override = g
			s.rotation_degrees.x = 90
			s.position.y = 0.21
			body.add_child(s)
		var d := Vector3(cos(mid), 0, sin(mid))
		_chain(d * (R1 - 0.6), d * 17.0 + Vector3.UP * 26, 0.13)
		_plates.append([body, c, d, g])


## Every 14 s: at 6 three plates in eight turn red, at 8 they fall, at 11.5 they swing back.
func tick(_dt: float) -> void:
	if not Game.rules.hazards:
		return
	var t := fmod(time, EVERY)
	var turn := int(floorf(time / EVERY))
	if now_is("warn", EVERY, 6.0):
		arena.announced.emit("MIND THE GAP!", HEAT)
		Sfx.at("alarm", Vector3.ZERO, 1.0)
	if now_is("drop", EVERY, 8.0):
		Sfx.at("metal_hit", Vector3.ZERO, 5.0, 0.5)
	for i in PLATES:
		var p: Array = _plates[i]
		var mine := (i * 3 + turn) % 8 < 3
		var body: AnimatableBody3D = p[0]
		var shape: CollisionShape3D = p[1]
		var g: StandardMaterial3D = p[3]
		var d: Vector3 = p[2]
		var gone := mine and t >= 8.0 and t < 11.8
		if shape.disabled != gone:
			shape.set_deferred("disabled", gone)
		g.emission = HEAT if mine and t > 6.0 and t < 12.0 else STEEL
		g.emission_energy_multiplier = (2.6 if fmod(t, 0.4) < 0.2 else 0.5) if mine and t > 6.0 and t < 8.0 else 0.9
		var open := 0.0
		if gone:
			open = smoothstep(8.0, 8.45, t) * (1.0 - smoothstep(11.2, 11.8, t))
		elif mine and t > 6.0 and t < 8.0:
			open = 0.012 * (1.0 + sin(t * 60.0))
		# Hinged at the outer edge, where the chain holds it: it swings down like a trapdoor.
		var hinge := d * R1 + Vector3.UP * -0.2
		var b := Basis(Vector3.UP.cross(d).normalized(), -open * 1.45)
		body.transform = Transform3D(b, hinge - b * (d * R1))
