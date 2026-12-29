extends MapKit
## The lowest floor of a secret laboratory: a white ring round a reactor core, a pit floor below it, glass offices above.
## Gimmick: gravity gives out for five seconds, then comes back with a shock over the lower floor.

const CORE := Color("4dd8ff")
const WARN := Color("ff8a2a")
const SICK := Color("8affc0")
const LOW := -2.6
const UP := 4.7
const EVERY := 24.0

var _rings: Array[Node3D] = []
var _heart: MeshInstance3D
var _core_light: OmniLight3D
var _alarms: Array[OmniLight3D] = []
var _bits: Array[Node3D] = []
var _mark: MeshInstance3D
var _floaty := false


func build() -> void:
	title = "Sublevel Nine"
	info = "Do not touch the reactor. When gravity fails, come down somewhere high."
	indoors = true
	size = 21.0
	orbit = Vector3(11, 8, 15)
	middle = Vector3(0, 2.5, 0)
	spawns = [Vector3(-11.1, 0.1, 2.4), Vector3(11.3, 0.1, 2.9), Vector3(1, 0.1, -9.4), Vector3(11.5, 0.1, -6.6), Vector3(-8.7, 0.1, -10.6), Vector3(2, 0.1, 10), Vector3(-7.5, 0.1, 11.4),
		Vector3(-4.5, 4.8, 12.6), Vector3(-4.4, 4.8, -13.2), Vector3(7.3, 4.8, -12.9), Vector3(6.2, 4.8, 12.8), Vector3(13.3, 0.1, 12.1), Vector3(-17.2, 0.1, 9.2), Vector3(-18.9, 0.1, -3.2)]
	looks = [-105, 105, -150, 90, -165, -15, -60, -45, -135, -180, 0, 45, -60, -105]
	drink_spots = [Vector3(0, LOW, 7.0), Vector3(-16, 0, 0), Vector3(16, 0, 0)]
	king_spots = [Vector3(0, LOW, 7), Vector3(-16, 0, 0), Vector3(16, 0, 0), Vector3(0, UP, -13)]
	_light()
	_floors()
	_walls()
	_core()
	_kit()
	pack()


func _light() -> void:
	heavens(Color("020306"), Color("05080e"), Color("0a121c"), {"stars": 0.0, "moon_glow": 0.0, "moon_size": 0.0, "clouds": 0.0}, {"volumetric_fog_density": 0.014, "volumetric_fog_albedo": Color("b8e8ff")})
	ambient(Color("90acc8"), 1.1)
	bounce(Vector3(0, 3, 0), Vector3(44, 18, 36))
	for x: float in [-12.0, 12.0]:
		spot(Vector3(x, 9.4, 0), Vector3(x * 1.15, 0, 0), Color("dcecff"), 8.0, 52.0, 18.0, true, 0.8)


