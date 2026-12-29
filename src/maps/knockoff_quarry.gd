extends MapKit
## Knockoff Quarry, our own stone-age town, where everything on sale is a fake: a pit of six-sided basalt columns with a market in it, homes in
## giant shells on the terrace round it, a streamer's cave with a stone computer, and in the middle a stone game cartridge as tall as a house.
## It never loads, so every 18 s something blows on it.

const PIT := 15.0 ## Radius of the floor,
const RIM := 25.4 ## and of the terrace.
const UP := 2.2 ## How high the terrace is.
const LID := 24.0
const EVERY := 18.0
const SAND := Color("e8c98a")
const TEAL := Color("4fd0b8")
const PINK := Color("ff7fa8")
const INK := Color("2c2038")

var _rock: Material
var _bone: Material
var _wood: Material
var _hide := []
var _label: Label3D
var _wall: SeeWall


func build() -> void:
	title = "Knockoff Quarry"
	info = "A stone-age town where everything is fake. When it won't load, hold on to something."
	size = 26.0
	kill_y = -8.0
	orbit = Vector3(13, 10, 21)
	_rock = mat("Concrete047A", Color(1.15, 1.15, 1.15), 2.4, {"vertex_color_use_as_albedo": true})
	_bone = mat("Plaster003", Color("f0e4c8"), 1.6, {"normal_scale": 0.5})
	_wood = mat("Wood095", Color("a88a6a"), 1.2)
	for c: Color in [Color("d86a4a"), Color("3fa39a"), Color("d9a63a"), Color("8a62b0")]:
		_hide.append(paint(c, 0.85))
	middle = Vector3(0, 1.2, 0)
	spawns = [Vector3(-9.7, 2.3, 12.7), Vector3(6.5, 2.3, 15), Vector3(14.5, 2.3, 7.6), Vector3(-5.1, 0.1, -0.9), Vector3(11.6, 2.3, -11), Vector3(-2.4, 2.3, -15.9), Vector3(-16.7, 2.3, -1.8),
		Vector3(-10.5, 2.3, -11.7), Vector3(2.9, 0.1, 4.3), Vector3(17.3, 2.3, -1.4), Vector3(-1, 2.3, 20.5), Vector3(4.6, 0.1, -5.7), Vector3(15.4, 2.3, 18.1), Vector3(7.4, 2.3, -19),
		Vector3(-17.3, 2.3, 7.8), Vector3(-10.7, 2.3, 21.9)]
	looks = [-30, 30, 60, -105, 120, -165, -90, -135, 75, 90, 0, 105, 45, 165, -60, -30]
	drink_spots = [Vector3(5.4, 0.1, 0), Vector3(18.5, UP + 0.1, 0), Vector3(-18.5, UP + 0.1, 0)]
	king_spots = [Vector3(-5.6, 0.1, 0), Vector3(17.6, UP + 0.1, 0), Vector3(-17.6, UP + 0.1, 0), Vector3(0, UP + 0.1, 18)]
	heavens(Color("4b4fa8"), Color("e08a9a"), Color("ffd59a"), {"stars": 0.15, "clouds": 0.5, "cloud_color": Color("ffc2a8"), "moon_size": 0.0}, {"volumetric_fog_enabled": false, "tonemap_exposure": 0.95, "ssao_intensity": 2.0})
	ambient(Color("c8b8dc"), 0.8)
	sun(-38, 35, Color("ffdcae"), 1.5, 1.0)
	_pit()
	_cartridge()
	for i in 6:
		_stall(i)
	for i in 4:
		_shell(i)
	_streamer()
	_more()
	_beyond()
	pack()


## Along the way out from the middle at `deg`.
static func _out(deg: float, r: float, y := 0.0) -> Vector3:
	return Vector3(cos(deg_to_rad(deg)) * r, y, sin(deg_to_rad(deg)) * r)


