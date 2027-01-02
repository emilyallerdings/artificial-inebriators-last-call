extends RefCounted
## What everybody does in the menus when nothing is going on: things only they would do, two for each, no two alike. How they are written stands in
## idles.gd. Look at them with tools/check/idles.tscn.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const Props := preload("res://src/roster/parts/props.gd")
const ChipBag := preload("res://src/roster/parts/chip_bag.gd")
const GamePad := preload("res://src/roster/parts/game_pad.gd")

const BACK := [0, 0, -1] ## Of the model: a palm that lies on somebody's front.


static func of(id: String) -> Array:
	match id:
		"jotaro": return _jotaro()
		"miku": return _miku()
		"master_chief": return _master_chief()
		"ae86": return _ae86()
		"cyborg": return _droyd()
		"dedede": return _dedede()
		"epic_gamer": return _epic_gamer()
		"flandre": return _flandre()
		"flowery": return _flowery()
		"freddy_fazbear": return _freddy()
		"harambe": return _harambe()
		"josuke": return _josuke()
		"koishi": return _koishi()
		"lowtiergod": return _lowtiergod()
		"ogreman": return _ogreman()
		"roaring_knight": return _roaring_knight()
		"rat_chef": return _rat_chef()
		"rewrite_sonic": return _rewrite_sonic()
		"spy": return _spy()
		"suika": return _suika()
		"trickshot": return _trickshot()
		"foxtrot": return _foxtrot()
		"frank": return _frank()
		"grand_dad": return _grand_dad()
		"pker": return _pker()
		"tyler1": return _tyler1()
		"yandere_dev": return _yandere_dev()
		"yani": return _yani()
		"steve": return _steve()
		"vergil": return _vergil()
		"yoda": return _yoda()
		"zangief": return _zangief()
	return []


## The same few keys again and again: `make` gets the number of the round and gives [[seconds into the round, pose], ...].
static func _again(from: float, every: float, count: int, make: Callable) -> Array:
	var out := []
	for i in count:
		for k: Array in make.call(i):
			out.append([from + i * every + k[0], k[1]])
	return out


# --- Good grief: pulls the brim over his eyes. / Looks back over his shoulder, not impressed, and breathes out.
static func _jotaro() -> Array:
	const BRIM := ["head", [-0.1, 0.15, 0.19], [0.9, 0.05, 0.0], [0.05, -0.85, -0.5], [-1, -0.5, 0.2]]
	return [
		{"secs": 3.9, "keys": [[0.55, {"reach_r": BRIM, "fist_r": 0.35, "head": [4, -8, 2]}], [1.0, {"head": [27, -14, -4], "chest": [2, 4]}], [1.35, {"head": [25, -30, -6], "chest": [0, -4], "spine": [-4, -6]}], [2.6, {"head": [24, -32, -6]}],
			[2.95, {"head": [10, -12, 2]}], [3.2, {"reach_r": null, "fist_r": null}]]},
		{"secs": 4.4, "keys": [[0.7, {"hips": [0, 16, -3], "hips_at": [0.05, -0.05, 0], "spine": [-3, 18], "chest": [-4, 26], "head": [4, 34, 0]}], [1.9, {"head": [2, 38, 5]}], [2.4, {"chest": [-14, 22], "head": [-8, 30, 0]}],
			[3.1, {"chest": [10, 14], "spine": [4, 8], "head": [20, 4, 6], "hips": [0, 4, 2], "hips_at": [-0.02, -0.05, 0]}], [3.6, {"head": [14, -6, -5]}]]},
	]


# --- The leek is a light stick, and it is her own concert. / Throws a pigtail back and makes a V beside her eye.
static func _miku() -> Array:
	var wave := func(i: int) -> Array:
		var s := 1.0 if i % 2 == 0 else -1.0
		return [[0.0, {"reach_r": ["spine.003", [-0.2 + 0.09 * s, 0.43, 0.1], [0.2, 0.15, 1], [1, -0.45 * s, 0], [-1, 0.1, 0.1]], "fist_r": 1, "arm_l": [40, 40, 0], "fore_l": 100, "hips": [0, 0, 7 * s], "hips_at": [-0.05 * s, -0.045, 0], "spine": [-2, 0, -6 * s], "chest": [-4, 0, -4 * s], "head": [-8, -6 * s, 11 * s]}], [0.24, {"hips_at": [0, 0.0, 0]}]]
	return [
		{"secs": 4.4, "keys": _again(0.5, 0.48, 7, wave)},
		{"secs": 3.9, "keys": [[0.5, {"reach_l": ["head", [0.2, -0.02, 0.06], [-0.2, 0.9, -0.4], [-0.5, 0.0, -0.9]], "head": [2, 12, 8], "fist_l": 0.1}], [0.85, {"reach_l": ["head", [0.34, 0.02, -0.1], [0.4, 0.7, -0.6], [0.4, -0.2, -0.9]], "head": [-6, -22, -12], "chest": [-6, -8]}],
			[1.5, {"reach_l": ["head", [0.125, 0.045, 0.16], [-0.25, 0.9, 0.0], [0.15, 0.0, 1.0], [1, -0.6, 0]], "fist_l": 1, "two_l": 1, "head": [2, 8, 14], "hips": [0, 0, -8], "hips_at": [0.05, -0.02, 0], "chest": [-4, 6, 6], "arm_r": [-24, 36], "fore_r": 14}], [2.1, {"head": [0, 4, 18]}], [2.9, {"head": [2, 8, 14]}], [3.25, {"reach_l": null}]]},
	]


# --- A hand on the side of the helmet: she is talking to him. / What everybody did in Halo, over whoever it was.
static func _master_chief() -> Array:
	const EAR := ["head", [0.145, 0.07, 0.03], [-0.15, 0.85, -0.3], [-1, 0, 0], [0.9, -0.8, 0.2]]
	var bob := func(_i: int) -> Array:
		return [[0.0, {"hips_at": [0, -0.36, -0.04], "hips": [10, 0], "spine": [16, -14], "head": [-14, 28]}], [0.15, {"hips_at": [0, -0.06, 0], "hips": [0, 0], "spine": [6, -14], "head": [0, 28]}]]
	return [
		{"secs": 4.6, "keys": [[0.6, {"reach_l": EAR, "fist_l": 0.2, "head": [8, 14, -9]}], [1.5, {"head": [9, 8, -10], "chest": [4, -10]}], [1.9, {"head": [17, 6, -8]}], [2.2, {"head": [5, 6, -8]}], [2.5, {"head": [16, 6, -8]}], [2.8, {"head": [4, 14, -6]}], [3.4, {"head": [-4, 38, 0], "chest": [2, -6]}], [3.8, {"reach_l": null}]]},
		{"secs": 3.4, "keys": [[0.5, {"head": [34, 10], "spine": [12, -14]}]] + _again(0.85, 0.32, 5, bob) + [[2.75, {"head": [-8, 26], "chest": [-6, -16]}]]},
	]


# --- Blips the throttle and flashes the lights. / Burns the rear tyres and lets the tail wag.
static func _ae86() -> Array:
	var lamp := func(x: float) -> Dictionary: return {"make": func() -> Node3D: return _halo(), "bone": "", "at": Vector3(x, -0.12, 2.0), "times": [[0.35, 0.5], [0.62, 0.77], [1.75, 2.6]]}
	var rev := [[0.12, {"move": [0, 0.01, -0.02], "spin": [0, 1.2, 0.8]}], [0.3, {"move": [0, 0, 0], "spin": [0, -0.4, -0.3]}], [0.95, {"spin": [0, 2.4, 1.6], "move": [0, 0.03, -0.03]}], [1.15, {"spin": [0, -0.8, -0.6], "move": [0, 0, 0.01]}], [1.35, {"spin": [0, 2.4, 1.6], "move": [0, 0.03, -0.03]}], [1.6, {"spin": [0, 0, 0], "move": [0, 0, 0]}]]
	var shake := func(i: int) -> Array: return [[0.0, {"spin": [0, 2.8, 1.1 if i % 2 == 0 else -0.5], "move": [0, 0.03 + 0.008 * (i % 2), -0.03]}]]
	var tail := [[0.3, {"spin": [0, 1.4, 0], "move": [0, 0.0, 0.0]}], [0.8, {"spin": [13, 1.6, -1.6], "move": [0.16, 0.0, 0]}], [1.35, {"spin": [-13, 1.6, 1.6], "move": [-0.16, 0, 0]}], [1.9, {"spin": [12, 1.6, -1.6], "move": [0.15, 0, 0]}], [2.4, {"spin": [-7, 1.2, 1.0], "move": [-0.08, 0, 0.05]}], [2.75, {"spin": [0, -2.4, 0], "move": [0, 0, 0.12]}], [3.0, {"spin": [0, 0.7, 0], "move": [0, 0, 0.1]}]]
	var smoke := []
	for i in 9:
		for x: float in [-0.95, 0.95]:
			smoke.append([0.45 + i * 0.22, "", Vector3(x, 0.15, -1.75), Color(0.85, 0.85, 0.9, 0.4), 3, 1.0])
	return [
		{"secs": 3.4, "keys": rev + _again(1.75, 0.07, 12, shake) + [[2.75, {"spin": [0, -1.2, -0.6], "move": [0, 0, 0]}], [3.0, {"spin": [0, 0.3, 0]}]], "props": [lamp.call(0.56), lamp.call(-0.56)]},
		{"secs": 3.5, "keys": tail, "puffs": smoke},
	]


## A headlight that is turned up at you.
static func _halo() -> Node3D:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color.WHITE)
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	g.gradient.add_point(0.22, Color(1, 1, 1, 0.5))
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = g
	m.albedo_color = Color(1.0, 0.93, 0.72)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.75
	var n := MeshInstance3D.new()
	n.mesh = q
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


