extends SkeletonModifier3D
## Keeps Koishi's hair under her hat. Whatever the springs do to a strand, no piece of it rises through the brim, and what is up inside
## the hat stays as it was combed. Runs after them (see koishi_look.gd).

const MID := Vector3(0.0, 1.363, -0.037) ## The brim, in the model at rest: a point of it, and which way is up through it.
const UP := Vector3(-0.0435, 1.0, -0.339)
const UNDER := 0.045 ## So far below the brim hair has to stay: a strand is about that thick.

var _strands: Array = [] ## Each: [[bone, its rest, where the next one is seen from it, how high that may be, combed fast], ...]
var _up := Vector3.UP


func start(poser: Poser, sk: Skeleton3D) -> void:
	name = "Hat"
	var head := sk.get_bone_global_rest(poser._find("DEF-head"))
	var back := head.affine_inverse()
	_up = (back.basis * UP.normalized()).normalized()
	var mid := back * MID
	for b in sk.get_bone_children(poser._find("DEF-head")):
		if not sk.get_bone_name(b).begins_with("hair_"):
			continue
		var strand := []
		var bone := b
		while bone >= 0:
			var below := sk.get_bone_children(bone)
			var next: Vector3 = sk.get_bone_rest(below[0]).origin if not below.is_empty() else (strand[-1][2] if not strand.is_empty() else Vector3.DOWN * 0.04)
			var high := (back * (sk.get_bone_global_rest(bone) * next) - mid).dot(_up)
			strand.append([bone, sk.get_bone_rest(bone), next, maxf(high, -UNDER) + mid.dot(_up), high > -0.012])
			bone = below[0] if not below.is_empty() else -1
		_strands.append(strand)


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for strand: Array in _strands:
		var at := Transform3D.IDENTITY # Seen from the head.
		for e: Array in strand:
			if e[4]:
				sk.set_bone_pose_rotation(e[0], (e[1] as Transform3D).basis.get_rotation_quaternion())
				at *= e[1]
				continue
			var above := at
			at *= sk.get_bone_pose(e[0])
			var d: Vector3 = at.basis * e[2]
			var most: float = e[3] - at.origin.dot(_up)
			var rise := d.dot(_up)
			if rise <= most:
				continue
			# Turned down just as far as it takes. It keeps its length and the way it points.
			var long := d.length()
			var flat := d - _up * rise
			if flat.length() < 0.001:
				flat = at.origin - _up * at.origin.dot(_up)
			rise = clampf(most, -long, long)
			var want := _up * rise + flat.normalized() * sqrt(maxf(long * long - rise * rise, 0.0))
			at.basis = Basis(Quaternion(d / long, want / long)) * at.basis
			sk.set_bone_pose_rotation(e[0], (above.basis.inverse() * at.basis).get_rotation_quaternion())
