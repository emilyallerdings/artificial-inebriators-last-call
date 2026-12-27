class_name Clip
extends RefCounted
## A posed animation: strong keys with fast moves between them, written in plain angles.
##
##   Clip.make(0.45, [[0.0, {...}], [0.10, {...}], [0.16, {...}], [0.45, {}]])
##
## Each key is [time, pose] or [time, pose, ease]. A pose maps joints to degrees; joints left out keep the fighter's stance.
## An empty pose is the stance, so end with one. Ease (how it arrives at this key): "snap" (default, fast then settles),
## "in" (starts slowly), "line", "hold" (jumps at the end), "over" (overshoots a little).
##
## Joints (x, y, z):
##   hips, spine, chest, neck, head : lean forward +, turn left +, tilt right +      hips_at : metres moved (left, up, forward)
##   arm_l, arm_r   : swing forward +, spread away from the body + (0 hangs, 90 is straight out), twist
##   fore_l, fore_r : elbow bend + (0 straight, 140 folded), twist, sideways
##   hand_l, hand_r : bend toward the palm +, twist, sideways
##   leg_l, leg_r   : swing forward +, spread +, turn out +
##   shin_l, shin_r : knee bend +            foot_l, foot_r : toes down +
##   fist_l, fist_r : x = 0 open hand, 1 closed fist
##   two_l, two_r   : x = 1 stretches the first two fingers out of the fist
##   jaw            : opens + (only bodies with a DEF-jaw)
## Arms swing before they spread: arm_r (90, 0, 0) points straight ahead, (180, 0, 0) straight up.

var length := 0.4
var keys: Array = []
var loop := false
var legs := false ## True when a key moves hips or legs: then the whole body plays it, else running legs carry on below.
var aims := true ## The upper body also leans with the aim up or down.


static func make(length_: float, keys_: Array, fields := {}) -> Clip:
	var c := Clip.new()
	c.length = length_
	for k: Array in keys_:
		var pose := {}
		for j: String in k[1]:
			var v: Variant = k[1][j]
			pose[j] = v if v is Vector3 else (Vector3(v[0], v[1] if v.size() > 1 else 0.0, v[2] if v.size() > 2 else 0.0) if v is Array else Vector3(v, 0, 0))
			if j.begins_with("leg") or j.begins_with("shin") or j == "hips_at" or j.begins_with("foot"):
				c.legs = true
		c.keys.append([float(k[0]), pose, k[2] if k.size() > 2 else "snap"])
	for f: String in fields:
		c.set(f, fields[f])
	return c


## The same clip for the other hand.
func mirrored() -> Clip:
	var c := Clip.new()
	c.length = length
	c.loop = loop
	c.legs = legs
	c.aims = aims
	for k: Array in keys:
		var p := {}
		for j: String in k[1]:
			var v: Vector3 = k[1][j]
			if j.ends_with("_l"):
				p[j.trim_suffix("_l") + "_r"] = v
			elif j.ends_with("_r"):
				p[j.trim_suffix("_r") + "_l"] = v
			elif j == "hips_at":
				p[j] = Vector3(-v.x, v.y, v.z)
			else:
				p[j] = Vector3(v.x, -v.y, -v.z)
		c.keys.append([k[0], p, k[2]])
	return c


static func ease_of(kind: String, x: float) -> float:
	match kind:
		"in": return x * x * x
		"line": return x
		"hold": return 0.0 if x < 1.0 else 1.0
		"over":
			var y := x - 1.0
			return 1.0 + 2.4 * y * y * y + 1.4 * y * y
	return 1.0 - pow(1.0 - x, 3.0)


## Fills out[joint] for time t, starting from the stance.
func sample(t: float, stance: Dictionary, out: Dictionary) -> void:
	if loop:
		t = fmod(t, length)
	var a: Array = keys[0]
	var b: Array = keys[0]
	for k: Array in keys:
		b = k
		if k[0] >= t:
			break
		a = k
	var span: float = b[0] - a[0]
	var x := 1.0 if span <= 0.0001 else ease_of(b[2], clampf((t - a[0]) / span, 0.0, 1.0))
	for j: String in Poser.JOINTS:
		if not (a[1].has(j) or b[1].has(j)):
			if out.has(j) and (legs or not Poser.LOWER.has(j)):
				out[j] = stance.get(j, Vector3.ZERO)
			continue
		var rest: Vector3 = stance.get(j, Vector3.ZERO)
		var pa: Vector3 = a[1].get(j, rest)
		var pb: Vector3 = b[1].get(j, rest)
		out[j] = pa.lerp(pb, x)
