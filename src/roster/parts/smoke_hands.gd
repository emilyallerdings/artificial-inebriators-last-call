extends "res://src/roster/parts/long_gun.gd"
## Yani's hands. During `drag` the right one takes the cigarette out of her mouth between two fingers, holds it aside and puts it
## back; during `flick` each hand holds a butt up and snaps it away; during `light` both close round the lit end, a lighter in the right one;
## during `carton` each holds a fan of lit ones. Goes by the clip the body plays, so nothing needs cleaning up
## when a move is cut short.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const TAKES := 0.2 ## On the clip: it leaves her lips...
const GIVES := 1.06 ## ...and is back between them.
const FLICKS := [[0.2, "R"], [0.36, "L"], [0.52, "R"]] ## When each butt goes, and from which hand.
const LIPS := Vector3(-0.0137, 1.507, 0.083) ## Of the model at rest: where the filter goes in...
const EMBER := Vector3(-0.029, 1.5017, 0.139) ## ...and the lit end.

var drag: Clip
var flick: Clip
var light: Clip
var carton: Clip
var in_mouth: MeshInstance3D
var in_hand: MeshInstance3D
var butts := {}
var fans: Array[Node3D] = []
var lighter: Node3D

var _head := -1
var _to_grip: Transform3D ## The model at rest, seen from the hand that holds the cigarette.


static func give(f_: Fighter, body_: Body, clips: Dictionary, butt_: Callable) -> SkeletonModifier3D:
	var g: SkeletonModifier3D = new()
	g.f = f_
	g.body = body_
	for k: String in clips:
		g.set(k, clips[k])
	var sk := body_.poser.sk
	for j: String in ["upper_arm", "forearm", "hand"]:
		for s: String in ["L", "R"]:
			g._bones[j + s] = body_.poser._find("DEF-%s.%s" % [j, s])
	g._head = body_.poser._find("DEF-head")
	g.in_mouth = body_.model.find_child("Cigarette", true, false)
	g.in_hand = MeshInstance3D.new()
	g.in_hand.mesh = g.in_mouth.mesh
	g._to_grip = g._at_lips().affine_inverse()
	g.butts = {"L": butt_.call(), "R": butt_.call()}
	g.lighter = _lighter()
	for n: Node3D in [g.in_hand, g.butts.L, g.butts.R, g.lighter]:
		n.visible = false
		body_.dress(n)
		sk.add_child(n)
	for s: String in ["L", "R"]:
		var fan := Node3D.new()
		for i in 5:
			var one: Node3D = butt_.call()
			one.rotation.y = PI + deg_to_rad(16.0 * (i - 2))
			one.scale = Vector3.ONE * 1.7 # Or nobody sees them from where they sit.
			fan.add_child(one)
		body_.attach(fan, "DEF-hand." + s, "blade", Vector3(0, 0, 0.03))
		fan.visible = false
		g.fans.append(fan)
	sk.add_child(g)
	return g


## Upright in the fist, with its flame.
static func _lighter() -> Node3D:
	return Kit2.group([Kit2.part(Kit2.tube(0.011, 0.011, 0.06, 10), Kit.matte(Color("d8384a"), 0.4), Vector3(0, -0.03, 0)), Kit2.part(Kit2.tube(0.009, 0.009, 0.012, 10), Kit.matte(Color("b8bcc4"), 0.3), Vector3(0, 0.006, 0)),
		Kit2.part(Kit2.tube(0.007, 0.001, 0.035, 8), Kit.glow(Color("ffb040"), 5.0), Vector3(0, 0.03, 0), Vector3.ZERO, false)])


## Fingers, palm and thumb, and the point between the two fingers, when she takes it. The palm looks at her face.
func _at_lips() -> Transform3D:
	var out := (EMBER - LIPS).normalized()
	var fingers := Vector3(0.85, 0.5, 0.0)
	fingers = (fingers - out * fingers.dot(out)).normalized()
	return Transform3D(Basis(fingers, -out, fingers.cross(-out)), LIPS + out * 0.026)


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(in_mouth):
		return
	var t := body.clip_t
	var smoking := body.clip == drag
	var held := smoking and t >= TAKES and t < GIVES
	in_mouth.visible = not held
	in_hand.visible = held
	for fan in fans:
		fan.visible = body.clip == carton
	lighter.visible = body.clip == light and t > 0.05 and t < 0.27
	if smoking:
		_smoke(sk, t)
	elif body.clip == light:
		_light(sk, t)
	for side: String in butts:
		butts[side].visible = false
		if body.clip == flick:
			_flick(sk, side, t)


