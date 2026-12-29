extends MapKit
## A night market on the lip of a desert gorge. A square with a star pool, a covered arcade with a roof terrace along the
## north, a lookout in the south-east. Gimmick: a gust of sand tears along the square and carries everybody with it.

const LAMP := Color("ff9a45")
const TEAL := Color("2fd0c0")
const UP := 5.0
const EVERY := 24.0

var _storm: GPUParticles3D


func build() -> void:
	title = "Bazaar After Midnight"
	info = "A desert night market above a gorge. When the wind howls, hold on or fly."
	size = 22.0
	orbit = Vector3(6, 11, 22)
	kill_y = -13.0
	middle = Vector3(1.8, 2.3, -0.4)
	spawns = [Vector3(-2.3, 0.1, 3.7), Vector3(2.5, 0.1, -4.3), Vector3(6.6, 0.1, 13.7), Vector3(7.1, 0.1, 3.8), Vector3(-13.3, 0.1, 11.8), Vector3(-6.3, 0.1, -6.7), Vector3(-12.8, 0.1, -0.9),
		Vector3(11.1, 0.1, -6), Vector3(-4.9, 5.1, -10.7), Vector3(18.6, 3, 2.6), Vector3(5.6, 0.1, -12.8), Vector3(18.3, 4.7, -6.7), Vector3(-14.6, 5.1, -10.5)]
	looks = [-30, 150, 30, 60, -45, -135, -90, 120, -150, 75, 150, 105, -120]
	drink_spots = [Vector3(0, 0.0, 6.5), Vector3(0, UP, -12), Vector3(17, 2.4, 9)]
	king_spots = [Vector3(0, 0, 7), Vector3(-13, 0, 2), Vector3(0, UP, -12), Vector3(17, 2.4, 9)]
	_light()
	_ground()
	_arcade()
	_market()
	_beyond()
	pack()


func _light() -> void:
	heavens(Color("050a1c"), Color("15274f"), Color("5a4a63"), {"moon_dir": Vector3(-0.5, 0.42, -0.8), "moon_color": Color("cfe0ff"), "moon_size": 0.075, "clouds": 0.25, "cloud_color": Color("3a3f5e")},
		{"volumetric_fog_density": 0.006, "volumetric_fog_albedo": Color("c9a78a")})
	ambient(Color("6f86c4"), 0.75)
	sun(-38, -148, Color("a9c2ff"), 1.5, 0.0)
	bounce(Vector3(0, 5, 0), Vector3(48, 20, 44))
	dust(Vector3(0, 3, 0), Vector3(38, 6, 28), Color(1, 0.8, 0.55, 0.45), 160)


