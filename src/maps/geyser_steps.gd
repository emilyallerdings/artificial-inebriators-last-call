extends MapKit
## Hot-spring terraces on the shoulder of a sleeping volcano, early morning: ochre bowls of turquoise water stacked like
## steps, boardwalks, steam. The south side is a drop. Gimmick: the geysers go off in turn and throw people a floor up.

const OCHRE := Color("e0944a")
const POOL := Color("3fd8d0")
const SUNNY := Color("ffcf9a")
const EVERY := 15.0
const VENTS := [Vector3(-10.0, 0.0, 4.6), Vector3(10.0, 0.0, 4.6), Vector3(0.0, 2.3, -4.4), Vector3(-16.6, 2.3, -5.2), Vector3(16.6, 2.3, -5.2), Vector3(0.0, 0.0, 9.2)]

var _jets: Array = [] ## [particles, column, danger, light]


func build() -> void:
	title = "Geyser Steps"
	info = "Hot springs on a volcano. Stand on a rumbling vent to go up, or don't."
	size = 23.0
	kill_y = -14.0
	orbit = Vector3(8, 12, 24)
	middle = Vector3(0, 1.9, 0.4)
	spawns = [Vector3(-4.8, 0.2, 11.1), Vector3(13.4, 0.1, 11.4), Vector3(3.7, 0.2, 10.8), Vector3(-19.4, 2.4, -3.7), Vector3(19, 2.4, -1.8), Vector3(6.6, 2.4, -1.1), Vector3(-9.4, 2.5, -1.7),
		Vector3(-6.3, 4.9, -9.3), Vector3(-15.7, 4.9, -10.5), Vector3(6, 4.9, -9.9), Vector3(15.3, 4.9, -10.9), Vector3(-1.6, 0.1, 3), Vector3(12.9, 0.1, 2.7)]
	looks = [-60, 60, 60, -105, 90, 105, -105, -150, -120, 150, 120, -105, 105]
	drink_spots = [Vector3(0, 0, 5.0), Vector3(0, 4.8, -12.5), Vector3(-14, 2.3, -2.0)]
	king_spots = [Vector3(0, 0, 6), Vector3(-13, 2.3, -3), Vector3(13, 2.3, -3), Vector3(0, 4.8, -12.5)]
	_light()
	_steps()
	_walks()
	_volcano()
	pack()


func _light() -> void:
	heavens(Color("2f62a8"), Color("a8c4dc"), Color("ffd6a8"), {"moon_dir": Vector3(0.8, 0.16, 0.2), "moon_color": Color("fff0d0"), "moon_size": 0.05, "moon_glow": 1.2, "stars": 0.0, "clouds": 0.7, "cloud_color": Color("ffe0cc"), "cloud_speed": 0.004},
		{"volumetric_fog_density": 0.008, "volumetric_fog_albedo": Color("ffe8d0")})
	ambient(Color("98b0e0"), 0.9)
	sun(-26, 66, Color("ffe0bc"), 2.3, 0.0)
	bounce(Vector3(0, 7, 0), Vector3(58, 28, 50))


func _steps() -> void:
	var crust := ground("Ground103", Color("d8c4a8"), 4.0, {"dirt": 0.9, "stain": Color("b85a2a"), "wet": 0.2, "damp": 0.35})
	var pale := ground("Plaster003", Color("ecd8b8"), 3.0, {"dirt": 0.8, "stain": Color("c87a3a"), "damp": 0.4})
	var cliff := ground("Rock063", Color("b09a90"), 5.0, {"dirt": 0.6})
	# Three floors: the shelf over the drop, the middle step, the top step
	floor_at(Vector3(0, 0, 6.0), Vector3(39, 1.8, 13), crust)
	floor_at(Vector3(0, 2.3, -4.75), Vector3(41, 4.0, 8.5), crust)
	floor_at(Vector3(0, 4.8, -12.75), Vector3(37, 6.5, 7.5), crust)
	# Every riser is a row of overlapping bowls, so there isn't a straight edge on the hill
	for q: Array in [[-0.6, 2.3, 41.0, 17], [-9.0, 4.8, 37.0, 14]]:
		for i in q[3]:
			var x: float = (float(i) / (q[3] - 1) - 0.5) * (q[2] - 2.0)
			if absf(absf(x) - 6.6) < 1.9:
				continue
			_bowl(Vector3(x, q[1] - 2.46, q[0] + rng.randf_range(-0.1, 0.35)), rng.randf_range(1.5, 2.1), 2.5, pale, i % 3 == 0)
	for i in 15:
		var x := -19.0 + i * 2.7
		_bowl(Vector3(x, -2.5, 12.2 + rng.randf_range(-0.3, 0.3)), rng.randf_range(1.5, 2.2), 2.52, pale, i % 4 == 1)
		crag(Vector3(x, -1.0, 10.8), 3.6, rng.randf_range(9, 16), cliff, 14)
	for i in 6:
		crag(Vector3(-15.4 if i % 2 else 15.4, -1.5, 8.0 - (i / 2) * 9.0), 5.0, 15, cliff, 16)
	# Ways up: worn steps, twice on every riser
	for s: float in [-1.0, 1.0]:
		stairs(Vector3(s * 6.6, 0, 3.4), Vector3(s * 6.6, 2.32, -0.6), 3.4, pale)
		stairs(Vector3(s * 6.6, 2.3, -5.2), Vector3(s * 6.6, 4.82, -9.1), 3.4, pale)
	# Three big pools let into the floors: shallow, warm, no harm
	for q: Array in [[Vector3(-3.6, 0.0, 6.4), 0.0], [Vector3(14.6, 0.0, 6.2), 2.0], [Vector3(-10.6, 4.8, -12.6), 3.0], [Vector3(11.0, 4.8, -13.0), 1.0]]:
		_pool(q[0], 2.6 + fmod(q[1], 1.6) * 0.4, pale)


