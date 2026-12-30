extends RefCounted
## LowTierGod dances the animation meme that is made of his most famous line, to the owner's own recording of it (raw, 14.55 s).
## Every pose stands where it does in the video by SerenityInHell: finger to the lips, fists to the eyes, arms up, and out on the "NOW".

const SONG := "music/lowtiergod_meme"
const SECS := 14.55
const NOWS := [1.33, 8.33] ## When his arms fly open.
const PINK := Color("ff7fae")
const CREAM := Color("fff3d6")
const STAND := {"hips_at": [0, -0.04, 0], "leg_l": [6, 12, 10], "leg_r": [6, 12, 10], "shin_l": 12, "shin_r": 12}


static func _with(p: Dictionary) -> Dictionary:
	return STAND.merged(p, true)


static func clip() -> Clip:
	var keys := [[0.0, {}]]
	for round_: Array in [[0.3, "l", "r"], [7.05, "r", "l"]]: # The second time with the other hand.
		var t: float = round_[0]
		var a: String = round_[1]
		var b: String = round_[2]
		var s := 1.0 if a == "l" else -1.0
		var hush := _with({"chest": [2, 6 * s], "head": [2, -4 * s], "arm_" + a: [62, -10, 40], "fore_" + a: 122, "fist_" + a: 1, "two_" + a: 0.5, "arm_" + b: [22, -6], "fore_" + b: 84, "fist_" + b: 0.2})
		var weep := _with({"chest": [10, 0], "head": [16, 0], "arm_l": [80, -8, 32], "arm_r": [80, -8, 32], "fore_l": 124, "fore_r": 124, "fist_l": 1, "fist_r": 1})
		var bent := weep.merged({"chest": [18, 0], "head": [30, 0], "hips_at": [0, -0.09, 0], "shin_l": 24, "shin_r": 24, "leg_l": [12, 12, 10], "leg_r": [12, 12, 10]}, true)
		var over := _with({"chest": [-4, 0], "head": [-4, 0], "arm_l": [140, -10, 40], "arm_r": [140, -10, 40], "fore_l": 74, "fore_r": 74, "fist_l": 0.4, "fist_r": 0.4})
		var open := _with({"spine": [-8, 0], "chest": [-18, 0], "head": [-36, 0], "arm_l": [24, 86], "arm_r": [24, 86], "fore_l": 66, "fore_r": 66, "fist_l": 0.3, "fist_r": 0.3, "hips_at": [0, 0, 0.04], "leg_l": [2, 16, 14], "leg_r": [2, 16, 14], "shin_l": 2, "shin_r": 2})
		keys.append_array([[t, hush], [t + 0.17, hush], [t + 0.26, weep], [t + 0.42, weep], [t + 0.56, bent], [t + 0.7, over], [t + 0.93, over], [t + 1.03, open, "over"], [t + 1.36, open], [t + 1.62, open]])
	# From the side, one arm after the other.
	for i in 9:
		var s := 1.0 if i % 2 == 0 else -1.0
		keys.append([2.12 + i * 0.173, {"hips": [0, 62, 0], "spine": [10 + i, 0], "chest": [10, 12 * s], "head": [6, 0], "arm_l": [34 + 32 * s, 8], "fore_l": 62 + 14 * s, "arm_r": [34 - 32 * s, 8], "fore_r": 62 - 14 * s, "fist_l": 0.3, "fist_r": 0.3,
			"hips_at": [0, -0.08 - 0.05 * (i % 2), 0], "leg_l": [22, 6], "leg_r": [4, 6], "shin_l": 34 + 8 * s, "shin_r": 30 - 8 * s}])
	# Down low, wiping the floor with it.
	for i in 11:
		var s := 1.0 if i % 2 == 0 else -1.0
		keys.append([3.68 + i * 0.173, {"hips": [18, -62, 0], "spine": [30, 0], "chest": [24, 10 * s], "head": [-26, 0], "arm_r": [72 + 22 * s, 14 - 20 * s], "fore_r": 22, "fist_r": 0, "arm_l": [38, 22], "fore_l": 40, "fist_l": 0.6,
			"hips_at": [0, -0.32 - 0.03 * (i % 2), 0], "leg_l": [70, 16], "leg_r": [44, 16], "shin_l": 88, "shin_r": 84, "foot_l": -4, "foot_r": 10}])
	# Hands on his knees, right into the camera.
	for i in 5:
		var s := 1.0 if i % 2 == 0 else -1.0
		keys.append([5.6 + i * 0.32, {"spine": [26, 5 * s, 5 * s], "chest": [22, 4 * s, 5 * s], "head": [-34, 0, -10 * s], "arm_l": [34, 30], "arm_r": [34, 30], "fore_l": 26, "fore_r": 26, "fist_l": 0.3, "fist_r": 0.3,
			"hips_at": [0.03 * s, -0.16, -0.06], "leg_l": [46, 18, 12], "leg_r": [46, 18, 12], "shin_l": 56, "shin_r": 56}])
	# Feet wide: across the chest and out again.
	for i in 5:
		var s := 1.0 if i % 2 == 0 else -1.0
		var on := "l" if s > 0.0 else "r"
		var off := "r" if s > 0.0 else "l"
		var wide := {"leg_l": [8, 24, 14], "leg_r": [8, 24, 14], "shin_l": 16, "shin_r": 16}
		keys.append([8.95 + i * 0.346, wide.merged({"spine": [4, 0, -6 * s], "chest": [6, -20 * s], "head": [0, 12 * s], "arm_" + on: [76, -34], "fore_" + on: 62, "fist_" + on: 0.2, "arm_" + off: [-8, 20], "fore_" + off: 20, "hips_at": [0.06 * s, -0.12, 0]})])
		keys.append([8.95 + i * 0.346 + 0.173, wide.merged({"spine": [0, 0, 6 * s], "chest": [-2, 18 * s], "head": [0, -8 * s], "arm_" + on: [62, 72], "fore_" + on: 70, "fist_" + on: 0.2, "arm_" + off: [-14, 26], "fore_" + off: 24, "hips_at": [-0.04 * s, -0.06, 0]})])
	# His back to everybody, elbows going.
	for i in 10:
		var s := 1.0 if i % 2 == 0 else -1.0
		keys.append([10.72 + i * 0.173, {"hips": [0, 180, 7 * s], "spine": [4, 8 * s, -6 * s], "chest": [2, 12 * s], "head": [0, -8 * s], "arm_l": [-22 + 26 * s, 34], "fore_l": 92, "arm_r": [-22 - 26 * s, 34], "fore_r": 92, "fist_l": 0.6, "fist_r": 0.6,
			"hips_at": [0.07 * s, -0.09, 0], "leg_l": [12 + 8 * s, 14], "leg_r": [12 - 8 * s, 14], "shin_l": 28 + 12 * s, "shin_r": 28 - 12 * s}])
	# One arm up, and down with it at the very end.
	var up := _with({"spine": [4, 0], "chest": [4, -8], "head": [-6, 6], "arm_l": [168, 24], "fore_l": 18, "fist_l": 0.7, "arm_r": [14, 22], "fore_r": 50, "fist_r": 0.7})
	keys.append_array([[12.45, up], [12.8, up.merged({"head": [-2, 10]}, true)], [13.2, up], [13.46, up.merged({"spine": [-8, 0], "chest": [-12, -20]}, true)],
		[13.6, _with({"spine": [26, 0], "chest": [28, 18], "head": [-26, -10], "arm_l": [34, -10], "fore_l": 8, "fist_l": 0, "arm_r": [-20, 24], "fore_r": 60, "fist_r": 1, "hips_at": [0, -0.16, 0], "shin_l": 40, "shin_r": 40, "leg_l": [30, 14, 8], "leg_r": [18, 14, 8]}), "in"],
		[13.95, _with({"spine": [10, 0], "chest": [6, 6], "head": [-4, -6]})], [14.2, {}], [SECS, {}]])
	keys.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return Clip.make(SECS, keys, {"aims": false})


## The song sits on him and is over when he is.
static func sing(c: Cast) -> void:
	var s := Sfx.clip(SONG)
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = &"Music"
	p.unit_size = 30.0
	p.max_distance = 160.0
	c.f.add_child(p)
	p.play()
	c.data.song = p
	Sfx.step_back(true)
	p.tree_exiting.connect(Sfx.step_back.bind(false)) # However it ends, the end of the match included.


static func hush(c: Cast) -> void:
	var p: Variant = c.data.get("song")
	if is_instance_valid(p):
		var t: Tween = p.create_tween()
		t.tween_property(p, "volume_db", -40.0, 0.15)
		t.tween_callback(p.queue_free)


static func stars(c: Cast) -> void:
	var at := c.f.center() + Vector3.UP * 0.3
	c.fx().burst(at, {"count": 26, "speed": 6.0, "color": PINK, "size": 0.13, "life": 0.8, "gravity": 3.0, "drag": 2.5})
	c.fx().burst(at, {"count": 14, "speed": 4.5, "color": CREAM, "size": 0.1, "life": 0.8, "gravity": 3.0, "drag": 2.5})
	c.fx().light(at, PINK, 5.0, 5.0, 0.35)