func _ground() -> void:
	var paving := ground("PavingStones151", Color("d8b48a"), 4.0, {"dirt": 0.7, "stain": Color("8a6a4c"), "damp": 0.1})
	var sandstone := ground("Ground103", Color("b98a62"), 5.0, {"dirt": 0.6})
	var curb := mat("Plaster003", Color("b98d63"), 2.0)
	var tile := mat("Tiles141", Color("3fa8a0"), 1.2, {"roughness": 0.35})
	# The square, with a pool let into it.
	floor_at(Vector3(-12, 0, 0), Vector3(17, 1.4, 30), paving)
	floor_at(Vector3(12, 0, -2.5), Vector3(17, 1.4, 25), paving)
	floor_at(Vector3(0, 0, -9), Vector3(7, 1.4, 12), paving)
	floor_at(Vector3(0, 0, 9), Vector3(7, 1.4, 12), paving)
	floor_at(Vector3(9, 0, 12.5), Vector3(11, 1.4, 5), paving)
	slab(Vector3(0, -0.45, 0), Vector3(7.4, 0.9, 6.4), tile)
	for s: float in [-1.0, 1.0]:
		ramp(Vector3(s * 2.6, -0.45, 0), Vector3(s * 3.6, 0.02, 0), 6.2, tile, 0.2)
		box(Vector3(s * 3.62, 0, 0), Vector3(0.24, 0.05, 6.4), curb, 0, Vector3.ZERO, false, 0.02)
		box(Vector3(0, 0, s * 3.12), Vector3(7.4, 0.05, 0.24), curb, 0, Vector3.ZERO, false, 0.02)
	var w := PlaneMesh.new()
	w.size = Vector2(7.0, 6.0)
	var pool := _place(w, Vector3(0, -0.16, 0), Vector3.ZERO, shader("water", {"deep": Color("02343a"), "shallow": Color("11837c"), "flow": Vector2(0.1, 0.15), "speed": 0.5, "foamy": 0.1, "alpha": 0.72, "wave": 0.01}), null)
	pool.name = "Pool"
	lamp(Vector3(0, 0.5, 0), TEAL, 2.4, 7.0)
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		ball(Vector3(cos(a) * 2.4, -0.3, sin(a) * 2.2), 0.12, glow(TEAL, 5.0))
	# Lip of the gorge
	for i in 15:
		var x := -20.5 + i * 2.35
		if x < 14.0:
			box(Vector3(x, -0.35, 15.0), Vector3(2.3, 0.42, 0.7), curb, rng.randf_range(-2, 2), Vector3.ZERO, false, 0.08)
	_place(BoxMesh.new(), Vector3(-2, -10.9, 0), Vector3.ZERO, sandstone, null).scale = Vector3(39, 19, 29)
	for i in 16:
		rock(Vector3(-20 + i * 2.7, -4.0 - rng.randf() * 4.0, 14.6), Vector3(5, 9, 4) * rng.randf_range(0.7, 1.2), sandstone, rng.randf() * 360, false)
	# Lookout, a step up, reached by a ramp and a jump pad
	slab(Vector3(17, 2.4, 9), Vector3(8, 4.0, 9), ground("Bricks104", Color("c79468"), 3.0, {"dirt": 0.7}))
	slab(Vector3(17, 2.46, 9), Vector3(8.3, 0.22, 9.3), curb)
	stairs(Vector3(9.0, 0, 11.5), Vector3(13, 2.46, 11.5), 3.4, curb)
	stairs(Vector3(18.0, 0, 0.2), Vector3(18.0, 2.46, 4.4), 3.4, curb)
	jump_pad(Vector3(11.5, 0, 6.0), Vector3(17.5, UP, -11), 2.5, TEAL)


