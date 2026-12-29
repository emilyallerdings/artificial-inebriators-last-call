extends MapKit
## A cargo plane came down in the mountains and lies between two icy ledges, its torn-off wing bridging the gap. Dusk, snow,
## flares. Edges all round. Gimmick: the wing rocks on a rock tooth under the weight of whoever is on it, and the wind helps.

const FLARE := Color("ff4a2a")
const ICE := Color("8fd0ff")
const GOLD := Color("ffb860")
const EVERY := 20.0
const HI := 3.4

var _wing: AnimatableBody3D
var _lean := 0.0
var _snow: GPUParticles3D


func build() -> void:
	title = "Broken Wing"
	info = "A wreck on a frozen ridge. The wing tips when you stand on it."
	size = 22.0
	kill_y = -14.0
	orbit = Vector3(10, 11, 22)
	middle = Vector3(0, 0.9, 1.6)
	spawns = [Vector3(0.2, 0.4, 4.6), Vector3(-18.2, 3.5, -9.6), Vector3(20.2, 3.5, -7.3), Vector3(14.3, 0.1, 10.5), Vector3(-9.3, 0.1, 5.6), Vector3(21.8, 0.1, 3.5), Vector3(12.3, 3.5, -5.6),
		Vector3(-21.6, 0.1, 3.7), Vector3(-8.9, 0.1, -3.2), Vector3(-10, 3.5, -8.4), Vector3(-15.8, 0.1, 11), Vector3(4.7, 3.5, -8.6)]
	looks = [0, -135, 105, 60, -60, 75, 120, -75, -105, 150, -75, 90]
	drink_spots = [Vector3(0, 0.6, 3.0), Vector3(-16, HI, -8), Vector3(16, HI, -8)]
	king_spots = [Vector3(-13, 0, 4), Vector3(13, 0, 4), Vector3(0, HI, -9), Vector3(0, 0.6, 3)]
	_light()
	_ledges()
	_fuselage()
	_wreckage()
	_beyond()
	pack()


func _light() -> void:
	heavens(Color("141c4a"), Color("5a5a9a"), Color("ff9a78"), {"moon_dir": Vector3(-0.8, 0.07, -0.6), "moon_color": Color("ffb080"), "moon_size": 0.06, "moon_glow": 1.1, "stars": 0.6, "clouds": 0.6, "cloud_color": Color("a86a8a"), "cloud_speed": 0.015},
		{"volumetric_fog_density": 0.009, "volumetric_fog_albedo": Color("d0d0ff")})
	ambient(Color("7a90d0"), 0.85)
	sun(-13, -127, Color("ff9a6a"), 2.4, 0.0)
	bounce(Vector3(0, 6, 0), Vector3(56, 26, 46))
	_snow = weather("snow", Vector3(0, 6, 0), Vector3(50, 14, 40), 1100, Color(1, 1, 1, 0.8))


func _ledges() -> void:
	var snow := ground("Plaster003", Color("e6eefc"), 6.0, {"dirt": 0.35, "stain": Color("9ab0d0"), "damp": 0.25})
	var cliff := ground("Rock063", Color("77809a"), 5.0, {"dirt": 0.4})
	# West and east ledges, each an uneven plate with a higher shelf behind
	for s: float in [-1.0, 1.0]:
		cyl(Vector3(s * 13.8, -1.4, 3.2), 9.2, 1.4, snow, -1, true, 11).rotation_degrees.y = s * 12
		crag(Vector3(s * 13.8, -1.3, 3.2), 9.1, 18, cliff, 22)
		cyl(Vector3(s * 16.0, HI - 4.6, -8.0), 6.4, 4.6, snow, 6.0, true, 10)
		crag(Vector3(s * 16.0, HI - 4.5, -8.0), 6.4, 17, cliff, 18)
		# Snow banks as ramps up to the shelf
		ramp(Vector3(s * 19.4, 0, 3.6), Vector3(s * 18.4, HI, -4.0), 3.6, snow, 0.8)
		for i in 5:
			rock(Vector3(s * (11.0 + i * 2.6), 0.2, -3.6 - (i % 2) * 0.6), Vector3(2.8, 2.6, 2.2) * rng.randf_range(0.8, 1.1), cliff, rng.randf() * 360, i != 4)
		for i in 26:
			var a := rng.randf() * TAU
			rock(Vector3(s * 13.8 + cos(a) * 9.0, -0.5, 3.2 + sin(a) * 9.0), Vector3(2.4, 1.3, 2.0) * rng.randf_range(0.5, 1.1), snow if i % 3 else cliff, rng.randf() * 360, false)
		jump_pad(Vector3(s * 9.0, 0, 8.4), Vector3(s * -8.6, 0, 6.8), 4.0, GOLD)
	# The rock tooth the wing rests on
	crag(Vector3(0, 0.1, 3.0), 2.6, 17, cliff, 14)


