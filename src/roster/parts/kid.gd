extends Node3D
## The kid Harambe drags along by one arm: a cartoon rag doll of thirteen points held together by sticks. He trails behind and
## tumbles about by himself. In the basic attack Harambe swings him: then the sticks turn to rubber and his feet fly out on an
## arc. Every machine swings its own; the attacker's machine decides whom he hits, and the faster the part that hits, the harder.
## The arc comes from the move's meta "kid": {t0, t1 (s), from, to (degrees, + is left), low, high (share of Harambe's height),
##   base, gain (damage = base + gain * m/s), most, knock, push (more knock per m/s), lift}.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")

enum {HAND_R, ELBOW_R, SHOULDER_R, SHOULDER_L, HIP_R, HIP_L, HEAD, ELBOW_L, HAND_L, KNEE_R, FOOT_R, KNEE_L, FOOT_L}
const PARTS := ["HAND", "ELBOW", "SHOULDER", "SHOULDER", "BUTT", "BUTT", "HEAD", "ELBOW", "HAND", "KNEE", "FEET", "KNEE", "FEET"]
const COUNT := 13
const SUB := 4 ## Goes at the sticks this often a tick.
const REACH := 3.2 ## How far from Harambe the feet get in a swing.
const FAT := [0.05, 0.05, 0.1, 0.1, 0.11, 0.11, 0.17, 0.05, 0.05, 0.06, 0.07, 0.06, 0.07] ## How thick each part is.
## [a, b, length]
const STICKS := [[HAND_R, ELBOW_R, 0.17], [ELBOW_R, SHOULDER_R, 0.17], [SHOULDER_R, SHOULDER_L, 0.22], [SHOULDER_R, HIP_R, 0.33], [SHOULDER_L, HIP_L, 0.33], [HIP_R, HIP_L, 0.15],
	[SHOULDER_R, HIP_L, 0.378], [SHOULDER_L, HIP_R, 0.378], [HEAD, SHOULDER_R, 0.26], [HEAD, SHOULDER_L, 0.26], [SHOULDER_L, ELBOW_L, 0.17], [ELBOW_L, HAND_L, 0.17],
	[HIP_R, KNEE_R, 0.21], [KNEE_R, FOOT_R, 0.21], [HIP_L, KNEE_L, 0.21], [KNEE_L, FOOT_L, 0.21]]
## Never nearer than this: his head stays up, his legs apart.
const APART := [[HEAD, HIP_R, 0.5], [HEAD, HIP_L, 0.5], [KNEE_R, KNEE_L, 0.12], [FOOT_R, FOOT_L, 0.14], [HAND_L, HEAD, 0.2], [ELBOW_R, HEAD, 0.17]]
## What a round tube is drawn along: [a, b, radius, colour].
const LIMBS := [[HAND_R, ELBOW_R, 0.036, 0], [ELBOW_R, SHOULDER_R, 0.052, 1], [SHOULDER_L, ELBOW_L, 0.052, 1], [ELBOW_L, HAND_L, 0.036, 0],
	[HIP_R, KNEE_R, 0.068, 2], [KNEE_R, FOOT_R, 0.042, 0], [HIP_L, KNEE_L, 0.068, 2], [KNEE_L, FOOT_L, 0.042, 0]]

var f: Fighter
var body: Body
var stretch := 0.0 ## Longest stick, 1 is its usual length. For checks.
var _p := PackedVector3Array()
var _was := PackedVector3Array()
var _drawn := PackedVector3Array() ## Where they were at the last tick.
var _soft := 0.0 ## 1: rubber, 0: sticks.
var _bone := -1
var _grip := Vector3.ZERO
var _struck := {}
var _lap := 0 ## Times round in one swing: everybody can be hit once in each.
var _cast: Cast
var _whacked := 0.0 ## Seconds until he can hit props and walls again: not on every tick he is in them.
var _tubes: Array[MeshInstance3D] = []
var _joints: Array[MeshInstance3D] = []
var _torso: Node3D
var _head: Node3D
var _neck: MeshInstance3D
var _shoes: Array[Node3D] = []
var _meshes: Array = []
var _pale := 0.0


static func give(f_: Fighter, body_: Body) -> Node3D:
	var k: Node3D = new()
	k.f = f_
	k.body = body_
	k.top_level = true
	k.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	k._build()
	var sk := body_.poser.sk
	k._bone = body_.poser._find("DEF-hand.R")
	k._grip = sk.get_bone_global_rest(k._bone).affine_inverse() * (sk.get_bone_global_rest(k._bone).origin + Vector3(-0.1, -0.02, 0.02))
	body_.add_child(k)
	return k