func _arcade() -> void:
	var plaster := ground("Plaster003", Color("d9aa7c"), 3.0, {"dirt": 0.8, "stain": Color("94694a")})
	var trim := mat("Plaster003", Color("a5744e"), 2.0)
	var tile := mat("Tiles141", Color("2b8f8c"), 1.0, {"roughness": 0.4})
	var wood := mat("Wood095", Color("6e4a34"), 1.6)
	# Roof terrace on arches; the wall behind closes it off.
	slab(Vector3(0, UP, -12), Vector3(41, 0.5, 6), ground("Tiles139", Color("c98f63"), 2.4, {"dirt": 0.6}))
	box(Vector3(0, UP - 0.62, -9.0), Vector3(41.2, 0.7, 0.35), trim, 0, Vector3.ZERO, false)
	box(Vector3(0, UP - 0.28, -8.86), Vector3(41.2, 0.16, 0.2), tile, 0, Vector3.ZERO, false, 0.02)
	wall(Vector3(0, 0, -15.4), Vector3(42, 9.6, 0.8), 0, plaster, trim, 0.7)
	for i in 8:
		var x := -19.6 + i * 5.6
		pillar(Vector3(x, 0, -9.3), 0.6, UP - 0.5, plaster, trim)
		if i < 7:
			_arch(Vector3(x + 2.8, 0, -9.15), 5.0, trim)
			var lit := i % 2 == 0
			window(Vector3(x + 2.8, UP + 1.3, -14.96), Vector2(1.3, 2.0), 0, wood, glow(Color("ffb060"), 1.3) if lit else paint(Color("10131f"), 0.2), Vector2i(3, 4))
			if lit:
				lamp(Vector3(x + 2.8, UP + 2.2, -13.6), LAMP, 2.0, 6.5)
			_lantern(Vector3(x + 2.8, UP - 0.55, -11.8), [LAMP, TEAL, Color("ff5a4a")][i % 3], 3.4 if lit else 0.0)
	# Parapet with gaps to jump down through
	for r: Array in [[-20.4, -14.0], [-10.6, -4.6], [4.6, 10.6]]:
		var mid: float = (r[0] + r[1]) * 0.5
		box(Vector3(mid, UP, -9.15), Vector3(r[1] - r[0], 0.8, 0.3), plaster)
		box(Vector3(mid, UP + 0.78, -9.15), Vector3(r[1] - r[0] + 0.1, 0.12, 0.46), trim)
	# Up: stairs in the west, a plank ramp in the east
	stairs(Vector3(-17.6, 0, 2.0), Vector3(-17.6, UP, -9.0), 3.6, trim)
	box(Vector3(-15.65, 0, -6.2), Vector3(0.3, 3.0, 5.4), plaster)
	ramp(Vector3(18.4, 2.44, 5.0), Vector3(18.4, UP, -9.0), 3.0, mat("Planks040", Color("a57a55"), 1.6), 0.25)
	for z: float in [1.0, -4.0]:
		for x: float in [17.2, 19.6]:
			cyl(Vector3(x, 0, z), 0.12, 3.2 - z * 0.12, wood, -1, true, 8)
	# Side walls
	for s: float in [-1.0, 1.0]:
		wall(Vector3(s * 20.9, 0, -5.5 if s > 0 else -0.4), Vector3(19.5 if s > 0 else 29.0, 6.4, 0.7), 90, plaster, trim, 0.6)
		unseen(Vector3(s * 21.0, 6, 0), Vector3(0.8, 14, 32))
	unseen(Vector3(0, 9, -15.4), Vector3(42, 12, 0.8))


func _arch(at_: Vector3, wide: float, m: Material) -> void:
	var tall := UP - 0.6
	var o := [Vector2(-wide * 0.5, tall), Vector2(-wide * 0.5, tall - 1.5)]
	for i in 13:
		var t := i / 12.0
		var a := PI * (1.0 - t)
		o.append(Vector2(cos(a) * wide * 0.47, tall - 1.5 + pow(sin(a), 0.8) * 1.3))
	o.append_array([Vector2(wide * 0.5, tall - 1.5), Vector2(wide * 0.5, tall)])
	extrude(o, 0.36, at_, m, 0, false)


func _lantern(at_: Vector3, c: Color, energy: float) -> void:
	var brass := paint(Color("b5813f"), 0.3, 1.0)
	bar(at_, at_ - Vector3.UP * 0.5, 0.012, brass)
	cyl(at_ - Vector3.UP * 0.62, 0.2, 0.14, brass, 0.03, false, 8)
	cyl(at_ - Vector3.UP * 0.98, 0.13, 0.36, glow(c, 3.2), 0.19, false, 8)
	cyl(at_ - Vector3.UP * 1.1, 0.03, 0.12, brass, 0.14, false, 8)
	if energy > 0.0:
		lamp(at_ - Vector3.UP * 1.3, c, energy, 7.0)