func _fuselage() -> void:
	# The hull lies along the north between the shelves, torn open: a floor to run through, and its back to run over.
	var skin := mat("Metal049A", Color("d4d8e2"), 3.0, {"roughness": 0.55})
	var inner := mat("Metal063", Color("5a606e"), 2.0)
	var stripe := paint(Color("d8562e"), 0.45, 0.3)
	var z := -9.0
	floor_at(Vector3(0, HI, z), Vector3(21.4, 0.35, 4.4), mat("MetalPlates013", Color("9aa0ac"), 1.6))
	var rad := 3.3
	# Ribs all the way, skin only where it survived
	for i in 13:
		var x := -10.4 + i * 1.733
		var prev := Vector3.ZERO
		for k in 15:
			var a := PI * 1.22 - (PI * 1.44) * k / 14.0
			var p := Vector3(x, HI + 1.5 + sin(a) * rad, z + cos(a) * rad)
			var torn := i > 3 and i < 9 and k > 3 and k < 11
			if k > 0 and not torn:
				bar(prev, p, 0.09, inner)
			prev = p
	for part: Array in [[-10.4, 6.0, 0, 14], [4.4, 6.0, 0, 14], [-4.4, 8.8, 0, 3], [-4.4, 8.8, 11, 14]]:
		_skin(part[0], part[1], z, rad, part[2], part[3], skin, stripe)
	# Belly below the floor, so it reads as a hull from the front
	var half: Array[Vector2] = []
	for i in 13:
		var a := PI + PI * i / 12.0
		half.append(Vector2(cos(a) * 2.7, HI - 0.36 + sin(a) * 1.7))
	extrude(half, 20.6, Vector3(0, 0, z), skin, 90, false)
	# Crates still strapped in at the back
	for x: float in [-8.6, 8.6]:
		box(Vector3(x, HI, z - 1.2), Vector3(1.8, 1.5, 1.4), mat("Planks040", Color("b08a60"), 1.2))
		bar(Vector3(x - 0.9, HI + 1.53, z - 1.2), Vector3(x + 0.9, HI + 1.53, z - 1.2), 0.03, stripe)
	for x: float in [-7.0, 0.0, 7.0]:
		box(Vector3(x, HI + 4.55, z), Vector3(1.4, 0.07, 0.2), glow(Color("ffdcae"), 2.0), 0, Vector3.ZERO, false, 0.02)
		lamp(Vector3(x, HI + 3.0, z), GOLD, 3.4, 8.0)
	# The way up from the wing to the hull
	jump_pad(Vector3(-6.6, 0.0, 2.6) + Vector3(-1.6, 0, 0), Vector3(-2.6, HI, z + 0.4), 2.4, ICE)
	jump_pad(Vector3(6.6, 0.0, 2.6) + Vector3(1.6, 0, 0), Vector3(2.6, HI, z + 0.4), 2.4, ICE)
	# Tail fin, the landmark
	# It broke off and stands stuck in the snow at the back of the east shelf
	var fin := Vector3(14.6, HI - 0.6, z - 3.0)
	extrude([Vector2(-3.4, 0), Vector2(2.6, 0), Vector2(4.6, 8.6), Vector2(2.0, 8.9)], 0.5, fin, skin, -12)
	extrude([Vector2(0.55, 5.2), Vector2(3.8, 5.2), Vector2(4.25, 7.2), Vector2(1.35, 7.2)], 0.56, fin, stripe, -12, false)
	for i in 5:
		rock(fin + Vector3(-3.2 + i * 1.5, 0.5, 0.5 - (i % 2) * 0.9), Vector3(2.0, 1.1, 1.5), ground("Plaster003", Color("e6eefc"), 6.0), i * 50.0, false)
	sign_text("CHEERS AIR FREIGHT", Vector3(-7.4, HI + 3.0, z + 3.12), 0, Color("d8562e"), 0.0052, 0.8, "BarlowCondensed-Bold")


