extends MapKit
## A family pizza parlour an hour after closing. Chequered floor, booths, a mezzanine, a kitchen pass, and at the far end a
## brick oven the size of a house. Gimmick: the lights fail, the oven breathes in, pulls everybody closer, and blows.

const RED := Color("ff4a2e")
const GOLD := Color("ffb14a")
const BLUE := Color("36c6ff")
const W := 20.0
const D := 15.0
const UP := 5.3
const EVERY := 25.0
const MOUTH := Vector3(0, 1.0, -12.6)

var _fire: OmniLight3D
var _core: MeshInstance3D
var _dim: Array = []
var _mark: MeshInstance3D
var _jet: GPUParticles3D
var _pull: GPUParticles3D
var _hit := {}


func build() -> void:
	title = "Midnight Slice"
	info = "The oven is hungry. When the lights go out, get away from it."
	indoors = true
	size = 21.0
	orbit = Vector3(5, 8, 13.5)
	middle = Vector3(0, 2.8, 6.4)
	spawns = [Vector3(-0.6, 0.1, 2.1), Vector3(-9.6, 0.1, 0.4), Vector3(-3.6, 0.1, -5.9), Vector3(8.6, 0.1, 8.9), Vector3(-7.3, 0.1, 9.1), Vector3(0.3, 5.4, 11.2), Vector3(15.2, 5.4, -7.4),
		Vector3(16.2, 5.4, 1.9), Vector3(-15.1, 5.4, -7.7), Vector3(10.4, 5.4, 11.2), Vector3(5.6, 0.1, -8.2), Vector3(-16.2, 5.4, 2.6)]
	looks = [-15, -90, -150, 45, -45, 0, 120, 90, -120, 45, 150, -75]
	drink_spots = [Vector3(0, 0, 3), Vector3(-17, UP, 3), Vector3(17, UP, 3)]
	king_spots = [Vector3(0, 0, 3), Vector3(-13, 0, 6), Vector3(13, 0, 6), Vector3(0, UP, 12.5)]
	_light()
	_room()
	_oven()
	_mezzanine()
	_furniture()
	pack()


func _light() -> void:
	heavens(Color("04060f"), Color("121a33"), Color("2a2036"), {"stars": 0.6, "clouds": 0.3, "moon_dir": Vector3(0.5, 0.6, 0.5)}, {"volumetric_fog_density": 0.01, "volumetric_fog_albedo": Color("d8b0a0")})
	ambient(Color("8a7aa8"), 1.3)
	sun(-62, 28, Color("9fb4ff"), 0.7, 1.0)
	_dim.append(spot(Vector3(-9, 10.5, 5), Vector3(-4, 0, 3), Color("ffd0a0"), 9.0, 36.0, 20.0, true, 1.2))
	_dim.append(spot(Vector3(9, 10.5, 5), Vector3(4, 0, 3), Color("ffd0a0"), 9.0, 36.0, 20.0, true, 1.2))
	bounce(Vector3(0, 4.5, 0), Vector3(W * 2, 14, D * 2))
	dust(Vector3(0, 4, 0), Vector3(34, 7, 26), Color(1, 0.8, 0.6, 0.45), 140)


