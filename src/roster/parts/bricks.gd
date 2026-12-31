extends Node3D
## What is left of somebody made of Lego: his pieces hop off each other, tumble, and lie there, with a handful of studs out of him, as in the games.
## Then all of it blinks and is gone. Only for show, on every machine by itself.

const FALL := 20.0
const STUDS := 16
const COLORS := [Color("c9ced6"), Color("c9ced6"), Color("ffc62b"), Color("ffc62b"), Color("3f8cff")]
const BLINKS := 1.35 ## Seconds after which they begin to blink.
const GONE := 1.85

static var _stud: ArrayMesh

var floor_y := 0.0
var _bits: Array = [] ## [node, speed, turning (axis * radians a second), how high its middle lies]
var _t := 0.0


## pieces: a scene with one mesh for each piece, where they belong on the body. at: how the body stands.
func burst(pieces: String, at: Transform3D, ground: float) -> void:
	floor_y = ground
	var whole := (load(pieces) as PackedScene).instantiate()
	var mid := at.origin + Vector3.UP * 0.45
	for m: MeshInstance3D in whole.find_children("*", "MeshInstance3D", true, false):
		var piece := MeshInstance3D.new()
		piece.mesh = m.mesh
		add_child(piece)
		piece.global_transform = at * m.transform
		var box := m.mesh.get_aabb().size
		var out := (piece.global_position - mid) * Vector3(1, 0, 1)
		_bits.append([piece, out * 5.0 + Vector3(randf_range(-1, 1), randf_range(3.2, 5.4), randf_range(-1, 1)), Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), minf(box.x, minf(box.y, box.z)) * 0.5])
	whole.free()
	for i in STUDS:
		var coin := MeshInstance3D.new()
		coin.mesh = _coin()
		var paint := StandardMaterial3D.new()
		paint.albedo_color = COLORS[i % COLORS.size()]
		paint.metallic = 0.3
		paint.roughness = 0.25
		paint.emission_enabled = true
		paint.emission = COLORS[i % COLORS.size()] * 0.35
		coin.material_override = paint
		add_child(coin)
		coin.global_position = mid
		var a := TAU * i / STUDS + randf_range(-0.2, 0.2)
		_bits.append([coin, Vector3(cos(a) * randf_range(1.2, 3.2), randf_range(4.0, 7.0), sin(a) * randf_range(1.2, 3.2)), Vector3(0, 12, 0), 0.075])
	reset_physics_interpolation()


## A disc with a smaller one on it, standing on its edge.
static func _coin() -> ArrayMesh:
	if _stud == null:
		var st := SurfaceTool.new()
		for one: Array in [[0.07, 0.03, 0.0], [0.045, 0.02, 0.025]]:
			var c := CylinderMesh.new()
			c.top_radius = one[0]
			c.bottom_radius = one[0]
			c.height = one[1]
			c.radial_segments = 14
			c.rings = 1
			st.append_from(c, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, one[2])))
		_stud = st.commit()
	return _stud


func _physics_process(dt: float) -> void:
	_t += dt
	if _t > GONE:
		queue_free()
		return
	visible = _t < BLINKS or fmod(_t, 0.12) < 0.07
	for b: Array in _bits:
		var n: Node3D = b[0]
		b[1].y -= FALL * dt
		n.global_position += b[1] * dt
		var turn: Vector3 = b[2] * dt
		if turn.length() > 0.0001:
			n.global_basis = Basis(turn.normalized(), turn.length()) * n.global_basis
		if n.global_position.y < floor_y + b[3] and b[1].y < 0.0:
			n.global_position.y = floor_y + b[3]
			if b[1].y < -2.5:
				Sfx.at("sfx/tyler1/axe_fall", n.global_position, -20.0, randf_range(1.9, 2.5))
			b[1] = Vector3(b[1].x * 0.55, -b[1].y * 0.38, b[1].z * 0.55)
			b[2] = b[2] * Vector3(0.4, 0.9, 0.4)
