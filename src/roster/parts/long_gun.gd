extends SkeletonModifier3D
## A rifle held the way people hold rifles: butt in the right shoulder, right hand on the grip, left hand under the barrel.
## The gun is placed at the shoulder every frame and the arms reach for it, on top of whatever pose the body is in.
##   var gun := LongGun.hold(f, body, "battle_rifle", {"butt": Vector3(0, 0.08, -0.4), "fore": 0.33})
## Muzzle along +Z, pistol grip at the origin. Hide the gun (gun.piece.visible = false) and the arms are free again.

var f: Fighter
var body: Body
var piece: Node3D
var butt := Vector3(0, 0.08, -0.4) ## The end that goes in the shoulder.
var fore := Vector3(0, -0.01, 0.33) ## Where the left hand holds it. Slides closer if the arm is too short.
var free_left: Array = [1, 2] ## Move slots that need the left hand for something else.
var fire: Array = [0] ## Move slots that are shot from the shoulder.
var size := 1.0

var _bones := {}
var _up := 0.0 ## 0 lowered, 1 aiming.
var _left := 1.0
var _hold := 1.0
var _aim_left := 0.0


static func hold(f_: Fighter, body_: Body, what: Variant, o := {}, big := 1.0) -> SkeletonModifier3D:
	var g: SkeletonModifier3D = new()
	g.f = f_
	g.body = body_
	for k: String in o:
		g.set(k, o[k])
	var sk := body_.poser.sk
	for j: String in ["upper_arm", "forearm", "hand"]:
		for s: String in ["L", "R"]:
			g._bones[j + s] = body_.poser._find("DEF-%s.%s" % [j, s])
	g.piece = what if what is Node3D else (Keep.file("res://assets/weapons/%s.glb" % what) as PackedScene).instantiate() # A ready node, or a model name.
	body_.dress(g.piece)
	g.size = big
	sk.add_child(g.piece)
	sk.add_child(g)
	return g


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(piece):
		return
	var cast: Cast = f.cast if is_instance_valid(f) else null
	var slot := cast.slot if cast else -1
	_aim_left = 0.7 if slot in fire else maxf(_aim_left - dt, 0.0)
	_up = move_toward(_up, 1.0 if _aim_left > 0.0 else 0.0, dt * 9.0)
	_left = move_toward(_left, 0.0 if slot in free_left else 1.0, dt * 9.0)
	_hold = move_toward(_hold, 1.0 if piece.visible else 0.0, dt * 9.0)
	if _hold <= 0.0:
		return
	var shoulder := sk.get_bone_global_pose(_bones.upper_armR).origin
	var pitch := f.intent.pitch if is_instance_valid(f) else 0.0
	# Lowered it points at the floor ahead and a little across the body.
	var tilt := lerpf(-0.5, pitch, smoothstep(0.0, 1.0, _up))
	var across := lerpf(0.42, 0.0, smoothstep(0.0, 1.0, _up))
	var g := Basis(Vector3.UP, across) * Basis(Vector3.RIGHT, -tilt)
	var s := body.height / 1.8
	var pocket := shoulder + Vector3(0.07, lerpf(-0.1, -0.01, _up), 0.1) * s
	var at := pocket - g * butt
	piece.transform = Transform3D(g.scaled(Vector3.ONE * size), at)
	# Right hand: fingers forward round the grip, palm to the left, thumb up.
	var lean := g * Basis(Vector3.RIGHT, 0.35)
	_reach(sk, "R", at + g * Vector3(0, -0.02, -0.01), Basis(lean.z, lean.x, lean.y), Vector3(-0.55, -1.0, -0.25), _hold)
	# Left hand: palm up under the barrel, fingers round its far side, thumb along the near side.
	var from := sk.get_bone_global_pose(_bones.upper_armL).origin
	var long := _length(sk, "L") * 0.97 + 0.07 * s
	var z := fore.z
	while z > 0.12 and from.distance_to(at + g * Vector3(fore.x, fore.y, z)) > long:
		z -= 0.02
	var fingers := (g.z * 0.8 - g.x * 0.6).normalized()
	_reach(sk, "L", at + g * Vector3(fore.x, fore.y, z), Basis(fingers, g.y, -fingers.cross(g.y)), Vector3(0.35, -1.0, 0.0), _hold * _left)


func _length(sk: Skeleton3D, side: String) -> float:
	var a := sk.get_bone_global_rest(_bones["upper_arm" + side]).origin
	var b := sk.get_bone_global_rest(_bones["forearm" + side]).origin
	return a.distance_to(b) + b.distance_to(sk.get_bone_global_rest(_bones["hand" + side]).origin)


## Bends one arm so that its palm is at `goal`. grip: columns are where the fingers, the palm and the thumb point.
func _reach(sk: Skeleton3D, side: String, goal: Vector3, grip: Basis, elbow: Vector3, weight: float) -> void:
	if weight <= 0.0:
		return
	var sg := 1.0 if side == "L" else -1.0
	var up: int = _bones["upper_arm" + side]
	var low: int = _bones["forearm" + side]
	var hand: int = _bones["hand" + side]
	var rest_up := sk.get_bone_global_rest(up)
	var rest_low := sk.get_bone_global_rest(low)
	var rest_hand := sk.get_bone_global_rest(hand)
	var was := [sk.get_bone_pose_rotation(up), sk.get_bone_pose_rotation(low), sk.get_bone_pose_rotation(hand)]
	var s := body.height / 1.8
	var a := rest_up.origin.distance_to(rest_low.origin)
	var b := rest_low.origin.distance_to(rest_hand.origin)
	var from := sk.get_bone_global_pose(up).origin
	var wrist := goal - grip.x * 0.085 * s - grip.y * 0.035 * s
	var d := wrist - from
	var far := clampf(d.length(), absf(a - b) + 0.02, (a + b) * 0.995)
	d = d.normalized()
	var pole := (elbow - d * elbow.dot(d)).normalized()
	var x := (a * a - b * b + far * far) / (2.0 * far)
	var bend := from + d * x + pole * sqrt(maxf(a * a - x * x, 0.0))
	var end := from + d * far
	var hinge := (bend - from).cross(end - bend)
	hinge = hinge.normalized() if hinge.length() > 0.0001 else d.cross(pole).normalized()
	# In the T-pose the arm points sideways and the elbow turns about the vertical.
	var t_arm := _frame(Vector3(sg, 0, 0), Vector3(0, -sg, 0)).transposed()
	var turn_up := _frame((bend - from).normalized(), hinge) * t_arm
	var turn_low := _frame((end - bend).normalized(), hinge) * t_arm
	var turn_hand := grip * Basis(Vector3(sg, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1)).transposed()
	sk.set_bone_global_pose(up, Transform3D(turn_up * rest_up.basis, from))
	sk.set_bone_global_pose(low, Transform3D(turn_low * rest_low.basis, bend))
	sk.set_bone_global_pose(hand, Transform3D(turn_hand * rest_hand.basis, end))
	if weight < 1.0:
		var k := smoothstep(0.0, 1.0, weight)
		var list := [up, low, hand]
		for i in 3:
			sk.set_bone_pose_rotation(list[i], (was[i] as Quaternion).slerp(sk.get_bone_pose_rotation(list[i]), k))


static func _frame(along: Vector3, hinge: Vector3) -> Basis:
	return Basis(along, hinge, along.cross(hinge))