func _room() -> void:
	# Chequered floor laid as two sets of tiles
	floor_at(Vector3(0, -0.02, 0), Vector3(W * 2, 1.4, D * 2), ground("Marble021", Color("d8cdbb"), 2.6, {"damp": 0.55, "dirt": 0.3}))
	var list := []
	for i in 20:
		for k in 15:
			if (i + k) % 2 == 0:
				list.append(at(Vector3(-W + 1.0 + i * 2.0, -0.012, -D + 1.0 + k * 2.0)))
	many(bevel_box(Vector3(1.97, 0.024, 1.97), 0.006), ground("Marble021", Color("7a1f24"), 2.2, {"damp": 0.6, "dirt": 0.5}), list, [], false)
	var brick := ground("Plaster003", Color("4f9a94"), 3.4, {"dirt": 0.5, "stain": Color("2c5a5c")})
	var tile := mat("Tiles142", Color("efe6d4"), 1.3, {"roughness": 0.3})
	var trim := mat("Wood095", Color("d8b88c"), 1.6, {"roughness": 0.5})
	var chrome := paint(Color("d8dbe2"), 0.18, 1.0)
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * (W + 0.4), -1, 0), Vector3(0.8, 11, D * 2 + 1.6), brick)
		box(Vector3(s * (W - 0.05), 0, 0), Vector3(0.12, 1.5, D * 2), tile, 0, Vector3.ZERO, false)
		box(Vector3(s * (W - 0.1), 1.5, 0), Vector3(0.22, 0.09, D * 2), chrome, 0, Vector3.ZERO, false, 0.02)
		box(Vector3(s * (W - 0.1), 0, 0), Vector3(0.24, 0.2, D * 2), trim, 0, Vector3.ZERO, false)
		box(Vector3(s * (W + 0.1), 9.8, 0), Vector3(0.9, 0.4, D * 2 + 1.0), trim, 0, Vector3.ZERO, false)
		for z: float in [-9.0, -1.0, 7.0, 14.6]:
			box(Vector3(s * (W - 0.18), 0, z), Vector3(0.45, 9.9, 0.7), brick, 0, Vector3.ZERO, false)
		unseen(Vector3(s * (W + 0.4), 9, 0), Vector3(0.8, 14, D * 2))
	for s: float in [-1.0, 1.0]:
		box(Vector3(0, -1, s * (D + 0.4)), Vector3(W * 2 + 1.6, 11, 0.8), brick)
		box(Vector3(0, 9.8, s * (D + 0.1)), Vector3(W * 2 + 1.6, 0.4, 0.9), trim, 0, Vector3.ZERO, false)
		unseen(Vector3(0, 9, s * (D + 0.4)), Vector3(W * 2, 14, 0.8))
	box(Vector3(0, 0, D - 0.05), Vector3(W * 2, 1.5, 0.12), tile, 0, Vector3.ZERO, false)
	# Shopfront: tall windows with the wet street behind them
	for x: float in [-13.5, -4.5, 4.5, 13.5]:
		window(Vector3(x, UP + 0.9, D - 0.03), Vector2(5.4, 3.4), 180, trim, glow(Color("16264a"), 0.9), Vector2i(4, 2))
	for x: float in [-12.0, 0.0, 12.0]:
		box(Vector3(x, 9.7, 0), Vector3(0.35, 0.5, D * 2), trim, 0, Vector3.ZERO, false)
	# Neon
	sign_text("MIDNIGHT", Vector3(-9.6, 7.6, -D + 0.5), 0, Color("ff3a20"), 0.016, 2.0)
	sign_text("SLICE", Vector3(9.6, 7.6, -D + 0.5), 0, Color("ff3a20"), 0.016, 2.0)
	for s: float in [-1.0, 1.0]:
		lamp(Vector3(s * 9.6, 7.4, -D + 2.4), Color("ff5a34"), 6.0, 10.0)
		box(Vector3(s * 9.6, 6.1, -D + 0.12), Vector3(9.0, 0.09, 0.09), glow(GOLD, 2.0), 0, Vector3.ZERO, false, 0.01)
		box(Vector3(s * 9.6, 9.1, -D + 0.12), Vector3(9.0, 0.09, 0.09), glow(GOLD, 2.0), 0, Vector3.ZERO, false, 0.01)
		for z: float in [-5.0, 11.0]:
			lathe([Vector2(0.05, 0), Vector2(0.24, 0.1), Vector2(0.3, 0.4), Vector2(0.05, 0.42)], Vector3(s * (W - 0.5), 7.2, z), glow(Color("ffd0a0"), 2.2), false, 16)
			lamp(Vector3(s * (W - 1.5), 7.6, z), GOLD, 4.0, 9.0)
	sign_text("OPEN LATE", Vector3(-W + 0.35, 7.0, 3), 90, BLUE, 0.009, 1.8)
	sign_text("NO REFUNDS", Vector3(W - 0.35, 7.0, 3), -90, Color("ff3f8f"), 0.009, 1.8)
	lamp(Vector3(-W + 1.6, 7, 3), BLUE, 4.0, 10.0)
	lamp(Vector3(W - 1.6, 7, 3), Color("ff3f8f"), 4.0, 10.0)


