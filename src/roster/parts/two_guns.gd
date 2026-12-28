extends "res://src/roster/parts/long_gun.gd"
## A pistol in each hand, both pointing where he aims, for as long as the move in `fire` goes on; otherwise they are gone and the arms are
## free. They fire in turns: right, left, right... Same rules for the model as in long_gun.gd.
##   var guns := TwoGuns.arm(f, body, "frank_pistol", Vector3(0, 0.06, 0.14), {"fire": [1], "first": 0.36, "every": 0.11, "shots": 14})

var tip := Vector3(0, 0.06, 0.14)
var first := 0.3 ## When the first shot leaves, and how long until the next.
var every := 0.1
var shots := 10
var ahead := 0.4 ## How far from the shoulder he holds them.
var knees := false ## His arms go under his legs, and the guns come up again beyond his knees: for lying on the back.
var beyond := Vector3(-0.04, -0.12, 0.09) ## With knees: where the grip is from the knee (out, up, ahead).
var only: Callable ## Asked whether these are out at all, when set.
var other: Node3D ## The left one.


static func arm(f_: Fighter, body_: Body, model: String, tip_: Vector3, o := {}) -> SkeletonModifier3D:
	var g: SkeletonModifier3D = new()
	g.f = f_
	g.body = body_
	g.tip = tip_
	g._hold = 0.0
	for k: String in o:
		g.set(k, o[k])
	var sk := body_.poser.sk
	g._bones.hips = body_.poser._find("DEF-hips")
	for s: String in ["L", "R"]:
		g._bones["shin" + s] = body_.poser._find("DEF-shin." + s)
	for j: String in ["upper_arm", "forearm", "hand"]:
		for s: String in ["L", "R"]:
			g._bones[j + s] = body_.poser._find("DEF-%s.%s" % [j, s])
	var scene: PackedScene = Keep.file("res://assets/weapons/%s.glb" % model)
	g.piece = scene.instantiate()
	g.other = scene.instantiate()
	for p: Node3D in [g.piece, g.other]:
		body_.dress(p)
		p.visible = false
		sk.add_child(p)
	sk.add_child(g)
	return g


func out() -> bool:
	return is_instance_valid(f) and f.cast != null and f.cast.slot in fire and (not only.is_valid() or only.call())


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(piece):
		return
	_hold = move_toward(_hold, 1.0 if out() else 0.0, dt * 14.0)
	piece.visible = _hold > 0.0
	other.visible = piece.visible
	if _hold <= 0.0:
		return
	for side: String in ["R", "L"]:
		var bones := [_bones["upper_arm" + side], _bones["forearm" + side], _bones["hand" + side]]
		var was := bones.map(func(b: int) -> Quaternion: return sk.get_bone_pose_rotation(b))
		var gun := piece if side == "R" else other
		var at := _place(sk, side, _kick(side))
		var lean := at.basis.orthonormalized() * Basis(Vector3.RIGHT, 0.25)
		var palm := lean.x if side == "R" else -lean.x
		var out_to := -1.0 if side == "R" else 1.0
		var elbow := Vector3(out_to, -0.4, 0.0) if knees else Vector3(0.8 * out_to, -1.0, -0.1)
		_reach(sk, side, at.origin + lean * Vector3(0, -0.015, -0.01), Basis(lean.z, palm, lean.y), elbow, 1.0)
		var in_hand := sk.get_bone_global_pose(bones[2]).affine_inverse() * at
		if _hold < 1.0: # On the way there the gun is in his hand already.
			var k := smoothstep(0.0, 1.0, _hold)
			for i in 3:
				sk.set_bone_pose_rotation(bones[i], (was[i] as Quaternion).slerp(sk.get_bone_pose_rotation(bones[i]), k))
		gun.transform = sk.get_bone_global_pose(bones[2]) * in_hand


func _kick(side: String) -> float:
	if not out():
		return 0.0
	var since := f.cast.t - first - (0.0 if side == "R" else every)
	if since < 0.0 or since > shots * every:
		return 0.0
	var x := fmod(since, every * 2.0) / 0.03
	return x * exp(1.0 - x)


func _place(sk: Skeleton3D, side: String, kick: float) -> Transform3D:
	var s := body.height / 1.8
	var sg := 1.0 if side == "L" else -1.0
	var shoulder := sk.get_bone_global_pose(_bones["upper_arm" + side]).origin
	var pitch := f.intent.pitch if is_instance_valid(f) else 0.0
	var g := Basis(Vector3.RIGHT, -pitch - kick * 0.22) * Basis(Vector3.BACK, 0.16 * sg)
	var at := shoulder + (Basis(Vector3.RIGHT, -pitch) * Vector3(0.03 * sg, 0.02, ahead - kick * 0.05)) * s
	if knees:
		var knee := sk.get_bone_global_pose(_bones["shin" + side]).origin
		var lying := smoothstep(0.0, 0.2, (knee.y - sk.get_bone_global_pose(_bones.hips).origin.y) / s) # Not before his legs are up.
		at = at.lerp(knee + Vector3(beyond.x * sg, beyond.y, beyond.z - kick * 0.05) * s, lying)
	return Transform3D(g.scaled(Vector3.ONE * size), at)


## The end of a barrel in the world.
func muzzle(side: String) -> Vector3:
	var sk := body.poser.sk
	return sk.global_transform * (_place(sk, side, 0.0) * tip)
