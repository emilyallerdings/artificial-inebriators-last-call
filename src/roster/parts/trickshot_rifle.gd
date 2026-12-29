extends "res://src/roster/parts/long_gun.gd"
## The Intervention in his hands. On top of holding it: it kicks, the right hand works the bolt after a shot, the left one reloads
## the tube, and what he drinks, throws and talks into is in the left hand while the move for it runs. All of it is read off the
## time of the move, so it is the same on every machine and nothing stays behind.

var bolt: Array[Node3D] = [] ## Lever and knob.
var tube: Array[Node3D] = []
var can: Node3D
var radio: Node3D
var hawk: Node3D

const KNOB := Vector3(-0.078, 0.048, 0.002)
const BACK := 0.1 ## How far the bolt slides.

var _rest: Array[Vector3] = []
var _shoulder := Vector3.ZERO


## Like LongGun.hold(), which can only make the plain kind.
func put_on(f_: Fighter, body_: Body, rifle: Node3D) -> void:
	f = f_
	body = body_
	piece = rifle
	for j: String in ["upper_arm", "forearm", "hand"]:
		for s: String in ["L", "R"]:
			_bones[j + s] = body.poser._find("DEF-%s.%s" % [j, s])
	body.dress(piece)
	body.poser.sk.add_child(piece)
	body.poser.sk.add_child(self)
	_shoulder = butt
	for n: Node3D in bolt + tube:
		_rest.append(n.position)


func _process_modification_with_delta(dt: float) -> void:
	var cast: Cast = f.cast if is_instance_valid(f) else null
	var slot := cast.slot if cast else -1
	var t := cast.t if cast else 0.0
	can.visible = slot == 4 and t > 0.03 and t < 0.41
	radio.visible = slot == 3 and t > 0.05 and t < 0.6
	hawk.visible = slot == 2 and t < 0.17
	if slot in free_left: # Quick: the tomahawk is gone after 0.17 s.
		_left = move_toward(_left, 0.0, dt * 12.0)
	if slot in fire and t > 0.0: # At the eye by the time it goes off.
		_up = maxf(_up, minf(t / 0.05, 1.0))
	var shot: float = {0: 0.06, 1: 0.42, 5: 0.14}.get(slot, 9.0)
	butt = _shoulder + Vector3(0, 0, 0.055 * _bump(t, shot, shot + 0.02, shot + 0.03, shot + 0.2))
	super(dt)
	var sk := get_skeleton()
	if sk == null:
		return
	var slid := _bump(t, 0.48, 0.59, 0.68, 0.79) if slot == 0 else 0.0
	for i in bolt.size():
		bolt[i].position = _rest[i] + Vector3(0, 0, -BACK * slid)
	var pumped := _bump(t, 0.28, 0.36, 0.42, 0.5) if slot == 5 else 0.0
	for i in tube.size():
		tube[i].position = _rest[bolt.size() + i] + Vector3(0, 0, 0.09 * pumped)
	var g := piece.transform.basis.orthonormalized()
	var at := piece.transform.origin
	if slot == 0:
		var palm := (g.x - g.y).normalized()
		_reach(sk, "R", at + g * (KNOB + Vector3(-0.01, 0.01, -BACK * slid)), Basis(g.z, palm, g.z.cross(palm)), Vector3(-1.0, -0.6, -0.4), _bump(t, 0.32, 0.47, 0.82, 0.98))
	elif slot == 5: # Hand to the tube, and pump it for the next one.
		var fingers := (g.z * 0.8 - g.x * 0.6).normalized()
		_reach(sk, "L", at + g * Vector3(0, 0.01, 0.52 + 0.09 * pumped), Basis(fingers, g.y, -fingers.cross(g.y)), Vector3(0.35, -1.0, 0.0), _bump(t, 0.02, 0.1, 0.48, 0.58))
	elif slot == 4 or slot == 3:
		var head := sk.get_bone_global_pose(body.poser._find("DEF-head"))
		var s := body.height / 1.8
		var tip := _bump(t, 0.08, 0.18, 0.32, 0.4) if slot == 4 else 0.0
		var goal := head.origin + (Vector3(0.09, -0.07, 0.21).lerp(Vector3(0.05, -0.02, 0.23), tip) if slot == 4 else Vector3(0.12, -0.03, 0.17)) * s
		# Thumb up, and with the can tipped back over the mouth.
		var thumb := Vector3(0.0, 1.0, 0.0).lerp(Vector3(0.0, 0.45, -0.9), tip).normalized()
		var fingers := Vector3(-0.85, 0.0, 0.1)
		fingers = (fingers - thumb * fingers.dot(thumb)).normalized()
		var w := _bump(t, 0.0, 0.09, 0.37, 0.45) if slot == 4 else _bump(t, 0.02, 0.14, 0.52, 0.68)
		_reach(sk, "L", goal, Basis(fingers, fingers.cross(thumb), thumb), Vector3(1.0, -0.7, 0.1), w)


## 0, up to 1 between a and b, back to 0 between c and d.
static func _bump(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))