# --- The battery is empty, and he starts up again. / Looks at the hand they gave him, opens it and closes it.
static func _droyd() -> Array:
	const OFF := {"hips_at": [0, -0.1, 0], "hips": [6, 0], "spine": [30, 0, 4], "chest": [16, 0, 4], "head": [32, 0, 10], "arm_l": [40, 6], "arm_r": [38, 8], "fore_l": 8, "fore_r": 10, "fist_l": 0.3, "fist_r": 0.3}
	const LOOK := ["spine.003", [-0.17, 0.36, 0.34], [0.1, 1.0, 0.1], [0.35, 0.0, -1.0], [-1, -0.8, 0]]
	const OVER := ["spine.003", [-0.17, 0.36, 0.34], [0.1, 1.0, 0.1], [-0.4, 0.0, 1.0], [-1, -0.5, 0]]
	return [
		{"secs": 4.5, "keys": [[0.25, {"head": [0, 0, 12]}], [0.33, {"head": [-6, 0, 2]}], [1.2, OFF], [2.2, OFF], [2.28, {"head": [22, 16, 10]}], [2.36, {"head": [32, -4, 4]}], [2.6, {"head": [30, 0, 8]}], [2.66, {"spine": [18, 0, 0], "arm_l": [20, 26]}], [2.8, {"spine": [22, 0, 0]}],
			[3.05, {"hips_at": [0, 0.0, 0], "hips": [0, 0], "spine": [-6, 0], "chest": [-12, 0], "head": [-10, 0], "arm_l": [-14, 40], "arm_r": [-14, 40], "fore_l": 60, "fore_r": 60, "fist_l": 1, "fist_r": 1}], [3.5, {"head": [-8, 26]}], [3.62, {"head": [-8, 26]}], [3.8, {"head": [-8, -24]}], [4.0, {"head": [-8, -24]}]]},
		{"secs": 5.0, "keys": [[0.7, {"reach_r": LOOK, "fist_r": 0.9, "head": [16, -30, -6], "chest": [4, -4]}], [1.2, {"fist_r": 0.0}], [1.7, {"fist_r": 1.0}], [1.95, {"fist_r": 0.1}], [2.4, {"reach_r": OVER, "head": [14, -32, -14]}], [3.0, {"fist_r": 0.0}], [3.4, {"fist_r": 1.0, "head": [18, -28, 4]}], [3.9, {"head": [-2, 0, 0]}], [4.1, {"reach_r": null}]]},
	]


# --- Laughs until his belly shakes. / Waves to his people, or to whoever might be them.
static func _dedede() -> Array:
	const BELLY := ["spine.002", [0.26, 0.12, 0.5], [-0.9, -0.15, 0.3], [-0.35, 0, -1], [1, -0.6, 0.2]]
	var ho := func(i: int) -> Array: return [[0.0, {"spine": [-10, 0, 2], "chest": [-6, 0], "head": [-15, 0, 4 if i % 2 == 0 else -4], "hips_at": [0, -0.02, 0]}], [0.11, {"spine": [-3, 0, -2], "chest": [2, 0], "head": [-8, 0], "hips_at": [0, -0.07, 0]}]]
	var royal := func(i: int) -> Array: return [[0.0, {"fore_l": [54, 0, 18], "hand_l": [0, 0, 20], "head": [-6, 16 - 7 * i, 3]}], [0.2, {"fore_l": [54, 0, -16], "hand_l": [0, 0, -20]}]]
	return [
		{"secs": 3.9, "keys": [[0.45, {"reach_l": BELLY, "fist_l": 0.1, "spine": [4, 0]}]] + _again(0.75, 0.24, 9, ho) + [[3.1, {"spine": [8, 0], "head": [4, 0]}], [3.4, {"reach_l": null}]]},
		{"secs": 4.2, "keys": [[0.6, {"arm_l": [20, 108], "fore_l": [54, 0, 0], "fist_l": 0.0, "chest": [-10, 8], "spine": [-8, 0], "head": [-8, 18, 0], "hips": [0, 6, 0]}]] + _again(0.8, 0.42, 6, royal) + [[3.55, {"head": [12, 0, 0], "chest": [4, 0]}]]},
	]


# --- Has a chip, has another one, wipes his fingers on his shirt. / One more round, and he loses it.
static func _epic_gamer() -> Array:
	const BAG := ["spine.003", [0.21, -0.24, 0.38], [-0.35, 0.1, 0.9], [-1, 0.15, -0.2], [1, -0.7, -0.2]]
	const IN := ["spine.003", [0.0, 0.05, 0.36], [0.4, -0.85, 0.2], [0.5, 0, -0.6], [-1, 0.1, 0.1]]
	const MOUTH := ["head", [-0.03, -0.0, 0.2], [0.55, 0.35, -0.55], [0.2, 0.3, -0.9], [-1, -0.5, 0.1]]
	const SHIRT := ["spine.002", [-0.12, 0.0, 0.31], [0.9, -0.3, 0], [0.1, 0, -1], [-1, -0.7, 0]]
	const SHIRT_LOW := ["spine.002", [-0.14, -0.14, 0.33], [0.9, -0.4, 0], [0.1, 0, -1], [-1, -0.7, 0]]
	const PAD_L := ["spine.003", [0.1, -0.06, 0.4], [-0.35, 0.25, 0.9], [-0.7, 0.6, -0.2], [1, -0.9, -0.1]]
	const PAD_R := ["spine.003", [-0.1, -0.06, 0.4], [0.35, 0.25, 0.9], [0.7, 0.6, -0.2], [-1, -0.9, -0.1]]
	var pad := func() -> Node3D:
		var black := Kit.matte(Color("22242c"), 0.5)
		return Kit2.group([Kit2.part(Kit2.ball(0.034), black, Vector3(-0.055, 0, 0)), Kit2.part(Kit2.ball(0.034), black, Vector3(0.055, 0, 0)), Kit.bar(Vector3(0.12, 0.035, 0.065), black), Kit2.part(Kit2.ball(0.011), Kit.glow(Color("4fd0ff"), 2.0), Vector3(0, 0.022, 0.0)),
			Kit2.part(Kit2.ball(0.012), Kit.matte(Color("ff4040")), Vector3(0.055, 0.03, 0.01)), Kit2.part(Kit2.ball(0.012), Kit.matte(Color("40d060")), Vector3(0.06, 0.03, -0.015))])
	var play := func(i: int) -> Array:
		var s := 1.0 if i % 2 == 0 else -1.0
		return [[0.0, {"spine": [8, 8 * s, 9 * s], "chest": [6, 4 * s, 5 * s], "head": [10, 0, -5 * s], "fist_l": 0.55 + 0.2 * s, "fist_r": 0.55 - 0.2 * s, "hips_at": [-0.03 * s, -0.08, 0]}], [0.17, {"fist_l": 0.55 - 0.2 * s, "fist_r": 0.55 + 0.2 * s}]]
	return [
		{"secs": 5.6, "keys": [[0.55, {"reach_l": BAG, "fist_l": 0.5, "head": [16, 4]}], [0.95, {"reach_r": IN, "fist_r": 0.4, "head": [20, 4]}], [1.15, {"fist_r": 0.8}], [1.6, {"reach_r": MOUTH, "head": [-2, 0], "jaw": 14}], [1.8, {"head": [4, 0], "jaw": 0}], [2.0, {"head": [0, 0], "fist_r": 0.4}], [2.4, {"reach_r": IN, "head": [18, 4]}], [2.6, {"fist_r": 0.8}],
			[3.05, {"reach_r": MOUTH, "head": [-3, 0]}], [3.25, {"head": [5, 0]}], [3.45, {"head": [-1, 0]}], [3.9, {"reach_r": SHIRT, "fist_r": 0.1, "head": [14, -6]}], [4.15, {"reach_r": SHIRT_LOW}], [4.4, {"reach_r": SHIRT}], [4.65, {"reach_r": SHIRT_LOW}], [4.95, {"reach_r": null, "reach_l": null, "head": [0, 0]}]],
			"props": [{"make": ChipBag.bag, "bone": "spine.003", "at": Vector3(0.05, -0.23, 0.4), "size": 0.68, "times": [[0.45, 5.0]]}]},
		{"secs": 5.4, "keys": [[0.5, {"reach_l": PAD_L, "reach_r": PAD_R, "fist_l": 0.5, "fist_r": 0.5, "head": [12, 0], "spine": [6, 0]}]] + _again(0.8, 0.36, 7, play) + [[3.4, {"spine": [4, 0, 0], "head": [22, 0, 0], "chest": [4, 0]}], [3.75, {"reach_l": null, "reach_r": null, "arm_l": [118, 50], "arm_r": [118, 50], "fore_l": 74, "fore_r": 74, "fist_l": 0, "fist_r": 0, "spine": [-12, 0], "chest": [-12, 0], "head": [-14, 0]}],
			[3.95, {"head": [-10, 16]}], [4.12, {"head": [-10, -16]}], [4.3, {"head": [-10, 12]}], [4.75, {"spine": [14, 0], "chest": [10, 0], "head": [26, 0], "arm_l": [10, 14], "arm_r": [10, 14], "fore_l": 14, "fore_r": 14}]],
			"props": [{"make": pad, "bone": "spine.003", "at": Vector3(0, -0.03, 0.43), "turn": Vector3(-14, 0, 0), "size": 1.5, "times": [[0.45, 3.5]]}]},
	]


