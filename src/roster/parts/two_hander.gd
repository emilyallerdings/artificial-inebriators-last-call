extends "res://src/roster/parts/long_gun.gd"
## A long weapon swung with both hands. The weapon follows its own path and the arms reach for it, so its striking face always
## leads the swing and both hands stay on the shaft. Weapon: head along +Z, striking faces along Y, right hand at the origin.
##   path: [time, turn, hands, tilt] for the move in `slot`. turn in degrees: 0 the head is ahead, 90 above, 180 behind, 270 below,
##   and on round. A fifth number turns all of it to his right, in degrees. hands: (left, up, forward) in metres for a body of 1.8 m. tilt: how far the low side of the circle leans out to his right.

var slot := 5
var path: Array = []
var gap := 0.3 ## The left hand is this far behind the right one.
## For a weapon that is always in his hand: the path of each move, by slot * 10 + step. In all other moves, and between them, the
## right hand carries it the way Body.socket() would.
var paths := {}
var _carry := Transform3D.IDENTITY ## From the hand bone to the weapon.
## For a weapon too big to follow the hand, where it would get into his head: where it rests between moves instead, and the right hand
## goes to it. [hand (left, up, forward) in metres for a body of 1.8 m, which way its head points, which way its striking face looks].
## It goes with his chest.
var rest: Array = []
var _chest := -1
var soft := 0.0 ## Seconds it takes to get from one path into another, for moves that go over into each other. 0: at once.
var _was := Transform3D.IDENTITY
var _into := 0.0 ## What is left of that.


static func swing(f_: Fighter, body_: Body, what: Node3D, slot_: int, path_: Array) -> SkeletonModifier3D:
	var g: SkeletonModifier3D = new()
	g.f = f_
	g.body = body_
	g.slot = slot_
	g.path = path_
	g.piece = what
	for j: String in ["upper_arm", "forearm", "hand"]:
		for s: String in ["L", "R"]:
			g._bones[j + s] = body_.poser._find("DEF-%s.%s" % [j, s])
	body_.dress(what)
	body_.poser.sk.add_child(what)
	body_.poser.sk.add_child(g)
	g._hold = 0.0
	return g


static func carry(f_: Fighter, body_: Body, what: Node3D, paths_: Dictionary, rest_ := []) -> SkeletonModifier3D:
	var g := swing(f_, body_, what, -1, [])
	g.paths = paths_
	g._carry = body_.socket().transform
	g.rest = rest_
	g._chest = body_.poser._find("DEF-spine.003")
	return g


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(piece) or not is_instance_valid(f):
		return
	var carried := Transform3D.IDENTITY
	if not paths.is_empty():
		var hand := sk.get_bone_global_pose(_bones.handR)
		carried = Transform3D(hand.basis.orthonormalized() * _carry.basis.orthonormalized(), hand * _carry.origin).scaled_local(Vector3.ONE * body.height / 1.8)
		if not rest.is_empty():
			var way := (rest[1] as Vector3).normalized()
			var side := (rest[2] as Vector3).cross(way).normalized()
			var big := body.height / 1.8
			var chest := sk.get_bone_global_pose(_chest) * sk.get_bone_global_rest(_chest).affine_inverse()
			carried = chest.orthonormalized() * Transform3D(Basis(side, way.cross(side), way), Vector3.ZERO)
			carried.origin = chest * (rest[0] * big)
			var shaft := carried.basis.z
			var knuckles := (chest.basis * Vector3(0.3, -0.25, 1.0))
			knuckles = (knuckles - shaft * knuckles.dot(shaft)).normalized()
			_reach(sk, "R", carried.origin, Basis(knuckles, shaft.cross(knuckles), shaft), Vector3(-0.7, -1.0, -0.2), 1.0)
			carried = carried.scaled_local(Vector3.ONE * big)
		var now := -1
		if f.cast:
			now = f.cast.slot * 10 + (f.cast.step % maxi(f.def.attack.size(), 1) if f.cast.slot == 0 else f.cast.step)
		var on: bool = paths.has(now) and f.cast.t >= paths[now][0][0] # A path may begin later than the move.
		if on:
			if soft > 0.0 and _hold > 0.5 and not is_same(path, paths[now]):
				_into = 1.0
			slot = f.cast.slot
			path = paths[now]
		_hold = move_toward(_hold, 1.0 if on and f.cast.t < path[-1][0] - 0.1 else 0.0, dt * (24.0 if on else 12.0))
		if _hold <= 0.0:
			piece.transform = carried
			return
	else:
		_hold = move_toward(_hold, 1.0 if piece.visible else 0.0, dt * 16.0)
	if _hold <= 0.0:
		return
	var t: float = f.cast.t if f.cast and f.cast.slot == slot else path[-1][0]
	var i := 0
	while i < path.size() - 2 and t > path[i + 1][0]:
		i += 1
	var a: Array = path[i]
	var b: Array = path[i + 1]
	var k := clampf(inverse_lerp(a[0], b[0], t), 0.0, 1.0)
	var s := body.height / 1.8
	var turn := deg_to_rad(lerpf(a[1], b[1], k))
	var at := (a[2] as Vector3).lerp(b[2], k) * s
	var up := Vector3.UP.rotated(Vector3.BACK, -deg_to_rad(lerpf(a[3], b[3], k)))
	var along := Vector3.BACK * cos(turn) + up * sin(turn)
	var face := up * cos(turn) - Vector3.BACK * sin(turn) # The way the head travels.
	if a.size() > 4 or b.size() > 4:
		var round_ := Basis(Vector3.UP, -deg_to_rad(lerpf(a[4] if a.size() > 4 else 0.0, b[4] if b.size() > 4 else 0.0, k)))
		along = round_ * along
		face = round_ * face
	var shiver: float = piece.get_meta("shiver", 0.0) # An engine running in it.
	if shiver > 0.0:
		at += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.012 * shiver
	if soft > 0.0:
		var there := Transform3D(Basis(face.cross(along), face, along), at)
		if _into > 0.0:
			_into = maxf(_into - dt / soft, 0.0)
			there = there.interpolate_with(_was, _into)
			at = there.origin
			along = there.basis.z
			face = there.basis.y
		_was = there
	piece.transform = Transform3D(Basis(face.cross(along), face, along).scaled(Vector3.ONE * s), at)
	if not paths.is_empty() and _hold < 1.0:
		piece.transform = carried.interpolate_with(piece.transform, _hold)
	for side: String in ["R", "L"]:
		var goal := at if side == "R" else at - along * gap * s
		var from := sk.get_bone_global_pose(_bones["upper_arm" + side]).origin
		var fingers := (goal - from).normalized() + Vector3.DOWN * 0.6
		fingers = (fingers - along * fingers.dot(along)).normalized()
		var palm := along.cross(fingers) * (1.0 if side == "R" else -1.0)
		_reach(sk, side, goal, Basis(fingers, palm, along), Vector3(-0.6 if side == "R" else 0.6, -1.0, -0.3), _hold)