func _floors() -> void:
	var white := ground("Concrete047A", Color(1.25, 1.3, 1.36), 3.4, {"damp": 0.7, "dirt": 0.35, "wet": 0.16})
	var dark := ground("MetalPlates013", Color(1.35, 1.45, 1.55), 2.4, {"damp": 0.15, "dirt": 0.3})
	var edge := paint(Color("e8a03a"), 0.5)
	# The pit: a square floor 18 m wide round the core. The ring: 21 x 17 around it.
	floor_at(Vector3(0, LOW, 0), Vector3(20, 0.8, 18.4), dark)
	for s: float in [-1.0, 1.0]:
		floor_at(Vector3(s * 14.9, 0, 0), Vector3(11.0, 3.4, 33), white)
		floor_at(Vector3(0, 0, s * 12.8), Vector3(18.8, 3.4, 7.4), white)
		box(Vector3(s * 9.36, -0.08, 0), Vector3(0.18, 0.1, 18.2), edge, 0, Vector3.ZERO, false, 0.02)
		box(Vector3(0, -0.08, s * 9.06), Vector3(18.8, 0.1, 0.18), edge, 0, Vector3.ZERO, false, 0.02)
		box(Vector3(s * 9.34, -0.5, 0), Vector3(0.06, 0.08, 18.2), glow(CORE, 1.8), 0, Vector3.ZERO, false, 0.01)
		# Wide steps in the middle of all four sides
		stairs(Vector3(s * 5.6, LOW, 0), Vector3(s * 9.45, 0, 0), 5.0, dark)
		stairs(Vector3(0, LOW, s * 5.3), Vector3(0, 0, s * 9.15), 5.0, dark)
	# Black and yellow along the pit's lip
	var list := []
	for i in 30:
		for s: float in [-1.0, 1.0]:
			if absf(-9.0 + i * 0.62) > 2.6:
				list.append(at(Vector3(-9.0 + i * 0.62, 0.006, s * 9.35), 30))
				if i < 29:
					list.append(at(Vector3(s * 9.65, 0.006, -9.0 + i * 0.62), 60))
	many(bevel_box(Vector3(0.18, 0.012, 0.5), 0.003), paint(Color("20222a"), 0.6), list, [], false)
	# Upper galleries, north and south, joined to the ring by stairs and pads
	for s: float in [-1.0, 1.0]:
		floor_at(Vector3(0, UP, s * 14.0), Vector3(25, 0.35, 5.2), dark)
		box(Vector3(0, UP - 0.62, s * 11.5), Vector3(25, 0.6, 0.2), paint(Color("d8e0e8"), 0.4), 0, Vector3.ZERO, false)
		box(Vector3(0, UP - 0.2, s * 11.37), Vector3(25, 0.07, 0.05), glow(SICK, 1.8), 0, Vector3.ZERO, false, 0.01)
		rail(Vector3(-11.5, UP, s * 11.55), Vector3(-4, UP, s * 11.55), paint(Color("c8d0d8"), 0.3, 0.8), 0.95, 1.2)
		rail(Vector3(4, UP, s * 11.55), Vector3(11.5, UP, s * 11.55), paint(Color("c8d0d8"), 0.3, 0.8), 0.95, 1.2)
		for x: float in [-11.8, -4.0, 4.0, 11.8]:
			box(Vector3(x, 0, s * 11.8), Vector3(0.4, UP - 0.3, 0.4), paint(Color("d8e0e8"), 0.4))
			box(Vector3(x, 0, s * 11.8), Vector3(0.56, 0.4, 0.56), edge, 0, Vector3.ZERO, false)
		stairs(Vector3(s * 18.6, 0, s * 4.2), Vector3(s * 18.6, UP, s * 12.6), 3.0, dark)
		floor_at(Vector3(s * 16.1, UP, s * 14.0), Vector3(8.0, 0.35, 3.0), dark)
		jump_pad(Vector3(s * -14.4, 0, s * 9.4), Vector3(s * -9, UP, s * 13.6), 2.0, SICK)