# --- Giggles behind her hand. / Finds something's eye, and closes her fist.
static func _flandre() -> Array:
	const LIPS := ["head", [-0.09, -0.1, 0.17], [0.7, 0.55, -0.1], [0.1, 0.1, -1], [-1, -0.7, 0]]
	const EYE := ["spine.003", [-0.27, 0.14, 0.24], [0.1, 0.25, 0.9], [0, 0.95, -0.25], [-0.7, -1, -0.2]]
	var eye := func() -> Node3D: return Kit2.group([Kit2.part(Kit2.ball(0.062), Kit.matte(Color("f4ece6"), 0.25)), Kit2.part(Kit2.ball(0.036), Kit.glow(Color("d80018"), 0.9), Vector3(0, 0.006, 0.034)), Kit2.part(Kit2.ball(0.019), Kit.matte(Color("120006"), 0.2), Vector3(0, 0.008, 0.056))])
	var tee := func(i: int) -> Array: return [[0.0, {"chest": [8, 0, 3], "head": [6, 6, 15 if i % 2 == 0 else 11], "hips_at": [0, 0.03, 0]}], [0.1, {"chest": [2, 0, -1], "head": [1, 6, 13], "hips_at": [0, -0.01, 0]}]]
	return [
		{"secs": 3.6, "keys": [[0.5, {"reach_r": LIPS, "fist_r": 0.25, "head": [4, 6, 12], "arm_l": [-10, 44]}]] + _again(0.8, 0.22, 8, tee) + [[2.75, {"head": [-4, 0, -8]}], [3.0, {"reach_r": null}]]},
		{"secs": 4.2, "keys": [[0.7, {"reach_r": EYE, "fist_r": 0.05, "head": [14, -4, -6], "arm_l": [-16, 50]}], [1.6, {"head": [12, -6, 10], "hips": [4, 0, 0]}], [2.0, {"head": [16, -4, 4]}], [2.14, {"fist_r": 1.0, "chest": [8, 0], "head": [8, -2, 0]}], [2.6, {"chest": [2, 0], "head": [-6, 4, -10]}], [3.0, {"fist_r": 0.1}], [3.4, {"reach_r": null}]],
			"props": [{"make": eye, "bone": "hand.R", "at": Vector3(0, -0.1, 0.0), "turn": Vector3(0, -90, 0), "times": [[0.75, 2.12]]}], "puffs": [[2.13, "hand.R", Vector3(-0.09, -0.08, 0), Color(1.0, 0.15, 0.25, 0.7), 9, 0.35]]},
	]


# --- A bow, for an audience that didn't ask. / "Look behind you." There is nothing there, and that is the joke.
static func _flowery() -> Array:
	const WAIST := ["spine.001", [0.03, 0.02, 0.2], [0.95, 0.15, 0], BACK, [-1, -0.4, 0.2]]
	const THERE := ["hips", [-0.34, 0.42, 0.46], [-0.1, 0.1, 1], [0.3, -1, 0], [-1, -0.7, 0]]
	const THERE_TOO := ["hips", [-0.35, 0.5, 0.36], [-0.1, 0.35, 1], [0.3, -1, 0], [-1, -0.7, 0]]
	var ha := func(_i: int) -> Array: return [[0.0, {"spine": [-8, 0], "chest": [-8, 6], "head": [-20, 8, 8], "hips_at": [0, -0.01, 0]}], [0.12, {"spine": [2, 0], "chest": [4, 6], "head": [-8, 8, 4], "hips_at": [0, -0.06, 0]}]]
	return [
		{"secs": 3.8, "keys": [[0.45, {"arm_l": [30, 100], "fore_l": 20, "fist_l": 0.1, "arm_r": [30, 80], "fore_r": 24, "head": [-6, 8], "chest": [-8, 6]}], [1.05, {"hips": [28, -6, 0], "hips_at": [0, -0.05, -0.1], "spine": [16, 0], "chest": [8, 0], "head": [6, 0, 0], "arm_l": [-34, 74], "fore_l": 14, "reach_r": WAIST}], [1.9, {"head": [10, 0, 4]}],
			[2.15, {"head": [-30, 0, 6]}], [2.6, {"head": [-28, 0, 6]}], [3.1, {"reach_r": null, "hips": [0, -14, 3], "spine": [-4, 4], "chest": [-8, 6], "head": [-2, 8, 8], "arm_r": [20, 40], "hips_at": [0, -0.02, 0]}]]},
		{"secs": 4.4, "keys": [[0.55, {"reach_r": THERE, "fist_r": 1, "two_r": 1, "chest": [4, 16], "spine": [2, 8], "head": [0, -20, 0]}], [0.8, {"reach_r": THERE_TOO}], [1.0, {"reach_r": THERE}], [1.5, {"head": [4, -24, -12]}], [2.1, {"reach_r": WAIST, "fist_r": 0.2, "two_r": 0, "chest": [6, 6], "spine": [6, 0], "head": [6, 8, 6]}]] + _again(2.35, 0.25, 5, ha) + [[3.75, {"reach_r": null}]]},
	]


# --- One more song. / Something in the suit is stuck.
static func _freddy() -> Array:
	const MIC := ["head", [-0.21, -0.47, 0.36], [0.85, -0.35, 0.3], [0.22, -0.19, -0.85], [-1, -0.5, 0]]
	var sing := func(i: int) -> Array:
		var s := 1.0 if i % 2 == 0 else -1.0
		return [[0.0, {"hips": [0, 0, 6 * s], "hips_at": [-0.05 * s, -0.07, 0], "spine": [-2, 5 * s, -5 * s], "head": [-6, 6 * s, 7 * s], "jaw": 20, "arm_l": [40 + 16 * s, 64], "fore_l": 40}], [0.2, {"jaw": 4}], [0.3, {"hips_at": [0, -0.02, 0], "jaw": 16}], [0.45, {"jaw": 2}]]
	return [
		{"secs": 5.0, "keys": [[0.6, {"reach_r": MIC, "arm_l": [40, 50], "fore_l": 40, "fist_l": 0.1}]] + _again(0.8, 0.56, 6, sing) + [[4.2, {"arm_l": [150, 60], "fore_l": 10, "head": [-18, 0, 0], "jaw": 26, "spine": [-8, 0, 0], "hips": [0, 0, 0]}], [4.5, {"jaw": 0}], [4.6, {"reach_r": null}]]},
		{"secs": 4.8, "keys": [[0.7, {"head": [0, 0, 0], "arm_r": [10, 24], "fore_r": 60}], [0.76, {"head": [0, 0, 24]}], [1.4, {"head": [0, 0, 24]}], [1.45, {"head": [6, 18, 24]}], [1.5, {"head": [0, 0, 24]}], [1.55, {"head": [6, 18, 24], "arm_l": [60, 20]}], [1.62, {"head": [0, 0, 24], "arm_l": [30, 16]}], [2.3, {"head": [0, 0, 24], "arm_l": [30, 16]}], [2.36, {"head": [4, -40, 0], "chest": [4, -10]}], [3.0, {"head": [4, -40, 0]}],
			[3.5, {"head": [10, 0, -10], "chest": [10, 0], "jaw": 0}], [3.9, {"head": [8, 0, -12], "jaw": 30}], [4.2, {"head": [8, 0, -12], "jaw": 30}], [4.26, {"head": [0, 0, 0], "jaw": 0}]]},
	]


# --- Scratches his head and smells his fingers. / Has a banana.
static func _harambe() -> Array:
	const TOP := ["head", [0.14, 0.33, -0.06], [-0.75, 0.2, -0.3], [-0.35, -0.9, 0], [1, 0.3, 0.2]]
	const TOP_2 := ["head", [0.2, 0.26, -0.02], [-0.65, 0.5, -0.3], [-0.6, -0.8, 0], [1, 0.2, 0.2]]
	const NOSE := ["head", [0.05, 0.0, 0.36], [-0.5, 0.75, 0.1], [-0.1, 0.0, -1], [1, -0.7, 0.2]]
	const NOSE_OFF := ["head", [0.14, -0.12, 0.5], [-0.5, 0.75, 0.2], [-0.1, 0.2, -1], [1, -0.7, 0.2]]
	const MOUTH := ["head", [0.16, -0.06, 0.42], [-0.3, 0.65, 0.7], [-0.61, -0.69, 0.38], [1, -0.7, 0.1]]
	const HELD := ["head", [0.24, -0.26, 0.42], [-0.3, 0.3, 0.9], [-0.9, -0.3, -0.2], [1, -0.7, 0.1]]
	var scratch := func(_i: int) -> Array: return [[0.0, {"reach_l": TOP}], [0.11, {"reach_l": TOP_2}]]
	var banana := func() -> Node3D:
		var skin := Kit.matte(Color("f6d02f"), 0.5)
		var parts := []
		for i in 7:
			var a := deg_to_rad(-48.0 + 16.0 * i)
			var fat: float = [0.55, 0.85, 1.0, 1.0, 1.0, 0.85, 0.5][i]
			parts.append(Kit2.part(Kit2.tube(0.026 * fat, 0.026 * fat, 0.062, 10), skin if i < 5 else Kit.matte(Color("fbf3d0")), Vector3(0, 0.2 - 0.2 * cos(a), 0.2 * sin(a)), Vector3(90 - rad_to_deg(a), 0, 0)))
		return Kit2.group(parts)
	return [
		{"secs": 4.8, "keys": [[0.6, {"reach_l": TOP, "fist_l": 0.4, "head": [-14, 0, -12], "chest": [0, -6]}]] + _again(0.75, 0.22, 6, scratch) + [[2.5, {"reach_l": NOSE, "head": [-20, 0, 0], "fist_l": 0.3}], [2.75, {"head": [-26, 0, 0]}], [2.95, {"head": [-19, 0, 0]}], [3.2, {"head": [-28, 0, 4]}], [3.5, {"reach_l": NOSE_OFF, "head": [-40, -14, 6], "chest": [-6, -8]}], [3.95, {"head": [-36, -10, 6]}], [4.2, {"reach_l": null}]]},
		{"secs": 5.0, "keys": [[0.6, {"reach_l": HELD, "fist_l": 0.8, "head": [-10, 8, 0]}], [1.0, {"head": [-8, 8, 6]}], [1.4, {"reach_l": MOUTH, "head": [-20, 32, 0]}], [1.55, {"head": [-12, 32, 0]}], [1.9, {"reach_l": HELD, "head": [-24, 0, 0]}]] + _again(2.05, 0.26, 3, func(_i: int) -> Array: return [[0.0, {"head": [-18, 0, 3]}], [0.13, {"head": [-25, 0, -3]}]]) + [[3.1, {"reach_l": MOUTH, "head": [-20, 32, 0]}], [3.3, {"head": [-10, 32, 0]}], [3.7, {"reach_l": HELD, "head": [-26, -10, 0]}], [4.4, {"reach_l": null}]],
			"props": [{"make": banana, "bone": "hand.L", "at": Vector3(0, -0.02, 0.0), "size": 1.5, "times": [[0.5, 4.35]]}]},
	]