func _pit() -> void:
	cyl(Vector3(0, -1.5, 0), PIT + 2.0, 1.5, ground("Ground103", Color("e2c49a"), 3.0, {"dirt": 0.3}), -1, true, 48)
	# Columns: the terrace, and the cliffs that close the quarry in
	var hex := CylinderMesh.new()
	hex.top_radius = 0.98
	hex.bottom_radius = 1.0
	hex.height = 1.0
	hex.radial_segments = 6
	hex.rings = 1
	var list := []
	var tints := []
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.09
	for k in range(-24, 25):
		for i in range(-21, 22):
			var p := Vector2((i + (0.5 if k % 2 else 0.0)) * 1.74, k * 1.51)
			var r := p.length()
			if r < PIT + 0.5 or r > 35.0:
				continue
			var on_ramp := false
			for a in 4:
				var d := Vector2.from_angle(deg_to_rad(45.0 + a * 90.0))
				if absf(p.cross(d)) < 2.5 and p.dot(d) > 0.0 and r < PIT + 1.6:
					on_ramp = true
			if on_ramp:
				continue
			var top := UP + rng.randf_range(-0.03, 0.02)
			if r > RIM:
				top = UP + 2.0 + (r - RIM) * 1.0 + 2.6 * noise.get_noise_2dv(p * 2.0) + rng.randf_range(0, 1.6)
			list.append(at(Vector3(p.x, top * 0.5 - 0.5, p.y), 0, Vector3(1, top + 1.0, 1)))
			tints.append(Color("a99bc4").lerp(Color("e0b79c"), clampf(noise.get_noise_2dv(p * 1.3) + 0.5, 0.0, 1.0)) * rng.randf_range(0.85, 1.15))
	many(hex, _rock, list, tints)
	for i in 24:
		var pts := PackedVector3Array()
		for a: float in [i * 15.0, (i + 1) * 15.0]:
			for r: float in [PIT, RIM + 2.0]:
				for y: float in [-1.0, UP]:
					pts.append(_out(a, r, y))
		var c := ConvexPolygonShape3D.new()
		c.points = pts
		var body := StaticBody3D.new()
		var s := CollisionShape3D.new()
		s.shape = c
		body.add_child(s)
		add_child(body)
	for a in 4:
		var deg := 45.0 + a * 90.0
		ramp(_out(deg, 10.4), _out(deg, PIT + 0.6, UP), 4.4, _wood, 0.35)
		for s: float in [-1.0, 1.0]: # Ribs over every ramp
			var side := _out(deg + 90.0, 2.5 * s)
			var last := _out(deg, 13.6, 0.0) + side
			for i in 7:
				var t := (i + 1) / 7.0
				var next := _out(deg, 13.6, 5.2 * sin(t * PI * 0.5)) + side * (1.0 + 0.35 * sin(t * PI)) * (1.0 - t * t * 0.96)
				bar(last, next, 0.24 * (1.0 - t * 0.55), _bone, i < 3)
				last = next
	# Closed in, up to the lid
	var ends := []
	for i in 24:
		var mid := _out(i * 15.0 + 7.5, RIM + 1.0, -2.0)
		unseen(mid, Vector3(7.4, LID + 2.0, 2.0), 90.0 - (i * 15.0 + 7.5))
		var a := _out(i * 15.0, RIM + 0.05)
		var b := _out((i + 1) * 15.0, RIM + 0.05)
		ends.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
	_wall = SeeWall.new(ends, UP, LID)
	add_child(_wall)
	unseen(Vector3(0, LID, 0), Vector3(60, 2, 60)).name = "lid"


func _cartridge() -> void:
	var stone := ground("Concrete047A", Color("d8cbe8"), 2.2, {"dirt": 0.2})
	cyl(Vector3.ZERO, 3.9, 0.3, stone, 3.7, true, 6)
	var o: Array[Vector2] = [Vector2(-2.1, 0), Vector2(2.1, 0), Vector2(2.1, 5.2), Vector2(1.7, 5.8), Vector2(-1.4, 5.8), Vector2(-1.75, 5.45), Vector2(-2.1, 5.5)]
	extrude(o, 1.1, Vector3(0, 0.3, 0), stone, 0)
	for z: float in [-1.0, 1.0]:
		for i in 5:
			box(Vector3(0, 5.0 + i * 0.16, z * 0.55), Vector3(2.4, 0.06, 0.06), paint(INK), 0, Vector3.ZERO, false, 0.01)
		box(Vector3(0, 1.5, z * 0.56), Vector3(3.4, 3.2, 0.08), paint(Color("f3dfae"), 0.85), 0, Vector3.ZERO, false, 0.03)
		box(Vector3(0, 1.5, z * 0.59), Vector3(3.4, 0.7, 0.06), paint(TEAL, 0.8), 0, Vector3.ZERO, false, 0.01)
		var yaw := 0.0 if z > 0.0 else 180.0
		sign_text("9 IN 1", Vector3(0, 3.95, z * 0.63), yaw, Color("d8432c"), 0.0105, 1.0)
		sign_text("ALL SAME GAEM", Vector3(0, 2.95, z * 0.63), yaw, INK, 0.0052, 1.0)
		sign_text("ORIGINAL COPY", Vector3(0, 1.86, z * 0.65), yaw, Color.WHITE, 0.0048, 1.0)
	jump_pad(Vector3(0, 0, -5.6), Vector3(-0.3, 6.1, 0), 3.4, TEAL)
	jump_pad(Vector3(0, 0, 5.6), Vector3(0.3, 6.1, 0), 3.4, TEAL)
	_label = sign_text("NOW LODING", Vector3(0, 7.4, 0), 0, TEAL, 0.012, 1.6)
	_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y


