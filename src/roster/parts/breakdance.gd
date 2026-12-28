extends SkeletonModifier3D
## Pink's dance. Not joint angles but places: where the hips are, how the trunk is turned, and where each hand and foot is. Whatever stands
## on the floor stays on its spot until it is picked up again, the trunk goes round and over that, and arms and legs bend as they must.
## The body never sinks into the floor, and while he spins on his back it lies on it.
##   var dance := Breakdance.fit(f, body, func() -> float: return ...)   # seconds into the dance, below 0: he isn't dancing
## Space: his own, +Z ahead, +X left, metres for somebody 1.8 m tall. Trunk: yaw, pitch (90 face down, 180 on his head, 230 on his shoulders),
## roll, in plain degrees that go on past 360.

const LENGTH := 3.5
const FLAT := 0.085 ## How high the ankle is with the foot flat, on the toes, and the wrist with the hand on the floor.
const TOES := 0.15
const PALM := 0.045

static var _keys: Array = []

var f: Fighter
var body: Body
var when: Callable
var slip := 0.0 ## The farthest any hand or foot on the floor was from its spot, for the check.

var _b := {}
var _rest := {}
var _w := 0.0
var _last := 0.0


## [when, hips, [yaw, pitch, roll], back [forward, turn, side], head [forward, turn], left hand, right hand, left foot, right foot, lying 0-1]
static func _k(t: float, hips: Vector3, turn: Array, back: Array, head: Array, hl: Vector3, hr: Vector3, fl: Vector3, fr: Vector3, lying := 0.0) -> void:
	_keys.append([t, [hips, Vector3(turn[1], turn[0], turn[2]), Vector3(back[0], back[1], back[2]), Vector3(head[0], head[1], 0), hl, hr, fl, fr, Vector3(lying, 0, 0)]])


static func _v(x: float, y: float, z: float, yaw := 0.0) -> Vector3:
	return Vector3(x, y, z).rotated(Vector3.UP, deg_to_rad(yaw))


