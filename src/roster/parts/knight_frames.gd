extends RefCounted
## The Roaring Knight's poses, each after a frame of him in Deltarune (the owner's sprite sheet, 2026-12-29), seen from his left like in the game.
## He holds the sword in his left hand and points with the right one. tools/check/knight_frames.gd puts them next to the sprites.
##
## The trunk is written in joints, like in any clip. Limbs and the blade are written as where they point, whatever the trunk does: [a, o] in
## degrees. a, seen from his left: 0 ahead, 90 up, -90 down, 180 back. o: out of that picture, + to his left, - to his right.
## palm_l, palm_r: where the open hand faces, and where its fingers point: [a, o, a, o]. Without it the hand goes straight on from the arm.

##
## Sprites cheat: an arm is longer in one frame than in the next. big says how much, for arm_l, arm_r, leg_l, leg_r, head and blade. wild: his ribs
## stand open and his face is white. Nobody but him uses the second and third number of the hands, so that is where a pose carries them (sizes()).

const FRAMES := {
	# From the side. "idle" is turned further ahead than on the sheet, as the owner wants it; so is "hit", which is the same one.
	"idle": {"hips": [-9, 14, 0], "spine": [-3, 8, 4], "chest": [20, 5, 0], "head": [-12, -22, 0], "arm_l": [-168, 4], "fore_l": [-48, 48], "blade": [7, -1], "arm_r": [-45, -44], "fore_r": [-51, -18], "leg_l": [-91, -7], "shin_l": [-82, 4], "leg_r": [-38, 6], "shin_r": [-152, 0], "fist_r": 0.35, "big": {"arm_l": 1.11, "arm_r": 0.95, "leg_l": 0.88, "leg_r": 1.06, "head": 0.95, "blade": 0.91}},
	"point": {"hips": [-7, 10, 0], "spine": [6, 30, 3], "chest": [2, 18, -5], "head": [-4, -14, -7], "arm_l": [-129, 34], "fore_l": [-85, 0], "blade": [3, -10], "arm_r": [1, 10], "fore_r": [1, 9], "leg_l": [-90, 1], "shin_l": [-83, 3], "leg_r": [-54, -6], "shin_r": [-167, 1], "fist_r": 1.0, "two_r": 1.0, "big": {"arm_l": 0.97, "arm_r": 1.06, "leg_l": 0.96, "leg_r": 1.09, "head": 1.05, "blade": 0.92}},
	"wind": {"hips": [10, 24, -5], "spine": [24, 18, 1], "chest": [-3, 44, 0], "head": [9, -37, -10], "arm_l": [148, 25], "fore_l": [130, -19], "blade": [145, 0], "arm_r": [165, 13], "fore_r": [178, -8], "leg_l": [-88, -12], "shin_l": [-127, -5], "leg_r": [-91, 6], "shin_r": [-109, 18], "fist_r": 0.2, "big": {"arm_l": 0.75, "arm_r": 1.17, "leg_r": 0.95, "head": 1.04, "blade": 0.6}},
	"after": {"hips": [-33, 59, -10], "spine": [5, 26, 4], "chest": [-7, 57, 15], "head": [53, -35, -3], "arm_l": [118, 8], "fore_l": [133, 3], "blade": [130, 9], "arm_r": [-181, 19], "fore_r": [-171, 24], "leg_l": [-31, 0], "shin_l": [-52, -18], "leg_r": [-11, -18], "shin_r": [-114, 27], "fist_r": 0.1, "big": {"arm_l": 0.86, "arm_r": 1.23, "leg_l": 1.06, "head": 0.93, "blade": 0.75}},
	"pull": {"hips": [-16, 40, 0], "spine": [-4, 17, 16], "chest": [22, -11, -4], "head": [-21, 9, -3], "arm_l": [178, 2], "fore_l": [162, 8], "blade": [-157, -13], "arm_r": [-35, -9], "fore_r": [-51, 3], "leg_l": [-95, -20], "shin_l": [-83, 6], "leg_r": [-26, 1], "shin_r": [-136, 24], "fist_r": 0.35, "big": {"arm_l": 0.9, "arm_r": 0.84, "leg_l": 0.92, "leg_r": 1.08, "head": 1.04, "blade": 0.8}},
	"flurry": {"hips": [-6, 34, -2], "spine": [21, 0, -9], "chest": [15, 12, 1], "head": [-23, 6, 7], "arm_l": [-3, 6], "fore_l": [42, 4], "blade": [135, -7], "arm_r": [-137, -1], "fore_r": [-40, -7], "leg_l": [-82, 2], "shin_l": [-70, 1], "leg_r": [-28, -27], "shin_r": [-105, -6], "fist_r": 0.6, "big": {"arm_l": 1.08, "arm_r": 0.87, "leg_l": 0.9, "leg_r": 0.95, "head": 0.9, "blade": 0.77}},
	"raised": {"hips": [7, 34, -11], "spine": [11, 27, 7], "chest": [0, 36, 10], "head": [-6, -27, 1], "arm_l": [120, 25], "fore_l": [181, 15], "blade": [145, 1], "arm_r": [-1, -26], "fore_r": [-37, -8], "leg_l": [-78, -9], "shin_l": [-83, -24], "leg_r": [-8, -9], "shin_r": [-74, -11], "fist_r": 0.6, "big": {"arm_l": 0.91, "arm_r": 0.82, "leg_l": 1.11, "leg_r": 0.88, "head": 0.9}},
	"low": {"hips": [25, 20, -12], "spine": [8, 10, -2], "chest": [7, 31, -1], "head": [-46, -11, 13], "arm_l": [-186, 11], "fore_l": [-100, 18], "blade": [-30, -5], "arm_r": [-60, -3], "fore_r": [-35, 18], "leg_l": [-80, 12], "shin_l": [-95, -28], "leg_r": [-47, -1], "shin_r": [-116, 6], "fist_r": 0.35, "big": {"arm_l": 1.06, "arm_r": 0.76, "leg_r": 1.02, "head": 0.9}},
	"crouch": {"hips": [76, 36, 13], "spine": [30, 20, 8], "chest": [13, 8, 0], "head": [-21, -16, 8], "arm_l": [-122, 44], "fore_l": [-45, -10], "arm_r": [-128, -42], "fore_r": [-69, 12], "leg_l": [1, 9], "shin_l": [-125, -6], "leg_r": [-22, 0], "shin_r": [-122, -17], "fist_r": 0.9, "big": {"arm_l": 1.03, "arm_r": 0.98, "leg_l": 1.06, "leg_r": 1.03, "head": 1.36, "blade": 1.09}},
	"roar": {"wild": true, "hips": [-65, 3, -17], "spine": [-12, 13, -4], "chest": [5, -2, -1], "head": [44, 20, -8], "arm_l": [-65, 7], "fore_l": [-1, 28], "fist_l": 0.1, "arm_r": [140, 0], "fore_r": [160, -3], "leg_l": [-12, -9], "shin_l": [-134, 4], "leg_r": [4, -23], "shin_r": [-157, 10], "fist_r": 0.1, "big": {"arm_l": 0.94, "arm_r": 1.22, "leg_l": 1.27, "leg_r": 1.4, "head": 1.56, "blade": 0.91}},
	"fly": {"hips": [30, 0, 0], "spine": [14, 0, 0], "chest": [12, 0, 0], "head": [-30, 0, 0], "arm_l": [-164, 26], "fore_l": [-60, 10], "blade": [-12, 4], "arm_r": [-10, -30], "fore_r": [12, 0], "leg_l": [-128, 2], "shin_l": [-136, 0], "leg_r": [-112, -4], "shin_r": [-150, 0], "fist_r": 0.2},
	# From the front.
	"arms": {"front": true, "hips": [9, 0, 0], "spine": [6, 0, 0], "chest": [6, 0, 0], "head": [0, 0, 0], "arm_l": [-50, 45], "fore_l": [-62, 39], "fist_l": 0.2, "arm_r": [-81, -48], "fore_r": [-85, -44], "leg_l": [-82, 5], "shin_l": [-87, -4], "leg_r": [-94, -7], "shin_r": [-74, 19], "fist_r": 0.2, "big": {"arm_l": 1.02, "arm_r": 0.97, "leg_l": 1.12, "leg_r": 1.16, "head": 1.09, "blade": 1.25}},
	"curl": {"front": true, "hips": [4, 0, 0], "spine": [2, 0, 0], "chest": [17, 0, 0], "head": [-15, 0, 0], "arm_l": [-47, 24], "fore_l": [4, -42], "fist_l": 0.7, "arm_r": [-24, -24], "fore_r": [50, 78], "leg_l": [-72, 15], "shin_l": [-134, -8], "leg_r": [-110, -20], "shin_r": [-117, 28], "fist_r": 0.7, "big": {"arm_l": 1.17, "arm_r": 1.2, "leg_l": 1.09, "head": 1.07, "blade": 0.93}},
	# What he does before he roars and while the stars come: "arms" made the same on both sides, arms down, palms open and ahead, as the owner wants it.
	# "burst" has their arms, too: claws, palms up.
	"flourish": {"front": true, "hips": [4, -2, 0], "spine": [3, 0, 0], "chest": [2, 0, 0], "head": [4, 2, 0], "arm_l": [-88, 48], "fore_l": [-58, 38], "palm_l": [0, 0, -66, 42], "fist_l": 0.0, "arm_r": [-90, -46], "fore_r": [-61, -39], "palm_r": [0, 0, -68, -42], "leg_l": [-82, 5], "shin_l": [-87, -4], "leg_r": [-94, -7], "shin_r": [-74, 19], "fist_r": 0.0, "big": {"arm_l": 1.1, "arm_r": 1.1, "leg_l": 1.12, "leg_r": 1.16, "head": 1.09}},
	"burst": {"front": true, "wild": true, "hips": [0, 2, 0], "spine": [6, 0, 0], "chest": [-8, 0, 0], "head": [-8, 0, 0], "arm_l": [-14, 62], "fore_l": [72, 20], "palm_l": [90, 0, 20, 42], "fist_l": 0.65, "arm_r": [-18, -60], "fore_r": [69, -20], "palm_r": [90, 0, 16, -40], "leg_l": [-76, 46], "shin_l": [-122, -28], "leg_r": [-76, -46], "shin_r": [-122, 28], "fist_r": 0.65, "big": {"arm_l": 1.52, "arm_r": 1.52, "leg_l": 1.28, "leg_r": 1.28, "head": 1.58, "blade": 0.95}},
	"over": {"front": true, "hips": [0, -5, 6], "spine": [-6, -10, -6], "chest": [15, -18, -18], "head": [-8, 20, 9], "arm_l": [26, -55], "fore_l": [71, -50], "blade": [73, 46], "arm_r": [-146, -44], "fore_r": [-141, -24], "leg_l": [-100, 3], "shin_l": [-100, 16], "leg_r": [-67, -8], "shin_r": [-129, 13], "fist_r": 0.6, "big": {"arm_l": 1.35, "arm_r": 0.92, "leg_l": 1.19, "leg_r": 1.14, "head": 1.07, "blade": 0.95}},
	"down": {"front": true, "hips": [-7, 11, 16], "spine": [-7, -26, -5], "chest": [4, -11, -7], "head": [40, 31, -4], "arm_l": [-122, 41], "fore_l": [-122, 16], "blade": [-70, 45], "arm_r": [-79, -87], "fore_r": [-111, -29], "leg_l": [-93, -2], "shin_l": [-94, -9], "leg_r": [-80, -30], "shin_r": [-126, 10], "fist_r": 0.6, "big": {"arm_l": 1.32, "arm_r": 1.18, "leg_l": 1.41, "leg_r": 1.16, "head": 1.05, "blade": 0.92}},
	"hang": {"front": true, "hips": [-3, 0, 0], "spine": [0, 0, 0], "chest": [9, 0, 0], "head": [19, 0, 0], "arm_l": [-129, 38], "fore_l": [-104, 8], "blade": [-94, 33], "arm_r": [-95, -35], "fore_r": [-106, 0], "leg_l": [-85, 4], "shin_l": [-92, 0], "leg_r": [-99, -29], "shin_r": [-137, 21], "fist_r": 0.6, "big": {"arm_l": 0.84, "arm_r": 0.87, "leg_l": 1.04, "leg_r": 0.92, "head": 0.97, "blade": 0.77}},
	"beckon": {"front": true, "hips": [22, 10, 2], "spine": [-5, -12, 2], "chest": [13, -5, 9], "head": [13, 22, -10], "arm_l": [-81, 38], "fore_l": [-98, 52], "blade": [-100, 48], "arm_r": [-95, -34], "fore_r": [28, -19], "leg_l": [-98, 2], "shin_l": [-97, -5], "leg_r": [-87, -3], "shin_r": [-126, 8], "fist_r": 0.12, "big": {"arm_l": 0.77, "arm_r": 1.07, "leg_r": 0.89, "head": 0.92, "blade": 0.73}},
	"cross": {"front": true, "hips": [-17, 9, 0], "spine": [-4, 35, 5], "chest": [-2, -2, 4], "head": [12, 9, 10], "arm_l": [-21, 22], "fore_l": [17, -54], "fist_l": 0.6, "arm_r": [-64, -8], "fore_r": [50, 112], "leg_l": [-40, 43], "shin_l": [-40, -27], "leg_r": [-81, 10], "shin_r": [-66, 16], "fist_r": 0.6, "big": {"arm_r": 0.98, "leg_l": 1.08, "leg_r": 0.9, "head": 1.04, "blade": 0.94}},
	"land": {"front": true, "hips": [17, -1, 6], "spine": [8, 0, 2], "chest": [8, -6, 2], "head": [30, 3, -4], "arm_l": [-55, 73], "fore_l": [-89, 25], "arm_r": [-90, -30], "fore_r": [-42, -7], "leg_l": [-114, 34], "shin_l": [-116, 32], "leg_r": [-30, -32], "shin_r": [-144, 10], "fist_r": 0.2, "big": {"arm_l": 1.08, "arm_r": 0.83, "leg_l": 1.13, "head": 0.9}},
	"hit": {"hips": [-9, 14, 0], "spine": [-3, 8, 4], "chest": [20, 5, 0], "head": [-12, -22, 0], "arm_l": [-168, 4], "fore_l": [-48, 48], "blade": [7, -1], "arm_r": [-45, -44], "fore_r": [-51, -18], "leg_l": [-91, -7], "shin_l": [-82, 4], "leg_r": [-38, 6], "shin_r": [-152, 0], "fist_r": 0.35, "big": {"arm_l": 1.11, "arm_r": 0.95, "leg_l": 0.88, "leg_r": 1.06, "head": 0.95, "blade": 0.91}}, # "Static" on the sheet is the idle frame, sword and all, torn into lines (crackle() in knight_ink.gd).
}

