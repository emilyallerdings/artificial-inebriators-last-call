extends MapKit
## You are as big as a toy. A full bath with things floating in it, the broad rim round it, taps, a shelf of bottles, a
## rubber whale. Gimmick: the plug is pulled and the whole bath turns, dragging everybody to the hole.

const SKY := Color("bfe4ff")
const FOAM := Color("fff4fa")
const PINK := Color("ff86b0")
const AQUA := Color("36c8d8")
const RIM := 2.0
const A := 15.5 ## Half length of the inside
const B := 9.6 ## Half width of the inside
const EVERY := 27.0
const HOLE := Vector3(0, 0, 0)

var _water: Node3D
var _water_mat: ShaderMaterial
var _turn := 0.0
var _floats: Array = [] ## [body, home angle, distance, height]
var _plug: Node3D


func build() -> void:
	title = "Bathtime"
	info = "You are very small and the bath is very full. Somebody pulls the plug."
	indoors = true
	size = 22.0
	kill_y = -7.0
	orbit = Vector3(10, 10, 21)
	middle = Vector3(0, 2.1, 0)
	spawns = [Vector3(-18.4, RIM + 0.1, -8.6), Vector3(-16.8, RIM + 0.1, -0.3), Vector3(-16.8, RIM + 0.1, 5.9), Vector3(-7.3, RIM + 0.1, -10.8), Vector3(4.5, RIM + 0.1, -11.4), Vector3(11.5, RIM + 0.1, -11.1),
		Vector3(19.8, RIM + 0.1, -5.9), Vector3(19.9, RIM + 0.1, 2.6), Vector3(18.5, RIM + 0.1, 9), Vector3(-7, RIM + 0.1, 11.6), Vector3(-2.5, RIM + 0.1, 11.6), Vector3(3, RIM + 0.1, 11.6)]
	looks = [-115, -91, -71, -146, 158, 134, 107, 83, 64, -31, -5, 21]
	drink_spots = [Vector3(0, 1.3, 0), Vector3(-18.4, RIM, 0), Vector3(18.4, RIM, 0)]
	king_spots = [Vector3(0, 1.3, 0), Vector3(-18.4, RIM, 0), Vector3(18.4, RIM, 0), Vector3(0, RIM, 12.2)]
	_light()
	_tub()
	_toys()
	_shelf()
	_room()
	pack()


func _light() -> void:
	heavens(Color("8fc4ee"), Color("cfe6f6"), Color("fff0dc"), {"stars": 0.0, "clouds": 0.0, "moon_glow": 0.0, "moon_size": 0.0}, {"volumetric_fog_density": 0.007, "volumetric_fog_albedo": Color("fff0dc")})
	ambient(Color("a8c0e0"), 0.62)
	sun(-32, 52, Color("ffdca8"), 2.3, 0.0)
	bounce(Vector3(0, 6, 0), Vector3(70, 40, 60))
	weather("steam", Vector3(0, 2.4, 0), Vector3(26, 1, 16), 34, Color(1, 1, 1, 0.13))


func _super(a: float, half_long: float, half_wide: float) -> Vector3:
	# A rounded rectangle, the shape of a bath.
	var c := cos(a)
	var s := sin(a)
	var k := pow(pow(absf(c), 3.6) + pow(absf(s), 3.6), -1.0 / 3.6)
	return Vector3(c * k * half_long, 0, s * k * half_wide)