static func _write() -> void:
	# Top rock: one foot across the other and back, the arms flung open and shut.
	_k(0.0, _v(0, 0.92, 0), [0, 4, 0], [4, 0, 0], [-4, 0], _v(0.42, 1.0, 0.12), _v(-0.42, 1.0, 0.12), _v(0.17, FLAT, 0.05), _v(-0.17, FLAT, -0.05))
	_k(0.13, _v(0.07, 0.84, 0.03), [28, 6, -7], [6, 14, 4], [-6, -30], _v(0.7, 1.22, 0.05), _v(-0.62, 1.12, 0.0), _v(0.19, FLAT, 0.0), _v(0.1, FLAT, 0.36))
	_k(0.27, _v(-0.07, 0.84, 0.03), [-28, 8, 7], [8, -14, -4], [-6, 30], _v(0.12, 1.12, 0.4), _v(-0.16, 1.04, 0.42), _v(-0.1, FLAT, 0.36), _v(-0.21, FLAT, 0.0))
	_k(0.4, _v(0.0, 0.5, -0.12), [0, 44, 0], [22, 0, 0], [-30, 0], _v(0.24, 0.2, 0.36), _v(-0.24, 0.2, 0.36), _v(0.2, TOES, -0.12), _v(-0.21, FLAT, 0.0))
	_six(0.5, 0.108)
	# Up on the hands. The legs scissor past each other, hips over the shoulders.
	var hl := _v(0.25, PALM, 0.3)
	var hr := _v(-0.25, PALM, 0.3)
	_k(1.24, _v(0, 0.62, 0.0), [0, 118, 0], [10, 0, 0], [-20, 0], hl, hr, _v(0.16, 0.95, -0.62), _v(-0.18, TOES, -0.52))
	_k(1.34, _v(0.0, 0.93, 0.1), [-8, 158, 4], [4, 0, 0], [-34, 0], hl, hr, _v(0.2, 1.62, 0.45), _v(-0.2, 1.2, -0.6))
	_k(1.48, _v(0.03, 0.97, 0.12), [10, 166, -5], [0, 6, 0], [-34, 0], hl, hr, _v(0.26, 1.22, -0.52), _v(-0.16, 1.66, 0.5))
	_k(1.62, _v(-0.03, 0.96, 0.12), [-10, 164, 5], [2, -6, 0], [-34, 0], hl, hr, _v(0.16, 1.62, 0.55), _v(-0.28, 1.3, -0.45))
	# Lowers himself, rolls over the head onto the shoulders, and spins there with his legs apart.
	_k(1.75, _v(0.0, 0.66, 0.16), [0, 188, 0], [30, 0, 0], [40, 0], hl, hr, _v(0.4, 1.35, 0.1), _v(-0.4, 1.35, 0.0), 0.4)
	var spins := [[1.86, 0.0, 1.0], [1.98, 110.0, 0.55], [2.1, 260.0, 0.2], [2.22, 420.0, 0.35], [2.34, 570.0, 0.7], [2.46, 680.0, 1.0]]
	for q: Array in spins:
		var y: float = q[1]
		var out: float = q[2] # The hands push off wide, then he pulls them in and it goes faster.
		var split := 0.6 + 0.08 * out
		var lean := 0.16 * sin(deg_to_rad(y * 0.5))
		_k(q[0], _v(0, 0.42, 0.24, y), [y, 226, 0], [34, 0, 0], [46, 0], _v(0.2 + 0.34 * out, lerpf(0.4, PALM, out), -0.05 + 0.02 * out, y), _v(-0.2 - 0.34 * out, lerpf(0.4, PALM, out), -0.05 + 0.02 * out, y),
			_v(split, 0.92 + lean, 0.36, y), _v(-split, 0.92 - lean, 0.36, y), 1.0)
	# Knees to the chest, hands beside the head, and out with both feet.
	var gl := _v(0.24, PALM, -0.18)
	var gr := _v(-0.24, PALM, -0.18)
	_k(2.58, _v(0, 0.4, 0.14), [720, 222, 0], [40, 0, 0], [46, 0], gl, gr, _v(0.13, 0.66, -0.34), _v(-0.13, 0.66, -0.34), 1.0)
	_k(2.7, _v(0, 0.88, -0.12), [720, 196, 0], [-6, 0, 0], [-20, 0], gl, gr, _v(0.1, 1.42, 0.52), _v(-0.1, 1.36, 0.55))
	_k(2.78, _v(0, 0.9, -0.2), [720, 176, 0], [-14, 0, 0], [-34, 0], gl, gr, _v(0.1, 1.66, 0.12), _v(-0.1, 1.62, 0.14))
	# Over and down on the chest, and the wave runs through him to the feet.
	_k(2.92, _v(0, 0.52, -0.52), [720, 116, 0], [-26, 0, 0], [-34, 0], gl, gr, _v(0.12, 0.92, -1.1), _v(-0.12, 0.88, -1.1))
	_k(3.02, _v(0, 0.2, -0.62), [720, 88, 0], [-20, 0, 0], [-36, 0], gl, gr, _v(0.13, 0.34, -1.4), _v(-0.13, 0.32, -1.4))
	_k(3.12, _v(0, 0.42, -0.6), [720, 100, 0], [-6, 0, 0], [-34, 0], gl, gr, _v(0.13, TOES, -1.22), _v(-0.13, TOES, -1.22))
	_k(3.2, _v(0, 0.36, -0.54), [720, 72, 0], [-14, 0, 0], [-30, 0], gl, gr, _v(0.13, TOES, -1.22), _v(-0.13, TOES, -1.22))
	_k(3.3, _v(0, 0.44, -0.3), [720, 60, 0], [18, 0, 0], [-30, 0], gl, gr, _v(0.17, FLAT, -0.12), _v(-0.17, TOES, -0.34))
	_k(LENGTH, _v(0, 0.92, 0), [720, 4, 0], [4, 0, 0], [-4, 0], _v(0.42, 1.0, 0.12), _v(-0.42, 1.0, 0.12), _v(0.17, FLAT, 0.05), _v(-0.17, FLAT, -0.05))


