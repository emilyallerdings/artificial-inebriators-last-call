extends RefCounted
## Somebody in the strongman's hands. Where they hang is read off his own hands in the pose he is in, so they are never beside them.
## Places and directions are seen from him: x to his left, y up, z ahead, from the floor between his feet. Looks only.

const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")


## The middle between his palms. Without the turn of a twirl, so it holds however fast he spins.
static func hands(f: Fighter) -> Vector3:
	var body := f.body
	if body.poser == null:
		return Vector3(0, 1.2, 0.7)
	var sk := body.poser.sk
	var mid := Vector3.ZERO
	for n: String in ["DEF-hand.L", "DEF-hand.R"]:
		var at := sk.get_bone_global_pose(body.poser._find(n))
		mid += at * Vector3(0, 0.09, 0) * 0.5 # Out from the wrist into the palm.
	return (body.model.global_transform.affine_inverse() * sk.global_transform * mid) * body.model.scale * body.turner.scale


## How somebody is turned: up is where their head points, face is where they look.
static func pose(up: Vector3, face: Vector3) -> Basis:
	return Basis(face.cross(up), up, -face)


## Tipped over backwards from standing by so many degrees; facing him, or with their back to him.
static func tipped(degrees: float, facing_him: bool) -> Basis:
	var a := deg_to_rad(degrees)
	return pose(Vector3(0, cos(a), -sin(a)), Vector3(0, -sin(a), -cos(a)) * (1.0 if facing_him else -1.0))


## Shows them there: their middle at a place seen from him, when he is twirled by so many degrees.
static func put(c: Cast, v: Fighter, middle: Vector3, how: Basis, twirled: float) -> void:
	var round_him := Basis(Vector3.UP, c.f.facing + PI + deg_to_rad(twirled))
	var hold := c.f.hold_point() - c.f.global_position # They are there in the game, and stay there.
	var local := Basis(Vector3.UP, -v.body.rotation.y) * round_him * how
	Kit2.carry(c, v, round_him * middle - Vector3.UP * v.def.height * 0.5 - hold, local.get_euler() * (180.0 / PI))
