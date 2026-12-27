extends RefCounted
## Hands in the trouser pockets, and they stay there: whatever the body does, both wrists are put back at the hips and the elbows go
## where that leaves room for them. Lets go for poses that need the arms.

const Self := preload("res://src/roster/parts/pockets.gd")

## The left wrist and where its knuckles point, in the model's own axes in the T-pose (left +X, up +Y, ahead +Z). The right one is mirrored.
const WRIST := Vector3(0.2, 1.075, -0.015)
const FINGERS := Vector3(-0.2, -0.97, 0.08)
const SMALL := 0.62 ## The hands inside, so that no finger comes through the cloth.
const ELBOW := Vector3(0.75, 0.0, -1.0) ## Which way the elbow sticks out.

var body: Body
var free: Callable ## True while the arms are needed for something else.
var much := 1.0


static func fill(body_: Body, free_: Callable) -> RefCounted:
	var p := Self.new()
	p.body = body_
	p.free = free_
	body_.posed.connect(p._pose)
	return p


func _pose(dt: float) -> void:
	much = move_toward(much, 0.0 if free.call() else 1.0, dt * 9.0)
	var sk := body.poser.sk
	for side: String in ["L", "R"]:
		sk.set_bone_pose_scale(body.poser._find("DEF-hand." + side), Vector3.ONE * lerpf(1.0, SMALL, much))
	if much <= 0.0:
		return
	var hips := body.poser._find("DEF-hips")
	var moved := sk.get_bone_global_pose(hips) * sk.get_bone_global_rest(hips).affine_inverse()
	for side: String in ["L", "R"]:
		var s := 1.0 if side == "L" else -1.0
		var flip := Vector3(s, 1, 1)
		var upper := body.poser._find("DEF-upper_arm." + side)
		var fore := body.poser._find("DEF-forearm." + side)
		var hand := body.poser._find("DEF-hand." + side)
		var rest := [sk.get_bone_global_rest(upper), sk.get_bone_global_rest(fore), sk.get_bone_global_rest(hand)]
		var a := sk.get_bone_global_pose(upper).origin
		var goal := moved * (WRIST * flip)
		var one: float = rest[0].origin.distance_to(rest[1].origin)
		var two: float = rest[1].origin.distance_to(rest[2].origin)
		var way := goal - a
		var far := clampf(way.length(), 0.1, (one + two) * 0.999)
		way = way.normalized()
		var bend := acos(clampf((one * one + far * far - two * two) / (2.0 * one * far), -1.0, 1.0))
		var pole := (moved.basis * (ELBOW * flip)).slide(way).normalized()
		var elbow := a + (way * cos(bend) + pole * sin(bend)) * one
		var wrist := a + way * far
		var along := Vector3(s, 0, 0) # Where the arm points in the T-pose.
		_place(sk, upper, _aim(along, elbow - a, pole), rest[0].basis)
		_place(sk, fore, _aim(along, wrist - elbow, pole), rest[1].basis)
		_place(sk, hand, _aim(along, moved.basis * (FINGERS * flip), pole), rest[2].basis)


## Turns `from` to `to`, with the back of the hand (up in the T-pose) turned outward.
static func _aim(from: Vector3, to: Vector3, out: Vector3) -> Basis:
	var z := to.normalized()
	var y := out.slide(z).normalized()
	var x0 := from.cross(Vector3.UP)
	var x1 := z.cross(y)
	return Basis(z, y, x1) * Basis(from, Vector3.UP, x0).inverse()


func _place(sk: Skeleton3D, bone: int, turn: Basis, rest: Basis) -> void:
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.orthonormalized()
	var q := (parent.inverse() * turn * rest.orthonormalized()).get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(q, smoothstep(0.0, 1.0, much)))
