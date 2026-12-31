extends SkeletonModifier3D
## Long hair that hangs, trails behind and swings: strands of points that fall, are held at their length, pulled back a little to
## the shape they were made in, and kept out of the body. Only for show: every machine swings its own.
## Also a cape, on another bone than the head.
##   Hair.grow(f, body, ["DEF-hair_La", ...], the bone it grows from, more of [bone, bone, radius] it lies on)     bones "<strand>.1", "<strand>.2"... from the root down, each a child of the one before

const FALL := 11.0
const DRAG := 0.95 ## Of the air: how far it trails.
const CALM := 4.5 ## How soon it stops swinging.
const HOLD := [60.0, 6.0] ## How hard it goes back to its shape, at the root and at the tip.
const THICK := 0.045

var f: Fighter
var body: Body
var hold: Array = HOLD ## A cape of stiff cloth holds its shape harder than hair...
var sag := 0.55 ## ...and hangs down less, 0 to 1.
var most := PI ## No part of it ever points further away from its shape than this, however wildly they turn.
var strands: Array = [] ## Each: {bones, rest (points seen from the head), long, at, speed}

var _head := -1 ## The bone it grows from.
var _shapes: Array = [] ## What it lies on: [bone, bone or -1, radius]
var _time := randf() * 20.0
var _was := Vector3.INF
var _pull := Vector3.ZERO ## How fast her head goes, smoothed.


