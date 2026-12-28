extends "res://src/roster/parts/long_gun.gd"
## A pistol in both hands: held low and ready, up in front of the eye the moment it is fired, and always pointing where he aims.
## muzzle() is the end of the barrel. Same rules for the model as in long_gun.gd: muzzle along +Z, grip at the origin.
##   var gun := Pistol.arm(f, body, "parasonic_d2", Vector3(0, 0.072, 0.51))

var tip := Vector3(0, 0.05, 0.3)
var fires_at := 0.04 ## When the shot leaves, for the kick.
var jump := 1.0 ## How hard it kicks.
var loose: Array = [] ## Clips that need the left hand, also once the move itself is over.


static func arm(f_: Fighter, body_: Body, model: String, tip_: Vector3, o := {}) -> SkeletonModifier3D:
	var g: SkeletonModifier3D = new()
	g.f = f_
	g.body = body_
	g.tip = tip_
	for k: String in o:
		g.set(k, o[k])
	for j: String in ["upper_arm", "forearm", "hand"]:
		for s: String in ["L", "R"]:
			g._bones[j + s] = body_.poser._find("DEF-%s.%s" % [j, s])
	g.piece = (Keep.file("res://assets/weapons/%s.glb" % model) as PackedScene).instantiate()
	body_.dress(g.piece)
	body_.poser.sk.add_child(g.piece)
	body_.poser.sk.add_child(g)
	return g


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(piece):
		return
	_hold = move_toward(_hold, 1.0 if piece.visible else 0.0, dt * 12.0) # The hands come to it and leave it again, instead of being there at once.
	if _hold <= 0.0:
		return
	var cast: Cast = f.cast if is_instance_valid(f) else null
	var slot := cast.slot if cast else -1
	_aim_left = 0.9 if slot in fire else maxf(_aim_left - dt, 0.0)
	_up = move_toward(_up, 1.0 if _aim_left > 0.0 else 0.0, dt * (32.0 if _aim_left > 0.0 else 7.0))
	_left = move_toward(_left, 0.0 if slot in free_left or (body.clip and body.clip in loose) else 1.0, dt * 9.0)
	var since := cast.t - fires_at - 0.03 if slot in fire else -1.0
	var kick := since / 0.035 * exp(1.0 - since / 0.035) if since > 0.0 else 0.0 # The bullet is gone before the barrel jumps.
	var at := _place(sk, _up, kick)
	piece.transform = at
	var g := at.basis.orthonormalized()
	var s := body.height / 1.8
	var lean := g * Basis(Vector3.RIGHT, 0.3)
	_reach(sk, "R", at.origin, Basis(lean.z, lean.x, lean.y), Vector3(-0.7, -1.0, -0.1), _hold)
	# The left hand closes round the right one from the other side.
	var fingers := (g.z * 0.75 - g.x * 0.65).normalized()
	var palm := (-g.x * 0.75 - g.z * 0.65).normalized()
	_reach(sk, "L", at.origin + g * Vector3(0.035, -0.035, 0.03) * s, Basis(fingers, palm, -fingers.cross(palm)), Vector3(0.8, -1.0, -0.1), _hold * _left)


func _place(sk: Skeleton3D, up: float, kick: float) -> Transform3D:
	var x := smoothstep(0.0, 1.0, up)
	var s := body.height / 1.8
	var shoulder := sk.get_bone_global_pose(_bones.upper_armR).origin
	var pitch := (f.intent.pitch if is_instance_valid(f) else 0.0) + kick * 0.1 * jump
	var aimed := Basis(Vector3.RIGHT, -pitch)
	var g := (Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, 0.6)).slerp(aimed, x)
	var high := Vector3(0.13, 0.07, 0.0) + aimed * Vector3(0.0, 0.0, 0.42 - kick * 0.06 * jump)
	return Transform3D(g.scaled(Vector3.ONE * size), shoulder + Vector3(0.12, -0.3, 0.27).lerp(high, x) * s)


## The end of the barrel in the world, with the gun up.
func muzzle() -> Vector3:
	return body.poser.sk.global_transform * (_place(body.poser.sk, 1.0, 0.0) * tip)
