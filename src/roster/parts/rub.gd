extends "res://src/roster/parts/long_gun.gd"
## Both hands flat on the chest, going round in small circles there, elbows wide. They stay on it whatever the body does meanwhile.
##   var rub := Rub.fit(f, body, func() -> bool: return ...)

const HIGH := 0.735 ## Where on the body, of its height; how far apart (from the middle) and how far in front of the spine, in metres at 1.8 m.
const APART := 0.088
const FRONT := 0.15
const ROUND := 0.034
const TURNS := 2.4 ## A second.

var on: Callable
var _t := 0.0


static func fit(f_: Fighter, body_: Body, on_: Callable) -> SkeletonModifier3D:
	var g: SkeletonModifier3D = new()
	g.f = f_
	g.body = body_
	g.on = on_
	g._hold = 0.0
	for j: String in ["upper_arm", "forearm", "hand"]:
		for s: String in ["L", "R"]:
			g._bones[j + s] = body_.poser._find("DEF-%s.%s" % [j, s])
	g._bones.chest = body_.poser._find("DEF-spine.003")
	body_.poser.sk.add_child(g)
	return g


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	_hold = move_toward(_hold, 1.0 if on.call() else 0.0, dt * 7.0)
	if _hold <= 0.0:
		return
	_t += dt
	var s := body.height / 1.8
	var rest := sk.get_bone_global_rest(_bones.chest)
	var moved := sk.get_bone_global_pose(_bones.chest) * rest.affine_inverse() # From where the chest is in the T-pose to where it is now.
	var a := _t * TAU * TURNS
	for side: String in ["L", "R"]:
		var sg := 1.0 if side == "L" else -1.0
		var spot := Vector3((APART + cos(a) * ROUND) * sg, HIGH * body.height / s + sin(a) * ROUND, 0.0) * s
		spot.z = rest.origin.z + (FRONT - 0.25 * absf(cos(a) * ROUND)) * s
		var fingers := Vector3(-0.93 * sg, 0.37, 0.0).normalized()
		var palm := Vector3(0, 0, -1)
		var turned := moved.basis.orthonormalized()
		_reach(sk, side, moved * spot, turned * Basis(fingers, palm, fingers.cross(palm) * -sg), turned * Vector3(sg, 0.05, -0.45), _hold)