func _smoke(sk: Skeleton3D, t: float) -> void:
	var head := sk.get_bone_global_pose(_head) * sk.get_bone_global_rest(_head).affine_inverse()
	var at_lips := head * _at_lips()
	# Out to the right and a little down, elbow in, the lit end up and away from her.
	var fingers := Vector3(0.12, 0.8, 0.6).normalized()
	var palm := Vector3(0.9, -0.25, 0.0)
	palm = (palm - fingers * palm.dot(fingers)).normalized()
	var aside := Transform3D(Basis(fingers, palm, fingers.cross(palm)), sk.get_bone_global_pose(_bones.upper_armR).origin + Vector3(-0.08, 0.02, 0.27))
	var x := smoothstep(TAKES, 0.36, t) - smoothstep(0.88, GIVES - 0.04, t)
	var grip := at_lips.interpolate_with(aside, x)
	grip.origin.z += 0.07 * sin(PI * x) # Round the nose, not through it.
	in_hand.transform = grip * _to_grip
	var b := grip.basis
	_reach(sk, "R", grip.origin - b.x * 0.05 + b.y * 0.031 - b.z * 0.02, b, Vector3(-0.6, -1.0, 0.0), clampf(minf(t / 0.13, (drag.length - 0.01 - t) / 0.12), 0.0, 1.0))


## The right one holds the flame under the lit end, the left one keeps the wind off.
func _light(sk: Skeleton3D, t: float) -> void:
	var weight := clampf(minf(t / 0.08, (0.34 - t) / 0.08), 0.0, 1.0)
	var head := sk.get_bone_global_pose(_head) * sk.get_bone_global_rest(_head).affine_inverse()
	var ember := head * EMBER
	lighter.transform = Transform3D(Basis.IDENTITY, ember + Vector3(-0.004, -0.045, 0.004))
	var fingers := Vector3(0.75, 0.45, 0.5).normalized()
	var palm := Vector3(0.3, 0.3, -0.8)
	palm = (palm - fingers * palm.dot(fingers)).normalized()
	_reach(sk, "R", ember + Vector3(-0.015, -0.085, 0.03), Basis(fingers, palm, fingers.cross(palm) * 1.0), Vector3(-0.8, -1.0, 0.0), weight)
	fingers = Vector3(-0.6, 0.75, 0.15).normalized()
	palm = Vector3(-0.6, -0.3, -0.7)
	palm = (palm - fingers * palm.dot(fingers)).normalized()
	_reach(sk, "L", ember + Vector3(0.05, -0.015, 0.05), Basis(fingers, palm, -fingers.cross(palm)), Vector3(0.8, -1.0, 0.0), weight)


func _flick(sk: Skeleton3D, side: String, t: float) -> void:
	var gone := 0.0
	var has := false
	for k: Array in FLICKS:
		if k[1] == side:
			var at: float = k[0]
			gone = maxf(gone, smoothstep(at - 0.045, at, t) - smoothstep(at + 0.05, at + 0.17, t))
			has = has or (t < at and t > at - 0.18)
	var g := _hand(sk, side, gone)
	_reach(sk, side, g.origin, g.basis, Vector3(0.7 if side == "L" else -0.7, -1.0, -0.1), clampf(minf(t / 0.1, (flick.length - 0.01 - t) / 0.15), 0.0, 1.0))
	butts[side].visible = has
	var tip := (g.basis.x + g.basis.y * 0.25).normalized()
	butts[side].transform = Transform3D(Basis.looking_at(tip, g.basis.z), g.origin + g.basis.x * 0.075 + g.basis.y * 0.01)


## The palm and where the hand points: x 0 cocked, fingers up; 1 snapped out at the enemy.
func _hand(sk: Skeleton3D, side: String, x: float) -> Transform3D:
	var inward := -1.0 if side == "L" else 1.0
	var aimed := Basis(Vector3.RIGHT, -(f.intent.pitch if is_instance_valid(f) else 0.0))
	var fingers := Vector3(inward * 0.25, 0.9, 0.0).lerp(Vector3(inward * 0.1, 0.0, 1.0), x).normalized()
	var palm := Vector3(inward * 0.8, 0.0, 0.6).lerp(Vector3(inward * 0.6, -0.8, 0.0), x)
	palm = (palm - fingers * palm.dot(fingers)).normalized()
	var thumb := fingers.cross(palm) * inward
	var at := Vector3(inward * -0.07, 0.03, 0.27).lerp(Vector3(inward * -0.05, 0.05, 0.44), x)
	return Transform3D(aimed * Basis(fingers, palm, thumb), sk.get_bone_global_pose(_bones["upper_arm" + side]).origin + aimed * at)


## Where a butt leaves the hand, in the world.
func from_hand(side: String) -> Vector3:
	var sk := body.poser.sk
	var g := _hand(sk, side, 1.0)
	return sk.global_transform * (g.origin + g.basis.x * 0.09)


## In front of her lips, in the world.
func lips() -> Vector3:
	var sk := body.poser.sk
	return sk.global_transform * (sk.get_bone_global_pose(_head) * sk.get_bone_global_rest(_head).affine_inverse() * (LIPS + Vector3(0, 0, 0.05)))