func _bowl(at_: Vector3, r: float, tall: float, m: Material, full: bool) -> void:
	var bowl := lathe([Vector2(r * 0.55, 0), Vector2(r * 0.8, tall * 0.45), Vector2(r * 0.98, tall * 0.85), Vector2(r, tall), Vector2(r * 0.9, tall + 0.04), Vector2(r * 0.84, tall - 0.12), Vector2(0.02, tall - 0.14)], at_, m, false, 26)
	var c := CollisionShape3D.new()
	c.shape = (bowl.get_child(0) as MeshInstance3D).mesh.create_convex_shape()
	c.position = at_
	camera_wall().add_child(c)
	if full:
		cyl(at_ + Vector3.UP * (tall - 0.12), r * 0.86, 0.06, _hot(), -1, false, 26)
	# Drips of stone down the front
	for i in 5:
		var a := PI * (0.2 + 0.15 * i)
		cyl(at_ + Vector3(cos(a) * r * 0.86, tall * 0.1, sin(a) * r * 0.86), 0.05, tall * 0.8, m, 0.16, false, 8)


var _hot_mat: ShaderMaterial

func _hot() -> ShaderMaterial:
	if _hot_mat == null:
		_hot_mat = shader("water", {"deep": Color("0c7f92"), "shallow": Color("5fe8dc"), "flow": Vector2(0.1, 0.2), "speed": 0.35, "foamy": 0.08, "alpha": 0.82, "wave": 0.0})
	return _hot_mat


func _pool(at_: Vector3, r: float, m: Material) -> void:
	lathe([Vector2(r + 0.5, 0.0), Vector2(r + 0.4, 0.09), Vector2(r + 0.05, 0.1), Vector2(r, 0.03)], at_, m, false, 36)
	cyl(at_ + Vector3.UP * 0.005, r, 0.05, _hot(), -1, false, 36)
	# Colour bands of the kind hot water leaves
	for i in 3:
		lathe([Vector2(r + 0.5 + i * 0.35, 0.004), Vector2(r + 0.82 + i * 0.35, 0.008), Vector2(r + 0.85 + i * 0.35, 0.0)], at_, paint([Color("d8682a"), Color("e8a838"), Color("8a9a3a")][i], 0.6), false, 36)
	weather("steam", at_ + Vector3.UP * 0.4, Vector3(r * 1.4, 0.2, r * 1.4), 7, Color(1, 0.97, 0.92, 0.16))