## The six step: the feet walk once round the hands, behind him, past his left, before him, past his right and back, and whichever hand is in
## their way is lifted over them.
static func _six(from: float, step: float) -> void:
	var l := _v(0.23, PALM, 0.26)
	var r := _v(-0.23, PALM, 0.26)
	var back_l := _v(0.3, PALM, -0.36)
	var back_r := _v(-0.3, PALM, -0.36)
	_k(from, _v(0, 0.36, -0.27), [0, 70, 0], [6, 0, 0], [-34, 0], l, r, _v(0.24, TOES, -0.88), _v(-0.21, TOES, -0.72))
	_k(from + step, _v(0.0, 0.34, -0.14), [38, 56, 16], [12, 0, 0], [-16, -26], _v(0.42, 0.62, 0.3), r, _v(0.56, FLAT, -0.24), _v(-0.12, TOES, -0.74))
	_k(from + step * 2.0, _v(0.02, 0.32, -0.06), [62, -16, 12], [18, -10, 0], [6, -36], _v(0.5, 0.86, 0.32), _v(-0.36, PALM, -0.12), _v(0.56, FLAT, -0.24), _v(0.5, FLAT, 0.22))
	_k(from + step * 3.0, _v(0.0, 0.3, 0.02), [6, -36, 0], [22, 0, 0], [16, 0], _v(0.44, 0.8, 0.2), back_r, _v(0.27, FLAT, 0.56), _v(-0.12, FLAT, 0.66))
	_k(from + step * 4.0, _v(-0.02, 0.32, -0.04), [-62, -16, -12], [18, 10, 0], [6, 36], _v(0.36, PALM, -0.12), _v(-0.5, 0.86, 0.32), _v(-0.5, FLAT, 0.22), _v(-0.56, FLAT, -0.22))
	_k(from + step * 5.0, _v(0.0, 0.34, -0.14), [-38, 56, -16], [12, 0, 0], [-16, 26], _v(0.25, PALM, 0.3), _v(-0.42, 0.55, 0.3), _v(0.1, TOES, -0.74), _v(-0.56, FLAT, -0.22))
	_k(from + step * 6.0, _v(0, 0.42, -0.24), [0, 74, 0], [6, 0, 0], [-34, 0], _v(0.25, PALM, 0.3), _v(-0.25, PALM, 0.3), _v(0.22, TOES, -0.7), _v(-0.18, TOES, -0.52))


static func fit(f_: Fighter, body_: Body, when_: Callable) -> SkeletonModifier3D:
	if _keys.is_empty():
		_write()
	var g: SkeletonModifier3D = new()
	g.f = f_
	g.body = body_
	g.when = when_
	var sk := body_.poser.sk
	for n: String in ["hips", "spine.001", "spine.002", "spine.003", "neck", "head", "upper_arm.L", "upper_arm.R", "forearm.L", "forearm.R", "hand.L", "hand.R", "thigh.L", "thigh.R", "shin.L", "shin.R", "foot.L", "foot.R"]:
		var b: int = body_.poser._find("DEF-" + n)
		g._b[n] = b
		g._rest[n] = sk.get_bone_global_rest(b)
	sk.add_child(g)
	return g


## Everything at one moment. Smooth through the keys, but what is in the same place in two keys running doesn't move in between.
static func _at(t: float) -> Array:
	var i := 0
	while i < _keys.size() - 2 and _keys[i + 1][0] <= t:
		i += 1
	var a: Array = _keys[i]
	var b: Array = _keys[i + 1]
	var pre: Array = _keys[maxi(i - 1, 0)]
	var post: Array = _keys[mini(i + 2, _keys.size() - 1)]
	var x := clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var out := []
	# On his back everything goes round with him, so there it is measured from him, or the legs would cut the corners.
	var round_him: bool = a[1][8].x == 1.0 and b[1][8].x == 1.0
	var pa: Array = _unspun(pre) if round_him else pre[1]
	var pb: Array = _unspun(a) if round_him else a[1]
	var pc: Array = _unspun(b) if round_him else b[1]
	var pd: Array = _unspun(post) if round_him else post[1]
	for j in a[1].size():
		var from: Vector3 = pb[j]
		var to: Vector3 = pc[j]
		if from.is_equal_approx(to):
			out.append(from)
			continue
		if j >= 4 and j <= 7: # Hands and feet: from rest to rest when they are on the floor, in a little arc.
			var low := FLAT + 0.08
			var there := x
			if from.y < low and to.y < low:
				there = smoothstep(0.0, 1.0, x)
				var p := from.lerp(to, there)
				p.y += sin(PI * there) * minf(from.distance_to(to) * 0.22, 0.13)
				out.append(p)
				continue
		var span: float = b[0] - a[0]
		var v := from.cubic_interpolate_in_time(to, pa[j], pd[j], x, span, minf(pre[0] - a[0], -0.001), maxf(post[0] - a[0], span + 0.001))
		if j >= 4 and j <= 7:
			v.y = maxf(v.y, PALM if j < 6 else FLAT)
		out.append(v)
	if round_him:
		for j: int in [0, 4, 5, 6, 7]:
			out[j] = (out[j] as Vector3).rotated(Vector3.UP, deg_to_rad(out[1].y))
	return out