func _skin(x: float, long: float, z: float, rad: float, k0: int, k1: int, m: Material, band: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pt := func(k: int, r: float) -> Vector3:
		var a := PI * 1.22 - (PI * 1.44) * k / 14.0
		return Vector3(0, HI + 1.5 + sin(a) * r, z + cos(a) * r)
	for k in range(k0, k1):
		for r: float in [rad + 0.08, rad - 0.02]:
			var a: Vector3 = pt.call(k, r)
			var b: Vector3 = pt.call(k + 1, r)
			var n := (a + b) * 0.5 - Vector3(0, HI + 1.5, z)
			n = n.normalized() * (1.0 if r > rad else -1.0)
			var q := [a + Vector3(x, 0, 0), b + Vector3(x, 0, 0), b + Vector3(x + long, 0, 0), a + Vector3(x + long, 0, 0)]
			if (q[1] - q[0]).cross(q[2] - q[0]).dot(n) > 0.0:
				q.reverse()
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.add_vertex(q[i])
	var mesh := st.commit()
	_place(mesh, Vector3.ZERO, Vector3.ZERO, m, mesh.create_trimesh_shape() if k1 - k0 < 9 else null)
	if k1 - k0 >= 9:
		# Whole barrels: solid sides and roof, open ends, a cargo door missing in front
		unseen(Vector3(x + long * 0.5, HI, z - rad + 0.1), Vector3(long, 3.6, 0.3))
		unseen(Vector3(x + long * 0.5, HI + 4.6, z), Vector3(long, 0.25, 3.6))
		unseen(Vector3(x + long * 0.5, HI, z + rad - 0.1), Vector3(long, 3.6, 0.3))
		bar(Vector3(x, HI + 1.2, z + rad + 0.06), Vector3(x + long, HI + 1.2, z + rad + 0.06), 0.16, band)
		for i in 4:
			var w := Vector3(x + 0.9 + i * 1.4, HI + 2.2, z + rad - 0.02)
			var c := cyl(w, 0.3, 0.12, glow(Color("ffc27a"), 1.2), -1, false, 20)
			c.rotation_degrees.x = 90


func _wreckage() -> void:
	var metal := mat("Metal049A", Color("c4c8d2"), 2.0)
	var dark := paint(Color("1c2028"), 0.5, 0.5)
	# An engine on the west ledge, still glowing
	var e := Vector3(-15.8, 1.35, 8.4)
	for q: Array in [[1.35, 2.6, metal], [1.05, 2.7, dark]]:
		bar(e + Vector3(-q[1] * 0.5, 0, 0), e + Vector3(q[1] * 0.5, 0, 0), q[0], q[2], q[2] == metal)
	for i in 12:
		var a := i * TAU / 12.0
		var b := box(e + Vector3(1.38, 0, 0), Vector3(0.05, 0.95, 0.22), metal, 0, Vector3.ZERO, false, 0.02)
		b.basis = Basis(Vector3.RIGHT, a) * Basis(Vector3.UP, 0.5)
		b.position = e + Vector3(1.38, cos(a) * 0.55, sin(a) * 0.55)
	ball(e + Vector3(1.4, 0, 0), 0.28, dark)
	lamp(e + Vector3(-1.9, 0.4, 0), FLARE, 4.0, 7.0)
	weather("embers", e + Vector3(-1.4, 0.8, 0), Vector3(0.6, 0.8, 1.4), 40, Color(1, 0.5, 0.2, 0.9))
	weather("steam", e + Vector3(-1.0, 1.6, 0), Vector3(1.2, 0.6, 1.2), 10, Color(0.25, 0.25, 0.32, 0.4))
	# Camp on the east ledge: tent, fire, flares
	var tent := mat("Fabric085", Color("e07a30"), 0.9)
	extrude([Vector2(-1.7, 0), Vector2(1.7, 0), Vector2(0, 2.1)], 3.0, Vector3(17.0, 0, 7.6), tent, -35)
	var f := Vector3(12.6, 0, 6.2)
	for i in 5:
		var a := i * TAU / 5.0
		bar(f + Vector3(cos(a) * 0.55, 0.05, sin(a) * 0.55), f + Vector3(0, 0.5, 0), 0.08, mat("Wood095", Color("4a3226"), 0.6))
	ball(f + Vector3.UP * 0.28, 0.24, glow(Color("ff8a30"), 4.0))
	lamp(f + Vector3.UP * 1.2, GOLD, 5.0, 10.0, true)
	weather("embers", f + Vector3.UP * 0.6, Vector3(0.4, 0.3, 0.4), 26, Color(1, 0.55, 0.2, 0.9))
	for p: Vector3 in [Vector3(-7.6, 0.05, 7.2), Vector3(7.4, 0.05, -0.4), Vector3(-20.4, HI + 0.05, -9), Vector3(20.6, HI + 0.05, -7)]:
		bar(p, p + Vector3(0.35, 0.05, 0.1), 0.04, paint(Color("c8302a"), 0.5))
		ball(p + Vector3(0.4, 0.1, 0.1), 0.09, glow(FLARE, 7.0))
		lamp(p + Vector3(0.4, 0.7, 0.1), FLARE, 3.4, 8.0)
	# Seats blown out of the cabin
	var cloth := mat("Fabric087", Color("3a5a8a"), 0.7)
	for q: Array in [[Vector3(-11.4, 0, 9.4), 40.0], [Vector3(17.4, HI, -10.4), 200.0], [Vector3(-18, 0, 1.4), 100.0]]:
		var b := Basis(Vector3.UP, deg_to_rad(q[1]))
		for x: float in [-0.35, 0.35]:
			box(q[0] + b * Vector3(x, 0.25, 0), Vector3(0.62, 0.22, 0.6), cloth, q[1], Vector3.ZERO, true, 0.08)
			box(q[0] + b * Vector3(x, 0.4, -0.32), Vector3(0.62, 0.95, 0.18), cloth, q[1], Vector3.ZERO, true, 0.08)
	for p: Vector3 in [Vector3(-9.2, 0, -1.6), Vector3(19.6, 0, 2.4), Vector3(-15.4, HI, -12.4), Vector3(3.6, HI, -10.4), Vector3(11, 0, 10.6)]:
		loose("keg", p)
	for p: Vector3 in [Vector3(-17.4, 0, 4.4), Vector3(9.4, 0, 0.8), Vector3(14.4, HI, -12.2), Vector3(-19, HI, -6), Vector3(-3.6, HI, -10.4), Vector3(15.6, 0, 10)]:
		loose("crate", p, rng.randf() * 60)
	for q: Array in [[Vector3(-20.6, HI, -11.2), 7.0], [Vector3(20.8, HI, -11.4), 8.0], [Vector3(-20.8, 0, 6.6), 6.0]]:
		tree(q[0], q[1], Color("20403c"), Color("8ab0b8"), "pine", Color("4a3a34"))


func _beyond() -> void:
	var cliff := ground("Rock063", Color("7a84a4"), 9.0)
	for i in 14:
		var a := i * TAU / 14.0 + 0.2
		var r := rng.randf_range(42, 74)
		var h := rng.randf_range(30, 60)
		var p := Vector3(cos(a) * r, -40 + h * 0.5 - 6.0, sin(a) * r)
		rock(p, Vector3(18, h, 16), cliff, rng.randf() * 360, false)
		rock(p + Vector3.UP * h * 0.34, Vector3(12, h * 0.36, 11), paint(Color("dfe8fa"), 0.7), rng.randf() * 360, false)
	mountains(115, 46, -26, Color("5a5a92"), 21)
	mountains(160, 74, -26, Color("a87a9c"), 34)
	cloud_sea(-21, [Color("5a5a92"), Color("d8b0c0"), Color("d08a90")], Vector2(-0.8, -0.6))
	weather("steam", Vector3(0, -17, 0), Vector3(90, 5, 80), 60, Color(0.85, 0.85, 1.0, 0.3)).process_material.set("scale_min", 7.0)
	(get_child(-1) as GPUParticles3D).process_material.set("scale_max", 11.0)


func start() -> void:
	# The wing: a long tapering slab, two flaps, an engine mount, lying west to east over the tooth.
	var skin := mat("Metal049A", Color("d4d8e2"), 3.0, {"roughness": 0.5, "uv1_world_triplanar": false})
	_wing = mover(Vector3(0, 0.12, 3.0), Vector3(13.4, 0.36, 5.4), skin, 0.12)
	var from := get_child_count()
	for x: float in [-4.4, 0.0, 4.4]:
		box(Vector3(x, 0.18, 0), Vector3(0.05, 0.012, 5.2), paint(Color("6a707c"), 0.6), 0, Vector3.ZERO, false, 0.002)
	box(Vector3(0, 0.18, -2.2), Vector3(13.2, 0.014, 0.3), paint(Color("d8562e"), 0.5, 0.2), 0, Vector3.ZERO, false, 0.003)
	for x: float in [-4.6, 3.8]:
		box(Vector3(x, -0.1, 3.0), Vector3(3.4, 0.1, 0.9), skin, 0, Vector3(22, 0, 0), false, 0.03)
	for s: float in [-1.0, 1.0]:
		ball(Vector3(s * 6.6, 0.3, -2.3), 0.1, glow(Color("ff3030") if s < 0 else Color("40ff70"), 5.0))
		lamp(Vector3(s * 6.4, 0.9, -2.0), Color("ff3030") if s < 0 else Color("40ff70"), 1.5, 4.5)
	for n in get_children().slice(from):
		n.reparent(_wing, false)


## The wing leans toward the heavier side, gently; every 20 s a gust rocks it hard from 12 to 16.
func tick(dt: float) -> void:
	var load_ := 0.0
	for f in arena.fighters:
		var p := f.global_position
		if f.alive() and absf(p.x) < 7.0 and absf(p.z - 3.0) < 3.0 and p.y > -2.5 and p.y < 3.5:
			load_ += p.x * (1.4 if f.def.heft() > 1.1 else 1.0)
	var want := clampf(-load_ * 0.9, -8.0, 8.0)
	var t := fmod(time, EVERY)
	if Game.rules.hazards:
		if now_is("warn", EVERY, 10.0):
			arena.announced.emit("GUST!", ICE)
			Sfx.at("wind", Vector3(0, 3, 0), 4.0)
		var gust := smoothstep(12.0, 12.6, t) * (1.0 - smoothstep(15.0, 16.0, t))
		want += sin((t - 12.0) * 2.6) * 13.0 * gust
		if t > 10.0 and t < 12.0:
			want += sin(t * 22.0) * 0.8
		(_snow.process_material as ParticleProcessMaterial).gravity = Vector3(0.1 + gust * 9.0, -0.5, gust * 3.0)
		if gust > 0.0:
			for f in arena.fighters:
				if absf(f.global_position.x) < 7.5:
					carry(f, Vector3(0, 0, 2.6) * gust, dt)
	_lean = lerpf(_lean, want, 1.0 - exp(-dt * 2.2))
	_wing.rotation_degrees.z = _lean