# --- Peek-a-boo. / A turn on her toes, for nobody at all.
static func _koishi() -> Array:
	const EYE_L := ["head", [0.075, 0.12, 0.21], [-0.25, 0.95, 0], BACK, [1, -0.7, 0.1]]
	const EYE_R := ["head", [-0.075, 0.12, 0.21], [0.25, 0.95, 0], BACK, [-1, -0.7, 0.1]]
	const BOO_L := ["head", [0.27, 0.04, 0.24], [0.3, 0.9, 0.1], [-0.1, 0.0, 1], [1, -0.8, 0]]
	const BOO_R := ["head", [-0.27, 0.04, 0.24], [-0.3, 0.9, 0.1], [0.1, 0.0, 1], [-1, -0.8, 0]]
	return [
		{"secs": 4.4, "keys": [[0.55, {"reach_l": EYE_L, "reach_r": EYE_R, "fist_l": 0.08, "fist_r": 0.08, "head": [10, 0], "spine": [10, 0]}], [1.0, {"head": [12, 0, 9]}], [1.4, {"head": [12, 0, -9]}], [1.8, {"head": [14, 0, 0], "hips_at": [0, -0.08, 0]}], [2.0, {"reach_l": BOO_L, "reach_r": BOO_R, "head": [-6, 0, 10], "spine": [2, 0], "chest": [-6, 0], "hips_at": [0, 0.01, 0]}], [2.6, {"head": [-4, 0, 14]}], [3.2, {"head": [-4, 0, -10]}], [3.7, {"reach_l": null, "reach_r": null}]], "hide": [["R", 0.3, 4.0]]},
		{"secs": 3.6, "keys": [[0.45, {"spin": [-16, 0, 0], "hips_at": [0, -0.09, 0], "arm_l": [30, 30], "arm_r": [30, 70], "spine": [6, 0]}], [0.6, {"spin": [-16, 0, 0]}], [0.95, {"up": true, "hips_at": [0, 0.055, 0], "arm_l": [10, 92], "arm_r": [10, 92], "fore_l": 10, "fore_r": 10, "hand_l": -20, "leg_l": [4, 3], "leg_r": [16, 3], "shin_l": 2, "shin_r": 62, "foot_l": 40, "foot_r": 50, "spine": [-4, 0], "chest": [-4, 0], "head": [-12, 0, 0], "spin": [90, 0, 0]}],
			[1.9, {"spin": [330, 0, 0], "head": [-10, 0, 8]}], [2.25, {"spin": [360, 0, 0], "hips_at": [0, -0.06, 0], "up": null, "leg_l": null, "leg_r": null, "shin_l": null, "shin_r": null, "foot_l": null, "foot_r": null, "arm_l": [-10, 50], "arm_r": [-10, 50], "head": [4, 0, 12]}], [2.9, {"head": [0, 0, 14], "hips_at": [0, -0.04, 0]}]], "hide": [["R", 0.0, 3.6]]},
	]


# --- Tosses it, and catches it. / Kisses his fingers: perfetto.
static func _rat_chef() -> Array:
	const KISS := ["head", [0.05, 0.06, 0.14], [-0.5, 0.75, -0.35], [-0.2, 0.0, -1], [1, -0.7, 0.2]]
	const AWAY := ["head", [0.4, 0.14, 0.34], [0.25, 0.9, 0.3], [-0.3, 0.1, -0.8], [1, -0.8, 0]]
	const PAN := ["spine.003", [-0.26, -0.12, 0.2], [-0.5, 0.0, 0.85], [0, -1, 0], [-1, -0.6, -0.4]]
	const PAN_LOW := ["spine.003", [-0.26, -0.2, 0.22], [-0.5, -0.1, 0.85], [0, -1, 0], [-1, -0.6, -0.4]]
	const PAN_UP := ["spine.003", [-0.25, -0.02, 0.22], [-0.5, 0.2, 0.85], [0, -1, 0.1], [-1, -0.6, -0.4]]
	var fly := []
	for i in 13:
		var x := i / 12.0
		fly.append([1.3 + 0.75 * x, Vector3(0, 0.035 + 2.5 * x * (1.0 - x), 0.3), Vector3(-540.0 * x, 0, 0)])
	return [
		{"secs": 3.9, "keys": [[0.5, {"reach_r": PAN, "head": [14, -14]}], [0.8, {"reach_r": PAN_LOW}], [1.0, {"reach_r": PAN}], [1.2, {"reach_r": PAN_LOW, "hips_at": [0, -0.1, 0]}], [1.33, {"reach_r": PAN_UP, "hips_at": [0, -0.02, 0]}], [1.6, {"reach_r": PAN, "head": [-20, -12]}], [1.95, {"head": [6, -14]}], [2.07, {"reach_r": PAN, "head": [14, -14]}], [2.2, {"reach_r": PAN_LOW, "hips_at": [0, -0.09, 0]}], [2.5, {"reach_r": PAN, "hips_at": [0, -0.04, 0]}], [2.9, {"head": [-6, 6, 8]}], [3.3, {"head": [-4, 6, 6]}], [3.55, {"reach_r": null}]],
			"props": [{"make": Props.tortilla, "bone": "hand.R", "at": Vector3(0, 0.035, 0.3), "size": 0.42, "path": fly, "times": [[0.25, 3.45]]}]},
		{"secs": 3.4, "keys": [[0.55, {"arm_r": [4, 24], "fore_r": 40, "reach_l": KISS, "fist_l": 0.6, "head": [6, 0, 6]}], [0.95, {"head": [12, 0, 6]}], [1.1, {"head": [10, 0, 6]}], [1.4, {"reach_l": AWAY, "fist_l": 0.0, "head": [-14, 10, -6], "chest": [-8, 8]}], [2.3, {"head": [-12, 10, -8]}], [2.75, {"reach_l": null}]]},
	]


# --- A mouthful from the gourd, and a hiccup. / The floor moves again.
static func _suika() -> Array:
	const DRINK := ["head", [0.07, 0.03, 0.2], [-0.9, 0.1, 0.1], [0.05, 0.85, 0.5], [1, 0.1, 0.4]]
	const WIPE := ["head", [-0.05, -0.05, 0.16], [0.85, 0.25, 0.1], [0, 0.2, 1], [-1, -0.3, 0.2]]
	var gulp := func(_i: int) -> Array: return [[0.0, {"head": [-28, 0, 0]}], [0.17, {"head": [-23, 0, 0]}]]
	return [
		{"secs": 5.2, "keys": [[0.75, {"reach_l": DRINK, "fist_l": 0.8, "head": [-24, 0], "chest": [-10, 0], "spine": [-6, 0]}]] + _again(0.95, 0.34, 4, gulp) + [[2.6, {"reach_l": null, "head": [4, 0, 6], "chest": [4, 0], "spine": [6, 0]}], [2.95, {"reach_r": WIPE, "fist_r": 0.9}], [3.25, {"head": [2, -14, 6]}], [3.6, {"reach_r": null, "head": [2, 4, 4]}], [4.0, {"hips_at": [0, -0.05, 0], "head": [4, 4, 4]}], [4.08, {"hips_at": [0, 0.02, 0], "chest": [-10, 0], "head": [-10, 4, 8]}], [4.35, {"hips_at": [0, -0.05, 0], "chest": [4, 0], "head": [6, 4, 10]}]]},
		{"secs": 4.8, "keys": [[0.6, {"hips": [0, 0, -9], "hips_at": [0.07, -0.05, 0], "spine": [4, 0, -9], "head": [4, 0, -14], "arm_l": [10, 40]}], [1.3, {"hips": [0, 0, 11], "hips_at": [-0.09, -0.04, 0], "spine": [-4, 0, 11], "head": [-8, 0, 16], "arm_l": [10, 80], "arm_r": [10, 40]}], [1.85, {"spin": [0, 0, 11], "leg_l": [18, 34], "shin_l": 30, "arm_l": [20, 116], "arm_r": [20, 70], "fore_l": 20, "fore_r": 20}], [2.1, {"spin": [0, 0, 13], "arm_l": [60, 116], "arm_r": [-30, 80]}], [2.35, {"spin": [0, 0, 11], "arm_l": [-30, 116], "arm_r": [60, 80]}],
			[2.7, {"spin": [0, 0, 0], "leg_l": null, "shin_l": null, "hips": [0, 0, -5], "hips_at": [0.05, -0.12, 0], "spine": [16, 0, -5], "head": [6, 0, -6], "arm_l": [30, 50], "arm_r": [30, 50]}], [3.3, {"hips": [0, 0, 0], "hips_at": [0, -0.04, 0], "spine": [-4, 0, 0], "head": [-10, 0, 10], "arm_l": [10, 24], "arm_r": [10, 24]}], [4.0, {"head": [6, 0, -8]}]]},
	]