func _oven() -> void:
	var brick := ground("Bricks104", Color("c07a5c"), 2.2, {"dirt": 0.8, "stain": Color("4a2a22")})
	var stone := ground("Concrete047A", Color("9a8578"), 2.0, {"dirt": 0.8})
	var iron := mat("Metal063", Color("4a4448"), 1.4)
	# A domed front with an arched mouth 6 m wide, standing out from the north wall.
	var o := [Vector2(-3.1, 0), Vector2(-3.1, 1.6)]
	for i in 15:
		var a := PI * (1.0 - i / 14.0)
		o.append(Vector2(cos(a) * 3.1, 1.6 + sin(a) * 2.2))
	o.append_array([Vector2(3.1, 0), Vector2(6.6, 0), Vector2(6.6, 3.0)])
	for i in 17:
		var a := PI * i / 16.0
		o.append(Vector2(cos(a) * 6.6, 3.0 + sin(a) * 4.4))
	o.append(Vector2(-6.6, 0))
	extrude(o, 2.4, Vector3(0, 0, -13.6), brick)
	box(Vector3(0, 0, -14.8), Vector3(7, 4.6, 0.4), paint(Color("120806"), 0.9))
	# Voussoirs round the mouth, a ledge, an iron lintel, a chimney
	var stones := []
	for i in 15:
		var a := PI * i / 14.0
		var x := Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(cos(a) * 3.5, 1.6 + sin(a) * 2.6, -12.3))
		stones.append(x)
	many(bevel_box(Vector3(0.62, 0.95, 0.5), 0.06), stone, stones)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			box(Vector3(s * 3.5, i * 0.55, -12.3), Vector3(0.95, 0.52, 0.5), stone, 0, Vector3.ZERO, false, 0.06)
		box(Vector3(s * 5.4, 0, -12.2), Vector3(1.2, 2.2, 0.8), stone, 0, Vector3.ZERO, true, 0.1)
		lathe([Vector2(0.02, 0), Vector2(0.34, 0), Vector2(0.4, 0.9), Vector2(0.28, 1.1), Vector2(0.3, 1.2), Vector2(0.02, 1.2)], Vector3(s * 5.4, 2.2, -12.2), iron, false, 20)
	box(Vector3(0, 0, -12.0), Vector3(6.0, 0.18, 0.9), stone, 0, Vector3.ZERO, true, 0.06)
	lathe([Vector2(2.4, 7.0), Vector2(1.5, 8.4), Vector2(1.3, 13.5), Vector2(1.7, 13.8), Vector2(1.7, 14.4), Vector2(0.1, 14.4)], Vector3(0, 0, -14.2), brick, false, 24)
	for y: float in [8.8, 11.0, 13.0]:
		lathe([Vector2(1.36, y), Vector2(1.56, y + 0.04), Vector2(1.56, y + 0.26), Vector2(1.36, y + 0.3)], Vector3(0, 0, -14.2), iron, false, 24)
	# Logs and coals
	for i in 9:
		var x := -2.2 + i * 0.55
		var n := bar(Vector3(x - 0.7, 0.35 + (i % 3) * 0.22, -13.8), Vector3(x + 0.7, 0.45 + (i % 2) * 0.25, -13.3), 0.17, mat("Wood095", Color("3a2018"), 0.8))
		n.name = "Log"
	var coals := []
	for i in 60:
		coals.append(at(Vector3(rng.randf_range(-2.8, 2.8), 0.16 + rng.randf() * 0.15, rng.randf_range(-14.3, -12.9)), rng.randf() * 360, Vector3.ONE * rng.randf_range(0.2, 0.45)))
	many(rock_mesh(1), glow(Color("ff4a12"), 2.2), coals, [], false)
	var q := QuadMesh.new()
	q.size = Vector2(6.2, 3.7)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Fx.dot()
	m.albedo_color = Color(1.0, 0.32, 0.08, 0.7)
	q.material = m
	_core = MeshInstance3D.new()
	_core.mesh = q
	add_child(_core)
	_core.position = Vector3(0, 1.4, -13.0)
	_fire = lamp(Vector3(0, 1.8, -11.0), Color("ff7a30"), 9.0, 15.0, true)
	weather("embers", Vector3(0, 1.0, -13.2), Vector3(5, 0.6, 1), 70, Color(1, 0.55, 0.2, 0.9))
	_flames(Vector3(0, 0.4, -13.6))
	unseen(Vector3(0, 0, -12.9), Vector3(6.4, 4.4, 0.5))


