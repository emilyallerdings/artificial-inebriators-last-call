extends Node3D
## Tyler1's headset off his head: swung round on its cord, thrown, and pulled back in with or without somebody on it.
## Only looks; what it catches is decided by the shot it follows (see tyler1.gd).

const Self := preload("res://src/roster/parts/headset_lasso.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Rope := preload("res://src/roster/parts/rope.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")

const LINKS := 20
const HOME := 0.26 ## Seconds to come back from a miss.

var f: Fighter
var shot: Shot
var who: Fighter ## Somebody on the end of it.
var here := false ## They have arrived: the headset comes off them.
var done := false
var _worn: MeshInstance3D
var _prop: Node3D
var _cord: MultiMeshInstance3D
var _hand: Callable
var _age := 0.0
var _back := -1.0
var _from := Vector3.ZERO


static func worn(body: Body) -> MeshInstance3D:
	return body.model.find_child("Headset", true, false) as MeshInstance3D


## A loose copy of the one he wears, with its middle at zero.
static func copy(body: Body) -> Node3D:
	var n := Node3D.new()
	var on := worn(body)
	if on == null:
		return n
	var m := MeshInstance3D.new()
	m.mesh = on.mesh
	m.position = -on.mesh.get_aabb().get_center()
	n.add_child(m)
	return n


static func take_off(who_: Fighter) -> Node3D:
	var n: Node3D = Self.new()
	n.f = who_
	who_.arena.fx.add_child(n)
	return n


func _ready() -> void:
	_worn = worn(f.body)
	if _worn:
		_worn.visible = false
	_prop = copy(f.body)
	_prop.scale = Vector3.ONE * 1.35
	_prop.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # Placed every frame, like the cord.
	add_child(_prop)
	var bone := f.body.poser._find("DEF-hand.R")
	_hand = Rope.follow(f.body, "DEF-hand.R", f.body.poser.sk.get_bone_global_rest(bone).origin)
	var st := SurfaceTool.new()
	st.append_from(Kit2.tube(0.013, 0.013, 1.0, 6), 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	st.set_material(Kit.matte(Color("15151b"), 0.5))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = LINKS
	_cord = MultiMeshInstance3D.new()
	_cord.multimesh = mm
	_cord.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cord.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(_cord)
	_prop.global_position = _hand.call()
	_string(_prop.global_position)


## It starts back: from here, or with this person on it.
func reel(at: Vector3, caught: Fighter = null) -> void:
	_from = at
	who = caught
	shot = null
	_back = 0.0


func _process(dt: float) -> void:
	if done:
		return
	_age += dt
	if not is_instance_valid(f) or not f.alive() or (_back < 0.0 and shot == null and _age > 1.0):
		end()
		return
	var hand: Vector3 = _hand.call()
	if _back >= 0.0:
		_back += dt
		if not here and is_instance_valid(who) and who.state == Fighter.S.HELD and who.held_by == f:
			_prop.global_position = who.body.get_global_transform_interpolated().origin + Vector3.UP * who.def.height * 0.62
			_prop.rotation = Vector3(0.5, who.body.global_rotation.y, 0)
		else:
			if who != null: # They are here and let go of: just the last bit to the hand.
				who = null
				_from = _prop.global_position
				_back = HOME * 0.4
			var k := minf(_back / HOME, 1.0)
			_prop.global_position = _from.lerp(hand, k * k) + Vector3.UP * sin(k * PI) * 0.4
			_prop.rotation.x += dt * 14.0
			if k >= 1.0:
				end()
	elif is_instance_valid(shot):
		_prop.global_position = shot.get_global_transform_interpolated().origin
		_prop.rotation = Vector3(0, _age * 26.0, 0.3)
	else: # Round and round over his head, wider and wider.
		var wide := minf(_age * 3.2, 0.95)
		var a := _age * 19.0
		_prop.global_position = hand + Vector3(cos(a) * wide, 0.12 + 0.1 * sin(a * 0.5), sin(a) * wide)
		_prop.rotation = Vector3(0.35, -a, 0)
	if not done:
		_string(hand)


## The cord, always exactly from the hand to the headset: it hangs a little, and ripples while it flies out.
func _string(hand: Vector3) -> void:
	var to := _prop.global_position
	var far := hand.distance_to(to)
	var sag := minf(far * 0.035, 0.45) if _back < 0.0 else 0.02
	var wave := minf(far * 0.02, 0.14) if is_instance_valid(shot) else 0.0
	var side := (to - hand).cross(Vector3.UP).normalized()
	var inv := _cord.global_transform.affine_inverse()
	var last := hand
	for i in LINKS:
		var k := float(i + 1) / LINKS
		var p := hand.lerp(to, k) + (Vector3.DOWN * sag + side * wave * sin(k * TAU * 2.0 - _age * 30.0)) * sin(k * PI)
		var d := p - last
		var long := maxf(d.length(), 0.001)
		var up := Vector3.RIGHT if absf(d.y) > long * 0.95 else Vector3.UP
		var b := Basis.looking_at(d / long, up) if d.length() > 0.001 else Basis.IDENTITY
		_cord.multimesh.set_instance_transform(i, inv * Transform3D(Basis(b.x, b.y, b.z * long * 1.04), (last + p) * 0.5))
		last = p


func end() -> void:
	if done:
		return
	done = true
	if is_instance_valid(_worn):
		_worn.visible = true
	queue_free()
