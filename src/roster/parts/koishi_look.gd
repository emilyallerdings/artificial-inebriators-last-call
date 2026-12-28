extends SkeletonModifier3D
## What moves on Koishi besides her limbs. The cords of her third eye are ropes held at both ends: two from the eye round to her
## back, one from her back to the heart on each ankle. They float more than they hang: always drawn a little to the shape they were
## made in, left behind when she runs, swinging when she turns. The eye itself hovers before her chest. Her hair, skirt, sleeves and
## bows are chains for Godot's own spring bones. Only for show: every machine swings its own. (Bones: tools/import/fit_koishi.py)
##   KoishiLook.on(f, body)     in dress(); f may be null, in the menus

const Hat := preload("res://src/roster/parts/koishi_hat.gd")
const ALONG := 0.8 ## How much of her own way everything goes along with at once. The rest is what it trails behind.
const SKIRT_ALONG := 0.98 ## Her skirt stays down.
const FALL := 1.6
const HOME := 34.0 ## How hard a cord goes back to its shape.
const CALM := 5.0
const EYE_HOME := 120.0
const EYE_CALM := 13.0
const EYE_FAR := 0.09 ## Metres at most from its place.
## Of a chain, by the start of its name: stiffness, drag, gravity, radius, what it lies on.
const CHAINS := {
	"hair_": [1.0, 0.4, 0.3, 0.02, ["trunk", "neck"]],
	"skirt_": [4.0, 0.65, 0.6, 0.02, []], # Never caught on a leg: _lift() takes it along with them.
	"sleeve_": [0.9, 0.4, 0.5, 0.01, []],
	"bow_": [1.6, 0.4, 0.15, 0.01, []],
}
## name -> [bone, where on it (its Y goes along the limb), length, radius]
const SOLID := {
	"trunk": ["DEF-spine.003", 0.03, 0.24, 0.085], "neck": ["DEF-neck", 0.0, 0.1, 0.04],
}

## How much of a leg's swing each panel of the skirt goes along with (0 in front, then round by her left): forward, back.
const PANELS := {"L": [[0.85, 1.2, 0.6, 0.0, 0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.3, 0.8, 0.6, 0.0, 0.0, 0.0]], "R": [[0.85, 0.0, 0.0, 0.0, 0.0, 0.0, 0.6, 1.2], [0.0, 0.0, 0.0, 0.0, 0.6, 0.8, 0.3, 0.0]]}
const FREE := 0.15 ## Radians a leg may swing under the skirt without touching it.

var f: Fighter
var body: Body

var _cords: Array = [] ## Each: {bones, first, last (what holds the ends), rest (in the model), a, b (rest seen from the ends), long, at, speed}
var _eye := -1
var _chest := -1
var _eye_at := Vector3.ZERO ## From its place, in the world.
var _eye_speed := Vector3.ZERO
var _was := Vector3.INF
var _time := randf() * 20.0
var _springs: SpringBoneSimulator3D
var _frames: Array[Node3D] = [] ## What the springs take for standing still: the skirt has its own.
var _facing := Basis.IDENTITY
var _held := false


static func on(f_: Fighter, body_: Body) -> void:
	if body_.poser == null or body_.poser._find("third_eye") < 0:
		return
	var l: SkeletonModifier3D = new()
	l.f = f_
	l.body = body_
	l.name = "Look"
	var sk := body_.poser.sk
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS # In step with the fighter.
	l._ropes()
	l._chains(sk)
	sk.add_child(l)
	var h: SkeletonModifier3D = Hat.new()
	h.start(body_.poser, sk)
	sk.add_child(h) # After the springs, to put right what they did.
	sk.move_child(l, l._springs.get_index()) # Before the springs, which start from what it does to the skirt.


func _ropes() -> void:
	var sk := body.poser.sk
	_eye = body.poser._find("third_eye")
	_chest = sk.get_bone_parent(_eye)
	for c: Array in [["eye_L", "third_eye", "DEF-spine.002"], ["eye_R", "third_eye", "DEF-spine.002"], ["leg_L", "DEF-hips", "DEF-shin.L"], ["leg_R", "DEF-hips", "DEF-shin.R"]]:
		var o := {"bones": PackedInt32Array(), "rest": PackedVector3Array(), "long": PackedFloat32Array(), "a": PackedVector3Array(), "b": PackedVector3Array(), "turn": PackedVector3Array()}
		o.first = body.poser._find(c[1])
		o.last = body.poser._find(c[2])
		if c[1] == "third_eye": # From the middle of the eye.
			o.bones.append(-1)
			o.rest.append(sk.get_bone_global_rest(_eye).origin)
		while true:
			var b := body.poser._find("cord_%s.%d" % [c[0], o.bones.size() + (0 if c[1] == "third_eye" else 1)])
			if b < 0:
				break
			o.bones.append(b)
			o.rest.append(sk.get_bone_global_rest(b).origin)
		var n: int = o.rest.size()
		for i in n:
			o.a.append(sk.get_bone_global_rest(o.first).affine_inverse() * o.rest[i])
			o.b.append(sk.get_bone_global_rest(o.last).affine_inverse() * o.rest[i])
			o.turn.append((o.rest[mini(i + 1, n - 1)] - o.rest[maxi(i - 1, 0)]).normalized())
			if i > 0:
				o.long.append(o.rest[i].distance_to(o.rest[i - 1]))
		o.at = o.rest.duplicate()
		o.speed = PackedVector3Array()
		o.speed.resize(n)
		_cords.append(o)


