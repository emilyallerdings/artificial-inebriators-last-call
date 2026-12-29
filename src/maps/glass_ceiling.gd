extends MapKit
## The top floor of a finance tower, in the rain, with the roof taken off. Desks and a trading pit under a wall of falling
## share prices; half of the floor is glass over the street. Gimmick: glass panes crack, drop, and slide back in.

const CYAN := Color("35d0ff")
const HOT := Color("ff3b52")
const LIME := Color("7dff8a")
const EVERY := 18.0
const PANE := 4.0
const UP := 4.6

var _panes: Array = [] ## [body, shape, mesh, cracks]
var _graph: Array[MeshInstance3D] = []


func build() -> void:
	title = "Glass Ceiling"
	info = "Rooftop offices in the rain. Cracked glass holds for two seconds."
	size = 22.0
	kill_y = -12.0
	orbit = Vector3(12, 9, 21)
	middle = Vector3(0, 1.8, -2.6)
	spawns = [Vector3(-0.3, 0.1, 4.6), Vector3(-5.4, 0.1, 11.7), Vector3(13.2, 0.1, 3), Vector3(9, 0.1, 10.9), Vector3(-11.4, 0.1, 6.3), Vector3(19.5, 0.1, 9.7), Vector3(-19.2, 0.1, 9.9),
		Vector3(1.1, 0.1, -3.9), Vector3(14.2, 0.1, -5.5), Vector3(18.9, 4.7, -9.6), Vector3(-18.9, 4.7, -8.8)]
	looks = [0, -30, 75, 45, -60, 60, -60, 165, 105, 120, -120]
	drink_spots = [Vector3(0, 0, 0), Vector3(0, UP, -10.5), Vector3(-15.5, 0, 3)]
	king_spots = [Vector3(0, 0, 0), Vector3(-15.5, 0, 3), Vector3(15.5, 0, 3), Vector3(0, UP, -10.5)]
	_light()
	_floor()
	_balcony()
	_office()
	_beyond()
	pack()


func _light() -> void:
	heavens(Color("03060e"), Color("101a34"), Color("2a3a62"), {"stars": 0.0, "clouds": 1.0, "cloud_color": Color("1c2748"), "moon_glow": 0.0, "moon_size": 0.0, "cloud_speed": 0.02}, {"volumetric_fog_density": 0.012, "volumetric_fog_albedo": Color("8fb0e0")})
	ambient(Color("8a94b4"), 0.95)
	sun(-50, 150, Color("c0ccf0"), 1.1, 0.0)
	bounce(Vector3(0, 5, 0), Vector3(48, 18, 40))
	weather("rain", Vector3(0, 13, 0), Vector3(50, 20, 40), 1300, Color(0.7, 0.85, 1.0, 0.28))


func _floor() -> void:
	var dark := ground("Marble021", Color("6a6e7c"), 3.2, {"damp": 0.9, "wet": 0.42, "dirt": 0.4, "ripples": 1.0})
	var steel := mat("Metal049A", Color("9aa4b8"), 1.6)
	# Solid floor left, right, back, front; a strip across the middle; two fields of glass between
	floor_at(Vector3(-15.5, 0, 0), Vector3(11, 0.8, 27), dark)
	floor_at(Vector3(15.5, 0, 0), Vector3(11, 0.8, 27), dark)
	floor_at(Vector3(0, 0, -10.75), Vector3(20, 0.8, 5.5), dark)
	floor_at(Vector3(0, 0, 11.75), Vector3(20, 0.8, 3.5), dark)
	floor_at(Vector3(0, 0, 1.0), Vector3(4.0, 0.8, 18), dark)
	for s: float in [-1.0, 1.0]:
		for z in 5:
			box(Vector3(s * 6.0, -0.42, -8.0 + z * 4.5), Vector3(8, 0.36, 0.22), steel, 0, Vector3.ZERO, false)
		box(Vector3(s * 6.0, -0.42, 1.0), Vector3(0.22, 0.36, 18), steel, 0, Vector3.ZERO, false)
		# Lit edges, so nobody mistakes a hole for floor
		for x: float in [2.06, 9.94]:
			box(Vector3(s * x, -0.05, 1.0), Vector3(0.07, 0.06, 18), glow(CYAN, 1.6), 0, Vector3.ZERO, false, 0.01)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.35, 0.62, 0.78, 0.34)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	for s: float in [-1.0, 1.0]:
		for x in 2:
			for z in 4:
				var at_ := Vector3(s * (4.0 + x * 4.0), -0.1, -5.75 + z * 4.5)
				var m := glass.duplicate() as StandardMaterial3D
				var b := mover(at_, Vector3(3.9, 0.2, 4.36), m, 0.03)
				var cracks := _cracks()
				b.add_child(cracks)
				cracks.position.y = 0.115
				cracks.visible = false
				_panes.append([b, b.get_child(1), m, cracks, at_])
	# Outer edge: low parapets with gaps
	for r: Array in [[Vector3(-16, 0, 13.3), 9.0, 0.0], [Vector3(16, 0, 13.3), 9.0, 0.0], [Vector3(-20.8, 0, -4), 17.0, 90.0], [Vector3(20.8, 0, -4), 17.0, 90.0]]:
		box(r[0], Vector3(r[1], 0.75, 0.35), ground("Concrete047A", Color("6a7284"), 2.0, {"damp": 0.7}), r[2])
		box(r[0] + Vector3.UP * 0.75, Vector3(r[1] + 0.1, 0.08, 0.5), steel, r[2], Vector3.ZERO, false)
		box(r[0] + Vector3.UP * 0.62, Vector3(r[1], 0.05, 0.4), glow(HOT, 1.6), r[2], Vector3.ZERO, false, 0.01)


