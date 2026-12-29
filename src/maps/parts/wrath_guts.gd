extends MeshInstance3D
## Wet ropes that hang from something, or between two things until they tear. Points held together by sticks, drawn as round tubes. In world space.

const N := 11
const SIDES := 7

var _ropes: Array[Dictionary] = []
var _m := ImmediateMesh.new()


func _ready() -> void:
	mesh = _m
	top_level = true
	global_transform = Transform3D.IDENTITY
	custom_aabb = AABB(Vector3.ONE * -300.0, Vector3.ONE * 600.0)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.13
	m.metallic_specular = 0.7
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = m


## From a place on one node to a place on another (null: hangs free). long, fat: metres before the node's own scale. tears: seconds until it lets go of b.
func rope(a: Node3D, at: Vector3, b: Node3D, bt: Vector3, long: float, fat: float, tears := INF) -> void:
	var p := PackedVector3Array()
	var from := a.global_transform * at
	var to := b.global_transform * bt if b else from + Vector3.DOWN * long * a.global_basis.get_scale().y
	for i in N:
		p.append(from.lerp(to, float(i) / (N - 1)))
	_ropes.append({"a": a, "at": at, "b": b, "bt": bt, "long": long, "fat": fat, "tears": tears, "p": p, "was": p.duplicate(), "tint": Color(0.30, 0.03, 0.03).lerp(Color(0.46, 0.17, 0.12), randf())})


func clear() -> void:
	_ropes.clear()
	_m.clear_surfaces()


func _process(dt: float) -> void:
	_m.clear_surfaces()
	if _ropes.is_empty():
		return
	dt = minf(dt, 0.033)
	var any := false
	for r in _ropes:
		if not is_instance_valid(r.a) or not (r.a as Node3D).is_visible_in_tree():
			continue
		_swing(r, dt)
		if not any:
			_m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			any = true
		_draw_rope(r)
	if any:
		_m.surface_end()


func _swing(r: Dictionary, dt: float) -> void:
	var a: Node3D = r.a
	var s := a.global_basis.get_scale().y
	var p: PackedVector3Array = r.p
	var was: PackedVector3Array = r.was
	r.tears -= dt
	if r.tears <= 0.0:
		r.b = null
	var held: bool = r.b != null and is_instance_valid(r.b)
	for i in range(1, N):
		var now := p[i]
		p[i] = now + (now - was[i]) * 0.985 + Vector3.DOWN * 17.0 * sqrt(s) * dt * dt
		was[i] = now
	var step: float = r.long * s / (N - 1)
	for k in 9:
		p[0] = a.global_transform * (r.at as Vector3)
		if held:
			p[N - 1] = (r.b as Node3D).global_transform * (r.bt as Vector3)
		for i in N - 1:
			var d := p[i + 1] - p[i]
			var l := d.length()
			if l > step:
				d *= (l - step) / l * (1.0 if not held else 0.96)
				if i == 0:
					p[i + 1] -= d
				else:
					p[i] += d * 0.5
					p[i + 1] -= d * 0.5
	p[0] = a.global_transform * (r.at as Vector3)
	r.p = p
	r.was = was


func _draw_rope(r: Dictionary) -> void:
	var p: PackedVector3Array = r.p
	var fat: float = r.fat * (r.a as Node3D).global_basis.get_scale().y
	var last: Array = []
	for i in N:
		var along := (p[mini(i + 1, N - 1)] - p[maxi(i - 1, 0)]).normalized()
		if along.length_squared() < 0.5:
			along = Vector3.DOWN
		var side := along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.BACK).normalized()
		var other := along.cross(side)
		var thick := fat * (1.0 + 0.28 * sin(i * 2.3 + fat * 90.0)) * (1.0 if i < N - 1 else 0.35)
		var ring: Array = []
		for k in SIDES:
			var w := TAU * k / SIDES
			var n := side * cos(w) + other * sin(w)
			ring.append([p[i] + n * thick, n])
		if i > 0:
			for k in SIDES:
				var k2 := (k + 1) % SIDES
				for v: Array in [last[k], ring[k], ring[k2], last[k], ring[k2], last[k2]]:
					_m.surface_set_color(r.tint)
					_m.surface_set_normal(v[1])
					_m.surface_add_vertex(v[0])
		last = ring