func _chains(sk: Skeleton3D) -> void:
	for id: String in ["Frame", "FrameSkirt"]:
		var n := Node3D.new()
		n.name = id
		n.top_level = true
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		sk.add_child(n)
		_frames.append(n)
	_springs = SpringBoneSimulator3D.new()
	_springs.name = "Springs"
	sk.add_child(_springs)
	for id: String in SOLID:
		var s: Array = SOLID[id]
		var solid := SpringBoneCollisionCapsule3D.new()
		solid.name = id.replace(".", "_")
		_springs.add_child(solid)
		solid.bone = body.poser._find(s[0])
		solid.position_offset = Vector3(0, s[1], 0)
		solid.radius = s[3]
		solid.height = s[2]
	var k := 0
	for b in sk.get_bone_count():
		var id := sk.get_bone_name(b)
		var kind := ""
		for start: String in CHAINS:
			if id.begins_with(start) and (id.ends_with(".1") or id.ends_with("_1") and sk.get_bone_name(sk.get_bone_parent(b)).begins_with("DEF")):
				kind = start
		if kind == "":
			continue
		var end := b
		while not sk.get_bone_children(end).is_empty():
			end = sk.get_bone_children(end)[0]
		var how: Array = CHAINS[kind]
		_springs.setting_count = k + 1
		_springs.set_root_bone(k, b)
		_springs.set_end_bone(k, end)
		_springs.set_extend_end_bone(k, true)
		_springs.set_end_bone_direction(k, SkeletonModifier3D.BONE_DIRECTION_FROM_PARENT)
		_springs.set_end_bone_length(k, sk.get_bone_rest(end).origin.length())
		_springs.set_center_from(k, SpringBoneSimulator3D.CENTER_FROM_NODE)
		_springs.set_center_node(k, NodePath("../FrameSkirt" if kind == "skirt_" else "../Frame"))
		_springs.set_radius(k, how[3])
		_springs.set_enable_all_child_collisions(k, false)
		_springs.set_collision_count(k, how[4].size())
		for i in how[4].size():
			_springs.set_collision_path(k, i, NodePath(str(how[4][i]).replace(".", "_")))
		_springs.set_meta("kind_%d" % k, kind)
		k += 1
	_hold(false)


