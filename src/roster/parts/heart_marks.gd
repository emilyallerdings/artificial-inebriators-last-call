extends Node3D
## How far Koishi's cords have come (see koishi_heart.gd): one little heart circles her after the first hit, two after the
## second, and those beat, because the next one catches. Everybody sees them, unless she can't be seen herself.

const Self := preload("res://src/roster/parts/heart_marks.gd")
const Shapes := preload("res://src/roster/parts/koishi_shapes.gd")

var f: Fighter
var body: Body
var _hearts: Array[MeshInstance3D] = []
var _there: Array[float] = [0.0, 0.0]
var _t := 0.0


static func on(f_: Fighter, body_: Body) -> void:
	if f_ == null or body_.poser == null or body_.poser._find("third_eye") < 0:
		return
	var n: Node3D = Self.new()
	n.f = f_
	n.body = body_
	n.name = "HeartMarks"
	for i in 2:
		var h := Shapes.tip(0.1)
		h.visible = false
		h.layers = 2
		n._hearts.append(h)
		n.add_child(h)
	body_.add_child(n) # Vanishes and fades with her.


func _process(dt: float) -> void:
	if not is_instance_valid(f) or not f.is_inside_tree() or not body.is_inside_tree(): # In the menus nobody is there but her body.
		return
	_t += dt
	var level := int(f.mem.get("cord", 0)) if f.alive() else 0
	var mid := f.get_global_transform_interpolated().origin + Vector3.UP * f.def.height * 0.62 * f.size() # The height of her third eye.
	for i in 2:
		_there[i] = move_toward(_there[i], 1.0 if level > i else 0.0, dt * 5.0)
		var h := _hearts[i]
		h.visible = _there[i] > 0.0
		if not h.visible:
			continue
		var a := _t * (2.6 if level > 1 else 1.7) + i * PI
		var beat := 1.0 + (0.28 * pow(maxf(sin(_t * 7.0), 0.0), 3.0) if level > 1 else 0.0)
		var pop := _there[i] * (1.0 + 0.8 * sin(_there[i] * PI)) # Swells for a moment as it comes and goes.
		var out := Vector3(sin(a), 0, cos(a))
		h.global_position = mid + (out * 0.62 + Vector3.UP * 0.07 * sin(_t * 2.3 + i * 2.0)) * f.size()
		h.global_basis = Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI).scaled(Vector3.ONE * maxf(pop * beat, 0.01) * f.size())