func _market() -> void:
	var cloths := [Color("a83240"), Color("d08a2c"), Color("216f78"), Color("6b3a7a")]
	var i := 0
	for p: Vector4 in [Vector4(-9, 0, -3.5, 0), Vector4(9, 0, -4, 0), Vector4(-10, 0, 7.5, 90), Vector4(9.5, 0, 1.6, 180)]:
		_stall(Vector3(p.x, p.y, p.z), p.w, cloths[i])
		i += 1
	for q: Array in [[Vector3(-19.5, 6.2, 8), Vector3(-6, 5.2, -9)], [Vector3(-6, 5.4, -9), Vector3(13.2, 5.4, 6)], [Vector3(20.4, 6.2, -2), Vector3(5, 5.2, -9)]]:
		lights_on_string(q[0], q[1], 0.9, [LAMP, Color("ffd9a0"), TEAL], 8, 1.6, 7.0)
	for p: Vector3 in [Vector3(-19.3, 0, 10.5), Vector3(-3.4, 0, 12.8), Vector3(19.6, 2.46, 12.3), Vector3(12.6, 0, -13.5), Vector3(-6.5, UP, -13.8)]:
		loose("keg", p)
	for p: Vector3 in [Vector3(-6.2, 0, -5.2), Vector3(5.6, 0, -6), Vector3(-19, 0, 5.0), Vector3(14.2, 2.46, 6), Vector3(7, UP, -13.6), Vector3(5.6, 0, 13)]:
		loose("crate", p, rng.randf() * 60)
	for x: float in [-2.6, 2.6]:
		loose("stool", Vector3(x, 0, 5.0))
	# Pots and sacks where walls meet the floor
	var clay := mat("Plaster003", Color("a4562f"), 1.0)
	for p: Vector3 in [Vector3(-20, 0, -8), Vector3(-12, 0, -14.4), Vector3(2.8, 0, -14.4), Vector3(19.8, 0, -11), Vector3(-20, 0, 13.3), Vector3(20, UP, -14.2), Vector3(-13, UP, -14.4)]:
		for k in 3:
			var s := rng.randf_range(0.7, 1.25)
			var l := lathe([Vector2(0.01, 0), Vector2(0.2, 0), Vector2(0.34, 0.3), Vector2(0.3, 0.62), Vector2(0.13, 0.8), Vector2(0.2, 0.92), Vector2(0.15, 0.9)], p + Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.2, 0.25)), clay, false, 20)
			l.scale = Vector3.ONE * s
	for p: Vector3 in [Vector3(-19.2, 0, 12), Vector3(14.6, 2.46, 12.4)]:
		tree(p, 7.5, Color("2c4a26"), Color("5d7a35"), "palm", Color("7a5a40"))


func _stall(at_: Vector3, yaw: float, cloth: Color) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var wood := mat("Planks040", Color("8f6547"), 1.2)
	box(at_, Vector3(3.6, 0.95, 1.1), wood, yaw)
	box(at_ + Vector3.UP * 0.95, Vector3(3.8, 0.08, 1.3), mat("Wood097", Color("a06c48"), 1.2), yaw)
	for x: float in [-1.8, 1.8]:
		for z: float in [-0.8, 0.8]:
			cyl(at_ + b * Vector3(x, 0, z), 0.05, 2.9 + z * 0.3, wood, -1, false, 8)
	var stripe := [mat("Fabric085", cloth, 0.8, {"cull_mode": 2, "backlight_enabled": true, "backlight": cloth * 0.5}), mat("Fabric085", Color("e6d3b0"), 0.8, {"cull_mode": 2, "backlight_enabled": true, "backlight": Color("6b5a40")})]
	for k in 8:
		var x := -1.75 + k * 0.5
		var n := box(at_ + b * Vector3(x, 2.86, 0.05), Vector3(0.5, 0.05, 2.3), stripe[k % 2], yaw, Vector3.ZERO, false, 0.01)
		n.basis = b * Basis(Vector3.RIGHT, 0.17)
		box(at_ + b * Vector3(x, 2.42, 1.2), Vector3(0.48, 0.3, 0.03), stripe[k % 2], yaw, Vector3.ZERO, false, 0.01)
	# Spices and fruit in heaps
	for k in 4:
		var c: Color = [Color("d8731c"), Color("b5261e"), Color("e0b32a"), Color("5c8a2c")][k]
		var o := at_ + b * Vector3(-1.35 + k * 0.9, 1.03, 0)
		cyl(o, 0.3, 0.12, mat("Wood095", Color("6b4a30"), 0.6), 0.36, false, 14)
		cyl(o + Vector3.UP * 0.1, 0.32, 0.26, paint(c, 0.95), 0.02, false, 16)
	_lantern(at_ + b * Vector3(0, 2.75, 0.6), Color("ffb566"), 3.0)