func _stall(i: int) -> void:
	const NAMES := ["REEL DEEL", "100% NOT FAKE", "999999 IN 1", "NO REFUND NO HELP", "BUY 1 GET SAME 1", "GAEM ROCK 4: THE PREQUEL"]
	var deg := i * 60.0
	var p := _out(deg, 11.6)
	var yaw := 270.0 - deg # Its front looks to the middle.
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	for x: float in [-1.6, 1.6]:
		for z: float in [-0.8, 0.8]:
			bar(p + turn * Vector3(x, 0, z), p + turn * Vector3(x * 1.04, 2.5 + (0.4 if z < 0 else 0.0), z), 0.09, _bone)
			ball(p + turn * Vector3(x * 1.04, 2.55 + (0.4 if z < 0 else 0.0), z), 0.15, _bone)
	var roof := box(p + Vector3.UP * 2.7, Vector3(3.9, 0.08, 2.5), _hide[i % 4], yaw, Vector3.ZERO, false, 0.02)
	roof.basis = turn * Basis(Vector3.RIGHT, 0.22)
	box(p, Vector3(3.0, 0.95, 1.0), ground("Concrete047A", Color("e0cdb4"), 1.6), yaw, Vector3.ZERO, true, 0.12)
	var sign_ := sign_text(NAMES[i], p + turn * Vector3(0, 2.42, 1.4), yaw, Color("fff0c8"), 0.0042 if NAMES[i].length() < 18 else 0.0033, 1.2)
	sign_.double_sided = false
	for k in 6:
		var q := p + turn * Vector3(-1.2 + k * 0.48, 0.95, rng.randf_range(-0.2, 0.2))
		match (i + k) % 3:
			0: box(q, Vector3(0.34, 0.4, 0.1), paint([TEAL, PINK, SAND, Color("8a62b0")][(i + k) % 4], 0.6), yaw + rng.randf_range(-25, 25), Vector3(-14, 0, 0), false, 0.02)
			1: lathe([Vector2(0.02, 0), Vector2(0.12, 0), Vector2(0.19, 0.16), Vector2(0.09, 0.32), Vector2(0.13, 0.38), Vector2(0.02, 0.38)], q, mat("Bricks104", Color("d98a5c"), 0.8), false, 16)
			2: rock(q + Vector3.UP * 0.1, Vector3(0.36, 0.3, 0.3), paint([Color("f5c83a"), Color("7ae0c8"), Color("e05a7a")][k % 3], 0.2, 0.4), rng.randf() * 360.0, false)


## A home in a shell as large as a house: rings that shrink as they curl.
func _shell(i: int) -> void:
	var deg: float = [18.0, 160.0, 200.0, 340.0][i]
	var p := _out(deg, 22.2, UP)
	var yaw := 270.0 - deg
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var tone: Color = [Color("f0b8a0"), Color("a8d8cc"), Color("f2d89a"), Color("c8b0e0")][i]
	var a := mat("Plaster003", tone, 2.0, {"normal_scale": 0.6})
	var b := mat("Plaster003", tone.darkened(0.3), 2.0, {"normal_scale": 0.6})
	for k in 26:
		var t := k * 0.36
		var r := 1.75 * exp(-t * 0.17)
		var o := Vector3(0.6 - cos(t) * r * 1.35, 1.65 + sin(t) * r * 1.35, 0)
		var n := ball(p + turn * o, r, a if k % 2 == 0 else b, k < 14)
		n.scale = Vector3.ONE * (1.0 if k % 2 == 0 else 1.03)
	var door := cyl(Vector3.ZERO, 0.85, 0.5, paint(INK, 0.9), -1, false, 24)
	door.transform = Transform3D(turn * Basis(Vector3.RIGHT, PI / 2), p + turn * Vector3(-1.75, 0.75, 1.35))
	var frame := TorusMesh.new()
	frame.inner_radius = 0.8
	frame.outer_radius = 1.05
	var f := _place(frame, Vector3.ZERO, Vector3.ZERO, _bone, null)
	f.transform = Transform3D(turn * Basis(Vector3.RIGHT, PI / 2), p + turn * Vector3(-1.75, 0.75, 1.6))
	lamp(p + turn * Vector3(-1.75, 1.6, 2.4), Color("ffc070"), 1.5, 5.0)


