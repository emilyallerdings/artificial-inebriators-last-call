extends SkeletonModifier3D
## Moves the pelvis and nothing below the ankles: the feet stay exactly where the pose has them, standing or in the middle of a step, and
## the knees give as far as that takes. The shoulders stay about where they were, because the back tips the other way.
##   var pelvis := Pelvis.fit(f, body, func() -> float: return ...)   # -1 drawn back, 0 at rest, 1 thrust out

const FORTH := 0.17 ## Metres, for somebody 1.8 m tall.
const BACK := 0.13
const TIP_OUT := 27.0 ## Degrees the pelvis tips.
const TIP_BACK := 21.0
const CURL := 0.38 ## How much of that the small of the back takes out again.
const SINK := 0.05

var f: Fighter
var body: Body
var how_far: Callable

var _b := {}
var _x := 0.0


static func fit(f_: Fighter, body_: Body, how_far_: Callable) -> SkeletonModifier3D:
	var g: SkeletonModifier3D = new()
	g.f = f_
	g.body = body_
	g.how_far = how_far_
	for n: String in ["hips", "spine.001", "thigh.L", "thigh.R", "shin.L", "shin.R", "foot.L", "foot.R"]:
		g._b[n] = body_.poser._find("DEF-" + n)
	body_.poser.sk.add_child(g)
	return g


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(f):
		return
	var to: float = how_far.call()
	_x = to if f.cast else move_toward(_x, 0.0, dt * 8.0) # Cut short: back to where he was, but not in one jump.
	if absf(_x) < 0.001:
		return
	var s := body.height / 1.8
	var legs := {}
	for side: String in ["L", "R"]:
		legs[side] = [sk.get_bone_global_pose(_b["thigh." + side]), sk.get_bone_global_pose(_b["shin." + side]), sk.get_bone_global_pose(_b["foot." + side])]
	var hips := sk.get_bone_global_pose(_b.hips)
	var tip := deg_to_rad(-TIP_OUT if _x > 0.0 else TIP_BACK) * absf(_x)
	hips.basis = Basis(Vector3.RIGHT, tip) * hips.basis
	hips.origin += Vector3(0, -SINK * absf(_x), (FORTH if _x > 0.0 else BACK) * _x) * s
	sk.set_bone_global_pose(_b.hips, hips)
	# Low enough for both feet to stay on the floor.
	var high := 0.0
	for side: String in legs:
		var leg: Array = legs[side]
		var joint := sk.get_bone_global_pose(_b["thigh." + side]).origin
		var long: float = 0.985 * (leg[0].origin.distance_to(leg[1].origin) + leg[1].origin.distance_to(leg[2].origin))
		var off: Vector3 = joint - leg[2].origin
		high = maxf(high, off.y - sqrt(maxf(long * long - off.x * off.x - off.z * off.z, 0.0)))
	hips.origin.y -= minf(high, 0.12 * s)
	sk.set_bone_global_pose(_b.hips, hips)
	var back := sk.get_bone_global_pose(_b["spine.001"])
	back.basis = Basis(Vector3.RIGHT, -tip * CURL) * back.basis
	sk.set_bone_global_pose(_b["spine.001"], back)
	for side: String in legs:
		_stand(sk, side, legs[side])


## Bends one leg between where the hip is now and where the foot was.
func _stand(sk: Skeleton3D, side: String, leg: Array) -> void:
	var hip := sk.get_bone_global_pose(_b["thigh." + side]).origin
	var knee: Vector3 = leg[1].origin
	var foot: Vector3 = leg[2].origin
	var a: float = leg[0].origin.distance_to(knee)
	var b := knee.distance_to(foot)
	var d := foot - hip
	var far := clampf(d.length(), absf(a - b) + 0.02, (a + b) * 0.999)
	d = d.normalized()
	var ahead := Vector3(0.3 if side == "L" else -0.3, 0.0, 1.0) # The way the knee points.
	ahead = (ahead - d * ahead.dot(d)).normalized()
	var x := (a * a - b * b + far * far) / (2.0 * far)
	var bend := hip + d * x + ahead * sqrt(maxf(a * a - x * x, 0.0))
	var end := hip + d * far
	var up := Basis(Quaternion((knee - (leg[0].origin as Vector3)).normalized(), (bend - hip).normalized()))
	var low := Basis(Quaternion((foot - knee).normalized(), (end - bend).normalized()))
	sk.set_bone_global_pose(_b["thigh." + side], Transform3D(up * (leg[0].basis as Basis), hip))
	sk.set_bone_global_pose(_b["shin." + side], Transform3D(low * (leg[1].basis as Basis), bend))
	sk.set_bone_global_pose(_b["foot." + side], Transform3D(leg[2].basis, end))