# --- It only counts if you spin. / Dew break: down in one, crushed, gone.
static func _trickshot() -> Array:
	const CAN := ["head", [0.12, -0.17, 0.22], [-0.7, 0.3, -0.35], [-0.5, 0.0, -0.8], [1, -0.4, 0.2]]
	const TIP := ["head", [0.07, -0.12, 0.25], [-0.75, 0.0, -0.4], [-0.45, 0.35, -0.75], [1, 0.0, 0.3]]
	const CRUSH := ["spine.003", [0.24, 0.1, 0.34], [-0.4, 0.3, 0.8], [-0.8, 0, -0.4], [1, -0.8, 0]]
	const TOSS := ["spine.003", [0.42, 0.3, 0.0], [0.6, 0.7, -0.4], [0.3, 0.5, -0.8], [1, -0.3, -0.4]]
	var dew := func() -> Node3D: return Kit2.group([Kit2.part(Kit2.tube(0.033, 0.033, 0.115, 16), Kit.matte(Color("5fd035"), 0.35), Vector3.ZERO, Vector3(90, 0, 0)), Kit2.part(Kit2.tube(0.034, 0.034, 0.035, 16), Kit.matte(Color("d8262c"), 0.35), Vector3(0, 0, 0.012), Vector3(90, 0, 0)),
		Kit2.part(Kit2.tube(0.028, 0.028, 0.125, 16), Kit.matte(Color("c9ced6"), 0.3), Vector3.ZERO, Vector3(90, 0, 0))])
	var flat := func() -> Node3D:
		var n: Node3D = dew.call()
		n.scale = Vector3(1.25, 0.8, 0.35)
		return Kit2.group([n])
	return [
		{"secs": 2.7, "keys": [[0.4, {"hips_at": [0, -0.2, 0], "spine": [16, -14], "head": [-10, 28]}], [0.55, {"hips_at": [0, -0.21, 0], "spin": [-14, 0, 0]}], [0.72, {"up": true, "hips_at": [0, 0, 0], "spine": [2, -14], "leg_l": [30, 10], "leg_r": [10, 10], "shin_l": 60, "shin_r": 50, "foot_l": 30, "foot_r": 30, "spin": [40, 0, 0], "move": [0, 0.2, 0]}], [0.95, {"spin": [180, 0, 0], "move": [0, 0.32, 0]}], [1.2, {"spin": [325, 0, 0], "move": [0, 0.18, 0]}],
			[1.34, {"spin": [360, 0, 0], "move": [0, 0, 0], "hips_at": [0, -0.16, 0], "up": null, "leg_l": null, "leg_r": null, "shin_l": null, "shin_r": null, "foot_l": null, "foot_r": null, "spine": [14, -14], "head": [-6, 28]}], [1.7, {"hips_at": [0, -0.04, 0], "spine": [4, -14], "head": [-2, 28]}], [2.0, {"head": [-10, 34, 8]}], [2.3, {"head": [4, 30, 0]}]]},
		{"secs": 4.6, "keys": [[0.6, {"reach_l": CAN, "fist_l": 0.7, "head": [2, 20]}], [0.95, {"reach_l": TIP, "head": [-20, 18], "chest": [-8, -10]}], [1.9, {"head": [-26, 18]}], [2.4, {"reach_l": CRUSH, "head": [16, 34], "chest": [2, -12]}], [2.62, {"fist_l": 1.0, "chest": [8, -12]}], [2.9, {"head": [14, 36]}], [3.15, {"reach_l": TOSS, "fist_l": 0.0, "head": [-4, 44]}], [3.5, {"reach_l": TOSS, "head": [0, 28]}], [3.9, {"reach_l": null}]],
			"props": [{"make": dew, "bone": "hand.L", "at": Vector3(0, -0.03, 0.0), "size": 1.25, "times": [[0.4, 2.6]]}, {"make": flat, "bone": "hand.L", "at": Vector3(0, -0.03, 0.0), "size": 1.25, "times": [[2.6, 3.1]]}]},
	]


# --- They are watching. Left. Right. Above. / Looks for the next job on his phone, and declines.
static func _foxtrot() -> Array:
	const PHONE := ["spine.003", [0.1, 0.12, 0.38], [-0.3, 0.85, 0.35], [-0.1, 0.4, -0.9], [0.9, -0.9, 0]]
	const DOWN := ["hips", [0.26, 0.05, 0.12], [0, -0.6, 0.8], [-1, 0, 0], [0.8, -0.3, -0.7]]
	var swipe := func(i: int) -> Array: return [[0.0, {"fist_l": 0.45, "head": [22, 14, 3]}], [0.12, {"fist_l": 0.25, "head": [20, 12 + i, 3]}]]
	return [
		{"secs": 4.6, "keys": [[0.35, {"hips_at": [0, -0.13, 0], "spine": [16, 12], "head": [-12, 24]}], [0.6, {"head": [-10, 52], "chest": [6, 24]}], [1.3, {"head": [-10, 54]}], [1.55, {"head": [-10, -58], "chest": [6, -14]}], [2.3, {"head": [-10, -60]}], [2.6, {"head": [-46, -14], "hips_at": [0, -0.18, 0]}], [3.2, {"head": [-46, -4]}], [3.45, {"head": [-2, -20], "hips_at": [0, -0.08, 0]}], [3.9, {"hips_at": [0, -0.05, 0], "chest": [10, 10]}]]},
		{"secs": 4.8, "keys": [[0.6, {"reach_l": PHONE, "fist_l": 0.35, "head": [22, 14, 0]}]] + _again(1.0, 0.42, 4, swipe) + [[2.8, {"head": [14, 14, 0]}], [3.0, {"head": [14, 0, 0]}], [3.2, {"head": [14, 24, 0]}], [3.4, {"head": [14, 2, 0]}], [3.8, {"reach_l": DOWN, "head": [-6, -20]}], [4.2, {"reach_l": null}]],
			"props": [{"make": _phone, "bone": "hand.L", "at": Vector3(0.02, -0.035, 0.0), "times": [[0.45, 3.85]]}]},
	]


static func _phone() -> Node3D:
	var glass := Kit.bar(Vector3(0.13, 0.004, 0.06), Kit.glow(Color("49ff9a"), 1.2))
	glass.position.y = -0.007
	return Kit2.group([Kit.bar(Vector3(0.15, 0.012, 0.072), Kit.matte(Color("15161a"), 0.4)), glass])


# --- Pushes his glasses up with one finger. / Do the Harlem Shake.
static func _frank() -> Array:
	const BRIDGE := ["head", [-0.035, 0.02, 0.215], [0.3, 0.85, -0.42], [0.1, -0.2, -1], [-1, -0.7, 0.1]]
	const BRIDGE_UP := ["head", [-0.035, 0.036, 0.21], [0.3, 0.85, -0.42], [0.1, -0.2, -1], [-1, -0.7, 0.1]]
	var shake := func(i: int) -> Array:
		var s := 1.0 if i % 2 == 0 else -1.0
		return [[0.0, {"hips": [-12, 0, 5 * s], "hips_at": [-0.05 * s, -0.17, 0.05], "spine": [14, 0, -9 * s], "chest": [8, 16 * s, -6 * s], "head": [-6, -10 * s, 14 * s], "arm_l": [60 + 44 * s, 44], "arm_r": [60 - 44 * s, 44], "fore_l": 90 - 30 * s, "fore_r": 90 + 30 * s, "fist_l": 0.5, "fist_r": 0.5}], [0.13, {"hips": [12, 0, 0], "hips_at": [0, -0.11, -0.05], "head": [12, 0, 0]}]]
	return [
		{"secs": 3.8, "keys": [[0.6, {"reach_r": BRIDGE, "fist_r": 1, "two_r": 1, "head": [12, 0, 0]}], [0.95, {"reach_r": BRIDGE_UP, "head": [-6, 0, 0], "chest": [-6, 0]}], [1.7, {"head": [-10, 0, 9]}], [2.2, {"reach_r": null, "head": [-10, 10, 10]}], [2.6, {"head": [-2, -14, -4]}], [2.85, {"head": [-2, 14, -4]}], [3.1, {"head": [-2, -10, -2]}]]},
		{"secs": 4.6, "keys": [[0.4, {"head": [16, 0]}], [0.7, {"head": [16, 0], "hips_at": [0, -0.08, 0]}]] + _again(0.95, 0.27, 11, shake) + [[4.1, {"hips_at": [0, -0.02, 0], "spine": [2, 0], "head": [-6, 0, 0]}]]},
	]


# --- Up on his toes for the big one: twinkle, twinkle. / Hit his head on a block that isn't there.
static func _grand_dad() -> Array:
	var toes := func(i: int) -> Array:
		var a := "l" if i % 2 == 0 else "r"
		var b := "r" if i % 2 == 0 else "l"
		return [[0.0, {"up": true, "hips_at": [0.02 if i % 2 == 0 else -0.02, 0.05, 0], "leg_" + a: [26, 6], "shin_" + a: 44, "foot_" + a: 46, "leg_" + b: [2, 4], "shin_" + b: 6, "foot_" + b: 42, "head": [-10, 0, 5 if i % 2 == 0 else -5]}]]
	return [
		{"secs": 3.8, "keys": [[0.4, {"arm_l": [96, 30], "arm_r": [100, 24], "fore_l": 50, "fore_r": 40, "fist_l": 0.1, "spine": [-4, 0]}]] + _again(0.6, 0.12, 18, toes) + [[2.95, {"up": null, "leg_l": null, "leg_r": null, "shin_l": null, "shin_r": null, "foot_l": null, "foot_r": null, "hips_at": [0, -0.06, 0], "arm_l": [30, 60], "head": [-4, 0, 0]}]]},
		{"secs": 3.4, "keys": [[0.35, {"hips_at": [0, -0.13, 0], "spine": [12, 0], "arm_l": [-30, 24], "head": [-14, 0]}], [0.55, {"up": true, "hips_at": [0, 0, 0], "spine": [-4, 0], "arm_l": [174, 6], "fore_l": 4, "fist_l": 1, "leg_l": [50, 8], "shin_l": 80, "leg_r": [-14, 8], "shin_r": 40, "foot_l": 20, "foot_r": 40, "move": [0, 0.3, 0], "head": [-22, 0]}], [0.68, {"move": [0, 0.36, 0]}], [0.95, {"up": null, "move": [0, 0, 0], "hips_at": [0, -0.13, 0], "spine": [14, 0], "leg_l": null, "shin_l": null, "leg_r": null, "shin_r": null, "foot_l": null, "foot_r": null, "arm_l": [60, 40], "fore_l": 40, "head": [10, 0]}],
			[1.25, {"hips_at": [0, -0.02, 0], "spine": [0, 0], "head": [-30, 0, 0]}], [1.9, {"head": [-32, 10, 8]}], [2.3, {"head": [0, 10, 12], "arm_l": [40, 50], "fore_l": 100, "fist_l": 0.0}], [2.8, {"head": [0, -6, 10]}]]},
	]