static func _unspun(key: Array) -> Array:
	var k: Array = key[1].duplicate()
	for j: int in [0, 4, 5, 6, 7]:
		k[j] = (k[j] as Vector3).rotated(Vector3.UP, -deg_to_rad(k[1].y))
	return k


static func _turn(v: Vector3) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(v.y)) * Basis(Vector3.RIGHT, deg_to_rad(v.x)) * Basis(Vector3.BACK, deg_to_rad(v.z))


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var t: float = when.call()
	if t >= 0.0:
		_last = t
		_w = minf(smoothstep(0.0, 0.1, t), 1.0 - smoothstep(LENGTH - 0.14, LENGTH, t))
	else:
		_w = move_toward(_w, 0.0, dt * 9.0)
	if _w <= 0.0:
		return
	var was := {}
	for n: String in _b:
		was[n] = sk.get_bone_pose_rotation(_b[n])
	var hips_was := sk.get_bone_pose_position(_b.hips)
	_pose(sk, _at(_last))
	if _w < 1.0:
		for n: String in _b:
			sk.set_bone_pose_rotation(_b[n], (was[n] as Quaternion).slerp(sk.get_bone_pose_rotation(_b[n]), _w))
		sk.set_bone_pose_position(_b.hips, hips_was.lerp(sk.get_bone_pose_position(_b.hips), _w))


func _place(sk: Skeleton3D, n: String, turned: Basis) -> void:
	sk.set_bone_global_pose(_b[n], Transform3D(turned * (_rest[n] as Transform3D).basis, sk.get_bone_global_pose(_b[n]).origin))


func _pose(sk: Skeleton3D, k: Array) -> void:
	var s := body.height / 1.8
	var trunk := _turn(k[1])
	sk.set_bone_global_pose(_b.hips, Transform3D(trunk * (_rest.hips as Transform3D).basis, (k[0] as Vector3) * s))
	var third := _turn(k[2] / 3.0)
	var q := trunk
	for n: String in ["spine.001", "spine.002", "spine.003"]:
		q = q * third
		_place(sk, n, q)
	var chest := q
	var half := _turn(k[3] * 0.5)
	_place(sk, "neck", chest * half)
	_place(sk, "head", chest * half * half)
	# The floor: nothing of him goes through it, and lying down he does lie.
	var low := 9.0
	for e: Array in [["head", 0.09, 0.115, 0.01], ["spine.003", 0.1, 0.12, -0.02], ["spine.002", 0.0, 0.11, 0.0], ["hips", 0.0, 0.12, 0.0], ["upper_arm.L", 0.0, 0.065, 0.0], ["upper_arm.R", 0.0, 0.065, 0.0]]:
		var g := sk.get_bone_global_pose(_b[e[0]])
		var turned := g.basis * (_rest[e[0]] as Transform3D).basis.inverse()
		low = minf(low, (g.origin + turned * Vector3(0, e[1], e[3]) * s).y - e[2] * s)
	var shift := maxf(-low, 0.0) if low < 0.0 else -low * float(k[8].x)
	var hips := sk.get_bone_global_pose(_b.hips)
	hips.origin.y += shift
	sk.set_bone_global_pose(_b.hips, hips)
	# He sinks towards a hand that carries him rather than let it hang over the floor.
	for i in 3:
		for side: String in ["L", "R"]:
			var spot: Vector3 = k[4 if side == "L" else 5] * s
			var carries := smoothstep(0.16, 0.06, spot.y / s)
			var arm: float = (_rest["upper_arm." + side].origin.distance_to(_rest["forearm." + side].origin) + _rest["forearm." + side].origin.distance_to(_rest["hand." + side].origin)) * 0.985
			var gap := spot - sk.get_bone_global_pose(_b["upper_arm." + side]).origin
			if gap.length() > arm:
				hips.origin += gap.normalized() * (gap.length() - arm) * carries
				hips.origin.y = maxf(hips.origin.y, 0.13 * s)
				sk.set_bone_global_pose(_b.hips, hips)
	var middle := sk.get_bone_global_pose(_b["spine.003"]).origin
	for side: String in ["L", "R"]:
		var sg := 1.0 if side == "L" else -1.0
		var hand: Vector3 = k[4 if side == "L" else 5] * s
		var on := smoothstep(0.24, 0.07, hand.y / s)
		var low_arm := _limb(sk, ["upper_arm." + side, "forearm." + side, "hand." + side], hand, chest * Vector3(sg * 0.8, -0.45, -0.75), Vector3(0, 0, -1), on > 0.9)
		var out := (hand - middle) * Vector3(1, 0, 1)
		var ahead := Basis(Vector3.UP, deg_to_rad(k[1].y)) * Vector3(0.35 * sg, 0, 1)
		var fingers := (out.normalized() if fposmod(k[1].x, 360.0) < 45.0 or fposmod(k[1].x, 360.0) > 200.0 else ahead.normalized())
		var flat := _frame(fingers, Vector3.DOWN) * _frame(Vector3(sg, 0, 0), Vector3.DOWN).transposed()
		_place(sk, "hand." + side, Basis(low_arm.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), on)))
		var foot: Vector3 = k[6 if side == "L" else 7] * s
		var down := smoothstep(0.3, 0.17, foot.y / s)
		var shin := _limb(sk, ["thigh." + side, "shin." + side, "foot." + side], foot, trunk * Vector3(0.35 * sg, 0.0, 1.0), Vector3(0, 0, 1), down > 0.9)
		var toes := (trunk * Vector3(0.3 * sg, 0, 1)) * Vector3(1, 0, 1)
		if toes.length() < 0.4 or fposmod(k[1].x, 360.0) > 60.0 and fposmod(k[1].x, 360.0) < 200.0:
			toes = Basis(Vector3.UP, deg_to_rad(k[1].y)) * Vector3(0.2 * sg, 0, 1)
		var heel := deg_to_rad(58.0) * smoothstep(FLAT, TOES, foot.y / s)
		var stand := _frame(toes.normalized(), Vector3.DOWN) * _frame(Vector3(0, 0, 1), Vector3.DOWN).transposed() * Basis(Vector3.RIGHT, heel)
		var point := shin * Basis(Vector3.RIGHT, deg_to_rad(38.0))
		_place(sk, "foot." + side, Basis(point.get_rotation_quaternion().slerp(stand.get_rotation_quaternion(), down)))


