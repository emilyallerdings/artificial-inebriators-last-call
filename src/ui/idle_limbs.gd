extends "res://src/roster/parts/long_gun.gd"
## The part of an idle act (idles.gd) that joints can't do: feet that stay where they stand, and hands that go to a place on the body.

const Idles := preload("res://src/ui/idles.gd")

var act := {}
var slip := 0.0 ## For the check: how far a standing foot ever was from its place...
var short := {} ## ...and how much too short an arm was, by side.

var _feet := {}
var _new := false
var _legs := {}


static func on(body_: Body) -> SkeletonModifier3D:
	var g: SkeletonModifier3D = new()
	g.body = body_
	for s: String in ["L", "R"]:
		for j: String in ["upper_arm", "forearm", "hand"]:
			g._bones[j + s] = body_.poser._find("DEF-%s.%s" % [j, s])
		g._legs[s] = [body_.poser._find("DEF-thigh." + s), body_.poser._find("DEF-shin." + s), body_.poser._find("DEF-foot." + s)]
	body_.poser.sk.add_child(g)
	return g


func begin(a: Dictionary) -> void:
	act = a
	_new = true
	if a.get("stays", false): # Not where a running foot happens to be, but where they stand.
		var sk := body.poser.sk
		body.poser.apply(body.stance)
		for s: String in ["L", "R"]:
			if _legs[s].min() >= 0:
				_feet[s] = sk.get_bone_global_pose(_legs[s][2])
		body.poser.apply(body.now)
		_new = false


func end() -> void:
	act = {}


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or act.is_empty() or body.clip != act.clip:
		return
	var t := body.clip_t
	var on := minf(smoothstep(0.0, 0.12, t), 1.0 if act.get("stays", false) else smoothstep(0.0, 0.15, body.clip.length - t))
	if body.gait.kind != "float":
		for s: String in ["L", "R"]:
			var leg: Array = _legs[s]
			if leg.min() < 0:
				continue
			if _new:
				_feet[s] = sk.get_bone_global_pose(leg[2])
			var m := Idles.between(act.more["free_" + s.to_lower()], t)
			var stands := (1.0 - lerpf(m[0], m[1], m[2])) * on
			if stands > 0.0:
				_stand(sk, leg, _feet[s], stands)
	_new = false
	for s: String in ["L", "R"]:
		var m := Idles.between(act.more["reach_" + s.to_lower()], t)
		if m[0] == null and m[1] == null:
			continue
		var a: Array = _grip(sk, s, m[0] if m[0] != null else m[1])
		var b: Array = _grip(sk, s, m[1] if m[1] != null else m[0])
		var g := (a[0] as Transform3D).interpolate_with(b[0], m[2]) if m[0] != null and m[1] != null else a[0] as Transform3D
		var w := lerpf(float(m[0] != null), float(m[1] != null), m[2])
		if w > 0.99:
			var gap := (g.origin - g.basis.x * 0.085 * body.height / 1.8 - sk.get_bone_global_pose(_bones["upper_arm" + s]).origin).length() - _length(sk, s)
			if gap > 0.02:
				short[s] = maxf(short.get(s, 0.0), snappedf(gap, 0.01))
		var hand: int = _bones["hand" + s]
		sk.set_bone_pose_scale(hand, sk.get_bone_pose_scale(hand).lerp(Vector3.ONE, w)) # Out of a pocket.
		_reach(sk, s, g.origin, g.basis, (a[1] as Vector3).lerp(b[1], m[2]), w)


## Fingers, palm and thumb at a place on the body, and where the elbow goes.
func _grip(sk: Skeleton3D, side: String, r: Array) -> Array:
	var sg := 1.0 if side == "L" else -1.0
	var b: int = body.poser._find("DEF-" + r[0])
	var g := sk.get_bone_global_pose(b)
	var turn := g.basis.orthonormalized() * sk.get_bone_global_rest(b).basis.orthonormalized().inverse()
	var fingers := _v(r[2]).normalized()
	var palm := _v(r[3])
	palm = (palm - fingers * palm.dot(fingers)).normalized()
	return [Transform3D(turn * Basis(fingers, palm, -fingers.cross(palm) * sg), g.origin + turn * _v(r[1]) * body.height / 1.8), _v(r[4]) if r.size() > 4 else Vector3(0.7 * sg, -1.0, -0.25)]


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## Hip and knee turn just enough to bring the foot back to where it stood.
func _stand(sk: Skeleton3D, leg: Array, foot: Transform3D, weight: float) -> void:
	var a := sk.get_bone_global_pose(leg[0])
	var b := sk.get_bone_global_pose(leg[1])
	var c := sk.get_bone_global_pose(leg[2])
	var goal := c.origin.lerp(foot.origin, weight)
	var one := a.origin.distance_to(b.origin)
	var two := b.origin.distance_to(c.origin)
	var way := goal - a.origin
	var far := clampf(way.length(), absf(one - two) + 0.02, (one + two) * 0.999)
	slip = maxf(slip, (way.length() - far) * weight)
	way = way.normalized()
	var pole := (b.origin - a.origin).slide((c.origin - a.origin).normalized())
	pole = pole.slide(way).normalized() if pole.length() > 0.01 else Vector3(0, 0, 1).slide(way).normalized()
	var x := (one * one - two * two + far * far) / (2.0 * far)
	var knee := a.origin + way * x + pole * sqrt(maxf(one * one - x * x, 0.0))
	a.basis = Basis(Quaternion((b.origin - a.origin).normalized(), (knee - a.origin).normalized())) * a.basis
	sk.set_bone_global_pose(leg[0], a)
	b = sk.get_bone_global_pose(leg[1])
	c = sk.get_bone_global_pose(leg[2])
	b.basis = Basis(Quaternion((c.origin - b.origin).normalized(), (a.origin + way * far - b.origin).normalized())) * b.basis
	sk.set_bone_global_pose(leg[1], b)
	var at := sk.get_bone_global_pose(leg[2])
	at.basis = Basis((at.basis.get_rotation_quaternion()).slerp(foot.basis.get_rotation_quaternion(), weight)).scaled(at.basis.get_scale())
	sk.set_bone_global_pose(leg[2], at)