func _cracks() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		var a := i * TAU / 11.0 + rng.randf() * 0.4
		var p := Vector2(0.1, -0.1)
		for k in 5:
			var q := p + Vector2(cos(a), sin(a)) * rng.randf_range(0.3, 0.55)
			a += rng.randf_range(-0.5, 0.5)
			q = q.clamp(Vector2(-1.9, -2.1), Vector2(1.9, 2.1))
			var n := (q - p).orthogonal().normalized() * 0.025
			for v: Vector2 in [p - n, p + n, q + n, p - n, q + n, q - n]:
				st.add_vertex(Vector3(v.x, 0, v.y))
			p = q
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var g := glow(Color("ffd8d8"), 2.5).duplicate() as StandardMaterial3D
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = g
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _balcony() -> void:
	# The directors' gallery along the back, two flights up.
	var dark := ground("Marble021", Color("49506a"), 2.8, {"damp": 0.8, "wet": 0.3, "dirt": 0.3})
	var steel := mat("Metal049A", Color("9aa4b8"), 1.6)
	var walnut := mat("Wood097", Color("6a4636"), 1.8, {"roughness": 0.35})
	floor_at(Vector3(0, UP, -11.0), Vector3(42, 0.4, 5), dark)
	box(Vector3(0, UP - 0.62, -8.55), Vector3(42, 0.6, 0.2), steel, 0, Vector3.ZERO, false)
	box(Vector3(0, UP - 0.12, -8.42), Vector3(42, 0.07, 0.05), glow(CYAN, 2.0), 0, Vector3.ZERO, false, 0.01)
	for x: float in [-15.0, -9.0, 9.0, 15.0]:
		box(Vector3(x, 0, -9.0), Vector3(0.45, UP - 0.4, 0.45), steel)
	var glass := paint(Color(0.4, 0.65, 0.8), 0.05).duplicate() as StandardMaterial3D
	glass.albedo_color.a = 0.25
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for r: Array in [[-11.5, 6.0], [0.0, 6.0], [11.5, 6.0]]:
		box(Vector3(r[0], UP, -8.6), Vector3(r[1], 0.95, 0.06), glass, 0, Vector3.ZERO, true, 0.01)
		box(Vector3(r[0], UP + 0.95, -8.6), Vector3(r[1] + 0.1, 0.07, 0.12), steel, 0, Vector3.ZERO, false)
	for s: float in [-1.0, 1.0]:
		stairs(Vector3(s * 18.9, 0, 2.4), Vector3(s * 18.9, UP, -8.5), 3.0, dark)
		box(Vector3(s * 17.3, UP - 0.2, -8.4), Vector3(0.1, 0.1, 0.1), steel, 0, Vector3.ZERO, false)
		jump_pad(Vector3(s * 12.5, 0, 10.2), Vector3(s * 11, UP, -10.8), 3.4, CYAN)
	# Back wall: panelled, with the board of prices on it
	box(Vector3(0, 0, -13.8), Vector3(42, 10.4, 0.6), ground("Concrete047A", Color("59617a"), 3.0, {"damp": 0.6}))
	for i in 14:
		box(Vector3(-19.5 + i * 3.0, 0.2, -13.46), Vector3(2.8, 3.8, 0.1), walnut, 0, Vector3.ZERO, false, 0.03)
	box(Vector3(0, 10.3, -13.7), Vector3(42.4, 0.3, 1.0), steel, 0, Vector3.ZERO, false)
	box(Vector3(0, 5.9, -13.42), Vector3(26, 4.0, 0.2), paint(Color("060a14"), 0.12), 0, Vector3.ZERO, false)
	for x: float in [-13.1, 13.1]:
		box(Vector3(x, 5.8, -13.4), Vector3(0.16, 4.2, 0.3), steel, 0, Vector3.ZERO, false)
	unseen(Vector3(0, 8, -13.8), Vector3(42, 14, 0.6))
	# The line only ever goes one way
	var p := Vector2(-12.4, 9.2)
	for i in 26:
		var q := Vector2(-12.4 + (i + 1) * 0.95, 9.2 - pow((i + 1) / 26.0, 1.5) * 2.7 + rng.randf_range(-0.32, 0.32))
		var b := bar(Vector3(p.x, p.y, -13.28), Vector3(q.x, q.y, -13.28), 0.07, glow(HOT, 2.6))
		_graph.append(b.get_child(0))
		box(Vector3(q.x - 0.2, 6.0, -13.3), Vector3(0.42, maxf((q.y - 6.0) * 0.55, 0.1), 0.03), paint(Color("5a1420"), 0.5), 0, Vector3.ZERO, false, 0.01)
		p = q
	for i in 5:
		box(Vector3(0, 6.3 + i * 0.75, -13.3), Vector3(25, 0.015, 0.02), glow(Color("2a4a6a"), 0.8), 0, Vector3.ZERO, false, 0.0)
	sign_text("HOT AIR HOLDINGS", Vector3(-6.6, 9.35, -13.2), 0, CYAN, 0.006, 1.7, "BarlowCondensed-Bold")
	sign_text("-98.7%", Vector3(9.4, 9.1, -13.2), 0, HOT, 0.0095, 1.8, "BarlowCondensed-Bold")
	for s: float in [-1.0, 1.0]:
		lamp(Vector3(s * 15.5, 3.6, -3.4), Color("ffcf98"), 3.6, 9.0)
		lamp(Vector3(s * 15.0, 3.6, 8.6), Color("ffcf98"), 3.6, 9.0)
	lamp(Vector3(-6, 7.4, -11.6), HOT, 3.4, 9.0)
	lamp(Vector3(6, 7.4, -11.6), HOT, 3.4, 9.0)