func _flames(at_: Vector3) -> void:
	for i in 7:
		var p := GPUParticles3D.new()
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = 0.3
		m.direction = Vector3.UP
		m.spread = 12.0
		m.gravity = Vector3(0, 2.2, 0)
		m.initial_velocity_min = 0.8
		m.initial_velocity_max = 1.8
		m.angle_max = 360.0
		var sc := Curve.new()
		sc.add_point(Vector2(0, 0.5))
		sc.add_point(Vector2(0.25, 1.0))
		sc.add_point(Vector2(1, 0.0))
		var ct := CurveTexture.new()
		ct.curve = sc
		m.scale_curve = ct
		p.process_material = m
		p.amount = 14
		p.lifetime = 1.0
		p.preprocess = 1.0
		var q := QuadMesh.new()
		q.size = Vector2(1.1, 1.1)
		var s := StandardMaterial3D.new()
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		s.albedo_texture = Fx.puff()
		s.albedo_color = Color(1.0, 0.36 + (i % 3) * 0.08, 0.08, 0.6)
		q.material = s
		p.draw_pass_1 = q
		p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
		add_child(p)
		p.position = at_ + Vector3(-2.1 + i * 0.7, 0, 0)


func _mezzanine() -> void:
	var boards := ground("WoodFloor064", Color("a8744f"), 2.4, {"damp": 0.35, "dirt": 0.5})
	var trim := mat("Wood095", Color("d8b88c"), 1.6, {"roughness": 0.5})
	var chrome := paint(Color("d8dbe2"), 0.18, 1.0)
	# Cream boards under the upper floor, so the ceiling there is light
	var cream := paint(Color("efe2c8"), 0.8)
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * (W - 2.5), UP - 0.39, 3.0), Vector3(4.9, 0.04, 23.9), cream, 0, Vector3.ZERO, false, 0.005)
	box(Vector3(0, UP - 0.39, D - 2.5), Vector3(W * 2 - 10, 0.04, 4.9), cream, 0, Vector3.ZERO, false, 0.005)
	for s: float in [-1.0, 1.0]:
		floor_at(Vector3(s * (W - 2.5), UP, 3.0), Vector3(5, 0.35, 24), boards)
		box(Vector3(s * (W - 5.02), UP - 0.62, 3.0), Vector3(0.2, 0.7, 24), trim, 0, Vector3.ZERO, false)
		box(Vector3(s * (W - 5.14), UP - 0.2, 3.0), Vector3(0.05, 0.07, 24), glow(BLUE if s < 0 else Color("ff3f8f"), 2.2), 0, Vector3.ZERO, false, 0.01)
		rail(Vector3(s * (W - 4.95), UP, -3.0), Vector3(s * (W - 4.95), UP, 5.0), chrome, 0.95, 1.0)
		for z: float in [-8.6, -1.0, 6.6]:
			cyl(Vector3(s * (W - 4.8), 0, z), 0.17, UP - 0.35, trim, -1, true, 16)
			cyl(Vector3(s * (W - 4.8), 0, z), 0.27, 0.25, chrome, 0.2, false, 16)
		stairs(Vector3(s * 7.4, 0, -7.2), Vector3(s * (W - 5), UP, -7.2), 2.8, trim)
	floor_at(Vector3(0, UP, D - 2.5), Vector3(W * 2 - 10, 0.35, 5), boards)
	box(Vector3(0, UP - 0.62, D - 5.02), Vector3(W * 2 - 10, 0.7, 0.2), trim, 0, Vector3.ZERO, false)
	box(Vector3(0, UP - 0.2, D - 5.14), Vector3(W * 2 - 10, 0.07, 0.05), glow(GOLD, 2.0), 0, Vector3.ZERO, false, 0.01)
	rail(Vector3(-14.4, UP, D - 4.95), Vector3(-9, UP, D - 4.95), chrome, 0.95, 1.0)
	rail(Vector3(9, UP, D - 4.95), Vector3(14.4, UP, D - 4.95), chrome, 0.95, 1.0)
	for x: float in [-7.0, 7.0]:
		cyl(Vector3(x, 0, D - 4.8), 0.17, UP - 0.35, trim, -1, true, 16)
	for x: float in [-9.0, 0.0, 9.0]:
		lamp(Vector3(x, 3.4, D - 2.6), GOLD, 2.4, 7.5)
		cyl(Vector3(x, 3.65, D - 2.6), 0.42, 0.3, paint(Color("a82a24"), 0.3), 0.1, false, 20)
		ball(Vector3(x, 3.62, D - 2.6), 0.13, glow(Color("ffd9a0"), 4.0))
	for p: Vector3 in [Vector3(-W + 2.4, UP + 2.6, 8.5), Vector3(W - 2.4, UP + 2.6, 8.5), Vector3(-6, UP + 2.8, D - 2.2), Vector3(6, UP + 2.8, D - 2.2)]:
		lamp(p, Color("ffd9b0"), 3.0, 8.5)
	jump_pad(Vector3(-4.6, 0, 8.4), Vector3(-3, UP, 12.4), 1.8, GOLD)
	jump_pad(Vector3(4.6, 0, 8.4), Vector3(3, UP, 12.4), 1.8, GOLD)