static func _frame(along: Vector3, other: Vector3) -> Basis:
	var x := along.normalized()
	var y := (other - x * other.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## Two bones from where the first one starts to a goal, bent towards `pole`. Returns how the lower one is turned from the T-pose.
func _limb(sk: Skeleton3D, names: Array, goal: Vector3, pole: Vector3, rest_pole: Vector3, on_floor: bool) -> Basis:
	var r0: Vector3 = _rest[names[0]].origin
	var r1: Vector3 = _rest[names[1]].origin
	var r2: Vector3 = _rest[names[2]].origin
	var a := r0.distance_to(r1)
	var b := r1.distance_to(r2)
	var from := sk.get_bone_global_pose(_b[names[0]]).origin
	var d := goal - from
	if on_floor and _w > 0.99:
		var miss := d.length() - (a + b) * 0.998
		if miss > 0.02 and OS.has_feature("editor") and OS.get_cmdline_user_args().has("--slips"):
			print("   %.2f s %s misses its spot by %.3f" % [_last, names[2], miss])
		slip = maxf(slip, miss)
	var far := clampf(d.length(), absf(a - b) + 0.03, (a + b) * 0.998)
	d = d.normalized()
	pole = (pole - d * pole.dot(d)).normalized()
	var x := (a * a - b * b + far * far) / (2.0 * far)
	var bend := sqrt(maxf(a * a - x * x, 0.0))
	var knee := from + d * x + pole * bend
	for i in 6: # A knee or an elbow turns up rather than go into the floor.
		if knee.y > 0.055:
			break
		pole = pole + Vector3.UP * 0.35
		pole = (pole - d * pole.dot(d)).normalized()
		knee = from + d * x + pole * bend
	var end := from + d * far
	var up := _frame(knee - from, pole) * _frame(r1 - r0, rest_pole).transposed()
	var low := _frame(end - knee, pole) * _frame(r2 - r1, rest_pole).transposed()
	_place(sk, names[0], up)
	_place(sk, names[1], low)
	return low
