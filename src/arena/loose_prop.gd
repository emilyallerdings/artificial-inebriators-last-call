class_name LooseProp
extends Node3D
## A keg, stool, crate or bin. Any hit sends it flying; it hurts whoever it meets, breaks, and comes back later.

const COME_BACK := 18.0

var look := "keg"
var home := Transform3D()
var by: Fighter
var velocity := Vector3.ZERO
var flying := false
var gone := 0.0
var _shape: StaticBody3D
var _t := 0.0


func _ready() -> void:
	var size := Vector3(0.7, 0.95, 0.7)
	match look:
		"keg":
			var steel := ArenaMap.mat("Metal049A", Color("b9bcc4"), 1.2)
			_part(_tube(0.33, 0.8), Vector3(0, 0.42, 0), steel)
			for y: float in [0.06, 0.28, 0.56, 0.8]:
				_part(_ring(0.31, 0.37), Vector3(0, y, 0), ArenaMap.paint(Color("8d9098"), 0.3, 1.0))
			_part(_tube(0.06, 0.1), Vector3(0, 0.86, 0), ArenaMap.paint(Color("d9a53a"), 0.3, 1.0))
		"stool":
			_part(_tube(0.24, 0.09), Vector3(0, 0.78, 0), ArenaMap.mat("Leather037", Color("a02c34"), 0.6))
			_part(_ring(0.22, 0.26), Vector3(0, 0.74, 0), ArenaMap.paint(Color("c9a05a"), 0.25, 1.0))
			_part(_tube(0.035, 0.72), Vector3(0, 0.37, 0), ArenaMap.paint(Color("c9a05a"), 0.25, 1.0))
			_part(_ring(0.17, 0.2), Vector3(0, 0.3, 0), ArenaMap.paint(Color("c9a05a"), 0.25, 1.0))
			_part(_tube(0.22, 0.03), Vector3(0, 0.015, 0), ArenaMap.paint(Color("c9a05a"), 0.25, 1.0))
			size = Vector3(0.5, 0.85, 0.5)
		"crate":
			_part(ArenaMap.bevel_box(Vector3(0.8, 0.8, 0.8), 0.03), Vector3(0, 0.4, 0), ArenaMap.mat("Planks040", Color("d9b184"), 0.9))
			for x: float in [-0.38, 0.38]:
				for z: float in [-0.38, 0.38]:
					_part(ArenaMap.bevel_box(Vector3(0.1, 0.84, 0.1), 0.02), Vector3(x, 0.42, z), ArenaMap.mat("Planks040", Color("8f6a45"), 0.9))
			size = Vector3(0.84, 0.84, 0.84)
		"bin": # Round, of light grey plastic, as in Koyo Nishi Park.
			var plastic := ArenaMap.paint(Color("b9bfc4"), 0.45)
			var pail := CylinderMesh.new()
			pail.top_radius = 0.33
			pail.bottom_radius = 0.26
			pail.height = 0.82
			_part(pail, Vector3(0, 0.41, 0), plastic)
			for y: float in [0.62, 0.82]:
				_part(_ring(0.31, 0.37 if y > 0.7 else 0.345), Vector3(0, y, 0), plastic)
			_part(_tube(0.31, 0.02), Vector3(0, 0.815, 0), ArenaMap.paint(Color("33373a"), 0.9)) # It has no lid.
			for x: float in [-0.35, 0.35]:
				_part(ArenaMap.bevel_box(Vector3(0.05, 0.05, 0.2), 0.01), Vector3(x, 0.7, 0), ArenaMap.paint(Color("9aa1a6"), 0.5))
			size = Vector3(0.7, 0.9, 0.7)
		_:
			add_child((Keep.file(look) as PackedScene).instantiate())
	_shape = StaticBody3D.new()
	_shape.collision_layer = 4
	_shape.collision_mask = 0
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.position.y = size.y * 0.5
	_shape.add_child(c)
	add_child(_shape)
	if Arena.current:
		Arena.current.loose.append(self)


func _tube(r: float, h: float) -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 24
	return c


func _ring(inner: float, outer: float) -> Mesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 24
	t.ring_segments = 8
	return t


func _part(m: Mesh, at: Vector3, mat: Material) -> void:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mat
	add_child(i)
	i.position = at


func ready_to_fly() -> bool:
	return visible and not flying


func fly(f: Fighter, dir: Vector3) -> void:
	if not ready_to_fly():
		return
	by = f
	flying = true
	_t = 0.0
	_shape.process_mode = Node.PROCESS_MODE_DISABLED
	_shape.collision_layer = 0
	velocity = Vector3(dir.x, maxf(dir.y, 0.0) + 0.18, dir.z).normalized() * 25.0
	Sfx.at("metal_hit" if look == "keg" else "punch_heavy", global_position)
	Arena.current.fx.sparks(global_position + Vector3.UP * 0.5, dir, Color("ffd9a0"), 10)


func _physics_process(dt: float) -> void:
	var a := Arena.current
	if a == null:
		return
	if gone > 0.0:
		gone -= dt
		if gone <= 0.0:
			transform = home
			visible = true
			_shape.process_mode = Node.PROCESS_MODE_INHERIT
			_shape.collision_layer = 4
			reset_physics_interpolation()
		return
	if not flying:
		return
	_t += dt
	velocity.y -= 16.0 * dt
	var from := global_position + Vector3.UP * 0.4
	var to := from + velocity * dt
	var wall := a.ray(from, to)
	if by.is_local:
		for v in a.targets(by):
			if not v.untouchable() and v.center().distance_to(to) < 0.75 + v.radius():
				a.report_hit(by, v, {"dmg": 12.0, "knock": 15.0, "lift": 0.4, "melee": false, "word": "KEGGED" if look == "keg" else ""}, velocity)
				smash()
				return
	global_position += velocity * dt
	rotate_object_local(Vector3.RIGHT, -11.0 * dt)
	if not wall.is_empty() or _t > 3.0:
		smash()


func smash() -> void:
	flying = false
	visible = false
	gone = COME_BACK
	Arena.current.fx.debris(global_position + Vector3.UP * 0.4, look)
	Sfx.at("smash", global_position)