## In these he has no sword.
const BARE: Array[String] = ["crouch", "roar", "arms", "curl", "flourish", "burst", "cross", "land"]

static var _made := {}


## The frame as a pose for a clip or a stance. lift: metres off the floor, for clips; a stance gets that from the way he floats.
static func pose(name: String, lift := 0.0, more := {}) -> Dictionary:
	if not _made.has(name):
		_made[name] = _joints(FRAMES[name])
	var out: Dictionary = _made[name].duplicate()
	out.hips_at = Vector3(0, lift, 0)
	out.merge(more, true)
	return out


## Gives the body the sizes that are in its pose. Called after every pose.
static func sizes(dt: float, body: Body) -> void:
	var sk := body.poser.sk
	var l: Vector3 = body.now.get("fist_l", Vector3.ZERO)
	var r: Vector3 = body.now.get("fist_r", Vector3.ZERO)
	var two_l: Vector3 = body.now.get("two_l", Vector3.ZERO)
	for e: Array in [["upper_arm.L", l.y], ["upper_arm.R", r.y], ["head", r.z], ["thigh.L", two_l.y], ["thigh.R", two_l.z]]:
		var b := body.poser._find("DEF-" + e[0])
		if b >= 0:
			sk.set_bone_pose_scale(b, Vector3.ONE * (1.0 + e[1]))
	if body.has_meta("sword"):
		(body.get_meta("sword") as Node3D).scale = Vector3.ONE * (1.0 + l.z) / (1.0 + l.y)
	if body.has_meta("wild"):
		_mouth(dt, body)