## The cave of somebody who breaks computers for a living, in front of people who tell them to.
func _streamer() -> void:
	var p := _out(270.0, 21.4, UP)
	var stone := ground("Concrete047A", Color("b4a2d0"), 2.4, {"dirt": 0.2})
	for s: float in [-1.0, 1.0]:
		rock(p + Vector3(s * 4.6, 1.4, -0.6), Vector3(3.4, 5.6, 5.0), stone, s * 20.0)
	rock(p + Vector3(0, 5.2, -1.2), Vector3(11.5, 3.0, 5.6), stone, 0)
	box(p + Vector3(0, 0, -2.0), Vector3(5.4, 1.0, 1.1), stone, 0, Vector3.ZERO, true, 0.12)
	var blue := glow(Color("2a5ad8"), 0.7)
	var lines := ["ROCK.EXE\nHAS STOPPED\nBEING ROCK", "DELETE ALL ROCKS?\n[YES]  [YES]", "UPDATE 1 OF 9000\nDO NOT TURN OFF CAVE"]
	for i in 3:
		var x := (i - 1) * 1.85
		var yaw := -(i - 1) * 16.0
		var turn := Basis(Vector3.UP, deg_to_rad(yaw))
		var q := p + Vector3(x, 1.0, -2.1 + absf(i - 1) * 0.25)
		box(q, Vector3(1.7, 1.35, 0.4), mat("Concrete047A", Color("e6dac6"), 1.2), yaw, Vector3.ZERO, false, 0.12)
		box(q + turn * Vector3(0, 0.17, 0.19), Vector3(1.42, 1.02, 0.05), blue, yaw, Vector3.ZERO, false, 0.02)
		sign_text(lines[i], q + turn * Vector3(0, 0.68, 0.23), yaw, Color.WHITE, 0.0013, 1.4, "BarlowCondensed-Bold")
	for k in 24:
		box(p + Vector3(-0.8 + (k % 8) * 0.2, 1.0, -1.72 + (k / 8) * 0.13), Vector3(0.16, 0.06, 0.1), _bone, 0, Vector3.ZERO, false, 0.02)
	# The machine itself, with an axe in it
	box(p + Vector3(3.0, 0, -0.9), Vector3(0.9, 1.7, 1.3), mat("Concrete047A", Color("e6dac6"), 1.2), -12, Vector3.ZERO, true, 0.1)
	bar(p + Vector3(3.0, 1.55, -0.6), p + Vector3(3.5, 2.6, 0.2), 0.06, _wood)
	rock(p + Vector3(3.0, 1.65, -0.6), Vector3(0.7, 0.4, 0.3), stone, 30, false)
	weather("steam", p + Vector3(3.0, 2.2, -0.9), Vector3(0.6, 0.4, 0.6), 4, Color(0.3, 0.28, 0.34, 0.4))
	cyl(p + Vector3(0, 0, -0.3), 0.42, 0.55, _hide[3], 0.36, true, 20)
	# What the crowd says, on a slab
	box(p + Vector3(-4.3, 0, 2.3), Vector3(2.0, 3.0, 0.35), stone, 24, Vector3.ZERO, true, 0.1)
	sign_text("CHAT\nug: lol\nugg: lol\nuggg: hit it again\nug: is this fake\nugg: lol", p + Vector3(-4.3, 1.55, 2.3) + Vector3(0, 0, 0.2).rotated(Vector3.UP, deg_to_rad(24)), 24, Color("fff0c8"), 0.0022, 1.1, "BarlowCondensed-Bold")
	sign_text("LIVE FROM CAVE", p + Vector3(0, 4.0, 1.75), 0, PINK, 0.0062, 1.8)
	lamp(p + Vector3(0, 2.6, 0), Color("7aa8ff"), 2.0, 7.0)


