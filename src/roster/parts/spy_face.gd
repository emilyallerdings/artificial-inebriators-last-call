extends Node
## The Spy's face: he blinks, bares his teeth when he strikes, winces when he is hit, talks while a line of his plays, and is pleased with himself afterwards.
## The expressions are shapes in his model: Blink, Mad, Open, Grin, Pain.

const FAST := 16.0

var f: Fighter
var body: Body
var glad := 0.0 ## Seconds he goes on grinning.
var _mesh: MeshInstance3D
var _now := {"Blink": 0.0, "Mad": 0.0, "Open": 0.0, "Grin": 0.0, "Pain": 0.0}
var _blink := 2.0
var _time := 0.0


static func on(f_: Fighter, body_: Body) -> Node:
	var n: Node = new()
	n.f = f_
	n.body = body_
	for m: MeshInstance3D in body_.model.find_children("*", "MeshInstance3D", true, false):
		if m.get_blend_shape_count() > 0:
			n._mesh = m
	body_.add_child(n)
	return n


func _process(dt: float) -> void:
	if _mesh == null or not body.visible:
		return
	_time += dt
	_blink -= dt
	glad = maxf(glad - dt, 0.0)
	if _blink < -0.12:
		_blink = randf_range(1.6, 5.0)
	var live := is_instance_valid(f) and f.arena != null
	var hurt := live and f.state != Fighter.S.FREE
	var talks := live and Sfx.talking(f)
	var strikes := live and f.cast != null and f.cast.slot in [0, 1, 3]
	var want := {
		"Blink": 1.0 if _blink < 0.0 else 0.0,
		"Pain": 1.0 if hurt else 0.0,
		"Mad": 0.9 if strikes and not hurt else 0.0,
		"Open": 0.25 + 0.3 * absf(sin(_time * 17.0) * sin(_time * 7.3)) if talks else 0.0,
		"Grin": 0.8 if glad > 0.0 and not hurt and not strikes else 0.0,
	}
	for k: String in want:
		_now[k] = move_toward(_now[k], want[k], dt * (28.0 if k in ["Blink", "Open"] else FAST * 0.6))
		var i := _mesh.find_blend_shape_by_name(k)
		if i >= 0:
			_mesh.set_blend_shape_value(i, _now[k])