## A roar opens his face: "Wild" takes the place of "Face" and comes apart in three hard steps. Afterwards it closes the same way.
static func _mouth(dt: float, body: Body) -> void:
	var roars := (body.now.get("two_r", Vector3.ZERO) as Vector3).y > 0.5
	var open := move_toward(body.get_meta("mouth", 0.0), 1.0 if roars else 0.0, dt * 4.0)
	body.set_meta("mouth", open)
	var wild: MeshInstance3D = body.get_meta("wild")
	wild.visible = open > 0.0
	if wild.visible:
		wild.set_blend_shape_value(0, ceilf(open * 3.0) / 3.0)
	if body.has_meta("face") and not (body.has_meta("ink") and body.get_meta("ink").is_static()):
		(body.get_meta("face") as Node3D).visible = not wild.visible


static func _way(v: Variant) -> Vector3:
	var a := deg_to_rad(v[0])
	var o := deg_to_rad(v[1])
	return Vector3(sin(o), cos(o) * sin(a), cos(o) * cos(a))


static func _joints(f: Dictionary) -> Dictionary:
	var big := func(what: String) -> float: return f.get("big", {}).get(what, 1.0) - 1.0
	var out := {"fist_l": Vector3(f.get("fist_l", 0.8), big.call("arm_l"), big.call("blade")), "fist_r": Vector3(f.get("fist_r", 0.2), big.call("arm_r"), big.call("head")),
		"two_r": Vector3(f.get("two_r", 0.0), 1.0 if f.get("wild", false) else 0.0, 0), "two_l": Vector3(0, big.call("leg_l"), big.call("leg_r"))}
	var hips := Basis.IDENTITY
	var trunk := Basis.IDENTITY
	for j: String in ["hips", "spine", "chest", "head"]:
		var v := Vector3(f[j][0], f[j][1], f[j][2])
		out[j] = v
		if j == "hips":
			hips = Poser.turn(j, v)
			trunk = hips
		elif j != "head":
			trunk = trunk * Poser.turn(j, v)
	for s: String in ["l", "r"]:
		var side := 1.0 if s == "l" else -1.0
		# Arms: swung forward, spread, then turned about themselves until the elbow bends the right way.
		var u := trunk.inverse() * _way(f["arm_" + s])
		var w := trunk.inverse() * _way(f["fore_" + s])
		var arm := Vector3(rad_to_deg(atan2(u.z, -u.y)), rad_to_deg(asin(clampf(u.x * side, -1.0, 1.0))), 0.0)
		var bend := rad_to_deg(u.angle_to(w))
		var flat := Poser.turn("arm_" + s, arm).inverse() * w
		if bend > 0.5:
			arm.z = rad_to_deg(atan2(-flat.y, flat.z))
		out["arm_" + s] = arm
		out["fore_" + s] = Vector3(bend, 0, 0)
		out["hand_" + s] = Vector3.ZERO
		if f.has("palm_" + s):
			var p: Array = f["palm_" + s]
			var face := _way([p[0], p[1]])
			var tips := _way([p[2], p[3]])
			tips = (tips - face * tips.dot(face)).normalized()
			var open := Basis(tips * side, -face, (tips * side).cross(-face))
			var e := ((trunk * Poser.turn("arm_" + s, arm) * Poser.turn("fore_" + s, out["fore_" + s])).inverse() * open).get_euler(EULER_ORDER_XZY)
			out["hand_" + s] = Vector3(-side * rad_to_deg(e.z), rad_to_deg(e.x), side * rad_to_deg(e.y))
		if s == "l" and f.has("blade"):
			var up := (trunk * Poser.turn("arm_l", arm) * Poser.turn("fore_l", out.fore_l)).inverse()
			var ahead := up * _way(f.blade)
			var eye := up * (Vector3.BACK if f.has("front") else Vector3.RIGHT)
			var best := INF
			for flip: float in [1.0, -1.0]: # The flat of the blade towards whoever looks, whichever way the wrist turns less.
				var y := (eye - ahead * eye.dot(ahead)).normalized() * flip
				var held := Basis(y.cross(ahead), y, ahead)
				if held.get_rotation_quaternion().get_angle() < best:
					best = held.get_rotation_quaternion().get_angle()
					var e := held.get_euler(EULER_ORDER_XZY)
					out.hand_l = Vector3(-rad_to_deg(e.z), rad_to_deg(e.x), rad_to_deg(e.y))
		# Legs: the same, and the knee bends back.
		u = hips.inverse() * _way(f["leg_" + s])
		w = hips.inverse() * _way(f["shin_" + s])
		var leg := Vector3(rad_to_deg(atan2(u.z, -u.y)), rad_to_deg(asin(clampf(u.x * side, -1.0, 1.0))), 0.0)
		bend = rad_to_deg(u.angle_to(w))
		flat = Poser.turn("leg_" + s, leg).inverse() * w
		if bend > 0.5:
			leg.z = rad_to_deg(atan2(-flat.x, -flat.z)) * side
		out["leg_" + s] = leg
		out["shin_" + s] = Vector3(bend, 0, 0)
		out["foot_" + s] = Vector3(35, 0, 0)
	return out