# --- The dance emote, one tick after the other. / The think emote.
static func _pker() -> Array:
	const CHIN := ["head", [0.03, -0.045, 0.16], [-0.55, 0.65, -0.2], [0, 0.5, -0.8], [0.8, -1, 0.2]]
	var step := func(i: int) -> Array:
		var s := 1.0 if i % 2 == 0 else -1.0
		var pose := {"hips": [0, 14 * s, 5 * s], "hips_at": [-0.07 * s, -0.09, 0], "chest": [0, -12 * s, 0], "head": [0, 12 * s, 0], "arm_l": [10, 88] if s > 0 else [60, 10], "fore_l": 8 if s > 0 else 100, "arm_r": [60, 10] if s > 0 else [10, 88], "fore_r": 100 if s > 0 else 8, "fist_l": 0.9}
		return [[0.0, pose], [0.26, pose]]
	return [
		{"secs": 4.8, "keys": _again(0.35, 0.44, 9, step)},
		{"secs": 4.6, "keys": [[0.6, {"reach_l": CHIN, "fist_l": 0.7, "head": [8, 6, 6], "arm_r": [30, 4], "fore_r": 80}], [1.4, {"head": [-14, 14, 8]}], [2.4, {"head": [-14, -16, 6]}], [3.0, {"head": [6, 0, 0]}], [3.2, {"head": [12, 0, 0]}], [3.4, {"head": [2, 0, 0]}], [3.8, {"reach_l": null}]]},
	]


# --- Curls his axes, because arm day is every day. / Pulls the microphone close, so nobody misses it.
static func _tyler1() -> Array:
	const MIC := ["head", [0.14, -0.02, 0.17], [-0.6, 0.2, 0.3], [-0.6, 0.0, -0.8], [1, -0.5, 0.2]]
	var curl := func(i: int) -> Array:
		var l := i % 2 == 0
		return [[0.0, {"arm_l": [16, 14] if l else [-2, 16], "fore_l": 138 if l else 8, "arm_r": [-2, 16] if l else [16, 14], "fore_r": 8 if l else 138, "chest": [-6, 8 if l else -8], "head": [12, 22 if l else -22, 0]}], [0.18, {"fore_l": 144 if l else 6, "fore_r": 6 if l else 144}]]
	var yell := func(i: int) -> Array: return [[0.0, {"head": [-6, 0, 5 if i % 2 == 0 else -5], "chest": [14, 0], "jaw": 26}], [0.07, {"head": [-10, 0, 0], "chest": [11, 0], "jaw": 22}]]
	return [
		{"secs": 4.6, "keys": _again(0.5, 0.58, 6, curl) + [[4.0, {"chest": [-14, 0], "head": [-10, 0], "arm_l": [0, 50], "arm_r": [0, 50], "fore_l": 60, "fore_r": 60}]]},
		{"secs": 4.2, "keys": [[0.6, {"reach_l": MIC, "fist_l": 0.6, "head": [4, 10, 0]}], [1.1, {"head": [2, 0, 0], "chest": [-10, 0], "spine": [-6, 0], "jaw": 6}], [1.35, {"spine": [16, 0], "chest": [12, 0], "head": [-8, 0, 0], "jaw": 26, "arm_r": [-30, 50], "fore_r": 60, "hips_at": [0, -0.12, 0]}]] + _again(1.45, 0.14, 9, yell) + [[2.9, {"jaw": 0, "spine": [4, 0], "chest": [4, 0], "head": [6, 0, 0], "hips_at": [0, -0.05, 0]}], [3.5, {"reach_l": null}]], "hide": [["L", 0.25, 3.9]]},
	]


# --- One more mail to answer; his face goes into his hand. / Swirls the milk like a good wine, and holds it up to the light.
static func _yandere_dev() -> Array:
	const FACE := ["head", [-0.03, 0.05, 0.19], [0.45, 0.85, 0], BACK, [-0.9, -0.8, 0.2]]
	var swirl := func(_i: int) -> Array: return [[0.0, {"arm_l": [70, 18], "fore_l": 62}], [0.13, {"arm_l": [72, 23], "fore_l": 54}], [0.26, {"arm_l": [66, 29], "fore_l": 58}], [0.39, {"arm_l": [64, 23], "fore_l": 68}]]
	var no := func(i: int) -> Array: return [[0.0, {"head": [24, 13 if i % 2 == 0 else -13, 0]}]]
	return [
		{"secs": 4.4, "keys": [[0.5, {"head": [-10, 0, 0], "chest": [-8, 0]}], [0.95, {"chest": [10, 0], "spine": [10, 0], "head": [22, 0, 0], "reach_r": FACE, "fist_r": 0.12}]] + _again(1.4, 0.26, 5, no) + [[2.9, {"head": [24, 0, 0], "chest": [4, 0]}], [3.3, {"reach_r": ["head", [-0.03, -0.05, 0.19], [0.45, 0.85, 0], BACK, [-0.9, -0.8, 0.2]], "head": [10, 0, 0]}], [3.7, {"reach_r": null}]]},
		{"secs": 4.6, "keys": [[0.7, {"arm_l": [66, 22], "fore_l": 62, "head": [-8, 24, 6], "chest": [-6, 4]}]] + _again(0.95, 0.52, 4, swirl) + [[3.2, {"arm_l": [78, 20], "fore_l": 66, "head": [-14, 22, -8]}], [3.7, {"head": [-10, 22, -8]}], [4.0, {"head": [4, 6, 0]}]]},
	]


# --- Breathes out, and watches it go. / Washes behind her ear.
static func _yani() -> Array:
	const LICK := ["head", [-0.09, -0.05, 0.19], [0.6, 0.7, 0.0], [0.1, 0.2, -1], [-1, -0.7, 0.1]]
	const EAR := ["head", [-0.13, 0.24, 0.08], [0.5, 0.6, -0.6], [0.6, -0.6, -0.5], [-1, 0.0, 0.3]]
	const EAR_DOWN := ["head", [-0.16, 0.1, 0.14], [0.5, 0.7, -0.4], [0.6, -0.2, -0.7], [-1, -0.2, 0.3]]
	const HIP := ["hips", [-0.2, 0.12, 0.06], [0.45, -0.25, 0.8], [1, 0, -0.3], [-1, 0.1, -0.5]]
	var smoke := []
	for i in 9:
		smoke.append([1.75 + i * 0.09, "head", Vector3(0.0, -0.01, 0.17), Color(0.86, 0.86, 0.9, 0.42), 2, 0.75])
	var wash := func(_i: int) -> Array: return [[0.0, {"reach_r": EAR, "head": [16, 12, 12]}], [0.24, {"reach_r": EAR_DOWN, "head": [10, 8, 6]}]]
	return [
		{"secs": 4.6, "keys": [[0.6, {"reach_r": HIP, "fist_r": 0.3, "hips": [0, 0, 7], "hips_at": [-0.05, -0.04, 0], "spine": [2, 0, -6], "head": [4, -8, 0]}], [1.4, {"chest": [-10, 0], "head": [-6, -10, 0]}], [1.8, {"chest": [2, 0], "head": [-24, 14, 4]}], [2.6, {"chest": [8, 0], "head": [-20, 18, 6]}], [3.5, {"head": [-22, 10, 8]}], [4.0, {"reach_r": null}]], "puffs": smoke},
		{"secs": 4.8, "keys": [[0.6, {"reach_r": LICK, "fist_r": 0.75, "head": [8, -10, 8]}], [0.8, {"head": [2, -10, 8]}], [1.0, {"head": [9, -10, 8]}], [1.2, {"head": [2, -10, 8]}]] + _again(1.6, 0.5, 4, wash) + [[3.75, {"reach_r": LICK, "head": [6, -8, 4]}], [4.2, {"reach_r": null, "head": [-6, 0, 0]}]]},
	]


# --- Digs about in his ear, has a look at what came out, and flicks it away. / Rubs his belly with both hands, and up it comes.
static func _ogreman() -> Array:
	const EAR := ["head", [-0.33, 0.15, 0.02], [1, 0.1, -0.1], [0.1, -0.3, 1], [-1, -0.7, 0]]
	const EAR_IN := ["head", [-0.31, 0.12, 0.05], [1, 0.0, -0.2], [0.1, -0.3, 1], [-1, -0.9, 0.2]]
	const LOOK := ["head", [-0.12, -0.12, 0.5], [0.5, 0.8, -0.2], [0.2, 0.1, -1], [-1, -0.8, 0]]
	var dig := func(i: int) -> Array:
		return [[0.0, {"reach_r": EAR_IN, "head": [4, -6, 12]}], [0.16, {"reach_r": EAR, "head": [6, -6, 16 if i % 2 else 14]}]]
	var rub := func(_i: int) -> Array:
		return [[0.0, {"reach_l": ["hips", [0.17, 0.3, 0.42], [-0.8, 0.2, 0.2], BACK], "reach_r": ["hips", [-0.17, 0.12, 0.42], [0.8, 0.2, 0.2], BACK]}], [0.35, {"reach_l": ["hips", [0.17, 0.12, 0.42], [-0.8, 0.2, 0.2], BACK], "reach_r": ["hips", [-0.17, 0.3, 0.42], [0.8, 0.2, 0.2], BACK]}]]
	return [
		{"secs": 5.4, "keys": [[0.6, {"reach_r": EAR, "head": [4, -6, 12], "chest": [0, 4]}]] + _again(0.9, 0.34, 4, dig) + [[2.8, {"reach_r": LOOK, "head": [16, -10, 0]}], [3.4, {"head": [18, -6, -6]}], [3.9, {"head": [14, -12, 4]}],
			[4.2, {"reach_r": null, "arm_r": [62, 60], "fore_r": 20, "head": [0, -34, 0]}], [4.7, {"arm_r": [40, 50], "fore_r": 40}]]},
		{"secs": 5.6, "keys": [[0.5, {"chest": [-6, 0], "spine": [-4, 0], "head": [10, 0, 0]}]] + _again(0.7, 0.7, 4, rub) + [[3.6, {"chest": [6, 0], "head": [12, 0, 0]}], [3.95, {"chest": [-12, 0], "spine": [-6, 0], "head": [-16, 6, 0]}], [4.5, {"head": [-12, -6, 0]}], [4.9, {"reach_l": null, "reach_r": null, "head": [0, 0, 0]}]],
			"puffs": [[3.95, "head", Vector3(0, -0.02, 0.36), Color(0.6, 0.75, 0.25, 0.45), 10, 1.6]]},
	]