func _tub() -> void:
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("eef0f2")
	white.roughness = 0.1
	white.metallic_specular = 0.6
	white.clearcoat_enabled = true
	white.clearcoat = 0.6
	# Profile from the outside foot, over the rim, down into the bowl: [long, wide, height]
	var prof := [[15.0, 9.4, -6.0], [17.4, 11.6, -3.0], [20.0, 13.6, 0.6], [20.9, 14.4, 1.4], [20.95, 14.45, 1.8], [20.5, 14.0, RIM], [16.7, 10.7, RIM], [16.0, 10.05, 1.9], [15.55, 9.65, 1.3], [15.0, 9.2, -0.4], [12.0, 7.0, -2.0], [6.0, 3.4, -2.7], [1.6, 1.6, -2.9]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 88
	for p: Array in prof:
		for i in sides + 1:
			var v := _super(TAU * i / sides, p[0], p[1])
			st.set_uv(Vector2(float(i) / sides, p[2]))
			st.add_vertex(v + Vector3.UP * p[2])
	for r in prof.size() - 1:
		for i in sides:
			var q := r * (sides + 1) + i
			for v: int in [q, q + 1, q + sides + 1, q + 1, q + sides + 2, q + sides + 1]:
				st.add_index(v)
	st.generate_normals()
	var mesh := st.commit()
	_place(mesh, Vector3.ZERO, Vector3.ZERO, white, mesh.create_trimesh_shape())
	cyl(Vector3(0, -3.4, 0), 2.0, 0.5, paint(Color("0a0e14"), 0.9))
	var ring := TorusMesh.new()
	ring.inner_radius = 1.45
	ring.outer_radius = 1.95
	_place(ring, Vector3(0, -2.85, 0), Vector3.ZERO, paint(Color("d8dce2"), 0.12, 1.0), null)
	# Water, waist high: an oval sheet, with a bottom to stand on just under it
	var disc := SurfaceTool.new()
	disc.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 14:
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			var f0 := k / 14.0
			var f1 := (k + 1) / 14.0
			for v: Vector3 in [_super(a0, 15.7, 9.75) * f0, _super(a1, 15.7, 9.75) * f1, _super(a0, 15.7, 9.75) * f1, _super(a0, 15.7, 9.75) * f0, _super(a1, 15.7, 9.75) * f0, _super(a1, 15.7, 9.75) * f1]:
				disc.set_normal(Vector3.UP)
				disc.add_vertex(v)
	_water_mat = shader("water", {"deep": Color("1f8fa8"), "shallow": Color("7fe0e4"), "foam": FOAM, "swirl": 0.18, "speed": 0.1, "foamy": 0.5, "alpha": 0.7, "wave": 0.06})
	_water = _place(disc.commit(), Vector3(0, 0.72, 0), Vector3.ZERO, _water_mat, null)
	# Foam in drifts at the edge
	var list := []
	for i in 300:
		var a := TAU * i / 300.0 + rng.randf() * 0.1
		if sin(a * 3.0 + 1.0) < 0.15:
			continue
		var p := _super(a, 15.6, 9.7) * rng.randf_range(0.9, 0.995)
		list.append(at(p + Vector3.UP * rng.randf_range(0.65, 0.9), 0, Vector3.ONE * rng.randf_range(0.35, 1.1)))
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 14
	s.rings = 7
	var f := paint(FOAM, 0.35).duplicate() as StandardMaterial3D
	f.rim_enabled = true
	f.rim = 0.4
	many(s, f, list, [], false)


func _afloat(at_: Vector3, s: Vector3, m: Material, round_ := true) -> AnimatableBody3D:
	# s.x is the radius when round.
	var b := mover(at_, s, m, 0.12)
	if round_:
		var c := CylinderMesh.new()
		c.top_radius = s.x
		c.bottom_radius = s.x * 0.94
		c.height = s.y
		c.radial_segments = 40
		(b.get_child(0) as MeshInstance3D).mesh = c
		var h := CylinderShape3D.new()
		h.radius = s.x
		h.height = s.y
		(b.get_child(1) as CollisionShape3D).shape = h
	return b


func _toys() -> void:
	# In the middle, a sponge you fight on; round it, things that drift. The bath floor under the water is solid too.
	var sponge := mat("Rock063", Color("f2c04a"), 1.6, {"roughness": 1.0})
	var mid := box(Vector3(0, -0.5, 0), Vector3(8.4, 1.8, 5.6), sponge, 0, Vector3.ZERO, true, 0.35)
	mid.name = "Sponge"
	box(Vector3(0, -0.5, 0), Vector3(8.5, 0.7, 5.7), mat("Fabric087", Color("5aa84a"), 0.7), 0, Vector3.ZERO, false, 0.2)
	var bed := cyl(Vector3(0, -0.62, 0), 1.0, 0.4, paint(Color("dfe8ec"), 0.3), -1, true, 48)
	bed.scale = Vector3.ONE
	unseen(Vector3(0, -0.6, 0), Vector3(29.0, 0.5, 15.0))
	# Bath mats of foam lead from the rim to the sponge, one on each side
	for i in 4:
		var a := i * PI * 0.5
		var out := _super(a, 15.6, 9.7)
		var from := out * (4.9 / 15.6 if i % 2 == 0 else 3.4 / 9.7)
		var mid_p := (from + out) * 0.5
		var c: Color = [PINK, AQUA, Color("ffd25a"), Color("8ad06a")][i]
		var b := _afloat(Vector3(mid_p.x, 0.9, mid_p.z), Vector3(3.0 if i % 2 == 0 else 2.0, 0.5, 2.0), paint(c, 0.7))
		_floats.append([b, Vector3(mid_p.x, 0.9, mid_p.z), i * 1.7])
		ramp(out * 0.93 + Vector3.UP * 0.75, out * 1.085 + Vector3.UP * (RIM + 0.02), 3.2, mat("Fabric085", c.lightened(0.3), 0.9), 0.2)
	# The whale
	var blue := StandardMaterial3D.new()
	blue.albedo_color = Color("4a9ad8")
	blue.roughness = 0.25
	blue.clearcoat_enabled = true
	var w := Vector3(10.6, 0.9, -6.0)
	ball(w, 1.9, blue).scale = Vector3(1.3, 0.85, 1.0)
	unseen(w - Vector3.UP * 1.4, Vector3(3.6, 2.7, 2.6))
	ball(w + Vector3(0, -0.45, 0), 1.75, paint(Color("e8f2f8"), 0.3)).scale = Vector3(1.32, 0.75, 0.98)
	for s: float in [-1.0, 1.0]:
		ball(w + Vector3(-1.75, 0.35, s * 1.05), 0.2, paint(Color("101418"), 0.05))
		ball(w + Vector3(2.9, 1.2, s * 0.6), 0.6, blue).scale = Vector3(0.7, 0.3, 1.2)
	cyl(w + Vector3(2.0, 0.2, 0), 0.7, 1.2, blue, 0.3, false, 20)
	# Taps, gold, over the north rim
	var chrome := paint(Color("e8c070"), 0.12, 1.0)
	for s: float in [-1.0, 1.0]:
		cyl(Vector3(s * 3.6, RIM, -13.0), 0.7, 1.6, chrome, 0.55, true, 28)
		for k in 4:
			var a := k * PI * 0.5 + 0.4
			bar(Vector3(s * 3.6, 3.9, -13.0), Vector3(s * 3.6 + cos(a) * 1.3, 3.9, -13.0 + sin(a) * 1.3), 0.2, chrome)
			ball(Vector3(s * 3.6 + cos(a) * 1.3, 3.9, -13.0 + sin(a) * 1.3), 0.3, chrome)
		ball(Vector3(s * 3.6, 4.0, -13.0), 0.42, paint(Color("d84a4a") if s < 0 else Color("4a7ad8"), 0.2))
	var prev := Vector3(0, RIM, -13.2)
	for i in 13:
		var a := PI * i / 12.0
		var p := Vector3(0, 5.6 + sin(a) * 2.2, -11.0 - cos(a) * 2.2)
		bar(prev, p, 0.62, chrome, i == 0)
		ball(p, 0.62, chrome)
		prev = p
	bar(prev, prev - Vector3.UP * 1.0, 0.62, chrome)
	cyl(Vector3(0, RIM, -13.2), 1.0, 0.4, chrome, 0.8, true, 28)


func _shelf() -> void:
	# On the rim's corners: soap, bottles, a stack of towels. Heights to fight from.
	var soap := StandardMaterial3D.new()
	soap.albedo_color = Color("f4b8c8")
	soap.roughness = 0.22
	soap.clearcoat_enabled = true
	box(Vector3(-14.6, RIM, 10.6), Vector3(4.6, 1.3, 2.8), soap, 28, Vector3.ZERO, true, 0.4)
	sign_text("SOAP", Vector3(-14.6, RIM + 1.33, 10.6), 28, Color("c86a88"), 0.009, 0.9).rotation_degrees.x = -90
	for i in 3:
		var c: Color = [Color("7fb8d8"), Color("f4efe4"), Color("e89a8a")][i]
		box(Vector3(14.6, RIM + i * 0.95, 10.4), Vector3(5.6 - i * 0.7, 0.95, 3.4 - i * 0.3), mat("Fabric085", c, 1.0), -28 + i * 3, Vector3.ZERO, true, 0.4)
	ramp(Vector3(6.4, RIM, 12.2), Vector3(12.0, RIM + 2.8, 11.6), 2.4, mat("Planks040", Color("d8b088"), 1.4), 0.25)
	jump_pad(Vector3(-9.6, RIM, 12.4), Vector3(-14.6, RIM + 1.3, 10.6), 2.4, PINK)
	for q: Array in [[Vector3(-15.2, RIM, -10.4), Color("58b070"), 6.0], [Vector3(-12.6, RIM, -12.2), Color("f0a848"), 4.6], [Vector3(14.6, RIM, -10.8), Color("9a78d0"), 5.6]]:
		var p: Vector3 = q[0]
		var h: float = q[2]
		var m := StandardMaterial3D.new()
		m.albedo_color = q[1]
		m.roughness = 0.12
		m.clearcoat_enabled = true
		lathe([Vector2(0.02, 0), Vector2(1.15, 0), Vector2(1.25, 0.3), Vector2(1.25, h * 0.66), Vector2(0.9, h * 0.78), Vector2(0.42, h * 0.8), Vector2(0.42, h * 0.84), Vector2(0.02, h * 0.84)], p, m, true, 32)
		cyl(p + Vector3.UP * h * 0.84, 0.5, h * 0.13, paint(Color("f4f4f4"), 0.25), 0.45, true, 24)
		lathe([Vector2(1.265, h * 0.2), Vector2(1.27, h * 0.21), Vector2(1.27, h * 0.55), Vector2(1.265, h * 0.56)], p, paint(Color("fdf6e8"), 0.5), false, 32)
	for p: Vector3 in [Vector3(-19, RIM, 1.8), Vector3(19, RIM, -1.8), Vector3(5.6, RIM, -12.2), Vector3(-4, RIM, 12.6)]:
		loose("keg", p)
	for p: Vector3 in [Vector3(-2.6, 1.3, 1.6), Vector3(2.6, 1.3, -1.6), Vector3(-7, RIM, -12.4), Vector3(18.6, RIM, 2.6), Vector3(-18.6, RIM, -2.6)]:
		loose("crate", p, rng.randf() * 60)
	for x: float in [2.0, 4.0]:
		loose("stool", Vector3(x, RIM, 12.6))


func _room() -> void:
	# The bathroom: tiled walls far away, a window with the morning in it, a floor a long way down, a mirror, a plant.
	var tile := mat("Tiles142", Color("dfeef0"), 9.0, {"roughness": 0.18})
	var low := mat("Tiles141", Color("4fa8b0"), 6.0, {"roughness": 0.2})
	var wood := mat("Wood097", Color("a8744a"), 6.0)
	floor_at(Vector3(0, -16, 0), Vector3(130, 1, 110), mat("Tiles139", Color("d8c8b4"), 12.0, {"roughness": 0.25}))
	box(Vector3(0, -16, -34), Vector3(130, 62, 2), tile, 0, Vector3.ZERO, false)
	box(Vector3(0, -16, -32.8), Vector3(130, 17, 0.8), low, 0, Vector3.ZERO, false)
	box(Vector3(0, 0.6, -32.4), Vector3(130, 1.4, 1.8), paint(Color("f4f0e6"), 0.3), 0, Vector3.ZERO, false, 0.3)
	box(Vector3(-56, -16, 0), Vector3(2, 62, 110), tile, 0, Vector3.ZERO, false)
	box(Vector3(-54.8, -16, 0), Vector3(0.8, 17, 110), low, 0, Vector3.ZERO, false)
	box(Vector3(0, -16, 52), Vector3(130, 62, 2), paint(Color("f0d8c4"), 0.8), 0, Vector3.ZERO, false)
	box(Vector3(60, -16, 0), Vector3(2, 62, 110), paint(Color("f0d8c4"), 0.8), 0, Vector3.ZERO, false)
	for s: float in [-1.0, 1.0]:
		window(Vector3(s * 26 - 4, 8, -32.8), Vector2(24, 26), 0, paint(Color("f8f4ea"), 0.4), glow(Color("d8ecff"), 0.95), Vector2i(2, 3))
	# Mirror over a basin on the left, plant on the sill, towel, brush in a mug: all giants
	cyl(Vector3(-53.9, 14, 4), 11, 0.8, paint(Color("cfe0ea"), 0.04, 1.0), -1, false, 64).rotation_degrees.z = 90
	box(Vector3(-46, -2, 4), Vector3(16, 4, 26), paint(Color("f0f2f4"), 0.1), 0, Vector3.ZERO, false, 1.2)
	box(Vector3(-46, -16, 4), Vector3(13, 14, 22), wood, 0, Vector3.ZERO, false, 0.4)
	cyl(Vector3(-44, 2, 13), 1.9, 4.4, paint(PINK, 0.25), 2.1, false, 32)
	bar(Vector3(-44, 3, 13), Vector3(-42.6, 12, 12), 0.35, paint(AQUA, 0.3))
	box(Vector3(-42.5, 11.5, 11.9), Vector3(0.9, 2.8, 0.7), paint(Color("f8f8f8"), 0.8), 0, Vector3.ZERO, false, 0.15)
	cyl(Vector3(8, 2, -31), 3.2, 5.0, mat("Bricks107A", Color("c87850"), 5.0), 3.8, false, 32)
	many(canopy_mesh(), shader("leaves", {"tint": Color("2f6a3a"), "tint2": Color("7ab85a"), "sway": 0.1}), [at(Vector3(8, 11, -31), 0, Vector3(6, 5, 5)), at(Vector3(5, 9, -29.5), 60, Vector3(4, 3.4, 3.4))])
	bar(Vector3(26, 21, 50.5), Vector3(50, 21, 50.5), 0.6, paint(Color("e8c070"), 0.15, 1.0))
	box(Vector3(38, 2, 50.2), Vector3(17, 19, 1.4), mat("Fabric085", Color("e89a8a"), 5.0), 0, Vector3.ZERO, false, 0.4)
	sign_text("WASH YOUR HANDS", Vector3(-6, 16, 50.4), 180, Color("4fa8b0"), 0.075, 0.9)


func start() -> void:
	_plug = Node3D.new()
	add_child(_plug)
	# A chain from the taps down into the water: it jerks when the plug goes.
	var t := TorusMesh.new()
	t.inner_radius = 0.13
	t.outer_radius = 0.23
	var links := []
	for i in 22:
		var k := i / 21.0
		var p := Vector3(1.4, 2.3, -11.4).lerp(Vector3(1.4, -0.4, -8.0), k) - Vector3.UP * sin(k * PI) * 0.5
		links.append(Transform3D(Basis(Vector3.FORWARD, 0.9) * Basis(Vector3.RIGHT, PI * 0.5 * (i % 2)), p))
	many(t, paint(Color("e8c070"), 0.15, 1.0), links).reparent(_plug)


## Every 27 s: gurgle at 14, the bath turns from 16 to 21.5 and pulls toward the hole beside the sponge, then calms.
func tick(dt: float) -> void:
	for q: Array in _floats:
		var b: AnimatableBody3D = q[0]
		var home: Vector3 = q[1]
		b.position = home + Vector3(sin(time * 0.5 + q[2]) * 0.18, sin(time * 1.4 + q[2]) * 0.07, cos(time * 0.45 + q[2]) * 0.18)
		b.rotation = Vector3(sin(time * 1.1 + q[2]) * 0.03, 0, cos(time * 0.9 + q[2]) * 0.03)
	if not Game.rules.hazards:
		return
	var t := fmod(time, EVERY)
	if now_is("warn", EVERY, 14.0):
		arena.announced.emit("PLUG!", AQUA)
		Sfx.at("water", Vector3.ZERO, 4.0, 0.6)
	var pull := smoothstep(16.0, 17.2, t) * (1.0 - smoothstep(20.8, 21.8, t))
	var early := smoothstep(14.0, 16.0, t) * (1.0 - smoothstep(20.8, 21.8, t))
	_plug.position = Vector3(0, absf(sin(t * 18.0)) * 0.25 * (early if t < 16.0 else 0.0), 0)
	_water_mat.set_shader_parameter("foamy", 0.5 + early * 0.5)
	# The sheet is oval: turn its pattern, not the sheet.
	_turn = fmod(_turn - early * 2.9 * dt, 12.0)
	_water_mat.set_shader_parameter("turn", _turn)
	_water.position.y = 0.72 - early * 0.1
	if pull <= 0.0:
		return
	for f in arena.fighters:
		var p := f.global_position
		if p.y > 0.75 or not f.alive():
			continue
		var r := Vector2(p.x, p.z).length()
		var inward := -Vector3(p.x, 0, p.z).normalized()
		carry(f, (inward.cross(Vector3.UP) * 6.5 + inward * 3.2) * pull, dt)
		# The water grinds you down while it has you
		if arena.host() and int(t * 60.0) % 60 == 0 and r < 13.0:
			arena.map_hit(f, 4.0, inward.cross(Vector3.UP) * 7.0 + Vector3.UP * 2.0, "GLUG")