func _furniture() -> void:
	var red := mat("Leather037", Color("b0262a"), 0.8, {"roughness": 0.4})
	var top := mat("Marble021", Color("e8dcc8"), 1.4, {"roughness": 0.2})
	var chrome := paint(Color("d8dbe2"), 0.18, 1.0)
	# Booths under the mezzanine
	for s: float in [-1.0, 1.0]:
		for z: float in [2.8, 10.4]:
			for b: float in [-1.0, 1.0]:
				box(Vector3(s * (W - 1.5), 0, z + b * 1.25), Vector3(2.4, 0.5, 0.7), red, 0, Vector3.ZERO, true, 0.1)
				box(Vector3(s * (W - 1.5), 0.45, z + b * 1.55), Vector3(2.4, 0.85, 0.22), red, 0, Vector3.ZERO, true, 0.09)
			box(Vector3(s * (W - 1.45), 0.82, z), Vector3(2.2, 0.08, 1.1), top)
			cyl(Vector3(s * (W - 1.45), 0, z), 0.08, 0.82, chrome, -1, false, 12)
			_pizza(Vector3(s * (W - 1.6), 0.9, z), 0.36)
			lamp(Vector3(s * (W - 1.8), 2.9, z), GOLD, 2.2, 6.0)
			cyl(Vector3(s * (W - 1.8), 3.1, z), 0.36, 0.26, paint(Color("a82a24"), 0.3), 0.08, false, 20)
	# Arcade cabinets between the booths
	for s: float in [-1.0, 1.0]:
		for i in 2:
			var z := 5.7 + i * 1.5
			var c: Color = [BLUE, Color("ff3f8f"), Color("8aff5a"), GOLD][i + (2 if s > 0 else 0)]
			var o := [Vector2(-0.45, 0), Vector2(0.45, 0), Vector2(0.45, 0.95), Vector2(0.62, 1.05), Vector2(0.2, 1.3), Vector2(0.1, 1.85), Vector2(0.45, 1.95), Vector2(0.45, 2.2), Vector2(-0.45, 2.2)]
			extrude(o, 0.9, Vector3(s * (W - 0.7), 0, z), paint(Color("201a34"), 0.35), 0.0 if s < 0 else 180.0)
			box(Vector3(s * (W - 0.86), 1.3, z), Vector3(0.05, 0.55, 0.72), glow(c, 1.6), 0, Vector3(0, 0, s * -10.0), false, 0.01)
			box(Vector3(s * (W - 1.17), 1.97, z), Vector3(0.05, 0.2, 0.82), glow(c, 2.0), 0, Vector3.ZERO, false, 0.01)
			lamp(Vector3(s * (W - 1.7), 1.5, z), c, 1.2, 4.0)
	# Tables in the open, set with pizza; prep counters by the oven
	for p: Vector3 in [Vector3(-8.5, 0, 2.6), Vector3(8.5, 0, 2.6)]:
		cyl(p + Vector3.UP * 0.86, 0.95, 0.08, top)
		cyl(p, 0.09, 0.86, chrome)
		cyl(p, 0.5, 0.05, chrome, 0.4, false)
		_pizza(p + Vector3.UP * 0.94, 0.6)
		for a in 3:
			loose("stool", p + Vector3(cos(a * 2.1 + 0.5) * 1.6, 0, sin(a * 2.1 + 0.5) * 1.6))
	var steel := mat("Metal049A", Color("c8ccd4"), 1.6)
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 11.0, 0, -11.6), Vector3(5.0, 0.95, 1.2), steel)
		box(Vector3(s * 11.0, 0.95, -11.6), Vector3(5.2, 0.07, 1.4), top)
		for i in 4:
			_pizza(Vector3(s * 11.0 - 1.7 + i * 1.1, 1.02, -11.6), 0.4)
		box(Vector3(s * 11.0, 2.6, -14.6), Vector3(6.0, 0.08, 0.7), steel, 0, Vector3.ZERO, false, 0.02)
		for i in 9:
			cyl(Vector3(s * 11.0 - 2.6 + i * 0.65, 2.68, -14.6), 0.16, 0.42, paint([Color("c23a2a"), Color("d8c8a0"), Color("4a7a3a")][i % 3], 0.35, 0.2), -1, false, 14)
		for i in 5:
			cyl(Vector3(s * 11.0 - 2.0 + i * 1.0, 1.8, -14.75), 0.3, 0.04, steel, 0.3, false, 20).rotation_degrees.x = 90
	for p: Vector3 in [Vector3(-18.6, 0, -13.4), Vector3(18.6, 0, -13.4), Vector3(-2, UP, 13.8), Vector3(18.8, UP, 13.4), Vector3(-18.8, UP, -7.8)]:
		loose("keg", p)
	for p: Vector3 in [Vector3(-7.4, 0, -12.8), Vector3(7.4, 0, -12.8), Vector3(-12, 0, 12.8), Vector3(12, 0, 12.8), Vector3(2, UP, 13.6), Vector3(18.8, UP, -7.6)]:
		loose("crate", p, rng.randf() * 50)