func _build() -> void:
	var skin := Kit.matte(Color("e9b48f"), 0.7)
	var shirt := Kit.matte(Color("f2c53d"), 0.85)
	var stripe := Kit.matte(Color("3f9e8f"), 0.85)
	var shorts := Kit.matte(Color("4a5fa8"), 0.85)
	var hair := Kit.matte(Color("7a4a24"), 0.9)
	var dark := Kit.matte(Color("23181a"), 0.4)
	var white := Kit.matte(Color("f7f5ef"), 0.6)
	var red := Kit.matte(Color("d8402f"), 0.6)
	var paint := [skin, shirt, shorts]
	for l: Array in LIMBS:
		_tubes.append(_add(Kit2.part(Kit2.tube(1.0, 1.0, 1.0, 12), paint[l[3]])))
		_joints.append(_add(Kit2.part(Kit2.ball(l[2]), paint[l[3]])))
	_neck = _add(Kit2.part(Kit2.tube(1.0, 1.0, 1.0, 10), skin))
	for i in 2: # The hand, and the shoulder under the sleeve.
		_joints.append(_add(Kit2.part(Kit2.ball(0.045), skin)))
	_torso = Node3D.new() # One high, from the hips to the shoulders.
	for i in 5:
		_torso.add_child(Kit2.part(Kit2.tube(0.115 - i * 0.001, 0.114 - i * 0.001, 0.2, 18), shirt if i % 2 == 0 else stripe, Vector3(0, 0.1 + 0.2 * i, 0)))
	var top := Kit2.part(Kit2.ball(0.112), shirt, Vector3(0, 1.0, 0))
	top.scale = Vector3(1, 1.4, 1)
	var seat := Kit2.part(Kit2.ball(0.118), shorts, Vector3(0, 0.02, 0))
	seat.scale = Vector3(1, 2.2, 1)
	_torso.add_child(top)
	_torso.add_child(seat)
	add_child(_torso)
	var face := Kit2.part(Kit2.ball(0.155), skin)
	var mop := Kit2.part(Kit2.ball(0.162), hair, Vector3(0, 0.022, -0.022))
	var cap := Kit2.part(Kit2.ball(0.166), red, Vector3(0, 0.045, -0.012))
	cap.scale = Vector3(1, 0.86, 1)
	_head = Kit2.group([face, mop, cap])
	for s: float in [-1.0, 1.0]:
		_head.add_child(Kit2.part(Kit2.ball(0.03), skin, Vector3(0.155 * s, -0.02, 0)))
		var eye := Kit2.part(Kit2.ball(0.032), white, Vector3(0.056 * s, -0.004, 0.136))
		eye.scale = Vector3(0.9, 1.15, 0.6)
		_head.add_child(eye)
		_head.add_child(Kit2.part(Kit2.ball(0.015), dark, Vector3(0.054 * s, -0.004, 0.153)))
	var mouth := Kit2.part(Kit2.ball(0.04), dark, Vector3(0, -0.072, 0.128)) # Having the time of his life.
	mouth.scale = Vector3(1.25, 0.8, 0.5)
	mouth.name = "Mouth"
	_head.add_child(mouth)
	_head.add_child(Kit2.part(Kit2.tube(0.008, 0.008, 0.07, 6), dark, Vector3(0, 0.215, -0.012))) # A propeller on his cap.
	for s: float in [-1.0, 1.0]:
		_head.add_child(Kit2.part(_box(Vector3(0.12, 0.008, 0.035)), stripe if s > 0.0 else shirt, Vector3(0.06 * s, 0.25, -0.012), Vector3(20 * s, 0, 0)))
	add_child(_head)
	for i in 2:
		var toe := Kit2.part(Kit2.ball(0.06), red, Vector3(0, 0, 0.03))
		toe.scale = Vector3(0.95, 0.8, 1.45)
		var sole := Kit2.part(_box(Vector3(0.1, 0.025, 0.165)), white, Vector3(0, -0.042, 0.03))
		_shoes.append(Kit2.group([toe, sole]))
		add_child(_shoes[i])
	_meshes = find_children("*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in _meshes:
		m.layers = 2
		m.extra_cull_margin = 2.0


func _add(m: MeshInstance3D) -> MeshInstance3D:
	add_child(m)
	return m


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _ready() -> void:
	global_transform = Transform3D.IDENTITY


func _size() -> float:
	return body.global_basis.get_scale().y


func _hand(smooth := false) -> Vector3:
	var sk := body.poser.sk
	return (sk.get_global_transform_interpolated() if smooth else sk.global_transform) * (sk.get_bone_global_pose(_bone) * _grip)


## Which way Harambe looks.
func _ahead() -> float:
	return f.intent.yaw if f.arena and f.intent else body.global_rotation.y


## Laid out behind him, the way he drags him.
func _lay_out(hand: Vector3, size: float) -> void:
	var back := Basis(Vector3.UP, _ahead())
	var at := [Vector3(0, 0, 0), Vector3(0, -0.08, 0.14), Vector3(-0.02, -0.18, 0.28), Vector3(-0.22, -0.2, 0.32), Vector3(-0.05, -0.3, 0.6), Vector3(-0.2, -0.3, 0.6), Vector3(-0.2, 0.0, 0.24),
		Vector3(-0.36, -0.3, 0.4), Vector3(-0.45, -0.35, 0.55), Vector3(-0.04, -0.36, 0.8), Vector3(-0.02, -0.4, 1.0), Vector3(-0.24, -0.36, 0.8), Vector3(-0.28, -0.4, 1.0)]
	_p.resize(COUNT)
	for i in COUNT:
		_p[i] = hand + back * at[i] * size
	_was = _p.duplicate()
	_drawn = _p.duplicate()


## Where the feet belong right now in a swing, or INF.
func _arc(c: Cast, hand: Vector3, size: float) -> Vector3:
	if c == null or c.slot != 0 or not c.move.has_meta("kid"):
		return Vector3.INF
	var k: Dictionary = c.move.get_meta("kid")
	if c.t > k.t1:
		return Vector3.INF
	var x := clampf(inverse_lerp(k.t0, k.t1, c.t), 0.0, 1.0)
	var turn := deg_to_rad(lerpf(k.from, k.to, x * x * (3.0 - 2.0 * x)))
	var way := Basis(Vector3.UP, _ahead() + turn) * Vector3.FORWARD
	var up: float = lerpf(k.low, k.high, x) * f.def.height * size
	var far := lerpf(1.7, REACH, smoothstep(0.0, 0.3, x)) # Wound up close to him, then all the way out.
	var to := f.global_position + way * far * size + Vector3.UP * up
	if x <= 0.0:
		to = hand.lerp(to, 0.8)
	return to


func _physics_process(dt: float) -> void:
	if body == null or not body.is_inside_tree() or (f.arena and f.flag("stopped")):
		return
	var hand := _hand()
	var size := _size()
	if f.empty_handed and _p.size() == COUNT: # Let go of: that hand sinks to the floor like the rest of him.
		hand = _p[0].move_toward(Vector3(_p[0].x, f.global_position.y + 0.08, _p[0].z), dt * 3.0)
	if _p.size() != COUNT or _p[0].distance_to(hand) > 3.0 * size:
		_lay_out(hand, size)
	_drawn = _p.duplicate()
	var c: Cast = f.cast if f.arena else null
	if c != _cast:
		_cast = c
		_struck.clear()
		_whacked = 0.0
		_lap = 0
	var to := _arc(c, hand, size)
	var swinging := to.is_finite() and c.t >= float(c.move.get_meta("kid").t0)
	_soft = move_toward(_soft, 1.0, dt * 14.0) if swinging else move_toward(_soft, 0.0, dt * 3.2)
	var ground := _ground(size)
	var from := _p[0]
	var step := dt / SUB
	for s in SUB:
		_step(from.lerp(hand, float(s + 1) / SUB), to, swinging, size, step, ground)
	if not swinging:
		_walls(hand)
	stretch = 0.0
	for k: Array in STICKS:
		stretch = maxf(stretch, _p[k[0]].distance_to(_p[k[1]]) / (float(k[2]) * size))
	if swinging and c.mine():
		_strike(c, c.move.get_meta("kid"), dt)


## The floor under him: his own and Harambe's may be steps apart.
func _ground(_s: float) -> float:
	if f.arena == null:
		return body.global_position.y
	var at := (_p[HIP_R] + _p[HEAD]) * 0.5
	at.y = maxf(at.y, _p[0].y) + 0.3
	var hit := f.arena.ray(at, at + Vector3.DOWN * 6.0)
	return hit.position.y if not hit.is_empty() else -INF


func _step(hand: Vector3, to: Vector3, swinging: bool, size: float, step: float, ground: float) -> void:
	for i in range(1, COUNT):
		var now := _p[i]
		_p[i] = now + (now - _was[i]) * (0.99 if swinging else 0.996) + Vector3.DOWN * 26.0 * step * step
		_was[i] = now
	if to.is_finite():
		var pull := 0.5 if swinging else 0.12
		var side := (to - hand).cross(Vector3.UP).normalized() * 0.09 * size
		_p[FOOT_R] = _p[FOOT_R].lerp(to + side, pull)
		_p[FOOT_L] = _p[FOOT_L].lerp(to - side, pull)
		if swinging: # All of him gets longer, not just the arm he hangs by.
			for q: Array in [[SHOULDER_R, 0.3, 1.0], [SHOULDER_L, 0.34, -1.0], [HIP_R, 0.6, 1.0], [HIP_L, 0.6, -1.0]]:
				_p[q[0]] = _p[q[0]].lerp(hand.lerp(to, q[1]) + side * q[2], 0.12)
	# Rubber gives, but not without end.
	var give := lerpf(1.0, 0.22, _soft)
	var most := lerpf(1.02, 3.2, _soft)
	for k in 6:
		_p[0] = hand
		for q: Array in STICKS:
			_tie(q[0], q[1], float(q[2]) * size, give, most, false)
		for q: Array in APART:
			_tie(q[0], q[1], float(q[2]) * size, 0.6, 99.0, true)
	_p[0] = hand
	var mid := f.global_position if f.arena else body.global_position
	for i in range(2, COUNT):
		var fat: float = FAT[i] * size
		if not swinging: # Not through Harambe.
			var d := _p[i] - mid
			var flat := Vector2(d.x, d.z)
			var r := 0.42 * size + fat
			if flat.length() < r and d.y < 1.3 * size and d.y > -0.2:
				flat = flat.normalized() * r if flat.length() > 0.01 else Vector2(0, r)
				_p[i] = _p[i].lerp(Vector3(mid.x + flat.x, _p[i].y, mid.z + flat.y), 0.3)
		if _p[i].y < ground + fat:
			_p[i].y = ground + fat
			_was[i] = _was[i].lerp(_p[i], 0.12) # Slides and bumps along.
			_was[i].y = _p[i].y + minf(_was[i].y - _p[i].y, 0.0) * 0.35


func _tie(a: int, b: int, long: float, give: float, most: float, only_near: bool) -> void:
	var d := _p[b] - _p[a]
	var l := d.length()
	if l < 0.0001 or (only_near and l >= long):
		return
	var off := l - long
	var fix := off * give
	if l > long * most:
		fix = maxf(fix, l - long * most)
	d *= fix / l
	if a == HAND_R:
		_p[b] -= d
	else:
		_p[a] += d * 0.5
		_p[b] -= d * 0.5


func _walls(hand: Vector3) -> void:
	if f.arena == null:
		return
	for i: int in [HEAD, HIP_R, FOOT_R, FOOT_L]:
		var hit := f.arena.ray(hand, _p[i])
		if not hit.is_empty() and absf(hit.normal.y) < 0.6:
			_p[i] = hit.position + hit.normal * FAT[i]
			_was[i] = _p[i]


## Whoever a part of him flew through in this tick. Of several parts the fastest one counts.
func _strike(c: Cast, k: Dictionary, dt: float) -> void:
	var size := _size()
	var x := clampf(inverse_lerp(k.t0, k.t1, c.t), 0.0, 1.0)
	var lap := int(x * x * (3.0 - 2.0 * x) * float(k.get("laps", 1)) * 0.999)
	if lap != _lap:
		_lap = lap
		_struck.clear()
	for v in c.arena.targets(f):
		if _struck.has(v.seat):
			continue
		var tall := Vector3.UP * v.def.height * 0.38 * v.size()
		var best := -1.0
		var part := ""
		var way := Vector3.ZERO
		for i in COUNT * 2 - 2: # The parts, and halfway along what holds them together.
			var a := i
			var b := i
			if i >= COUNT:
				if i - COUNT >= LIMBS.size():
					break
				a = LIMBS[i - COUNT][0]
				b = LIMBS[i - COUNT][1]
			var then := (_drawn[a] + _drawn[b]) * 0.5
			var now := (_p[a] + _p[b]) * 0.5
			var near := Geometry3D.get_closest_points_between_segments(then, now, v.center() - tall, v.center() + tall)
			if near[0].distance_to(near[1]) > FAT[b] * size + v.radius():
				continue
			var fast := (now - then).length() / dt
			if fast > best:
				best = fast
				part = PARTS[b]
				way = now - then
		if best < 0.0 or c.arena.wall_between(f.center(), v.center()):
			continue
		_struck[v.seat] = true
		var out := (v.center() - f.center()) * Vector3(1, 0, 1)
		var h := {"dmg": clampf(float(k.base) + float(k.gain) * best, 1.5, k.most), "knock": float(k.knock) + float(k.push) * best, "lift": k.lift, "stun": 0.3, "key": "kid%d" % lap,
			"dir": out.normalized() + way.normalized() * 0.5, "sound": "sfx/harambe/thwap"}
		if best > 60.0:
			h.word = "%s FIRST" % part
		f.set_meta("kid_hit", [part, best, h.dmg]) # For checks.
		c.hit(v, h)
	_whacked -= dt
	if _whacked <= 0.0 and c.arena.whack(f, _p[FOOT_R], 0.5, {"dmg": 6.0, "dir": _p[FOOT_R] - _drawn[FOOT_R]}):
		_whacked = 0.2


# --- Looks -----------------------------------------------------------------------------------------------------------

func _process(_dt: float) -> void:
	if _p.size() != COUNT or not body.is_inside_tree():
		return
	var size := _size()
	var q := PackedVector3Array()
	var x := Engine.get_physics_interpolation_fraction()
	for i in COUNT:
		q.append(_drawn[i].lerp(_p[i], x))
	var off := Vector3.ZERO if f.empty_handed else _hand(true) - q[0] # The picture of the hand is a little ahead of or behind the last tick.
	for i in COUNT:
		q[i] += off
	_show(q, size)
	visible = body.is_visible_in_tree()
	var pale := 0.0 if f.empty_handed else body._ghost
	if not is_equal_approx(_pale, pale):
		_pale = pale
		for m: MeshInstance3D in _meshes:
			m.transparency = _pale


## Puts all of him where his points are.
func _show(q: PackedVector3Array, size: float) -> void:
	for i in LIMBS.size():
		var l: Array = LIMBS[i]
		_tube(_tubes[i], q[l[0]], q[l[1]], float(l[2]) * size, size * _usual(l[0], l[1]))
		_joints[i].global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), q[l[1]] if l[0] != SHOULDER_L and l[0] != HIP_R and l[0] != HIP_L else q[l[0]])
	_joints[LIMBS.size()].global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), q[HAND_L])
	_joints[LIMBS.size() + 1].global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), q[ELBOW_L])
	var neck := (q[SHOULDER_R] + q[SHOULDER_L]) * 0.5
	var seat := (q[HIP_R] + q[HIP_L]) * 0.5
	var up := neck - seat
	var frame := _frame(up, q[SHOULDER_L] - q[SHOULDER_R])
	var thin := sqrt(clampf(0.33 * size / maxf(up.length(), 0.01), 0.35, 1.3))
	_torso.global_transform = Transform3D(Basis(frame.x * size * 1.12 * thin, frame.y * maxf(up.length(), 0.05), frame.z * size * 0.82 * thin), seat)
	var tip := _frame(q[HEAD] - neck, q[SHOULDER_L] - q[SHOULDER_R])
	var pulled := clampf((q[HEAD] - neck).length() / (0.235 * size), 0.9, 1.5)
	_head.global_transform = Transform3D(Basis(tip.x * size / sqrt(pulled), tip.y * size * pulled, tip.z * size / sqrt(pulled)), q[HEAD])
	_tube(_neck, neck, q[HEAD], 0.045 * size, 0.235 * size)
	for i in 2:
		var knee: Vector3 = q[KNEE_R if i == 0 else KNEE_L]
		var foot: Vector3 = q[FOOT_R if i == 0 else FOOT_L]
		var b := _frame(knee - foot, frame.x)
		_shoes[i].global_transform = Transform3D(b.scaled(Vector3.ONE * size), foot)


static func _usual(a: int, b: int) -> float:
	for k: Array in STICKS:
		if k[0] == a and k[1] == b:
			return k[2]
	return 0.2


## Up along `up`, his left along `left` as well as it goes, his face along z.
static func _frame(up: Vector3, left: Vector3) -> Basis:
	var y := up.normalized() if up.length_squared() > 0.000001 else Vector3.UP
	var x := left - y * left.dot(y)
	x = x.normalized() if x.length_squared() > 0.000001 else y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


## A tube from here to there: the longer it is pulled, the thinner it gets.
static func _tube(m: MeshInstance3D, a: Vector3, b: Vector3, r: float, usual: float) -> void:
	var d := b - a
	var l := maxf(d.length(), 0.01)
	var thin := r * sqrt(clampf(usual / l, 0.3, 1.2))
	var g := _frame(d, Vector3.RIGHT)
	m.global_transform = Transform3D(Basis(g.x * thin, g.y * l, g.z * thin), (a + b) * 0.5)
