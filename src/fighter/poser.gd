class_name Poser
extends RefCounted
## Puts a skeleton into poses written in plain angles (see Clip). Works on any body with the shared bone names in a T-pose.

const JOINTS: Array[String] = [
	"hips_at", "hips", "spine", "chest", "neck", "head", "arm_l", "arm_r", "fore_l", "fore_r", "hand_l", "hand_r",
	"leg_l", "leg_r", "shin_l", "shin_r", "foot_l", "foot_r", "fist_l", "fist_r", "two_l", "two_r", "jaw",
]
const LOWER := {"hips_at": 1, "hips": 1, "leg_l": 1, "leg_r": 1, "shin_l": 1, "shin_r": 1, "foot_l": 1, "foot_r": 1}
const BONES := {
	"hips": ["DEF-hips"], "spine": ["DEF-spine.001", "DEF-spine.002"], "chest": ["DEF-spine.003"], "neck": ["DEF-neck"],
	"head": ["DEF-head"], "jaw": ["DEF-jaw"], "arm_l": ["DEF-upper_arm.L"], "arm_r": ["DEF-upper_arm.R"], "fore_l": ["DEF-forearm.L"],
	"fore_r": ["DEF-forearm.R"], "hand_l": ["DEF-hand.L"], "hand_r": ["DEF-hand.R"], "leg_l": ["DEF-thigh.L"],
	"leg_r": ["DEF-thigh.R"], "shin_l": ["DEF-shin.L"], "shin_r": ["DEF-shin.R"], "foot_l": ["DEF-foot.L"], "foot_r": ["DEF-foot.R"],
}
## Which way each joint turns, see turn(). The others: 0.
const TURNS := {"arm_l": 1, "arm_r": 2, "fore_l": 3, "fore_r": 4, "hand_l": 5, "hand_r": 6, "leg_l": 7, "leg_r": 8, "shin_l": 9, "shin_r": 9, "foot_l": 9, "foot_r": 9}

var sk: Skeleton3D
var _bones := {} ## joint -> [[bone, parent rest basis inverse, parent rest basis, rest, those two together]]
var _fingers := {"fist_l": [], "fist_r": []}
var _closed := {} ## How far each hand was closed last time: fingers only move when that changes.
var _hips_rest := Vector3.ZERO
var _hips_to_model := Basis.IDENTITY
var _hips := -1
var scale := 1.0


func _init(skeleton: Skeleton3D) -> void:
	sk = skeleton
	for j: String in BONES:
		var list := []
		for n: String in BONES[j]:
			var b := _find(n)
			if b >= 0:
				var parent := sk.get_bone_parent(b)
				var g := sk.get_bone_global_rest(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
				var rest := sk.get_bone_rest(b).basis.orthonormalized()
				list.append([b, g.inverse(), g, rest, g * rest])
		_bones[j] = list
	_hips = _find("DEF-hips")
	if _hips >= 0:
		_hips_rest = sk.get_bone_rest(_hips).origin
		var p := sk.get_bone_parent(_hips)
		_hips_to_model = (sk.get_bone_global_rest(p).basis if p >= 0 else Basis.IDENTITY).inverse()
	for side: String in ["l", "r"]:
		for f: String in ["f_index", "f_middle", "f_ring", "f_pinky", "thumb"]:
			for i in range(1, 4):
				var b := _find("DEF-%s.0%d.%s" % [f, i, side.to_upper()])
				if b >= 0:
					var g := sk.get_bone_global_rest(sk.get_bone_parent(b)).basis.orthonormalized()
					_fingers["fist_" + side].append([b, g.inverse(), g, sk.get_bone_rest(b).basis.orthonormalized(), f == "thumb", f in ["f_index", "f_middle"]])


func _find(n: String) -> int:
	var b := sk.find_bone(n)
	return b if b >= 0 else sk.find_bone(n.replace(".", "_"))


## Joint angles to a turn in model axes (the model faces +Z, left is +X).
static func turn(j: String, v: Vector3) -> Basis:
	var r := v * (PI / 180.0)
	match TURNS.get(j, 0): # One call for three turns wherever Godot has their order: every fighter does this for every joint, every tick.
		1: return Basis(Vector3.RIGHT, -r.x) * Basis(Vector3.BACK, r.y - PI * 0.5) * Basis(Vector3.RIGHT, r.z)
		2: return Basis(Vector3.RIGHT, -r.x) * Basis(Vector3.BACK, PI * 0.5 - r.y) * Basis(Vector3.RIGHT, r.z)
		3: return Basis.from_euler(Vector3(r.y, -r.x, r.z), EULER_ORDER_XYZ)
		4: return Basis.from_euler(Vector3(r.y, r.x, -r.z), EULER_ORDER_XYZ)
		5: return Basis.from_euler(Vector3(r.y, r.z, -r.x), EULER_ORDER_XZY)
		6: return Basis.from_euler(Vector3(r.y, -r.z, r.x), EULER_ORDER_XZY)
		7: return Basis.from_euler(Vector3(-r.x, r.z, r.y), EULER_ORDER_XZY)
		8: return Basis.from_euler(Vector3(-r.x, -r.z, -r.y), EULER_ORDER_XZY)
		9: return Basis.from_euler(Vector3(r.x, 0.0, r.z), EULER_ORDER_XZY)
	return Basis.from_euler(r)


func apply(pose: Dictionary) -> void:
	for j: String in _bones:
		var list: Array = _bones[j]
		if list.is_empty():
			continue
		var v: Vector3 = pose.get(j, Vector3.ZERO)
		var t := turn(j, v / list.size())
		for e: Array in list:
			sk.set_bone_pose_rotation(e[0], (e[1] * t * e[4]).get_rotation_quaternion())
	if _hips >= 0:
		sk.set_bone_pose_position(_hips, _hips_rest + _hips_to_model * (pose.get("hips_at", Vector3.ZERO) * scale))
	for side: String in _fingers:
		var close: float = pose.get(side, Vector3(0.35, 0, 0)).x
		var two: float = pose.get("two" + side.right(2), Vector3.ZERO).x
		if absf(close - float(_closed.get(side, -9.0))) + absf(two - float(_closed.get("two" + side, 0.0))) < 0.004:
			continue
		_closed[side] = close
		_closed["two" + side] = two
		var s := 1.0 if side == "fist_l" else -1.0
		for e: Array in _fingers[side]:
			var t := Basis(Vector3.BACK, -s * deg_to_rad(82.0) * close * (1.0 - two if e[5] else 1.0))
			if e[4]:
				t = Basis(Vector3.UP, s * deg_to_rad(28.0) * close) * Basis(Vector3.BACK, -s * deg_to_rad(20.0) * close)
			sk.set_bone_pose_rotation(e[0], (e[1] * t * e[2] * e[3]).get_rotation_quaternion())