func _walls() -> void:
	var panel := ground("Concrete047A", Color(1.35, 1.45, 1.55), 4.0, {"dirt": 0.5, "stain": Color("6a7078")})
	var steel := paint(Color("8e9aa6"), 0.45, 0.2)
	var trim := paint(Color("2a3038"), 0.5, 0.5)
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 20.8, -3, 0), Vector3(0.8, 14, 34), panel)
		box(Vector3(0, -3, s * 16.9), Vector3(42.4, 14, 0.8), panel)
		unseen(Vector3(s * 20.8, 9, 0), Vector3(0.8, 12, 34))
		unseen(Vector3(0, 9, s * 16.9), Vector3(42, 12, 0.8))
		box(Vector3(s * 20.36, 0, 0), Vector3(0.12, 0.5, 33), trim, 0, Vector3.ZERO, false)
		for i in 7:
			var z := -14.4 + i * 4.8
			box(Vector3(s * 20.3, 0, z), Vector3(0.35, 11, 0.6), steel, 0, Vector3.ZERO, false)
			if i < 6:
				box(Vector3(s * 20.32, 5.9, z + 2.4), Vector3(0.1, 0.16, 3.6), glow(Color("d8ecff"), 1.8), 0, Vector3.ZERO, false, 0.02)
		for i in 9:
			box(Vector3(-19.2 + i * 4.8, 0, s * 16.4), Vector3(0.6, 11, 0.35), steel, 0, Vector3.ZERO, false)
		# Pipes along the top, in three thicknesses
		for k in 3:
			bar(Vector3(s * (19.9 - k * 0.1), 7.4 + k * 0.62, -16.5), Vector3(s * (19.9 - k * 0.1), 7.4 + k * 0.62, 16.5), 0.24 - k * 0.05, paint([Color("b85a3a"), Color("5a7a8a"), Color("c8a04a")][k], 0.4, 0.5))
		# Observation glass on the upper floors
		for x: float in [-8.0, 0.0, 8.0]:
			window(Vector3(x, UP + 1.0, s * 16.45), Vector2(6.0, 2.2), 0 if s < 0 else 180, trim, glow(Color("7ac8d8"), 0.5), Vector2i(3, 1))
		# Vault doors, shut for good
		var d := Vector3(s * 20.25, 0, 0)
		box(d, Vector3(0.3, 4.4, 5.6), trim, 0, Vector3.ZERO, false)
		for k in 2:
			box(d + Vector3(s * -0.16, 0.15, -1.3 + k * 2.6), Vector3(0.24, 4.0, 2.5), steel, 0, Vector3.ZERO, false, 0.1)
		sign_text("9", d + Vector3(s * -0.34, 2.3, 0), -90.0 * s, WARN, 0.017, 1.1, "BarlowCondensed-Bold")
	for x: float in [-13.0, -6.5, 6.5, 13.0]:
		box(Vector3(x, 10.4, 0), Vector3(0.5, 0.6, 33), trim, 0, Vector3.ZERO, false)
	for p: Vector3 in [Vector3(-19.4, 5.0, 14.6), Vector3(19.4, 5.0, -14.6), Vector3(-19.4, 5.0, -14.6), Vector3(19.4, 5.0, 14.6)]:
		cyl(p, 0.2, 0.32, glow(WARN, 2.0), 0.14, false, 16)
		_alarms.append(lamp(p + Vector3(-signf(p.x) * 0.8, 0.2, -signf(p.z) * 0.8), WARN, 0.0, 12.0))
	for s: float in [-1.0, 1.0]:
		box(Vector3(0, UP + 3.35, s * 16.14), Vector3(11.2, 1.0, 0.16), trim, 0, Vector3.ZERO, false)
	sign_text("DAYS WITHOUT INCIDENT: 0", Vector3(0, UP + 3.85, -16.02), 0, SICK, 0.0085, 1.5, "BarlowCondensed-Bold")
	sign_text("PLEASE DO NOT FLOAT", Vector3(0, UP + 3.85, 16.02), 180, WARN, 0.0085, 1.5, "BarlowCondensed-Bold")