static func grow(f_: Fighter, body_: Body, names: Array, from := "DEF-head", solid := []) -> SkeletonModifier3D:
	var h: SkeletonModifier3D = new()
	h.f = f_
	h.body = body_
	var sk := body_.poser.sk
	h._head = body_.poser._find(from)
	var to_head := sk.get_bone_global_rest(h._head).affine_inverse()
	for n: String in names:
		var bones := []
		var rest := PackedVector3Array()
		while true:
			var b := body_.poser._find("%s.%d" % [n, bones.size() + 1])
			if b < 0:
				break
			bones.append(b)
			rest.append(to_head * sk.get_bone_global_rest(b).origin)
		if bones.size() < 2:
			continue
		rest.append(rest[-1] * 2.0 - rest[-2]) # The tip.
		var at := rest.duplicate()
		var speed := PackedVector3Array()
		speed.resize(rest.size())
		h.strands.append({"bones": bones, "rest": rest, "at": at, "speed": speed})
	for s: Array in [["DEF-hips", "DEF-neck", 0.115], ["DEF-head", "", 0.1], ["DEF-thigh.L", "DEF-shin.L", 0.08], ["DEF-thigh.R", "DEF-shin.R", 0.08], ["DEF-shin.L", "DEF-foot.L", 0.06], ["DEF-shin.R", "DEF-foot.R", 0.06]] + solid:
		h._shapes.append([body_.poser._find(s[0]), body_.poser._find(s[1]) if s[1] != "" else -1, s[2]])
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS # In step with the fighter: her head moves evenly.
	sk.add_child(h)
	return h


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or strands.is_empty():
		return
	var world := sk.global_transform
	var head := world * sk.get_bone_global_pose(_head)
	var size := head.basis.get_scale().y
	var fresh := _was == Vector3.INF or _was.distance_to(head.origin) > 2.5 # Put somewhere else: hair doesn't fly after her.
	var moved := Vector3.ZERO if fresh else head.origin - _was
	var still := dt <= 0.0 or (is_instance_valid(f) and f.flag("stopped"))
	_was = head.origin
	_time += dt
	if fresh:
		_pull = Vector3.ZERO
	elif dt > 0.0:
		_pull = _pull.lerp((moved / dt).limit_length(20.0), 1.0 - exp(-dt * 14.0))
	var solid := []
	for s: Array in _shapes:
		var a := world * sk.get_bone_global_pose(s[0]).origin
		var b: Vector3 = world * sk.get_bone_global_pose(s[1]).origin if s[1] >= 0 else a + head.basis.y.normalized() * 0.07 * size
		var wide: float = (s[2] + THICK) * size
		solid.append([a, b, wide, (a + b) * 0.5, pow(a.distance_to(b) * 0.5 + wide, 2.0)])
	var steps := clampi(ceili(dt * 120.0), 1, 6)
	var h := minf(dt, 0.066) / steps
	var floor_y := world.origin.y + 0.03
	var back := world.affine_inverse()
	for k in strands.size():
		var st: Dictionary = strands[k]
		var at: PackedVector3Array = st.at
		var speed: PackedVector3Array = st.speed
		var rest: PackedVector3Array = st.rest
		var n := rest.size()
		if fresh:
			for i in n:
				at[i] = head * rest[i]
				speed[i] = Vector3.ZERO
		elif still:
			for i in n: # Nothing swings, but it stays on her head.
				at[i] += moved
		else:
			var from := at[0]
			var to := head * rest[0]
			var long := PackedFloat32Array()
			for i in range(1, n):
				long.append((head.basis * (rest[i] - rest[i - 1])).length())
			# The same for every step: how each point is pushed and where it wants to hang from the one above.
			var hang := PackedVector3Array()
			var wind := PackedVector3Array()
			var stiff := PackedFloat32Array()
			var calm := PackedFloat32Array()
			for i in range(1, n):
				var x := i / float(n - 1)
				# Down the strand it forgets which way her head leans, and only hangs.
				hang.append((head.basis * (rest[i] - rest[i - 1])).normalized().lerp(Vector3.DOWN, sag * x).normalized() * long[i - 1])
				wind.append(Vector3.DOWN * FALL + Vector3(sin(_time * 1.7 + i * 0.7 + k * 1.3), 0.0, cos(_time * 1.3 + i * 0.6 + k * 2.1)) * 0.5 * x)
				stiff.append(lerpf(hold[0], hold[1], x))
				calm.append(CALM * (1.0 - 0.6 * x))
			for step in steps:
				var old := at.duplicate()
				at[0] = from.lerp(to, (step + 1.0) / steps)
				for i in range(1, n):
					var v := speed[i]
					var push := wind[i - 1] + (old[i - 1] + hang[i - 1] - old[i]) * stiff[i - 1] - v * DRAG - (v - _pull) * calm[i - 1]
					at[i] = old[i] + (v + push * h) * h
				for turn in 6: # Neighbours share every correction, or the strand would whip itself up.
					var above := at[0]
					for i in range(1, n):
						var here := at[i]
						var d := here - above
						var off := d * (1.0 - long[i - 1] / maxf(d.length(), 0.001))
						if i == 1:
							above = here - off
						else:
							off *= 0.5
							at[i - 1] = above + off
							above = here - off
					at[n - 1] = above
				for i in range(1, n):
					var p := at[i]
					for s: Array in solid:
						if p.distance_squared_to(s[3]) > s[4]: # Nowhere near it.
							continue
						var near := Geometry3D.get_closest_point_to_segment(p, s[0], s[1])
						var d := p - near
						if d.length() < s[2]:
							p = near + (d.normalized() if d.length() > 0.001 else -head.basis.z.normalized()) * s[2]
					p.y = maxf(p.y, floor_y)
					at[i] = p
					speed[i] = ((p - old[i]) / h).limit_length(16.0)
				for i in range(1, n): # What is left of the stretch goes without a push.
					var points := (at[i] - at[i - 1]).normalized()
					if most < PI:
						var shape := (head.basis * (rest[i] - rest[i - 1])).normalized()
						var off := shape.angle_to(points)
						if off > most:
							points = shape.slerp(points, most / off).normalized()
					at[i] = at[i - 1] + points * long[i - 1]
		st.at = at
		st.speed = speed
		var bones: Array = st.bones
		if not st.has("own"):
			var up := sk.get_bone_global_rest(_head).basis.orthonormalized().inverse()
			st.own = bones.map(func(b: int) -> Basis: return up * sk.get_bone_global_rest(b).basis.orthonormalized())
		var frame := (back * head).basis.orthonormalized()
		for i in bones.size():
			var was := (frame * (rest[i + 1] - rest[i])).normalized()
			var now := (back.basis * (at[i + 1] - at[i])).normalized()
			var turn := Basis(Quaternion(was, now)) if was.dot(now) > -0.999 else Basis.IDENTITY
			sk.set_bone_global_pose(bones[i], Transform3D(turn * frame * st.own[i], back * at[i]))
