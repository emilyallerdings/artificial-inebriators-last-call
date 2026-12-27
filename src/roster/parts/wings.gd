extends Node
## Beats a pair of wings: slowly while hovering in place, faster and deeper the faster she goes or climbs. Only for show.
## The model needs the bones DEF-wing.L/.R (at the back) and DEF-wingtip.L/.R (halfway out).

var body: Body

var _bones := [] ## Each: [bone, side, tip, rest turn, parent's rest turn]
var _beat := randf() * TAU
var _effort := 0.0
var _was := Vector3.INF


static func grow(b: Body) -> Node:
	var w: Node = new()
	w.body = b
	if b.poser:
		var sk := b.poser.sk
		for side: String in ["L", "R"]:
			for part: String in ["DEF-wing.", "DEF-wingtip."]:
				var i := b.poser._find(part + side)
				if i >= 0:
					w._bones.append([i, 1.0 if side == "L" else -1.0, part == "DEF-wingtip.", sk.get_bone_rest(i).basis.orthonormalized(),
						sk.get_bone_global_rest(sk.get_bone_parent(i)).basis.orthonormalized()])
	b.add_child(w)
	return w


func _process(dt: float) -> void:
	if body.poser == null or dt <= 0.0:
		return
	var at := body.global_position
	var go := Vector3.ZERO if _was == Vector3.INF or _was.distance_to(at) > 2.5 else (at - _was) / dt
	_was = at
	var want := clampf(Vector2(go.x, go.z).length() / 9.0, 0.0, 1.0) + clampf(go.y / 9.0, -0.3, 0.8)
	_effort = lerpf(_effort, clampf(want, 0.0, 1.5), 1.0 - exp(-dt * 7.0))
	_beat = fmod(_beat + dt * lerpf(7.5, 17.0, minf(_effort, 1.0)), TAU)
	var deep := lerpf(17.0, 30.0, minf(_effort, 1.0))
	for b: Array in _bones:
		# The tip follows a little late, which makes it a stroke instead of a hinge.
		var up := sin(_beat - (1.0 if b[2] else 0.0)) * deep * (0.9 if b[2] else 1.0) + (0.0 if b[2] else 6.0)
		var sweep := cos(_beat) * deep * 0.3 + _effort * 14.0 * (0.4 if b[2] else 1.0) # Folded back a little at speed.
		var turn := Basis(Vector3.UP, deg_to_rad(sweep) * b[1]) * Basis(Vector3.BACK, deg_to_rad(up) * b[1])
		body.poser.sk.set_bone_pose_rotation(b[0], (b[4].inverse() * turn * b[4] * b[3]).get_rotation_quaternion())