func _pizza(at_: Vector3, r: float) -> void:
	cyl(at_, r, 0.03, paint(Color("b8bcc4"), 0.25, 1.0), r * 1.04, false, 24)
	cyl(at_ + Vector3.UP * 0.03, r * 0.94, 0.05, paint(Color("c98a45"), 0.85), r * 0.9, false, 24)
	cyl(at_ + Vector3.UP * 0.075, r * 0.8, 0.012, paint(Color("e8b04a"), 0.5), -1, false, 24)
	var list := []
	for i in 9:
		var a := i * 2.4
		list.append(at(at_ + Vector3(cos(a), 0, sin(a)) * r * 0.72 * sqrt((i + 0.4) / 9.0) + Vector3.UP * 0.09, 0, Vector3(r * 0.13, 0.012, r * 0.13)))
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 1.0
	c.radial_segments = 12
	many(c, paint(Color("a8261c"), 0.45), list, [], false)


func start() -> void:
	_mark = danger(Vector3(0, 0, -7.6), Vector2(15.0, 9.0), RED)
	_pull = weather("sand", Vector3(0, 1.5, -3), Vector3(16, 3, 14), 260, Color(1, 0.6, 0.35, 0.35))
	_pull.rotation.y = PI * 0.5
	_pull.emitting = false
	_jet = weather("embers", Vector3(0, 1.6, -11), Vector3(5, 2.5, 1), 500, Color(1, 0.5, 0.15, 1.0))
	var m := _jet.process_material as ParticleProcessMaterial
	m.direction = Vector3(0, 0.12, 1)
	m.spread = 32.0
	m.initial_velocity_min = 14.0
	m.initial_velocity_max = 30.0
	m.gravity = Vector3(0, -4, 0)
	_jet.lifetime = 0.8
	_jet.one_shot = true
	_jet.explosiveness = 0.85
	_jet.preprocess = 0.0
	_jet.emitting = false