# --- Combs his hair, front to back, and looks whether it sits. / Puts his collar straight, and then a pose, as everybody does where he comes from.
static func _josuke() -> Array:
	const FRONT := ["head", [-0.07, 0.2, 0.24], [0.8, 0.5, -0.1], [0.1, -0.9, -0.4], [-1, -0.3, 0.3]]
	const TOP := ["head", [-0.07, 0.25, 0.08], [0.8, 0.3, -0.5], [0.1, -1, 0.0], [-1, -0.1, 0.1]]
	const SIDE := ["head", [-0.17, 0.1, -0.04], [0.2, 0.5, -0.9], [1, -0.1, 0.1], [-1, -0.2, 0.0]]
	const LAPEL_R := ["spine.003", [-0.1, 0.1, 0.18], [0.5, 0.8, 0], BACK]
	const LAPEL_L := ["spine.003", [0.1, 0.1, 0.18], [-0.5, 0.8, 0], BACK]
	const FACE := ["head", [-0.03, 0.02, 0.2], [0.35, 0.9, 0], BACK, [-1, -0.3, 0.2]]
	var stroke := func(i: int) -> Array:
		return [[0.0, {"reach_r": FRONT, "head": [6, -6, -4]}], [0.3, {"reach_r": TOP, "head": [10, -4, -2]}], [0.52, {"reach_r": SIDE, "head": [8, 10 if i % 2 else 4, 6]}]]
	var comb := func() -> Node3D:
		var parts := [Kit2.part(Kit.bar(Vector3(0.012, 0.02, 0.17), Kit.matte(Color("20222a"), 0.4)).mesh, Kit.matte(Color("20222a"), 0.4), Vector3(0, 0, 0.06))]
		for i in 12:
			parts.append(Kit2.part(Kit.bar(Vector3(0.006, 0.028, 0.005), Kit.matte(Color("20222a"), 0.4)).mesh, Kit.matte(Color("20222a"), 0.4), Vector3(0, -0.02, -0.015 + i * 0.013)))
		return Kit2.group(parts)
	return [
		{"secs": 5.2, "keys": [[0.5, {"reach_r": FRONT, "fist_r": 0.8, "head": [6, -6, -4]}]] + _again(0.7, 0.8, 4, stroke) + [[4.1, {"reach_r": null, "head": [-4, 22, 6], "chest": [-6, 6]}], [4.6, {"head": [-4, -16, 4], "fist_r": null}]],
			"props": [{"make": comb, "times": [[0.3, 4.2]]}]},
		{"secs": 4.8, "keys": [[0.5, {"reach_l": LAPEL_L, "reach_r": LAPEL_R, "fist_l": 0.7, "fist_r": 0.7, "head": [14, 0, 0]}], [0.8, {"chest": [-10, 0], "spine": [-4, 0]}], [1.0, {"chest": [-4, 0], "head": [0, 0, 0]}], [1.25, {"chest": [-10, 0]}], [1.5, {"chest": [-4, 0]}],
			[2.1, {"reach_r": FACE, "fist_r": 0.05, "reach_l": null, "arm_l": [-30, 48], "fore_l": 76, "fist_l": 0.1, "hips": [0, 14, 8], "hips_at": [0.06, -0.05, 0], "spine": [-6, 10, -8], "chest": [-10, 16, -8], "head": [10, -28, 12]}], [3.6, {"head": [12, -30, 15]}], [4.1, {"reach_r": null}]]},
	]


# --- Finger up, hand on his hip, and that smile. / Looks round, further than anybody's neck goes, and back as if nothing had been.
static func _rewrite_sonic() -> Array:
	const POSE := {"hips": [0, 0, -3], "spine": [-3, 0, 2], "chest": [-3, 0, 0], "head": [2, 0, 0], "arm_r": [-14, 52, 0], "fore_r": [122, 70, 0], "hand_r": [24, 0, 0], "fist_r": 0.6, "arm_l": [36, 72, 0], "fore_l": [90, -72, 0], "fist_l": 1.0, "two_l": 1.0}
	return [
		{"secs": 4.2, "keys": [[0.5, POSE], [1.2, {"head": [4, 0, 5]}], [1.9, {"head": [2, 0, -4]}], [2.6, {"head": [4, 0, 5]}], [3.4, {"head": [2, 0, 0]}]]},
		{"secs": 4.6, "keys": [[0.7, {"head": [0, 60, 0]}], [1.6, {"head": [0, 150, 0]}], [2.6, {"head": [6, 180, 8]}], [3.2, {"head": [6, 180, 8]}], [3.3, {"head": [0, 0, 0]}], [3.7, {"head": [0, 0, 10]}]]},
	]


# --- Sits down in the air and thinks about nothing. / Looks round whether anybody is watching, and has a little something for his nerves.
static func _yoda() -> Array:
	const LOTUS := {"up": true, "hips_at": [0, -0.2, 0], "hips": [0, 0], "spine": [2, 0], "chest": [0, 0], "head": [10, 0, 0], "leg_l": [78, 44, 30], "leg_r": [78, 44, 30], "shin_l": 118, "shin_r": 118, "arm_l": [34, 30], "arm_r": [34, 30], "fore_l": 50, "fore_r": 50, "fist_l": 0.3}
	const NECK := {"head": [-12, -8, -28], "arm_l": [104, 34], "fore_l": 134, "fist_l": 1.0}
	return [
		{"secs": 5.4, "hide": ["R"], "keys": [[0.4, {"hips_at": [0, -0.12, 0], "spine": [18, 0], "head": [8, 0, 0]}], [1.1, LOTUS.merged({"move": [0, 0.35, 0]})], [2.0, {"move": [0, 0.45, 0], "head": [14, 0, 2]}], [3.0, {"move": [0, 0.35, 0], "head": [10, 0, -2]}], [3.9, {"move": [0, 0.45, 0]}], [4.8, {"move": [0, 0, 0]}]],
			"puffs": [[1.2, "", Vector3(0, 0.15, 0), Color(0.6, 1.0, 0.7, 0.3), 6, 0.5], [2.4, "", Vector3(0, 0.15, 0), Color(0.6, 1.0, 0.7, 0.3), 6, 0.5], [3.6, "", Vector3(0, 0.15, 0), Color(0.6, 1.0, 0.7, 0.3), 6, 0.5]]},
		{"secs": 4.9, "keys": [[0.4, {"head": [-8, 52, 0]}], [0.9, {"head": [-8, 52, 0]}], [1.3, {"head": [-8, -50, 0]}], [1.7, {"head": [-8, -50, 0], "arm_l": [60, 40], "fore_l": 90, "fist_l": 1.0}], [2.1, NECK], [2.7, NECK], [3.0, {"head": [-34, 0, 10], "chest": [-8, 0], "arm_l": [10, 30], "fore_l": 30}], [3.8, {"head": [-30, 0, -12], "spine": [6, 0, 6]}], [4.3, {"head": [-10, 0, 4]}]],
			"props": [{"make": func() -> Node3D: return Kit.model("syringe"), "bone": "hand.L", "at": Vector3(0, 0, 0.05), "size": 1.25, "times": [[1.6, 2.9]]}]},
	]


# --- Beckons with one claw, the sword hanging. / Points ahead, lowers it, and lets the sword hang. (Frames of his sprites, see parts/knight_frames.gd.)
static func _roaring_knight() -> Array:
	const Frames := preload("res://src/roster/parts/knight_frames.gd")
	var is_up := {"up": true}
	var come := Frames.pose("beckon", 0.0, is_up)
	var closer := come.merged({"fore_r": (come.fore_r as Vector3) + Vector3(26, 0, 0), "fist_r": Vector3(0.6, come.fist_r.y, come.fist_r.z)}, true) # The rest of it is how big his arm and head are.
	return [
		{"secs": 5.2, "steps": true, "keys": [[0.5, Frames.pose("hang", 0.0, is_up)], [1.1, come], [1.8, closer], [2.0, come], [2.3, closer], [2.5, come], [3.6, closer], [3.8, come], [4.4, Frames.pose("hang", 0.0, is_up)]]},
		{"secs": 4.8, "steps": true, "keys": [[0.4, Frames.pose("low", 0.0, is_up)], [0.7, Frames.pose("point", 0.0, is_up)], [2.6, Frames.pose("idle", 0.0, is_up)], [3.0, Frames.pose("hang", 0.0, is_up)]]},
	]