func _office() -> void:
	var steel := mat("Metal049A", Color("9aa4b8"), 1.6)
	var white := paint(Color("d8dce6"), 0.3)
	for p: Array in [[Vector3(-15.5, 0, -2.6), 0.0], [Vector3(15.5, 0, -2.6), 0.0], [Vector3(-14.5, 0, 7.6), 20.0], [Vector3(15, 0, 7.4), -20.0]]:
		_desk(p[0], p[1], white, steel)
	# Lamp gantries at the corners light the wet floor
	for q: Array in [[Vector3(-12, 9, 9), Vector3(-9, 0, 1), CYAN], [Vector3(12, 9, 9), Vector3(9, 0, 1), Color("ffd0a0")]]:
		cyl(Vector3(q[0].x * 1.7, 0, 12.4), 0.16, 9.2, steel, 0.12, true, 14)
		bar(Vector3(q[0].x * 1.7, 9.1, 12.4), q[0] + Vector3.UP * 0.2, 0.08, steel)
		box(q[0], Vector3(0.7, 0.35, 0.7), paint(Color("20242e"), 0.4, 0.7), 0, Vector3.ZERO, false)
		spot(q[0], q[1], q[2], 9.0, 42.0, 20.0, true, 2.2)
	for x: float in [-12.0, 0.0, 12.0]:
		box(Vector3(x, 3.95, -11), Vector3(3.4, 0.08, 0.35), glow(Color("d8ecff"), 2.0), 0, Vector3.ZERO, false, 0.02)
		lamp(Vector3(x, 3.4, -11), Color("c8e0ff"), 2.6, 8.0)
	# A golden bull? No: a golden paper plane, on a plinth
	var plinth := ground("Marble021", Color("2a2e3a"), 1.6, {"damp": 0.9})
	cyl(Vector3(0, 0, 11.7), 1.1, 0.8, plinth, 1.0, true, 32)
	cyl(Vector3(0, 0.8, 11.7), 0.06, 1.0, steel, -1, false, 10)
	var gold := paint(Color("e8b048"), 0.2, 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nose := Vector3(0, 0.3, -1.6)
	for s: float in [-1.0, 1.0]:
		for v: Vector3 in [nose, Vector3(0.06 * s, 0.1, 1.2), Vector3(1.3 * s, 0.34, 1.2), nose, Vector3(0, -0.45, 1.0), Vector3(0.06 * s, 0.1, 1.2)]:
			st.add_vertex(v)
	st.generate_normals()
	var g := gold.duplicate() as StandardMaterial3D
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	_place(st.commit(), Vector3(0, 2.3, 11.7), Vector3(-24, 30, 12), g, null).scale = Vector3.ONE * 1.3
	lamp(Vector3(0, 3.4, 10.6), Color("ffd080"), 3.0, 6.0)
	# Planters
	for p: Vector3 in [Vector3(-19.6, 0, 12.2), Vector3(19.6, 0, 12.2), Vector3(-19.6, UP, -12.4), Vector3(19.6, UP, -12.4)]:
		box(p, Vector3(1.3, 0.7, 1.3), paint(Color("20242e"), 0.4))
		many(canopy_mesh(), shader("leaves", {"tint": Color("1f4a3a"), "tint2": Color("4a8a5a"), "sway": 0.08}), [at(p + Vector3.UP * 1.25, 0, Vector3(0.75, 0.8, 0.75))])
	for p: Vector3 in [Vector3(-19.4, 0, 5.4), Vector3(19.4, 0, 5.4), Vector3(-6, UP, -12.6), Vector3(6, UP, -12.6)]:
		loose("keg", p)
	for p: Vector3 in [Vector3(-11.4, 0, -9.8), Vector3(11.4, 0, -9.8), Vector3(-8, 0, 12), Vector3(8, 0, 12), Vector3(13, UP, -12.4)]:
		loose("crate", p, rng.randf() * 40)
	for p: Vector3 in [Vector3(-15.5, 0, -1.2), Vector3(15.5, 0, -1.2), Vector3(-14, 0, 9.2), Vector3(14.4, 0, 9.0)]:
		loose("stool", p)


func _desk(at_: Vector3, yaw: float, top: Material, legs: Material) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	box(at_ + Vector3.UP * 0.74, Vector3(3.4, 0.08, 1.3), top, yaw)
	for x: float in [-1.5, 1.5]:
		box(at_ + b * Vector3(x, 0, 0), Vector3(0.1, 0.74, 1.1), legs, yaw)
	box(at_ + b * Vector3(0, 0.2, -0.5), Vector3(2.9, 0.5, 0.05), legs, yaw, Vector3.ZERO, false)
	for x: float in [-0.85, 0.0, 0.85]:
		var p := at_ + b * Vector3(x, 0.82, -0.25)
		box(p, Vector3(0.3, 0.03, 0.2), legs, yaw, Vector3.ZERO, false)
		box(p, Vector3(0.05, 0.3, 0.05), legs, yaw, Vector3.ZERO, false)
		box(p + Vector3.UP * 0.22, Vector3(0.78, 0.46, 0.05), paint(Color("0c1018"), 0.2), yaw - x * 14.0, Vector3.ZERO, false, 0.015)
		box(p + Vector3.UP * 0.25 + b * Vector3(0, 0, 0.03), Vector3(0.7, 0.39, 0.02), glow([HOT, CYAN, LIME][rng.randi() % 3], 0.9), yaw - x * 14.0, Vector3.ZERO, false, 0.005)
	lamp(at_ + b * Vector3(0, 1.3, 0.5), CYAN, 1.5, 4.5)


func _beyond() -> void:
	# The tower goes down into the mist; the city stands round it.
	box(Vector3(0, -61, -10.7), Vector3(41, 60, 5), shader("city", {"wall": Color("141a2a"), "haze": Color("22345a"), "energy": 1.4, "far": 120.0}), 0, Vector3.ZERO, false)
	for x: float in [-15.5, 15.5]:
		_tower(Vector3(x, -60.8, 1.5), Vector3(10.6, 60, 22))
	skyline(50, 80, 34, 40, 92, -62, {"wall": Color("14161f"), "haze": Color("1a2238"), "energy": 1.1, "far": 170.0, "lit_b": Color("6ac0ff")})
	skyline(90, 130, 60, 50, 125, -62, {"wall": Color("14161f"), "haze": Color("1a2238"), "energy": 1.1, "far": 170.0, "lit_b": Color("ff6a8a")})
	var road := PlaneMesh.new()
	road.size = Vector2(300, 300)
	_place(road, Vector3(0, -62, 0), Vector3.ZERO, paint(Color("1c2a4a"), 0.5), null)
	var cars := []
	for i in 160:
		var lane := (rng.randi() % 7 - 3) * 22.0
		var along := rng.randf_range(-110, 110)
		cars.append(at(Vector3(lane, -61, along) if i % 2 else Vector3(along, -61, lane), 0, Vector3(0.9, 0.4, 0.9)))
	many(BoxMesh.new(), glow(Color("ffb870"), 3.0), cars, [], false)
	for q: Array in [["LUCKY", Vector3(-30, 21, -46), 30.0, Color("ff4a9a")], ["24/7", Vector3(40, 6, -44), -35.0, LIME], ["SOBER?", Vector3(-46, 2, 30), 125.0, Color("ffb050")]]:
		sign_text(q[0], q[1], q[2], q[3], 0.05, 1.8)


func _tower(at_: Vector3, s: Vector3) -> void:
	var b := BoxMesh.new()
	many(b, shader("city", {"wall": Color("141a2a"), "haze": Color("22345a"), "energy": 1.4, "far": 120.0}), [at(at_ + Vector3.UP * s.y * 0.5, 0, s)], [Color(0.3, 0.3, 0.8)], false)


## Every 18 s a third or so of the panes crack at 9, drop at 11, and slide back at 15.
func tick(_dt: float) -> void:
	for i in _graph.size():
		_graph[i].visible = fmod(time * 0.5, 1.6) > i / 26.0
	if not Game.rules.hazards:
		return
	var t := fmod(time, EVERY)
	var turn := int(floorf(time / EVERY))
	if now_is("warn", EVERY, 9.0):
		arena.announced.emit("MARKET CRASH!", HOT)
		Sfx.at("glass", Vector3.ZERO, 2.0, 0.7)
	if now_is("drop", EVERY, 11.0):
		Sfx.at("glass", Vector3.ZERO, 5.0)
	for i in _panes.size():
		var p: Array = _panes[i]
		var mine := (i + turn * 2 + i / 4) % 3 == 0
		var cracked := mine and t > 9.0 and t < 11.0
		var gone := mine and t >= 11.0 and t < 15.0
		var b: AnimatableBody3D = p[0]
		(p[3] as Node3D).visible = cracked
		(p[2] as StandardMaterial3D).albedo_color = Color(1.0, 0.35, 0.4, 0.5) if cracked and fmod(t, 0.3) < 0.15 else Color(0.35, 0.62, 0.78, 0.34)
		var shape: CollisionShape3D = p[1]
		if shape.disabled != gone:
			shape.set_deferred("disabled", gone)
			if gone:
				for k in 3:
					arena.fx.sparks(p[4] + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)), Vector3.DOWN, Color("c8f0ff"), 8)
		var home: Vector3 = p[4]
		if gone:
			var g := t - 11.0
			b.visible = g < 1.4 or g > 3.4
			b.position = home + (Vector3.DOWN * 14.0 * g * g if g < 1.4 else Vector3.DOWN * (15.0 - t) * 1.2)
			b.rotation = Vector3(g * 0.8, 0, g * 0.5) if g < 1.4 else Vector3.ZERO
		else:
			b.visible = true
			b.position = home + (Vector3(sin(t * 70.0), 0, cos(t * 61.0)) * 0.015 if cracked else Vector3.ZERO)
			b.rotation = Vector3.ZERO