func _walks() -> void:
	# Boardwalks and a lookout hut; rails only where they don't spoil a good throw
	var plank := mat("Planks040", Color("b08a68"), 1.6)
	var post := mat("Wood095", Color("6a4a38"), 1.2)
	slab(Vector3(0, 0.14, 11.4), Vector3(16, 0.14, 2.0), plank)
	for s: float in [-1.0, 1.0]:
		slab(Vector3(s * 13.4, 2.44, -2.0), Vector3(8.6, 0.14, 1.8), plank)
		slab(Vector3(s * 19.0, 0.14, 6), Vector3(1.8, 0.14, 11), plank)
		ramp(Vector3(s * 19.0, 0.1, 4.6), Vector3(s * 19.0, 2.4, -1.0), 2.0, plank, 0.16)
		rail(Vector3(s * 20.0, 2.3, -8.6), Vector3(s * 20.0, 2.3, -2.0), post, 1.0, 1.4)
		rail(Vector3(s * 19.6, 0.1, 5.4), Vector3(s * 19.6, 0.1, 11.8), post, 1.0, 1.4)
		for z: float in [2.4, 11.8]:
			_torch(Vector3(s * 17.6, 0, z))
		_torch(Vector3(s * 3.6, 2.3, -7.8))
	# Lookout on the top step
	for x: float in [-2.6, 2.6]:
		for z: float in [-15.6, -11.2]:
			box(Vector3(x, 4.8, z), Vector3(0.24, 4.4, 0.24), post)
	for s: float in [-1.0, 1.0]:
		var r := box(Vector3(0, 9.6, -13.4), Vector3(3.9, 0.16, 6.2), mat("Planks040", Color("8a5a44"), 1.4), 0, Vector3.ZERO, false)
		r.basis = Basis(Vector3.BACK, s * -0.42)
		r.position = Vector3(s * 1.7, 9.55, -13.4)
	box(Vector3(0, 8.7, -11.2), Vector3(5.6, 0.24, 0.24), post, 0, Vector3.ZERO, false)
	box(Vector3(0, 7.86, -11.15), Vector3(3.6, 0.7, 0.1), plank, 0, Vector3.ZERO, false)
	sign_text("STAY ON THE PATH", Vector3(0, 8.2, -11.06), 0, Color("4a2a1c"), 0.0032, 0.7, "BarlowCondensed-Bold")
	lamp(Vector3(0, 7.8, -13.4), SUNNY, 2.4, 7.0)
	unseen(Vector3(0, 4.8, -16.9), Vector3(44, 16, 0.6))
	for p: Vector3 in [Vector3(-17.4, 0, 10.6), Vector3(9.0, 0, 10.4), Vector3(-8.6, 2.3, -7.6), Vector3(18.4, 2.3, -7.4), Vector3(4.4, 4.8, -15.4), Vector3(-16.4, 4.8, -14.8)]:
		loose("keg", p)
	for p: Vector3 in [Vector3(-9.0, 0, 10.6), Vector3(17.2, 0, 1.2), Vector3(9.4, 2.3, -7.4), Vector3(-18.6, 2.3, -7.2), Vector3(-4.4, 4.8, -15.4), Vector3(16.6, 4.8, -15.0)]:
		loose("crate", p, rng.randf() * 60)
	grass(Vector3(0, 4.8, -15.4), Vector2(36, 2.4), 900, Color("8a8a3a"), Color("d8b860"), 0.4)
	grass(Vector3(0, 2.3, -7.9), Vector2(40, 1.4), 600, Color("8a8a3a"), Color("d8b860"), 0.32)


func _torch(at_: Vector3) -> void:
	cyl(at_, 0.09, 2.2, mat("Wood095", Color("5a4032"), 0.8), 0.07, true, 10)
	lathe([Vector2(0.08, 2.1), Vector2(0.24, 2.4), Vector2(0.2, 2.42), Vector2(0.02, 2.3)], at_, paint(Color("2a2420"), 0.5, 0.6), false, 14)
	ball(at_ + Vector3.UP * 2.5, 0.15, glow(Color("ff9a40"), 4.0))
	lamp(at_ + Vector3.UP * 2.8, Color("ff9a50"), 2.0, 6.0)


func _volcano() -> void:
	# The mountain behind, a thread of smoke, black sand and sea far below, more cones along the coast.
	var ash := ground("Rock063", Color("8a6a62"), 9.0)
	var p: Array[Vector2] = []
	for i in 12:
		var k := i / 11.0
		p.append(Vector2(lerpf(74.0, 9.0, pow(k, 0.62)), -22.0 + k * 62.0))
	p.append(Vector2(6.0, 36.0))
	lathe(p, Vector3(-14, 0, -88), ash, false, 48, 0.5)
	lamp(Vector3(-14, 40, -80), Color("ff6a30"), 14.0, 26.0)
	var smoke := weather("steam", Vector3(-14, 42, -88), Vector3(8, 3, 8), 26, Color(0.9, 0.75, 0.72, 0.4))
	var m := smoke.process_material as ParticleProcessMaterial
	m.scale_min = 5.0
	m.scale_max = 9.0
	m.initial_velocity_min = 3.0
	m.initial_velocity_max = 5.0
	m.direction = Vector3(0.5, 1, 0)
	smoke.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(90, 60, 80))
	for i in 9:
		rock(Vector3(-32 + i * 8.0, 4.0 + rng.randf() * 3.0, -23 - rng.randf() * 5.0), Vector3(11, 12, 9), ash, rng.randf() * 360, false)
	for i in 10:
		tree(Vector3(-34 + i * 7.6, 8.4 + rng.randf(), -21.5 - rng.randf() * 3), rng.randf_range(6, 10), Color("4a5a30"), Color("b8a048"), "pine", Color("5a4032"))
	var sea := PlaneMesh.new()
	sea.size = Vector2(500, 500)
	_place(sea, Vector3(0, -24, 120), Vector3.ZERO, shader("water", {"deep": Color("1a4a6a"), "shallow": Color("4a9ab0"), "foam": Color("ffe8d0"), "size": 0.2, "speed": 0.6, "foamy": 0.2, "alpha": 1.0, "wave": 0.0}), null)
	for i in 7:
		var x := -80.0 + i * 28.0
		rock(Vector3(x, -22, 70 + rng.randf() * 50), Vector3(20, 14 + rng.randf() * 14, 16), ash, rng.randf() * 360, false)
	mountains(150, 24, -24, Color("a08aa0"), 17)
	mountains(195, 40, -24, Color("d0b0b0"), 23)


