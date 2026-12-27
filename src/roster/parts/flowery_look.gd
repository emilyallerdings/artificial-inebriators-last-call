extends Node
## What moves on Flowery besides his bones: his coat, which hand he shows and which face he makes. It changes together with his
## poses, so it has the same low frame rate. Only for show.
## Hands follow the pose: fist_* above 0.6 a fist, two_* 1 a V sign, two_* 0.5 a pointing finger, otherwise open.

var body: Body

var _parts := {} ## name -> MeshInstance3D
var _bones := {} ## name -> [bone, side, its rest turn, its parent's rest turn]
var _was := Vector3.INF
var _back := 0.0 ## Degrees the coat stands off his back, and how fast that changes.
var _back_v := 0.0
var _time := randf() * 9.0


static func on(b: Body) -> Node:
	var n: Node = new()
	n.name = "Look"
	n.body = b
	if b.poser:
		for m: MeshInstance3D in b.poser.sk.find_children("*", "MeshInstance3D", true, false):
			n._parts[str(m.name)] = m
		var sk := b.poser.sk
		for id: String in ["coat", "coat_sleeve.L", "coat_sleeve.R", "coat_cuff.L", "coat_cuff.R"]:
			var i := b.poser._find(id)
			if i >= 0:
				n._bones[id] = [i, -1.0 if id.ends_with("R") else 1.0, sk.get_bone_rest(i).basis.orthonormalized(), sk.get_bone_global_rest(sk.get_bone_parent(i)).basis.orthonormalized()]
	b.add_child(n)
	b.posed.connect(n._step)
	n._step(0.0)
	return n


func _step(dt: float) -> void:
	for side: String in ["l", "r"]:
		var two: float = (body.now.get("two_" + side, Vector3.ZERO) as Vector3).x
		var hand := "open"
		if two > 0.75:
			hand = "peace"
		elif two > 0.25:
			hand = "point"
		elif (body.now.get("fist_" + side, Vector3.ZERO) as Vector3).x > 0.6:
			hand = "fist"
		for kind: String in ["open", "fist", "peace", "point"]:
			_see("hand_%s_%s" % [kind, side.to_upper()], kind == hand)
	var busy := body.clip != null # His mouth opens when he does something. His eyes never do (owner's wish).
	_see("eyes_open", false)
	_see("eyes_happy", true)
	_see("mouth_open", busy)
	_see("mouth_smile", not busy)
	_coat(dt)


func _see(part: String, on_: bool) -> void:
	if _parts.has(part):
		_parts[part].visible = on_


func _coat(dt: float) -> void:
	_time += dt
	var want := 3.0 + sin(_time * 2.1) * 3.0
	if dt > 0.0 and body.is_inside_tree():
		var at := body.global_position
		if _was != Vector3.INF and at.distance_to(_was) < 6.0:
			var v := (at - _was) / dt * body.global_basis.orthonormalized()
			want += clampf(-v.z * 3.4, -6.0, 58.0) + clampf(-v.y * 3.5, -12.0, 50.0) + sin(_time * 23.0) * clampf(v.length() * 0.6, 0.0, 9.0)
		_was = at
	var left := minf(dt, 0.25)
	while left > 0.0: # In small steps, or a spring this stiff runs away.
		var d := minf(left, 0.016)
		_back_v += ((want - _back) * 130.0 - _back_v * 13.0) * d
		_back = clampf(_back + _back_v * d, -8.0, 95.0)
		left -= d
	_turn("coat", Vector3(_back, 0, 0))
	for s: String in ["L", "R"]: # The empty sleeves come after it.
		_turn("coat_sleeve." + s, Vector3(_back * 0.25 + sin(_time * 7.0 + (0.0 if s == "L" else 1.7)) * _back * 0.12, 0, _back * 0.22))
		_turn("coat_cuff." + s, Vector3(_back * 0.3, 0, _back * 0.12))


## Turns a bone of the coat in the model's axes: x lifts it off his back, z away from the middle.
func _turn(id: String, degrees: Vector3) -> void:
	if not _bones.has(id):
		return
	var b: Array = _bones[id]
	var t := Basis(Vector3.BACK, deg_to_rad(degrees.z) * b[1]) * Basis(Vector3.RIGHT, deg_to_rad(degrees.x))
	body.poser.sk.set_bone_pose_rotation(b[0], ((b[3] as Basis).inverse() * t * b[3] * b[2]).get_rotation_quaternion())


## Leaves a see-through copy of him behind, in the pose he is in.
func ghost(fx: Node3D, color: Color, secs := 0.3) -> void:
	if body.model == null or not body.is_inside_tree():
		return
	var g := body.model.duplicate(0) as Node3D
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(color, 0.4)
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(g)
	g.global_transform = body.model.global_transform
	g.reset_physics_interpolation()
	var t := g.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, secs)
	t.tween_callback(g.queue_free)