func _core() -> void:
	# Glass cylinder with a knot of light; three hoops turn round it on struts, joined to floor and roof.
	var steel := mat("Metal049A", Color("98a4b0"), 1.2)
	var dark := paint(Color("20262e"), 0.4, 0.7)
	lathe([Vector2(0.02, 0), Vector2(3.0, 0), Vector2(2.9, 0.5), Vector2(2.3, 0.9), Vector2(2.2, 1.3), Vector2(0.02, 1.3)], Vector3(0, LOW, 0), steel, true, 40)
	lathe([Vector2(0.02, 0), Vector2(2.2, 0), Vector2(2.3, 0.5), Vector2(3.0, 1.0), Vector2(3.0, 6.0), Vector2(0.02, 6.0)], Vector3(0, 7.4, 0), steel, false, 40)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.5, 0.85, 1.0, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.03
	glass.metallic_specular = 0.9
	cyl(Vector3(0, LOW + 1.3, 0), 1.95, 8.7, glass, -1, true, 48)
	for i in 6:
		var a := i * TAU / 6.0
		bar(Vector3(cos(a) * 2.1, LOW + 1.0, sin(a) * 2.1), Vector3(cos(a) * 2.1, 7.6, sin(a) * 2.1), 0.09, dark)
	_heart = ball(Vector3(0, 2.4, 0), 0.9, glow(CORE, 3.5)).get_child(0)
	bar(Vector3(0, LOW + 1.3, 0), Vector3(0, 7.4, 0), 0.13, glow(CORE, 2.5))
	for i in 3:
		var t := TorusMesh.new()
		t.inner_radius = 1.15 + i * 0.2
		t.outer_radius = 1.27 + i * 0.2
		t.rings = 48
		t.ring_segments = 8
		_rings.append(_place(t, Vector3(0, 2.4, 0), Vector3.ZERO, paint(Color("d8a84a"), 0.25, 1.0), null))
	_core_light = lamp(Vector3(0, 2.4, 0), CORE, 7.0, 17.0, true)
	(_heart as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 4:
		var a := i * TAU / 4.0 + 0.78
		var o := Vector3(cos(a), 0, sin(a))
		bar(o * 2.6 + Vector3.UP * (LOW + 0.35), o * 9.5 + Vector3.UP * (LOW + 0.3), 0.26, paint(Color("5a7a8a"), 0.4, 0.5))
		lamp(o * 7.4 + Vector3.UP * (LOW + 1.4), CORE, 1.6, 6.0)
	for y: float in [LOW + 1.32, 7.3]:
		var t := TorusMesh.new()
		t.inner_radius = 1.98
		t.outer_radius = 2.2
		t.rings = 48
		_place(t, Vector3(0, y, 0), Vector3.ZERO, glow(CORE, 1.6), null)


func _kit() -> void:
	var white := paint(Color("d8e0e8"), 0.35)
	var dark := paint(Color("20262e"), 0.4, 0.6)
	# Consoles facing the core, specimen tanks along the walls
	for q: Array in [[Vector3(-12.6, 0, -4.8), 90.0], [Vector3(12.6, 0, 4.8), -90.0], [Vector3(-12.6, 0, 4.8), 90.0], [Vector3(12.6, 0, -4.8), -90.0]]:
		var b := Basis(Vector3.UP, deg_to_rad(q[1]))
		extrude([Vector2(-0.5, 0), Vector2(0.4, 0), Vector2(0.55, 0.85), Vector2(0.1, 1.15), Vector2(-0.5, 1.15)], 3.0, q[0], white, q[1] + 90.0 - 180.0)
		for i in 4:
			box(q[0] + b * Vector3(-1.05 + i * 0.7, 1.16, -0.2), Vector3(0.6, 0.36, 0.05), glow([CORE, SICK, WARN, CORE][i], 0.9), q[1], Vector3.ZERO, false, 0.01)
		lamp(q[0] + b * Vector3(0, 1.7, 0.6), CORE, 1.2, 4.0)
	for i in 6:
		var s := -1.0 if i < 3 else 1.0
		var z: float = [-12.0, -9.6, 12.0][i % 3] * s
		var p := Vector3(s * 19.2, 0, z)
		cyl(p, 0.75, 0.5, dark, 0.7, true, 24)
		var liquid := StandardMaterial3D.new()
		liquid.albedo_color = Color(SICK, 0.35)
		liquid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		liquid.emission_enabled = true
		liquid.emission = SICK
		liquid.emission_energy_multiplier = 0.35
		cyl(p + Vector3.UP * 0.5, 0.62, 2.2, liquid, -1, true, 24)
		cyl(p + Vector3.UP * 2.7, 0.72, 0.4, dark, 0.6, false, 24)
		# What floats inside: bottles, naturally
		var g := paint(Color("3a7a3a"), 0.1)
		cyl(p + Vector3.UP * 1.2, 0.14, 0.6, g, -1, false, 12)
		cyl(p + Vector3.UP * 1.8, 0.14, 0.18, g, 0.05, false, 12)
		cyl(p + Vector3.UP * 1.98, 0.05, 0.25, g, -1, false, 10)
		lamp(p + Vector3(-s * 1.1, 1.6, 0), SICK, 1.4, 4.5)
	for p: Vector3 in [Vector3(-10.6, 0, 9.8), Vector3(10.6, 0, -9.8), Vector3(-7.4, LOW, -7.6), Vector3(7.4, LOW, 7.6), Vector3(-11, UP, 15.4), Vector3(11, UP, -15.4)]:
		loose("keg", p)
	for p: Vector3 in [Vector3(-7.6, LOW, 7.4), Vector3(7.6, LOW, -7.4), Vector3(16, 0, 11.4), Vector3(-16, 0, -11.4), Vector3(0, UP, 15.6), Vector3(0, UP, -15.6), Vector3(10.6, 0, 10)]:
		loose("crate", p, rng.randf() * 50)
	dust(Vector3(0, 3, 0), Vector3(38, 8, 30), Color(0.7, 0.95, 1.0, 0.4), 120)
	# Papers and mugs that lift off when gravity goes
	for i in 34:
		var paper := i % 4 != 0
		var p := Vector3(rng.randf_range(-17, 17), 0.03, rng.randf_range(-15, 15))
		if absf(p.x) < 10.0 and absf(p.z) < 10.0:
			p.y = LOW + 0.03
		var n := box(p, Vector3(0.24, 0.01, 0.32), white, rng.randf() * 360, Vector3.ZERO, false, 0.002) if paper else cyl(p, 0.07, 0.15, paint(WARN, 0.4), -1, false, 12)
		n.set_meta("home", n.position)
		_bits.append(n)


func start() -> void:
	_mark = danger(Vector3(0, LOW, 0), Vector2(18.6, 18.0), CORE)


## Every 24 s: alarm at 12, no gravity from 14 to 18.6, shock on the lower floor at 19.
func tick(_dt: float) -> void:
	var t := fmod(time, EVERY) if Game.rules.hazards else 0.0
	var alarm := t > 12.0 and t < 19.0
	var float_now := t > 14.0 and t < 18.6
	for i in 3:
		_rings[i].rotation = Vector3(time * (0.7 + i * 0.3), time * (0.4 + i * 0.25), i * 1.0) * (2.2 if alarm else 1.0)
	var pulse := 1.0 + 0.1 * sin(time * 3.0) + (0.35 * sin(time * 14.0) if alarm else 0.0)
	_heart.scale = Vector3.ONE * pulse
	_core_light.light_energy = 7.0 * pulse
	for a in _alarms:
		a.light_energy = 7.0 * maxf(sin(time * 7.0), 0.0) if alarm else 0.0
	var lift := smoothstep(14.0, 16.0, t) * (1.0 - smoothstep(18.6, 18.9, t))
	for i in _bits.size():
		var home: Vector3 = _bits[i].get_meta("home")
		_bits[i].position = home + Vector3(sin(time + i), 0, cos(time * 0.8 + i)) * 0.25 * lift + Vector3.UP * lift * (1.2 + fmod(i * 0.37, 2.0))
		_bits[i].rotation = Vector3(i, i * 0.7, 0) * lift + Vector3(0, i, 0)
	if not Game.rules.hazards:
		return
	if now_is("warn", EVERY, 12.0):
		arena.announced.emit("GRAVITY FAILING!", WARN)
		Sfx.at("alarm", Vector3(0, 4, 0), 2.0)
	if float_now != _floaty:
		_floaty = float_now
		if float_now:
			Sfx.at("power_down", Vector3(0, 2, 0), 3.0)
	if now_is("float", EVERY, 14.0):
		for f in arena.fighters:
			if f.alive():
				f.buff("float", 4.6, {"gravity": 0.22})
				if f.is_local and f.is_on_floor():
					f.velocity.y = 3.5
	warn(_mark, clampf((t - 16.4) / 2.6, 0.0, 1.0) if t > 16.4 and t < 19.0 else 0.0)
	if now_is("shock", EVERY, 19.0):
		Sfx.at("explosion", Vector3(0, LOW, 0), 2.0, 1.3)
		arena.fx.ring(Vector3(0, LOW + 0.3, 0), 10.0, CORE, 0.5)
		for i in 8:
			var a := i * TAU / 8.0
			arena.fx.beam(Vector3(cos(a) * 2, 2.4, sin(a) * 2), Vector3(cos(a) * 8.5, LOW + 0.1, sin(a) * 8.0), CORE, 0.1, 0.25)
		for f in arena.fighters:
			var p := f.global_position
			if arena.host() and f.alive() and p.y < -1.0 and absf(p.x) < 9.4 and absf(p.z) < 9.2:
				arena.map_hit(f, 14.0, (p * Vector3(1, 0, 1)).normalized() * 13.0 + Vector3.UP * 15.0, "MELTDOWN")
