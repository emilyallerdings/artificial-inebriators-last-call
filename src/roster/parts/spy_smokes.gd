extends RefCounted
## The Spy's cigarettes. The first one belongs to his model and does nothing. Every other one gives health while it burns, for a piece of the most he can
## have, and they all stay in his mouth together. In f.mem: smoked (how many in this life), smokes ([seconds left, its node], the oldest first).

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const BURNS := 10.0 ## Seconds.
const GIVES := 15.0
const TAKES := 5.0
const LEAST := 10.0 ## He never kills himself with them.
const MOUTH := Vector3(0.0, -0.022, 0.13) ## Seen from his head.
const TIP := Vector3(0.07, -0.02, 0.18) ## The end of the first one.
const PLUMES := 2 ## So many have a thread of smoke of their own; the cloud over his head does the rest.
const FULL := 15.0 ## Cigarettes at once from which on the cloud gets no bigger.

static var _made := {}


static func most(f: Fighter) -> float:
	return maxf(f.def.max_health() - TAKES * f.mem.get("smoked", 0), LEAST)


## What those that burn still have to give, as far as there is room for it.
static func left(f: Fighter) -> float:
	var sum := 0.0
	for s: Array in f.mem.get("smokes", []):
		sum += s[0] / BURNS * GIVES
	return clampf(most(f) - f.health, 0.0, sum)


static func another(f: Fighter, own: Body) -> void:
	f.mem.smoked = f.mem.get("smoked", 0) + 1
	var all: Array = f.mem.get_or_add("smokes", [])
	var taken := all.map(func(s: Array) -> int: return s[2])
	var place := 0
	while place in taken:
		place += 1
	var n := _one(place)
	own.socket("DEF-head").add_child(n)
	own.join(n)
	all.append([BURNS, n, place])
	_cloud(f, own)
	if f.arena.host() and f.health > most(f):
		f.arena.set_health.rpc(f.seat, most(f))
	f.arena.fx.light(n.global_position, Color("ffb060"), 1.5, 1.5, 0.15)


static func burn(f: Fighter, dt: float) -> void:
	var all: Array = f.mem.get("smokes", [])
	if all.is_empty():
		return
	f.mem.owed = f.mem.get("owed", 0.0) + all.size() * GIVES / BURNS * dt
	for s: Array in all.duplicate():
		s[0] -= dt
		s[1].get_child(0).scale.z = lerpf(0.35, 1.0, clampf(s[0] / BURNS, 0.0, 1.0)) # Shorter and shorter.
		if s[0] <= 0.0:
			s[1].queue_free()
			all.erase(s)
			_puffs(f)
	if f.mem.owed >= 1.0 or all.is_empty():
		if f.arena.host() and f.health < most(f):
			f.arena.set_health.rpc(f.seat, minf(f.health + f.mem.owed, most(f)))
		f.mem.owed = 0.0


static func out(f: Fighter) -> void:
	for s: Array in f.mem.get("smokes", []):
		s[1].queue_free()
	f.mem.erase("smokes")
	_puffs(f)


## All of them together smoke: the more there are, the more, the bigger and the higher.
static func _cloud(f: Fighter, own: Body) -> void:
	if not is_instance_valid(f.mem.get("cloud")):
		var p := _plume(MOUTH + Vector3(0, 0.0, 0.09))
		p.process_material = p.process_material.duplicate()
		p.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		p.process_material.emission_sphere_radius = 0.03
		p.process_material.color_ramp = p.process_material.color_ramp.duplicate(true)
		p.draw_pass_1 = p.draw_pass_1.duplicate(true)
		p.draw_pass_1.material.billboard_keep_scale = true # Or every puff stays as small as it began.
		p.amount = 110
		p.lifetime = 2.6
		p.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
		var holder := Node3D.new() # join() looks at what is below a node.
		own.socket("DEF-head").add_child(holder)
		holder.add_child(p)
		own.join(holder)
		f.mem.cloud = p
	_puffs(f)


