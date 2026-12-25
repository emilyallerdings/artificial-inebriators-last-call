extends RefCounted
## Small helpers shared by Shellac, Brine, Rosa, Wick, Lucky Lou, Pidge, Tilda, Hush, Parallax and Mags.


## The floor under a point, or the point itself over a drop.
static func floor_at(arena: Arena, p: Vector3) -> Vector3:
	var h := arena.ray(p + Vector3.UP * 1.5, p + Vector3.DOWN * 14.0)
	return h.position if not h.is_empty() else p


## Where on the floor the fighter is aiming, at most `far` metres away. The same on every machine that knows the aim.
static func aim_floor(c: Cast, far: float) -> Vector3:
	var p := c.f.global_position + c.flat() * far * 0.7
	if is_instance_valid(c.target) and c.target.alive():
		p = c.target.global_position
	else:
		p = c.arena.aim_point(c.f)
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
	for v in c.arena.enemies(c.f):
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
	return (load(path) as PackedScene).instantiate() if ResourceLoader.exists(path) else Node3D.new()


## A dark disc and a closing ring on the floor: something is about to land here.
static func warn(c: Cast, at: Vector3, radius: float, secs: float, color: Color) -> void:
	var n := disc(radius, 0.03, glow(color, 0.7, 0.28))
	c.arena.fx.add_child(n)
	n.global_position = at + Vector3.UP * 0.05
	n.scale = Vector3(1.25, 1, 1.25)
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3(0.35, 1, 0.35), secs).set_ease(Tween.EASE_IN)
	t.tween_callback(n.queue_free)
	c.arena.fx.ring(at + Vector3.UP * 0.06, radius, color, secs)