# --- One arm, the other arm, both arms. / Strokes his beard, and agrees with himself.
static func _zangief() -> Array:
	const BEARD := ["head", [-0.03, -0.05, 0.225], [0.55, 0.6, -0.1], [0.0, 0.3, -1], [-1, -0.8, 0.1]]
	const BEARD_LOW := ["head", [-0.04, -0.17, 0.24], [0.6, 0.35, -0.1], [0.0, 0.5, -0.9], [-1, -0.8, 0.1]]
	const HIP_L := ["hips", [0.19, 0.13, 0.05], [-0.45, -0.25, 0.8], [-1, 0, -0.3], [1, 0.1, -0.5]]
	return [
		{"secs": 5.4, "keys": [[0.6, {"arm_l": [6, 92], "fore_l": [128, -90, 0], "fist_l": 1, "arm_r": [-10, 40], "fore_r": 70, "chest": [-4, 14, 0], "head": [2, 40, 0], "hips": [0, 8, 0]}], [0.85, {"fore_l": [138, -90, 0]}], [1.05, {"fore_l": [126, -90, 0]}], [1.3, {"fore_l": [138, -90, 0]}], [1.9, {"arm_r": [6, 92], "fore_r": [128, -90, 0], "fist_r": 1, "arm_l": [-10, 40], "fore_l": 70, "chest": [-4, -14, 0], "head": [2, -40, 0], "hips": [0, -8, 0]}], [2.15, {"fore_r": [138, -90, 0]}], [2.35, {"fore_r": [126, -90, 0]}], [2.6, {"fore_r": [138, -90, 0]}],
			[3.2, {"arm_l": [4, 98], "arm_r": [4, 98], "fore_l": [130, -90, 0], "fore_r": [130, -90, 0], "chest": [-16, 0, 0], "spine": [2, 0], "head": [-8, 0, 0], "hips": [0, 0, 0], "hips_at": [0, -0.12, 0]}], [3.5, {"fore_l": [140, -90, 0], "fore_r": [140, -90, 0]}], [4.4, {"fore_l": [136, -90, 0], "fore_r": [136, -90, 0], "head": [-12, 0, 0]}]]},
		{"secs": 5.0, "keys": [[0.65, {"reach_r": BEARD, "reach_l": HIP_L, "fist_r": 0.35, "fist_l": 0.3, "head": [-2, 8, 4], "spine": [4, 0], "chest": [-4, 0]}], [1.2, {"reach_r": BEARD_LOW, "head": [-8, 10, 4]}], [1.6, {"reach_r": BEARD}], [2.2, {"reach_r": BEARD_LOW, "head": [-6, -6, 6]}], [2.7, {"reach_r": BEARD, "head": [2, 0, 0]}], [2.95, {"head": [10, 0, 0]}], [3.2, {"head": [-2, 0, 0]}], [3.45, {"head": [10, 0, 0]}], [3.7, {"head": [-4, 0, 0]}], [4.2, {"reach_r": null, "reach_l": null}]]},
	]


# --- Takes the watch out of his sash, looks, and shakes his head over how late it is. / Draws a hand's breadth of the blade, and pushes it home with his thumb.
static func _vergil() -> Array:
	const WATCH := ["spine.003", [-0.05, -0.02, 0.36], [0.5, 0.6, 0.5], [0.0, 0.5, -1], [-1, -0.8, 0.1]]
	const HILT := ["hips", [0.02, 0.22, 0.3], [0.5, -0.1, 0.8], [0.6, -0.4, 0], [-1, -0.4, -0.3]]
	const DRAWN := ["hips", [-0.06, 0.27, 0.4], [0.5, -0.1, 0.8], [0.6, -0.4, 0], [-1, -0.4, -0.3]]
	return [
		{"secs": 5.0, "keys": [[0.7, {"reach_r": WATCH, "fist_r": 0.6, "head": [22, -10, 0]}], [2.2, {"head": [26, -10, 0], "chest": [4, 0]}], [2.7, {"head": [16, 6, 0]}], [3.0, {"head": [16, -16, 0]}], [3.3, {"head": [16, 6, 0]}], [4.2, {"reach_r": null, "fist_r": null, "head": [0, 0, 0]}]]},
		{"secs": 4.6, "keys": [[0.6, {"arm_l": [40, -6], "fore_l": 74, "reach_r": HILT, "fist_r": 0.9, "head": [12, 12, 0]}], [1.3, {"reach_r": DRAWN}], [2.6, {"head": [18, 14, 4]}], [2.85, {"reach_r": HILT, "head": [6, 0, 0]}], [3.8, {"reach_r": null, "fist_r": null}]]},
	]


# --- Measures a wall that isn't there yet, one block at a time. / Holds up both arms, very pleased with it.
static func _steve() -> Array:
	var lay := func(i: int) -> Array:
		return [[0.0, {"spine": [18 - 7 * i, 0], "arm_l": [44 + 26 * i, 0], "fore_l": 70, "head": [8 - 7 * i, 0]}], [0.2, {"arm_l": [56 + 28 * i, 0], "fore_l": 10}]]
	return [
		{"secs": 4.4, "keys": _again(0.4, 0.75, 4, lay) + [[3.5, {"spine": [-4, 0], "chest": [-6, 0], "arm_l": [10, 40], "fore_l": 100, "head": [-10, 0, 10]}], [3.9, {"head": [-10, 0, -8]}]]},
		{"secs": 3.4, "keys": [[0.4, {"spine": [10, 0], "arm_l": [20, 20], "arm_r": [20, 20], "head": [10, 0, 0]}], [0.7, {"spine": [-8, 0], "chest": [-12, 0], "arm_l": [160, 24], "arm_r": [150, 30], "fore_l": 14, "fore_r": 20, "head": [-14, 0, 0]}], [2.6, {"head": [-10, 14, 0]}]]},
	]


# --- Mashes, loses, and can't believe it. / Explains to somebody with one finger what their problem is.
static func _lowtiergod() -> Array:
	const PAD_L := ["spine.003", [0.1, -0.06, 0.4], [-0.35, 0.25, 0.9], [-0.7, 0.6, -0.2], [1, -0.9, -0.1]]
	const PAD_R := ["spine.003", [-0.1, -0.06, 0.4], [0.35, 0.25, 0.9], [0.7, 0.6, -0.2], [-1, -0.9, -0.1]]
	var mash := func(i: int) -> Array:
		var s := 1.0 if i % 2 == 0 else -1.0
		return [[0.0, {"spine": [10 + 2 * i, 4 * s], "chest": [8, 6 * s], "head": [12, 0, -8 * s], "fist_l": 0.8, "fist_r": 0.3}], [0.11, {"fist_l": 0.3, "fist_r": 0.8}]]
	var pound := func(i: int) -> Array: return [[0.0, {"arm_r": [128, 10], "fore_r": 88}], [0.14, {"arm_r": [84, 4], "fore_r": 60}]]
	return [
		{"secs": 5.4, "keys": [[0.5, {"reach_l": PAD_L, "reach_r": PAD_R, "fist_l": 0.5, "fist_r": 0.5, "head": [12, 0]}]] + _again(0.8, 0.24, 8, mash) + [[2.95, {"spine": [0, 0], "chest": [0, 0], "head": [24, 0, 0]}], [3.3, {"reach_l": null, "reach_r": null, "arm_l": [60, 74], "arm_r": [60, 74], "fore_l": 60, "fore_r": 60, "fist_l": 0, "fist_r": 0, "spine": [-10, 0], "chest": [-12, 0], "head": [-18, 0, 0]}],
			[3.5, {"head": [-18, 22, 0]}], [3.7, {"head": [-18, -22, 0]}], [3.9, {"head": [-18, 18, 0]}], [4.4, {"arm_l": [8, 14], "arm_r": [8, 14], "head": [10, 0, 0], "chest": [4, 0], "spine": [4, 0]}]],
			"props": [{"make": GamePad.make, "bone": "spine.003", "at": Vector3(0, -0.03, 0.43), "turn": Vector3(-14, 0, 0), "size": 1.4, "times": [[0.45, 3.05]]}]},
		{"secs": 4.2, "keys": [[0.5, {"arm_l": [40, 30], "fore_l": 100, "fist_l": 0.4, "arm_r": [128, 10], "fore_r": 88, "fist_r": 0.9, "two_r": 0.5, "head": [-6, 0], "chest": [6, 0]}]] + _again(0.7, 0.3, 6, pound) + [[2.8, {"arm_r": [30, 66], "fore_r": 60, "fist_r": 0, "arm_l": [30, 66], "fore_l": 60, "fist_l": 0, "head": [-10, 0, 14], "chest": [-8, 0]}], [3.4, {"head": [-10, 0, -10]}]]},
	]


# --- Two fingers to the cigarette, a long breath, and the smoke goes up. / Nobody is looking: the crab.
static func _spy() -> Array:
	const CIG := ["head", [0.07, -0.03, 0.2], [-0.5, 0.75, -0.3], [-0.3, 0.1, -1.0], [0.6, -1.0, 0.1]]
	const CRAB := {"up": true, "hips_at": [0, -0.42, 0], "hips": [6, 0, 0], "leg_l": [74, 34], "leg_r": [74, 34], "shin_l": 112, "shin_r": 112, "foot_l": 30, "foot_r": 30, "spine": [6, 0], "chest": [4, 0], "head": [-44, 0, 0],
		"arm_l": [26, 66], "arm_r": [26, 66], "fore_l": 118, "fore_r": 118, "fist_l": 0.5, "fist_r": 0.5}
	var crawl := [[0.5, CRAB]]
	for i in 8:
		var s := 1.0 if i % 2 == 0 else -1.0
		crawl.append([0.7 + i * 0.22, {"move": [0.05 * s, 0, 0], "leg_l": [74 + 10 * s, 34], "leg_r": [74 - 10 * s, 34], "arm_l": [26, 66 + 10 * s], "arm_r": [26, 66 - 10 * s], "head": [-44, 0, 7 * s]}])
	crawl.append([2.55, {"move": [0, 0, 0]}])
	return [
		{"secs": 4.4, "keys": [[0.6, {"reach_l": CIG, "fist_l": 0.35, "head": [2, 6, 0]}], [1.5, {"chest": [-4, 0], "head": [-2, 8, 0]}], [2.0, {"reach_l": null, "arm_l": [40, 30], "fore_l": 100, "head": [-20, 14, -4], "chest": [-8, 4]}], [3.2, {"head": [-18, 16, -4]}], [3.8, {"fist_l": null}]],
			"puffs": [[2.05, "head", Vector3(0, -0.02, 0.2), Color(0.85, 0.84, 0.86, 0.5), 8, 0.9], [2.35, "head", Vector3(0, -0.02, 0.2), Color(0.85, 0.84, 0.86, 0.45), 8, 0.8], [2.65, "head", Vector3(0, -0.02, 0.2), Color(0.85, 0.84, 0.86, 0.4), 6, 0.7]]},
		{"secs": 3.4, "keys": crawl, "hide": ["R"]}]
