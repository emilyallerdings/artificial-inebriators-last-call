extends RefCounted
## Star Platinum's own finger or arm, stretched to a point in the world: the bone at the end of it is moved there, and the skin between
## follows. Work out the target with to(), let go with home(). Only looks.

const Self := preload("res://src/roster/parts/star_reach.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")

## What each kind moves: [bones that stay but point there, the bone that goes there, how thick, how thick the end is]
const KINDS := {
	"finger": [["DEF-f_index.01.R", "DEF-f_index.02.R"], "DEF-f_index.03.R", 3.0, 3.6],
	"arm": [["DEF-forearm.R"], "DEF-hand.R", 1.15, 1.75],
}
const GLOW := {"finger": [0.1, 0.6], "arm": [0.15, 0.16]}

var kind := ""
var stand: Body
var target := Vector3.ZERO
var out := 0.0 ## 0: not stretched at all, 1: all the way to the target.
var swell := 0.0 ## Makes the right fist bigger for a blow, 1: nearly twice as big. -1 to 0 does the same with the left one.
var gone := false ## No right hand: it is at the end of a vine (star_vine.gd).
var tip := Vector3.ZERO ## Where the end of it is now, in the world.
var _glow: MeshInstance3D
var _moved := {}
var _color: Color


static func grow(stand_: Body, color: Color) -> RefCounted:
	var r := Self.new()
	r.stand = stand_
	r._color = color
	stand_.posed.connect(r._pose)
	for m: MeshInstance3D in Body._meshes(stand_.turner):
		m.extra_cull_margin = 18.0 # The finger leaves the box around him.
	return r


func to(kind_: String, at: Vector3, how_far: float) -> void:
	if kind != kind_:
		_rest()
	if kind == "" and kind_ == "finger":
		_margin(320.0) # The finger reaches across the whole map.
	kind = kind_
	target = at
	out = how_far


func _margin(far: float) -> void:
	for m: MeshInstance3D in Body._meshes(stand.turner):
		m.extra_cull_margin = far


## Where his forefinger begins, in the world.
func knuckle() -> Vector3:
	var sk := stand.poser.sk
	return sk.global_transform * sk.get_bone_global_pose(stand.poser._find("DEF-f_index.01.R")).origin


func home() -> void:
	if kind == "finger":
		_margin(18.0)
	gone = false
	kind = ""
	out = 0.0
	_rest()


## Everything back where the skeleton has it; the poser only ever turns bones.
func _rest() -> void:
	var sk := stand.poser.sk
	for b: int in _moved:
		sk.set_bone_pose_position(b, sk.get_bone_rest(b).origin)
		sk.set_bone_pose_scale(b, Vector3.ONE)
	if not _moved.is_empty():
		stand.poser._closed.clear()
	_moved.clear()
	if is_instance_valid(_glow):
		_glow.visible = false


func _pose(_dt: float) -> void:
	var sk := stand.poser.sk
	if kind == "":
		var b := stand.poser._find("DEF-hand.R" if swell >= 0.0 else "DEF-hand.L")
		if gone:
			sk.set_bone_pose_scale(b, Vector3.ONE * 0.3)
			_moved[b] = true
		elif absf(swell) > 0.01:
			sk.set_bone_pose_scale(b, Vector3.ONE * (1.0 + 0.85 * absf(swell)))
			_moved[b] = true
		elif not _moved.is_empty():
			_rest()
		return
	var k: Array = KINDS[kind]
	var end := stand.poser._find(k[1])
	var root := stand.poser._find(k[0][0])
	var from := sk.get_bone_global_pose(root).origin
	var goal := sk.global_transform.affine_inverse() * target
	var way := goal - from
	if way.length() < 0.05:
		return
	way = way.normalized()
	# In the T-pose this arm points along -X. Turned the short way from there, on top of how the hand is turned already.
	var flat := way.cross(Vector3.UP)
	flat = flat.normalized() if flat.length() > 0.05 else Vector3.RIGHT
	var turn := Basis(-way, flat.cross(-way), flat).orthonormalized() if kind == "arm" else Basis(-way, -flat, flat.cross(way)).orthonormalized()
	if turn.determinant() < 0.0:
		turn.z = -turn.z
	var last := from
	var chain: Array = k[0] + [k[1]]
	for i in chain.size():
		var b := stand.poser._find(chain[i])
		var rest := sk.get_bone_global_rest(b)
		var at := from
		if i > 0:
			var step := sk.get_bone_global_rest(stand.poser._find(chain[i - 1])).origin.distance_to(rest.origin)
			at = last + way * step
		if b == end:
			at = at.lerp(goal - way * (0.03 if kind == "finger" else 0.12), out)
		var fat: float = lerpf(1.0, k[3] if b == end else lerpf(1.0, k[2], float(i + 1) / (chain.size() - 1)), minf(out * 4.0, 1.0))
		var size := Basis.from_scale(Vector3(fat if b == end else 1.0, fat, fat))
		sk.set_bone_global_pose(b, Transform3D(turn * size * rest.basis.orthonormalized(), at))
		_moved[b] = true
		last = at
	tip = sk.global_transform * last
	_shine(sk.global_transform * from)


## A thin light along it, so that it can be seen from the side.
func _shine(from: Vector3) -> void:
	if not is_instance_valid(_glow):
		_glow = MeshInstance3D.new()
		_glow.mesh = Kit2.tube(1.0, 0.75, 1.0, 14)
		_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_glow.material_override = Kit2.bubble(_color, 1.0, 0.1)
		_glow.top_level = true
		stand.add_child(_glow)
	_glow.visible = from.distance_to(tip) > 0.4
	if _glow.visible:
		(_glow.material_override as ShaderMaterial).set_shader_parameter("strength", GLOW[kind][1])
		Kit2.span(_glow, from, tip)
		_glow.global_basis = _glow.global_basis.scaled_local(Vector3(GLOW[kind][0], 1, GLOW[kind][0]))