## Time stands still for her: nothing swings.
func _hold(still: bool) -> void:
	_held = still
	for k in _springs.setting_count:
		var how: Array = CHAINS[_springs.get_meta("kind_%d" % k)]
		_springs.set_stiffness(k, 0.0 if still else how[0])
		_springs.set_drag(k, 1.0 if still else how[1])
		_springs.set_gravity(k, 0.0 if still else how[2])


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not sk.is_inside_tree():
		return
	var world := sk.global_transform
	var size := world.basis.get_scale().y
	var fresh := _was == Vector3.INF or _was.distance_to(world.origin) > 2.5 # Put somewhere else: nothing flies after her.
	var moved := Vector3.ZERO if fresh else world.origin - _was
	var still := dt <= 0.0 or is_instance_valid(f) and f.flag("stopped")
	_was = world.origin
	_frames[0].global_transform = Transform3D(Basis.IDENTITY, world.origin * ALONG)
	var facing := world.basis.orthonormalized()
	if not fresh: # It turns with her, about herself.
		var turned := facing * _facing.inverse()
		var skirt := _frames[1].global_transform
		var from := world.origin - moved
		_frames[1].global_transform = Transform3D((turned * skirt.basis).orthonormalized(), turned * (skirt.origin - from) + from + moved * SKIRT_ALONG)
	_facing = facing
	if fresh:
		_springs.reset.call_deferred()
	if still != _held:
		_hold(still)
	_time += dt
	_lift(sk)
	var h := minf(dt, 0.034)
	# The eye.
	var chest := world * sk.get_bone_global_pose(_chest)
	if fresh:
		_eye_at = Vector3.ZERO
		_eye_speed = Vector3.ZERO
	elif not still:
		_eye_at -= moved * (1.0 - ALONG)
		_eye_speed += (Vector3.UP * sin(_time * 1.9) * 0.9 * size - _eye_at * EYE_HOME - _eye_speed * EYE_CALM) * h
		_eye_at = (_eye_at + _eye_speed * h).limit_length(EYE_FAR * size)
	var eye_pose := sk.get_bone_rest(_eye)
	eye_pose.origin += chest.affine_inverse().basis * _eye_at
	sk.set_bone_pose_position(_eye, eye_pose.origin)
	var eye := chest * eye_pose
	# The cords.
	var floor_y := world.origin.y + 0.02 * size
	for k in _cords.size():
		var c: Dictionary = _cords[k]
		var rest: PackedVector3Array = c.rest
		var a: PackedVector3Array = c.a
		var b: PackedVector3Array = c.b
		var at: PackedVector3Array = c.at
		var speed: PackedVector3Array = c.speed
		var long: PackedFloat32Array = c.long
		var n := rest.size()
		var one := eye if c.first == _eye else world * sk.get_bone_global_pose(c.first)
		var two := world * sk.get_bone_global_pose(c.last)
		if still and not fresh:
			for i in n:
				at[i] += moved
		else:
			var old := at.duplicate()
			var homes := at.duplicate()
			for i in n:
				var home := (one * a[i]).lerp(two * b[i], i / (n - 1.0))
				homes[i] = home
				if fresh or i == 0 or i == n - 1:
					at[i] = home
					speed[i] = Vector3.ZERO
					continue
				old[i] += moved * ALONG
				var breeze := Vector3(sin(_time * 1.3 + i * 0.55 + k * 1.7), sin(_time * 1.9 + i * 0.4 + k), cos(_time * 1.1 + i * 0.5 + k * 2.3)) * 1.1
				speed[i] += ((home - old[i]) * HOME + (Vector3.DOWN * FALL + breeze) * size - speed[i] * CALM) * h
				at[i] = old[i] + speed[i] * h
			if not fresh:
				for turn in 4: # Neighbours share every correction; the ends give nothing.
					for i in range(1, n):
						var d := at[i] - at[i - 1]
						var far := d.length()
						var want := clampf(far, long[i - 1] * size * 0.6, long[i - 1] * size) # Slack may bunch up a little, or it would kink.
						var off := d * (1.0 - want / maxf(far, 0.0001))
						if i == 1:
							at[i] -= off
						elif i == n - 1:
							at[i - 1] += off
						else:
							at[i] -= off * 0.5
							at[i - 1] += off * 0.5
				for i in range(1, n - 1):
					var bend := homes[i] - (homes[i - 1] + homes[i + 1]) * 0.5
					at[i] = at[i].lerp((at[i - 1] + at[i + 1]) * 0.5 + bend, 0.3) # A tube: it bends the way it was made, without sharp corners.
					at[i].y = maxf(at[i].y, floor_y)
					speed[i] = ((at[i] - old[i]) / h).limit_length(9.0 * size)
		c.at = at
		c.speed = speed
		var bones: PackedInt32Array = c.bones
		var ways: PackedVector3Array = c.turn
		var parent := sk.get_bone_parent(bones[1])
		var above := world * sk.get_bone_global_pose(parent)
		var back := above.affine_inverse()
		var made := sk.get_bone_global_rest(parent).basis.orthonormalized().inverse()
		for i in n:
			if bones[i] < 0:
				continue
			var was := made * ways[i] # Both seen from the bone above.
			var now := (back.basis * (at[mini(i + 1, n - 1)] - at[maxi(i - 1, 0)])).normalized()
			var turn := Quaternion(was, now) if was.dot(now) > -0.999 and now.is_normalized() else Quaternion.IDENTITY
			sk.set_bone_pose_position(bones[i], back * at[i])
			sk.set_bone_pose_rotation(bones[i], turn * made.get_rotation_quaternion())


## The skirt goes along with her knees, before anything swings.
func _lift(sk: Skeleton3D) -> void:
	var hips := body.poser._find("DEF-hips")
	var g := sk.get_bone_global_rest(hips).basis.orthonormalized()
	var panels := PackedFloat32Array()
	panels.resize(8)
	for side: String in PANELS:
		var leg := body.poser._find("DEF-thigh." + side)
		var way := g * (sk.get_bone_pose_rotation(leg) * sk.get_bone_rest(leg).basis.get_rotation_quaternion().inverse() * (g.inverse() * Vector3.DOWN))
		var swing := atan2(way.z, maxf(-way.y, 0.0)) # Forward is more than 0.
		var much := maxf(absf(swing) - FREE, 0.0) * signf(swing)
		for k in 8:
			var part: float = much * PANELS[side][0 if swing > 0.0 else 1][k]
			if absf(part) > absf(panels[k]):
				panels[k] = part
	for k in 8:
		var b := body.poser._find("skirt_%d.1" % k)
		sk.set_bone_pose_rotation(b, (g.inverse() * Basis(Vector3.RIGHT, -panels[k]) * g * sk.get_bone_rest(b).basis.orthonormalized()).get_rotation_quaternion())