func _more() -> void:
	for a: Array in [[40.0, 24.0, 7.5], [100.0, 23.6, 8.0], [130.0, 24.2, 6.8], [222.0, 24.2, 7.6], [318.0, 24.0, 7.0], [80.0, 24.4, 6.4]]:
		tree(_out(a[0], a[1], UP - 0.1), a[2], Color("3f8a5a"), Color("8fd07a"), "palm", Color("a08468"))
	# A bench of one bone, a fire, and a sign for people who are lost
	for x: float in [-2.6, 2.6]:
		bar(Vector3(x - 1.1, UP + 0.45, 21.5), Vector3(x + 1.1, UP + 0.45, 21.5), 0.17, _bone, true)
		for e: float in [-1.15, 1.15]:
			ball(Vector3(x + e, UP + 0.36, 21.35), 0.25, _bone)
			ball(Vector3(x + e, UP + 0.36, 21.7), 0.25, _bone)
	for i in 8:
		rock(Vector3(0, UP + 0.1, 19.4) + _out(i * 45.0, 0.9), Vector3(0.5, 0.45, 0.45), ground("Rock063", Color("9c8cb8"), 1.4), i * 50.0, false)
	for i in 4:
		bar(Vector3(0, UP + 0.1, 19.4) + _out(i * 90.0, 0.6), Vector3(0, UP + 0.6, 19.4), 0.08, _wood)
	weather("embers", Vector3(0, UP + 0.9, 19.4), Vector3(0.7, 0.8, 0.7), 40, Color("ffa040"))
	ball(Vector3(0, UP + 0.3, 19.4), 0.3, glow(Color("ff8a30"), 2.4))
	lamp(Vector3(0, UP + 1.4, 19.4), Color("ff9a48"), 3.2, 9.0)
	bar(Vector3(4.6, UP, 17.6), Vector3(4.6, UP + 2.6, 17.6), 0.09, _wood, true)
	for s: Array in [["TOWN", 2.2, 190.0], ["ALSO TOWN", 1.75, 166.0], ["TOWN (FAKE)", 1.3, 186.0]]:
		box(Vector3(4.6, UP + s[1] - 0.18, 17.5), Vector3(1.9, 0.36, 0.08), _wood, s[2], Vector3.ZERO, false, 0.03)
		sign_text(s[0], Vector3(4.6, UP + s[1], 17.5) + Vector3(0, 0, 0.06).rotated(Vector3.UP, deg_to_rad(s[2])), s[2], Color("fff0c8"), 0.0021, 1.0)
	for q: Array in [["keg", 80.0, 7.6], ["crate", 200.0, 7.8], ["keg", 290.0, 7.4], ["crate", 150.0, 18.4, UP], ["keg", 30.0, 18.2, UP], ["crate", 300.0, 18.0, UP], ["keg", 250.0, 17.4, UP]]:
		loose(q[0], _out(q[1], q[2], q[3] if q.size() > 3 else 0.0), rng.randf() * 60.0)


func _beyond() -> void:
	mountains(110, 34, -6, Color("b07a9a"), 8)
	mountains(170, 60, -6, Color("d89aa8"), 21)
	# A fire mountain, far enough not to matter
	var v := Vector3(-70, -4, -120)
	lathe([Vector2(62, 0), Vector2(40, 16), Vector2(22, 38), Vector2(11, 58), Vector2(8, 57), Vector2(0.02, 53)], v, ground("Rock063", Color("8a6a88"), 9.0), false, 30, 1.2)
	cyl(v + Vector3.UP * 54.0, 8.4, 0.6, glow(Color("ff7a30"), 2.0), -1, false, 20)
	weather("steam", v + Vector3.UP * 68.0, Vector3(22, 18, 22), 26, Color(0.55, 0.42, 0.55, 0.4)).process_material.set("scale_min", 6.0)
	(get_child(-1) as GPUParticles3D).process_material.set("scale_max", 11.0)


## Every 18 s the game fails to load: a warning at 11, and from 13 to 14.5 a gust off the cartridge drives everybody in the pit outward.
func tick(dt: float) -> void:
	_wall.show_round(arena)
	if not Game.rules.hazards:
		return
	var t := fmod(time, EVERY)
	if now_is("warn", EVERY, 11.0):
		arena.announced.emit("BLOW ON IT!", TEAL)
		Sfx.at("rumble", Vector3(0, 2, 0), 2.0)
	_label.text = "NOW LODING" + ".".repeat(int(t) % 4) if t < 11.0 else "ERROR" if t < 13.0 else "FFFFFFFF" if t < 14.5 else "WORKS! (NO)"
	for i in 3:
		if now_is("gust%d" % i, EVERY, 13.0 + i * 0.5):
			arena.fx.ring(Vector3(0, 0.5, 0), 14.0, TEAL, 0.6)
	if t < 13.0 or t > 14.5:
		return
	for f in arena.fighters:
		var flat := Vector3(f.global_position.x, 0, f.global_position.z)
		if f.alive() and flat.length() < PIT and f.global_position.y < 3.0:
			carry(f, flat.normalized() * 9.0, dt)