## Every 25 s: dark at 13, pulls from 15 to 17.6, blows at 17.6.
func tick(dt: float) -> void:
	var flick := 1.0 + 0.16 * sin(time * 9.0) + 0.1 * sin(time * 23.0)
	if not Game.rules.hazards:
		_fire.light_energy = 9.0 * flick
		return
	var t := fmod(time, EVERY)
	if now_is("warn", EVERY, 13.0):
		_hit.clear()
		arena.announced.emit("THE OVEN IS HUNGRY!", RED)
		Sfx.at("power_down", MOUTH, 2.0)
	var dark := smoothstep(13.0, 13.4, t) * (1.0 - smoothstep(18.4, 19.4, t))
	var suck := smoothstep(15.0, 15.4, t) if t < 17.6 else 0.0
	for l: Light3D in _dim:
		l.light_energy = 9.0 * (1.0 - dark * 0.93)
	env.ambient_light_energy = 1.3 - dark * 0.8
	_fire.light_energy = (9.0 + dark * 9.0 + suck * 8.0) * flick
	_core.scale = Vector3.ONE * (1.0 + suck * 0.35 + 0.05 * sin(time * 11.0))
	warn(_mark, clampf((t - 14.0) / 3.6, 0.0, 1.0) if t > 14.0 and t < 17.6 else 0.0)
	_pull.emitting = suck > 0.0
	if suck > 0.0:
		for f in arena.fighters:
			var d := (MOUTH - f.global_position) * Vector3(1, 0, 1)
			if f.global_position.y < 3.0 and d.length() > 1.8:
				carry(f, d.normalized() * suck * clampf(9.0 - d.length() * 0.22, 3.0, 7.2), dt)
	if now_is("blow", EVERY, 17.6):
		_jet.restart()
		_jet.emitting = true
		Sfx.at("explosion", MOUTH, 3.0)
		arena.fx.explosion(Vector3(0, 1.8, -10.5), 5.0, Color("ff7a2a"))
		for v: Variant in arena.views:
			v.shake_at(MOUTH, 0.7)
		for f in arena.fighters:
			if arena.host() and f.alive() and absf(f.global_position.x) < 7.5 and f.global_position.z < -3.1 and f.global_position.y < 3.5:
				arena.map_hit(f, 14.0, (Vector3(f.global_position.x * 0.12, 0, 1).normalized() * 20.0 + Vector3.UP * 9.0), "WELL DONE")
