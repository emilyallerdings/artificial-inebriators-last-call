extends RefCounted
## Small helpers shared by Shellac, Brine, Rosa, Wick, Lucky Lou, Pidge, Tilda, Hush, Parallax and Mags.


## The floor under a point, or the point itself over a drop.
static func floor_at(arena: Arena, p: Vector3) -> Vector3:
	var h := arena.ray(p + Vector3.UP * 1.5, p + Vector3.DOWN * 14.0)
	return h.position if not h.is_empty() else p


## Where on the floor the fighter is aiming, at most `far` metres away. The same on every machine that knows the aim.
static func aim_floor(c: Cast, far: float) -> Vector3:
	var p := c.arena.aim_point(c.f)
	if c.f.bot and is_instance_valid(c.target) and c.target.alive():
		p = c.f.bot.astray(c.f.center(), c.target.global_position, 1.0, c.target)
	var d := p - c.f.global_position
	d.y = 0.0
	p = c.f.global_position + d.limit_length(far)
	var wall := c.arena.ray(c.f.center(), Vector3(p.x, c.f.center().y, p.z))
	if not wall.is_empty():
		p = wall.position + wall.normal * 0.8
	return floor_at(c.arena, p)


## Hits everybody standing near the floor within a ring: jumping avoids it.
static func quake(c: Cast, at: Vector3, inner: float, outer: float, o: Dictionary) -> void:
	if not c.mine():
		return
	for v in c.arena.targets(c.f):
		var d := v.global_position - at
		var far := Vector2(d.x, d.z).length()
		if absf(d.y) > 0.9 or far > outer + v.radius() or far < inner - v.radius():
			continue
		var h := o.duplicate()
		h.dir = d if far > 0.3 else c.flat()
		c.hit(v, h)
	c.arena.whack(c.f, at + Vector3.UP * 0.5, outer * 0.8, o)


static func glow(color: Color, power := 1.6, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color, alpha)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = power
	m.roughness = 0.4
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func shape(mesh: Mesh, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static func disc(radius: float, high: float, m: Material) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = high
	c.radial_segments = 40
	return shape(c, m)


static func orb(radius: float, m: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	return shape(s, m)


static func bar(size: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return shape(b, m)


static func model(id: String) -> Node3D:
	var path := "res://assets/weapons/%s.glb" % id
	return (Keep.file(path) as PackedScene).instantiate() if ResourceLoader.exists(path) else Node3D.new()


## A dark disc and a closing ring on the floor: something is about to land here.
static func warn(c: Cast, at: Vector3, radius: float, secs: float, color: Color) -> void:
	var n := disc(radius, 0.03, glow(color, 0.35, 0.16))
	n.set_meta("warns_of", c.f)
	c.arena.fx.add_child(n)
	n.global_position = at + Vector3.UP * 0.05
	n.scale = Vector3(1.25, 1, 1.25)
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3(0.35, 1, 0.35), secs).set_ease(Tween.EASE_IN)
	t.tween_callback(n.queue_free)
	c.arena.fx.ring(at + Vector3.UP * 0.06, radius, color, secs)


## Turns a shot into a musical note that rocks as it flies. Hand it to a shot as on_tick.
static func note(s: Shot, color: Color) -> void:
	var n: Node3D = s.get_meta("note") if s.has_meta("note") else null
	if n == null:
		n = Node3D.new()
		var m := glow(color, 2.2)
		var head := orb(0.17, m)
		head.scale = Vector3(0.7, 0.75, 1.1)
		head.rotation.x = 0.4
		var stem := bar(Vector3(0.05, 0.62, 0.05), m)
		stem.position = Vector3(0, 0.32, 0.15)
		var flag := bar(Vector3(0.05, 0.12, 0.3), m)
		flag.position = Vector3(0, 0.55, 0.28)
		flag.rotation.x = 0.6
		for p: Node3D in [head, stem, flag]:
			n.add_child(p)
		s.add_child(n)
		s.set_meta("note", n)
	n.global_rotation = Vector3(sin(s.life * 22.0) * 0.45, atan2(-s.velocity.x, -s.velocity.z), 0)


## Plain, unlit-by-itself stuff: dough, tape, thorns.
static func matte(color: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic_specular = 0.2
	m.emission_enabled = true ## A touch, so it still shows in a dark corner.
	m.emission = color
	m.emission_energy_multiplier = 0.12
	return m


## A real strand between two points that thins out and vanishes. Lumps make it dough, a flat size makes it tape.
static func strand(c: Cast, from: Vector3, to: Vector3, size: Vector2, m: Material, lumps: int, secs: float) -> void:
	var d := to - from
	if d.length() < 0.1:
		return
	var n := Node3D.new()
	c.arena.fx.add_child(n)
	n.look_at_from_position(from, to, Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT)
	var b := bar(Vector3(size.x, size.y, d.length()), m)
	b.position.z = -d.length() * 0.5
	n.add_child(b)
	for i in lumps:
		var o := orb(size.x * (1.0 + 0.35 * sin(i * 2.3)), m)
		o.position.z = -d.length() * (i + 0.5) / lumps
		o.scale.z = 1.8
		n.add_child(o)
	var t := n.create_tween()
	t.tween_interval(secs * 0.4)
	t.tween_property(n, "scale", Vector3(0.05, 0.05, 1.0), secs * 0.6)
	t.tween_callback(n.queue_free)


## A thorn that shoots up out of a point and shrinks back.
static func thorn(c: Cast, at: Vector3, dir: Vector3, length: float, m: Material) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.14
	cone.height = length
	cone.radial_segments = 7
	var n := Node3D.new()
	c.arena.fx.add_child(n)
	n.global_position = at
	n.quaternion = Quaternion(Vector3.UP, dir.normalized())
	var s := shape(cone, m)
	s.position.y = length * 0.5
	n.add_child(s)
	n.scale = Vector3(1, 0.05, 1)
	var t := n.create_tween()
	t.tween_property(n, "scale:y", 1.0, 0.07).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.3)
	t.tween_property(n, "scale", Vector3(0.05, 0.05, 0.05), 0.25)
	t.tween_callback(n.queue_free)


## Gives a shot a five-pointed star that spins as it flies. Hand it to a shot as on_tick.
static func star(s: Shot, color: Color, size: float, dt: float) -> void:
	var n: Node3D = s.get_meta("star") if s.has_meta("star") else null
	if n == null:
		n = Node3D.new()
		var m := glow(color, 2.4)
		for i in 5:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.42 * size
			cone.height = size
			cone.radial_segments = 4
			var p := shape(cone, m)
			p.scale.z = 0.4
			p.rotation.z = i * TAU / 5.0
			p.position = Vector3(-sin(p.rotation.z), cos(p.rotation.z), 0) * size * 0.6
			n.add_child(p)
		s.add_child(n)
		s.set_meta("star", n)
	n.rotation.y = 0.5
	n.rotate_object_local(Vector3.BACK, dt * 14.0)


## Metal props go nearly black without reflections: takes some of the metal out of a model.
static func brighten(n: Node, color: Color) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i).duplicate() as StandardMaterial3D
			if m == null:
				continue
			m.metallic = 0.35
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = 0.25
			mi.set_surface_override_material(i, m)