func _beyond() -> void:
	# The far side of the gorge, a village with domes, dunes under the moon.
	weather("steam", Vector3(0, -12, 24), Vector3(60, 3, 24), 26, Color(0.55, 0.45, 0.6, 0.16))
	var tones := [Color("4a3040"), Color("b07a5e"), Color("4c3f62")]
	cliffs(37, 15, -15, tones, 0.16, 5, 20, 160)
	cliffs(54, 25, -15, tones, 0.38, 12, -25, 205)
	cliffs(84, 38, -15, tones, 0.62, 27)
	cliffs(130, 58, -15, tones, 0.8, 41)
	var plaster := paint(Color("6e5a62"), 0.9)
	var lit := glow(Color("ffa348"), 1.8)
	for i in 34:
		var x := -55.0 + i * 3.3
		var back := -23.0 - rng.randf() * 22.0
		var h := rng.randf_range(5.0, 11.0) + (-back - 23.0) * 0.3
		box(Vector3(x, 0, back), Vector3(rng.randf_range(4, 7), h, 5), plaster, rng.randf_range(-8, 8), Vector3.ZERO, false, 0.1)
		for k in 3:
			box(Vector3(x + rng.randf_range(-1.6, 1.6), h * rng.randf_range(0.5, 0.9), back + 2.62), Vector3(0.4, 0.75, 0.1), lit, 0, Vector3.ZERO, false, 0.01)
		if i % 5 == 2:
			lathe([Vector2(2.3, 0), Vector2(2.6, 0.9), Vector2(2.2, 2.1), Vector2(1.2, 3.1), Vector2(0.25, 3.7), Vector2(0.04, 4.7)], Vector3(x, h, back), mat("Tiles141", Color("2a7f86"), 2.0, {"roughness": 0.4}), false, 28)
	# The landmark: a tall signal tower with a fire on top
	var t := Vector3(12, 0, -21)
	lathe([Vector2(2.6, 0), Vector2(2.2, 8), Vector2(1.8, 15), Vector2(2.7, 16), Vector2(2.7, 16.5), Vector2(0.1, 16.5)], t, ground("Plaster003", Color("c99467"), 3.0), false, 8)
	for a in 8:
		var d := Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8))
		cyl(t + Vector3.UP * 16.5 + d * 2.0, 0.14, 3.0, plaster, -1, false, 8)
	lathe([Vector2(2.6, 0), Vector2(2.8, 0.8), Vector2(2.0, 2.4), Vector2(0.3, 3.8), Vector2(0.04, 5.4)], t + Vector3.UP * 19.5, mat("Tiles141", Color("2fa39b"), 1.6, {"roughness": 0.35}), false, 28)
	ball(t + Vector3.UP * 17.6, 0.8, glow(Color("ff8a30"), 7.0))
	lamp(t + Vector3(-1, 18, 3), LAMP, 9.0, 16.0)



func start() -> void:
	_storm = weather("sand", Vector3(-6, 2.0, 0), Vector3(44, 5, 30), 900, Color(1, 0.75, 0.45, 0.5))
	_storm.emitting = false


## Every 24 s: the wind howls, 2 s, then 3 s of storm along the square, west to east or back.
func tick(dt: float) -> void:
	if not Game.rules.hazards:
		return
	if now_is("warn", EVERY, 14.0):
		arena.announced.emit("SANDSTORM!", LAMP)
		Sfx.at("wind", Vector3(0, 3, 0), 4.0)
		_storm.rotation.y = 0.0 if _side() > 0 else PI
		_storm.emitting = true
	var t := fmod(time, EVERY)
	var blow := smoothstep(16.0, 16.4, t) * (1.0 - smoothstep(18.8, 19.4, t))
	if t > 18.2:
		_storm.emitting = false
	if blow <= 0.0:
		return
	for f in arena.fighters:
		# The arcade is out of the wind.
		if f.global_position.z > -8.8:
			carry(f, Vector3(_side() * 8.0, 0, 2.2) * blow, dt)


func _side() -> float:
	return 1.0 if int(floorf(time / EVERY)) % 2 == 0 else -1.0