static func _puffs(f: Fighter) -> void:
	if not is_instance_valid(f.mem.get("cloud")):
		return
	var p: GPUParticles3D = f.mem.cloud
	var many: int = f.mem.get("smokes", []).size()
	var k := minf(many / FULL, 1.0)
	p.emitting = many > 0
	p.amount_ratio = lerpf(0.15, 1.0, k)
	var m: ParticleProcessMaterial = p.process_material
	m.scale_min = lerpf(0.8, 3.0, k)
	m.scale_max = lerpf(1.6, 8.0, k)
	m.initial_velocity_min = lerpf(0.15, 0.35, k)
	m.initial_velocity_max = lerpf(0.25, 0.8, k)
	m.spread = lerpf(10.0, 28.0, k)
	((m.color_ramp as GradientTexture1D).gradient as Gradient).set_color(0, Color(0.85, 0.84, 0.86, lerpf(0.12, 0.34, k)))


## Number n of his mouthful: fanned out from the middle, in rows, no two quite alike.
static func _one(n: int) -> Node3D:
	if not _made.has("stick"):
		var tube := func(r: float, from: float, to: float, m: Material) -> MeshInstance3D:
			var c := CylinderMesh.new()
			c.top_radius = r
			c.bottom_radius = r
			c.height = to - from
			c.radial_segments = 8
			c.rings = 1
			var i := Kit.shape(c, m)
			i.rotation.x = PI * 0.5
			i.position.z = (from + to) * 0.5
			i.layers = 2
			return i
		var root := Node3D.new()
		var stick := Node3D.new()
		root.add_child(stick)
		for part: Array in [[0.0045, 0.0, 0.026, Kit.matte(Color("c88a4a"), 0.8)], [0.0044, 0.026, 0.084, Kit.matte(Color("efece4"), 0.8)], [0.0046, 0.084, 0.09, Kit.glow(Color("ff5a1e"), 2.5)]]:
			var i: Node3D = tube.call(part[0], part[1], part[2], part[3])
			stick.add_child(i)
		for i in stick.get_children():
			i.owner = root
		stick.owner = root
		var p := PackedScene.new()
		p.pack(root)
		root.free()
		_made.stick = p
	var c: Node3D = _made.stick.instantiate()
	var row := n / 7
	var i := n % 7
	var side := ceilf(i / 2.0) * (-1.0 if i % 2 else 1.0)
	c.position = MOUTH + Vector3(side * 0.0095, 0.009 * (row % 3) * (1 if row % 2 else -1), -0.004 * absf(side))
	c.rotation_degrees = Vector3(6.0 - 11.0 * (row % 3) * (1 if row % 2 else -1) + sin(n * 2.4) * 5.0, side * 13.0 + sin(n * 1.7) * 4.0, 0)
	if n < PLUMES:
		c.get_child(0).add_child(_plume(Vector3(0, 0, 0.092)))
	return c


static func first(body: Body) -> void:
	body.socket("DEF-head").add_child(_plume(TIP))


## A thread of smoke.
static func _plume(at: Vector3) -> GPUParticles3D:
	if not _made.has("smoke"):
		var m := ParticleProcessMaterial.new()
		m.direction = Vector3.UP
		m.spread = 8.0
		m.initial_velocity_min = 0.12
		m.initial_velocity_max = 0.2
		m.gravity = Vector3(0, 0.12, 0)
		m.scale_min = 0.5
		var grow := Curve.new()
		grow.add_point(Vector2(0, 0.2))
		grow.add_point(Vector2(1, 1.0))
		var grows := CurveTexture.new()
		grows.curve = grow
		m.scale_curve = grows
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(0.85, 0.84, 0.86, 0.13), Color(0.8, 0.8, 0.82, 0.0)])
		var fades := GradientTexture1D.new()
		fades.gradient = fade
		m.color_ramp = fades
		var q := QuadMesh.new()
		q.size = Vector2(0.075, 0.075)
		var look := StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		look.vertex_color_use_as_albedo = true
		look.albedo_texture = Fx.puff()
		q.material = look
		_made.smoke = m
		_made.puff = q
	var p := GPUParticles3D.new()
	p.process_material = _made.smoke
	p.draw_pass_1 = _made.puff
	p.amount = 14
	p.lifetime = 1.5
	p.layers = 2
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	return p