func start() -> void:
	for v: Vector3 in VENTS:
		lathe([Vector2(1.7, 0.0), Vector2(1.35, 0.14), Vector2(1.0, 0.18), Vector2(0.85, 0.02)], v, ground("Plaster003", Color("ecd8b8"), 2.0, {"dirt": 1.0, "stain": Color("c87a3a")}), false, 26)
		cyl(v + Vector3.UP * 0.01, 0.9, 0.03, glow(Color("2fb8c0"), 0.7), -1, false, 24)
		weather("steam", v + Vector3.UP * 0.4, Vector3(0.6, 0.2, 0.6), 5, Color(1, 1, 1, 0.22))
		var p := GPUParticles3D.new()
		var m := ParticleProcessMaterial.new()
		m.direction = Vector3.UP
		m.spread = 7.0
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = 0.5
		m.initial_velocity_min = 13.0
		m.initial_velocity_max = 20.0
		m.gravity = Vector3(0, -18, 0)
		m.scale_min = 0.5
		m.scale_max = 1.5
		p.process_material = m
		p.amount = 90
		p.lifetime = 1.3
		var q := QuadMesh.new()
		q.size = Vector2(1.0, 1.0)
		var s := StandardMaterial3D.new()
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		s.albedo_texture = Fx.puff()
		s.albedo_color = Color(0.93, 0.99, 1.0, 0.5)
		q.material = s
		p.draw_pass_1 = q
		p.emitting = false
		p.visibility_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 15, 10))
		add_child(p)
		p.position = v
		_jets.append([p, danger(v + Vector3.UP * 0.16, Vector2(3.6, 3.6), POOL, true)])


## Every 7.5 s a pair of vents rumbles for 2 s and blows for 1.4 s. The pairs take turns.
func tick(_dt: float) -> void:
	if not Game.rules.hazards:
		return
	var half := EVERY * 0.5
	var t := fmod(time, half)
	var pair := int(floorf(time / half)) % 3
	if now_is("warn", half, 4.0):
		for i in 2:
			Sfx.at("rumble", VENTS[pair * 2 + i], 2.0)
		if int(floorf(time / half)) < 2:
			arena.announced.emit("GEYSERS!", POOL)
	if now_is("blow", half, 6.0):
		for i in 2:
			Sfx.at("water", VENTS[pair * 2 + i], 3.0, 0.8)
			arena.fx.ring(VENTS[pair * 2 + i] + Vector3.UP * 0.2, 3.0, POOL)
	for i in VENTS.size():
		var mine := i / 2 == pair
		var blows := mine and t > 6.0 and t < 7.4
		(_jets[i][0] as GPUParticles3D).emitting = blows
		warn(_jets[i][1], clampf((t - 4.0) / 2.0, 0.0, 1.0) if mine and t > 4.0 and t < 6.2 else 0.0)
		if not blows:
			continue
		for f in arena.fighters:
			var d: Vector3 = f.global_position - VENTS[i]
			if not f.alive() or Vector2(d.x, d.z).length() > 1.7 or d.y < -0.5 or d.y > 3.0 or f.mem.get("vent_t", -9.0) > arena.clock - 1.5:
				continue
			f.mem.vent_t = arena.clock
			# A lift, not a punishment: scalded a little, and up you go, further from the edge.
			if arena.host():
				arena.map_hit(f, 5.0, Vector3(-signf(VENTS[i].x) * 4.0, 23.0, -8.0), "WHOOSH")
