extends RefCounted
## How everybody dies when a blow kills them without throwing them: one act each, something only they would do. Written like the idle acts
## (src/ui/idles.gd says how), played by death.gd. A new fighter needs one, or they only fall over. Look at them with tools/check/deaths.tscn.
## Besides what idles.gd knows:
##   "cues": [[when, func(d: Death)], ...]   "each": func(d: Death, t: float) on every tick   "after": func(d: Death) before the next life
##   "leaves": false  no puff of smoke when the body goes: the act has seen to it
## They have Death.SECS (2.15) from the blow, so the body should lie still at about 1.6.

const Ae86 := preload("res://src/roster/parts/ae86_driving.gd")
const Death := preload("res://src/fighter/death.gd")
const Bricks := preload("res://src/roster/parts/bricks.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const Mud := preload("res://src/roster/parts/mud.gd")
const GamePad := preload("res://src/roster/parts/game_pad.gd")

const BACK := [0, 0, -1]
## Kneeling upright, sitting with the legs out, and flat on the belly: where poses that no foot stands in begin.
const KNEEL := {"up": true, "hips_at": [0, -0.46, 0], "leg_l": [10, 9], "leg_r": [2, 9], "shin_l": 100, "shin_r": 92, "foot_l": 40, "foot_r": 40}
const SIT := {"up": true, "hips_at": [0, -0.82, -0.1], "leg_l": [88, 16], "leg_r": [86, 14], "shin_l": 8, "shin_r": 14, "foot_l": 14, "foot_r": 10}
const BELLY := {"up": true, "hips": [87, 0, 0], "hips_at": [0, -0.82, 0.25], "spine": [0, 0], "chest": [2, 0], "head": [-4, 50, 0], "arm_l": [140, 40], "arm_r": [14, 24], "fore_l": 50, "fore_r": 16,
	"leg_l": [2, 9], "leg_r": [12, 8], "shin_l": 4, "shin_r": 22, "foot_l": 55, "foot_r": 55}


static func of(id: String) -> Array:
	var a := {}
	match id:
		"jotaro": a = _jotaro()
		"miku": a = _miku()
		"master_chief": a = _master_chief()
		"ae86": a = _ae86()
		"cyborg": a = _droyd()
		"dedede": a = _dedede()
		"epic_gamer": a = _epic_gamer()
		"flandre": a = _flandre()
		"flowery": a = _flowery()
		"freddy_fazbear": a = _freddy()
		"harambe": a = _harambe()
		"jerma": a = _jerma()
		"kled": a = _kled()
		"josuke": a = _josuke()
		"koishi": a = _koishi()
		"ogreman": a = _ogreman()
		"rat_chef": a = _rat_chef()
		"rewrite_sonic": a = _rewrite_sonic()
		"roaring_knight": a = _roaring_knight()
		"lowtiergod": a = _lowtiergod()
		"spy": a = _spy()
		"suika": a = _suika()
		"trickshot": a = _trickshot()
		"foxtrot": a = _foxtrot()
		"frank": a = _frank()
		"pink": a = _pink()
		"salamander": a = _salamander()
		"grand_dad": a = _grand_dad()
		"pker": a = _pker()
		"tyler1": a = _tyler1()
		"yandere_dev": a = _yandere_dev()
		"yani": a = _yani()
		"steve": a = _steve()
		"vergil": a = _vergil()
		"yoda": a = _yoda()
		"zangief": a = _zangief()
	if a.is_empty():
		return []
	a.stays = true
	return [a]


# --- For writing them ------------------------------------------------------------------------------------------------

static func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	return a.merged(b, true)


## The path of a body that tips over its own feet like a felled tree, faster and faster, from one angle to another.
## way: "back", "front", "left", "right". low: how thick it is when it lies, half of it. bounce: degrees it comes up again.
static func _topple(from: float, to: float, way: String, low := 0.13, bounce := 3.0, begin := 0.0, angle := 90.0, yaw := 0.0) -> Array:
	var out := [[from, [yaw, 0, 0] if begin == 0.0 else _tipped(way, begin, low, yaw)[0], [0, 0, 0] if begin == 0.0 else _tipped(way, begin, low, yaw)[1]]]
	for i in range(1, 11):
		var x := i / 10.0
		var p := _tipped(way, lerpf(begin, angle, x * x), low, yaw)
		out.append([lerpf(from, to, x), p[0], p[1], "line"])
	if bounce > 0.0:
		var up := _tipped(way, angle - bounce, low, yaw)
		var down := _tipped(way, angle, low, yaw)
		out.append([to + 0.09, up[0], up[1], "out"])
		out.append([to + 0.18, down[0], down[1], "in"])
	return out


static func _tipped(way: String, angle: float, low: float, yaw := 0.0) -> Array:
	var a := deg_to_rad(angle)
	var side := sin(a) * 0.9
	var high := cos(a) * 0.9 - 0.9 + low * sin(a)
	match way:
		"back": return [[yaw, angle, 0], [0, high, -side]]
		"front": return [[yaw, -angle, 0], [0, high, side]]
		"left": return [[yaw, 0, angle], [side, high, 0]]
	return [[yaw, 0, -angle], [-side, high, 0]]


static func _say(t: float, what: String, color: Color, size := 1.0, high := 2.0, secs := 0.7) -> Array:
	return [t, func(d: Death) -> void: d.fx().word(what, d.spot(Vector3(0, high, 0)), color, size, secs)]


static func _hear(t: float, event: String, db := 0.0, pitch := 1.0) -> Array:
	return [t, func(d: Death) -> void: d.sound(event, db, pitch)]


static func _fall(t: float, much := 1.0, at := Vector3.ZERO) -> Array:
	return [t, func(d: Death) -> void: d.thud(much, at)]


static func _drop(t: float, what: String, out := Vector3(0, 0, 0.3)) -> Array:
	return [t, func(d: Death) -> void: d.drop(what, out)]


static func _flat(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color * (1.0 + glow), color.a)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


# --- Good grief. Pulls the brim over his eyes, and goes down like a tree with the other hand in his pocket.
static func _jotaro() -> Dictionary:
	const BRIM := ["head", [-0.1, 0.15, 0.19], [0.9, 0.05, 0.0], [0.05, -0.85, -0.5], [-1, -0.5, 0.2]]
	return {"secs": 1.6, "keys": [[0.12, {"head": [-12, 10, 0], "chest": [-10, 6]}], [0.4, {"reach_r": BRIM, "fist_r": 0.35, "head": [6, -4, 0], "chest": [0, 0]}], [0.62, {"head": [30, 0, 0], "chest": [4, 0]}], [0.9, {"head": [30, 0, 0]}],
			[1.05, {"up": true, "leg_l": [2, 5], "leg_r": [-2, 5], "shin_l": 3, "shin_r": 3, "foot_l": 16, "foot_r": 16, "spine": [-2, 0], "chest": [-2, 0]}]],
		"path": _topple(0.88, 1.36, "back"), "cues": [_hear(0.62, "sfx/jotaro/snare", -6.0), _fall(1.36, 1.1, Vector3(0, 0, -0.9))]}


# --- The song is over: she reaches for the crowd, stutters, and comes apart into light from her shoes up.
static func _miku() -> Dictionary:
	const SEA := Color("39d5cf")
	return {"secs": 2.1, "leaves": false, "keys": [[0.15, {"spine": [8, 0], "head": [10, 0, 8]}], [0.55, {"up": true, "arm_r": [128, 14], "fore_r": 10, "fist_r": 0.0, "arm_l": [24, 8], "fore_l": 118, "fist_l": 0.3, "head": [-20, 0, 6], "spine": [-6, 0], "chest": [-8, 0],
			"leg_l": [6, 3], "leg_r": [18, 3], "shin_l": 8, "shin_r": 50, "foot_l": 44, "foot_r": 50}], [1.5, {"head": [-28, 0, 0], "arm_r": [150, 10], "chest": [-14, 0]}]],
		"path": [[0.35, [0, 0, 0], [0, 0, 0]], [2.1, [0, 0, 0], [0, 0.55, 0]]],
		"cues": [_drop(0.18, "R"), _hear(0.3, "sfx/miku/glitch", 0.0), _hear(0.8, "sfx/miku/glitch", -4.0, 1.25), _hear(1.15, "sfx/miku/sparkle", 0.0, 0.8)],
		"each": func(d: Death, t: float) -> void:
			var skips: bool = fmod(t, 0.23) < 0.05 and t > 0.25 and t < 1.6 # A picture that hangs.
			d.body.turner.position += Vector3(sin(t * 91.0) * 0.09, 0, cos(t * 57.0) * 0.05) if skips else Vector3.ZERO
			d.fade(smoothstep(0.75, 2.0, t) if not skips or t > 1.2 else 0.35)
			if t > 0.6 and Engine.get_physics_frames() % 4 == 0:
				var at := d.spot(Vector3(0, lerpf(0.2, 1.6, clampf((t - 0.6) / 1.3, 0.0, 1.0)) + 0.2, 0))
				d.fx().burst(at, {"count": 7, "dir": Vector3.UP, "spread": 40.0, "speed": 2.2, "color": Color(SEA * 1.8, 1.0), "size": 0.09, "life": 0.9, "gravity": -1.5, "box": 0.35, "grow": 0.3})}


# --- The shield breaks, the rifle drops, and he goes to his knees and then on his face, as so often.
static func _master_chief() -> Dictionary:
	return {"secs": 1.6, "keys": [[0.12, {"spine": [-16, 0], "chest": [-12, 10], "head": [-18, 0], "arm_l": [10, 56], "arm_r": [10, 50], "hips_at": [0, -0.06, 0]}], [0.3, {"spine": [14, 0], "chest": [8, 0], "head": [18, 0]}],
			[0.58, _with(KNEEL, {"spine": [6, 0], "chest": [6, 0], "head": [22, 0, 0], "arm_l": [4, 14], "arm_r": [4, 14], "fore_l": 14, "fore_r": 14, "fist_l": 0.3, "fist_r": 0.3})], [0.85, {"head": [-6, 0, 0], "spine": [-2, 0]}], [0.98, {"head": [8, 0, 0]}],
			[1.3, _with(BELLY, {"hips_at": [0, -0.74, 0.35]})]],
		"cues": [[0.0, func(d: Death) -> void:
			d.sound("sfx/master_chief/shield_pop")
			d.fx().burst(d.middle(), {"count": 40, "speed": 5.0, "color": Color(2.4, 1.7, 0.5), "size": 0.08, "life": 0.5, "gravity": 2.0, "box": 0.6})
			d.fx().light(d.middle(), Color("ffcf5a"), 6.0, 6.0, 0.35)],
			_drop(0.2, "gun"), _fall(0.55, 0.6), _fall(1.28, 1.3, Vector3(0, 0, 0.9))]}


# --- Rolls onto its roof wherever it was, smokes, and goes up. Whoever is still close by goes with it.
static func _ae86() -> Dictionary:
	const BANG := 0.9
	return {"secs": 2.0, "keys": [], "now": true, "leaves": false,
		"after": func(d: Death) -> void:
			d.f.get_meta("chassis").wreck = -1.0
			d.f.body.model.visible = true,
		"cues": [_hear(0.0, "sfx/ae86/crash", -2.0), _hear(0.5, "sfx/ae86/bump", 1.0, 0.8), [0.5, func(d: Death) -> void: d.thud(1.2)], [BANG, func(d: Death) -> void:
			var at := d.f.center()
			d.f.body.model.visible = false
			d.fx().explosion(at, 6.5, Color("ff7326"))
			d.fx().burst(at, {"count": 34, "speed": 13.0, "color": Color(0.1, 0.1, 0.12), "add": false, "size": 0.2, "life": 1.1, "gravity": 18.0})
			d.fx().smoke(at + Vector3.UP * 0.6, 2.2, Color(0.1, 0.1, 0.12, 0.6), 26, 1.6)
			for w: Variant in d.f.arena.views:
				w.shake_at(at, 0.8)
			if d.f.is_local:
				Ae86.blow_up(d.f, at)]],
		"each": func(d: Death, t: float) -> void:
			var c: Node = d.f.get_meta("chassis")
			c.wreck = t
			var slows := exp(-(4.0 if d.f.is_on_floor() else 0.5) / 60.0)
			d.f.velocity.x *= slows
			d.f.velocity.z *= slows
			if t < BANG and Engine.get_physics_frames() % 3 == 0:
				d.fx().smoke(d.f.center() + Vector3.UP * 0.4, 0.6, Color(0.12, 0.12, 0.14, 0.6), 3, 1.2)}


# --- Overload: jerks from one pose to the next with sparks flying, and then the current is gone. He stays on his knees, switched off,
# until his eye lights up once more and his head blows off.
static func _droyd() -> Dictionary:
	const BANG := 1.7
	var fit := func(i: int) -> Array:
		var s := 1.0 if i % 2 == 0 else -1.0
		return [[0.0, {"chest": [-12, 26 * s, 0], "head": [-10, -30 * s, 22 * s], "arm_l": [50 + 45 * s, 40], "arm_r": [50 - 45 * s, 40], "fore_l": 70 - 40 * s, "fore_r": 70 + 40 * s, "fist_l": 0.5 + 0.5 * s, "fist_r": 0.5 - 0.5 * s, "spine": [-6, 0, 6 * s]}],
			[0.09, {"head": [-10, -30 * s, 14 * s]}]]
	var keys := []
	for i in 6:
		for k: Array in fit.call(i):
			keys.append([0.06 + i * 0.13 + k[0], k[1]])
	keys.append([0.95, _with(KNEEL, {"spine": [0, 0, 0], "chest": [0, 0, 0], "head": [0, 0, 0], "arm_l": [0, 16], "arm_r": [0, 16], "fore_l": 6, "fore_r": 6, "fist_l": 0.2, "fist_r": 0.2})])
	keys.append([1.15, {"head": [0, 0, 4]}])
	keys.append([1.45, {"spine": [34, 0, 0], "chest": [24, 0, 0], "head": [40, 0, 12], "arm_l": [50, 8], "arm_r": [52, 8], "hips_at": [0, -0.56, -0.12], "leg_l": [26, 9], "leg_r": [18, 9], "shin_l": 122, "shin_r": 114}])
	keys.append([1.55, {"head": [36, 0, 12]}])
	keys.append([1.65, {"head": [42, 0, 13]}])
	var spark := func(d: Death) -> void:
		d.fx().sparks(d.bone(["head", "spine.003", "forearm.R", "upper_arm.L"].pick_random()), Vector3.UP, Color("ff9a50"), 14, 8.0)
		d.sound("sfx/cyborg/clink", -2.0, randf_range(0.9, 1.3))
	return {"secs": 1.7, "keys": keys, "cues": [_hear(0.0, "sfx/cyborg/overload", -4.0), [0.1, spark], [0.25, spark], [0.4, spark], [0.55, spark], [0.7, spark], _fall(0.92, 0.8), _hear(1.15, "sfx/cyborg/jet_stop", 0.0, 0.7), _hear(1.45, "sfx/cyborg/servo", -4.0, 0.7), [BANG, func(d: Death) -> void:
			var at := d.bone("head", Vector3(0, 0.1, 0.03))
			d.head(false)
			d.fx().explosion(at, 1.3, Color("ff7326"))
			d.fx().burst(at, {"count": 26, "dir": Vector3.UP, "spread": 80.0, "speed": 7.0, "color": Color(0.4, 0.41, 0.44), "add": false, "size": 0.1, "life": 0.9, "gravity": 18.0}) # What it was made of.
			d.sound("sfx/cyborg/blast", 2.0, 1.1)], [BANG + 0.12, func(d: Death) -> void:
			d.fx().sparks(d.bone("neck"), Vector3.UP, Color("ff9a50"), 14, 6.0)
			d.sound("sfx/cyborg/clink", -4.0)], [BANG + 0.28, func(d: Death) -> void: d.fx().sparks(d.bone("neck"), Vector3.UP, Color("ff9a50"), 10, 5.0)]],
		"each": func(d: Death, t: float) -> void:
			d.f.set_meta("lamp_power", (0.3 + 2.2 * float(int(t * 23.0) % 2)) if t < 0.85 else maxf(0.0, 0.8 - (t - 0.85) * 2.5) if t < BANG - 0.25 else 4.0 * smoothstep(BANG - 0.25, BANG, t) if t < BANG else 0.0),
		"after": func(d: Death) -> void:
			d.f.set_meta("lamp_power", 1.0)
			d.head(true)}


# --- On his royal belly, and he won't have it: fists and feet hammer the floor until he has no breath left.
static func _dedede() -> Dictionary:
	var keys := [[0.14, {"up": true, "spine": [-10, 0], "head": [-16, 0], "arm_l": [150, 40], "arm_r": [150, 40], "fore_l": 20, "fore_r": 20, "fist_l": 0.1, "fist_r": 0.1, "leg_l": [0, 12], "leg_r": [0, 12], "shin_l": 6, "shin_r": 6}],
		[0.55, {"spine": [0, 0], "head": [-34, 0], "foot_l": 50, "foot_r": 50}]]
	for i in 6:
		var s := 1.0 if i % 2 == 0 else -1.0
		keys.append([0.72 + i * 0.14, {"fist_l": 1, "fist_r": 1, "arm_l": [135 + 28 * s, 30], "arm_r": [135 - 28 * s, 30], "fore_l": 40 + 25 * s, "fore_r": 40 - 25 * s, "shin_l": 50 + 40 * s, "shin_r": 50 - 40 * s, "head": [-34, 14 * s, 8 * s]}])
	keys.append([1.66, {"arm_l": [150, 50], "arm_r": [150, 50], "fore_l": 24, "fore_r": 24, "fist_l": 0.1, "fist_r": 0.1, "shin_l": 2, "shin_r": 2, "head": [-2, 0, 0]}])
	var beat := func(d: Death) -> void:
		d.sound("sfx/dedede/bop", -3.0, randf_range(0.8, 1.0))
		d.fx().dust(d.spot(Vector3(randf_range(-0.5, 0.5), 0, 1.7)), 4)
	return {"secs": 1.7, "keys": keys, "path": _topple(0.16, 0.56, "front", 0.4, 7.0),
		"cues": [_drop(0.05, "R", Vector3(-1.5, 0, -0.6)), [0.56, func(d: Death) -> void:
			d.sound("sfx/dedede/slam", 0.0)
			d.thud(1.6, Vector3(0, 0, 0.9))], [0.74, beat], [0.88, beat], [1.02, beat], [1.16, beat], [1.3, beat], [1.44, beat]]}


# --- Too much excitement. A hand on his heart, the other one after the last chips, and over backwards.
static func _epic_gamer() -> Dictionary:
	const HEART := ["spine.003", [0.07, -0.02, 0.24], [0.8, 0.35, 0.1], BACK, [-1, -0.8, 0]]
	var keys := [[0.22, {"reach_r": HEART, "fist_r": 0.5, "spine": [16, 0], "chest": [10, 0], "head": [18, 0, 0], "jaw": 20}], [0.5, {"spine": [-6, 0], "chest": [-8, 0], "head": [-16, 0, 8], "arm_l": [84, 20], "fore_l": 16, "fist_l": 0.0}],
		[0.62, {"up": true, "leg_l": [2, 10], "leg_r": [-4, 10], "shin_l": 6, "shin_r": 6}], [1.02, {"arm_l": [96, 60], "head": [-6, 0, 0], "leg_l": [16, 12]}], [1.2, {"arm_l": [84, 30], "fore_l": 6}], [1.5, {"fist_l": 0.5, "arm_l": [70, 40]}], [1.62, {"reach_r": null, "arm_r": [10, 60], "arm_l": [10, 84], "fore_l": 10, "head": [-4, 30, 0], "jaw": 8}]]
	return {"secs": 1.75, "keys": keys, "path": _topple(0.62, 1.02, "back", 0.2, 6.0),
		"cues": [_hear(0.1, "sfx/epic_gamer/heart", 3.0), _hear(0.4, "sfx/epic_gamer/wheeze", 0.0), [1.02, func(d: Death) -> void:
			d.thud(1.5, Vector3(0, 0, -0.9))
			d.sound("sfx/epic_gamer/quake", -6.0)
			d.fx().burst(d.middle() + Vector3.UP * 0.4, {"count": 26, "dir": Vector3.UP, "spread": 60.0, "speed": 5.5, "color": Color("ff9a2e"), "add": false, "size": 0.12, "life": 1.0, "gravity": 11.0, "grow": 1.0})], _hear(1.25, "sfx/epic_gamer/flatline", -4.0)]}


# --- Somebody opened the curtains. She hides her face, but it is daylight, and vampires turn to ash.
static func _flandre() -> Dictionary:
	const EYES_L := ["head", [0.04, 0.05, 0.25], [-0.75, 0.6, 0], [0, 0, 1], [1, 0.1, 0.4]]
	const EYES_R := ["head", [-0.05, 0.0, 0.22], [0.75, 0.6, 0], [0, 0, 1], [-1, 0.1, 0.4]]
	return {"secs": 2.1, "leaves": false, "keys": [[0.0, {"hips_at": [0, 0.34, 0]}], [0.22, {"hips_at": [0, 0.4, -0.05], "reach_l": EYES_L, "reach_r": EYES_R, "fist_l": 0.1, "fist_r": 0.1, "head": [-10, 24, 0], "spine": [-12, 0], "chest": [-6, 14], "shin_l": 40, "shin_r": 60}],
			[0.75, _with(KNEEL, {"hips_at": [0, -0.42, 0], "head": [22, 20, 0], "spine": [16, 0], "chest": [12, 10]})], [1.5, {"spine": [34, 0], "chest": [26, 0], "head": [34, 0, 0], "hips_at": [0, -0.56, -0.12], "leg_l": [26, 9], "leg_r": [18, 9], "shin_l": 122, "shin_r": 114}]],
		"cues": [[0.0, func(d: Death) -> void:
			d.sound("sfx/flandre/ignite", 0.0)
			var from := d.spot(Vector3(1.6, 5.0, 2.2))
			d.fx().beam(from, d.spot(Vector3(0, 0.1, 0)), Color(1.0, 0.93, 0.7, 0.35), 0.75, 1.5)
			d.fx().light(d.spot(Vector3(0.5, 2.0, 1.2)), Color("fff0c0"), 7.0, 7.0, 1.4)], _hear(0.5, "sfx/flandre/scorch", -2.0), _hear(1.3, "sfx/flandre/blaze", -8.0, 0.8)],
		"each": func(d: Death, t: float) -> void:
			d.fade(smoothstep(1.2, 2.05, t))
			if t > 0.15 and Engine.get_physics_frames() % 4 == 0:
				var at := d.bone(["head", "spine.002", "forearm.L", "forearm.R", "thigh.L", "thigh.R"].pick_random())
				d.fx().burst(at, {"count": 5, "dir": Vector3.UP, "spread": 50.0, "speed": 2.0, "color": Color(2.6, 0.9, 0.25), "size": 0.07, "life": 0.7, "gravity": -2.0, "box": 0.18})
				d.fx().burst(at, {"count": 6, "dir": Vector3.UP, "spread": 70.0, "speed": 1.4, "color": Color(0.1, 0.08, 0.09, 0.8), "add": false, "size": 0.12, "life": 1.0, "gravity": 1.6, "box": 0.2, "grow": 0.6})}


# --- All smiles, for a moment longer. Then he wilts like any other flower, and the petals come off.
static func _flowery() -> Dictionary:
	var petals := func(d: Death) -> void:
		d.fx().burst(d.bone("head", Vector3(0, 0.12, 0)), {"count": 7, "dir": Vector3.UP, "spread": 85.0, "speed": 1.6, "color": Color("ffd23a"), "add": false, "size": 0.17, "life": 1.5, "gravity": 1.7, "drag": 1.5, "grow": 0.8, "box": 0.2})
		d.sound("sfx/flowery/petal_swing", -10.0, 0.8)
	return {"secs": 1.9, "keys": [[0.2, {"head": [-14, 0, 12], "arm_l": [10, 70], "arm_r": [10, 70], "fore_l": 30, "fore_r": 30, "fist_l": 0, "fist_r": 0, "chest": [-10, 0]}], [0.45, {"head": [-10, 0, -8]}],
			[0.8, {"head": [34, 0, -14], "chest": [14, 0], "spine": [8, 0, -6], "arm_l": [16, 18], "arm_r": [16, 18], "fore_l": 6, "fore_r": 6}], [1.15, _with(KNEEL, {"spine": [10, 6, -8], "chest": [10, 0, 0], "head": [40, 0, -14], "arm_l": [14, 12], "arm_r": [14, 12], "fore_l": 4, "fore_r": 4})],
			[1.6, {"hips_at": [0, -0.62, -0.18], "leg_l": [40, 10], "leg_r": [34, 10], "shin_l": 138, "shin_r": 132, "spine": [18, 8, -14], "chest": [14, 0, -4], "head": [52, 0, -24], "arm_l": [34, 12], "arm_r": [30, 14], "fore_l": 8, "fore_r": 10}], [1.85, {"head": [56, 0, -28]}]],
		"cues": [_hear(0.4, "sfx/flowery/coil", -4.0, 0.7), [0.5, petals], [0.8, petals], [1.1, petals], [1.4, petals], [1.65, petals], _hear(1.0, "sfx/flowery/creep", -4.0, 0.7)]}


# --- The power is out. He sits down where he is, and something in there tries once more.
static func _freddy() -> Dictionary:
	var spark := func(d: Death) -> void:
		d.fx().sparks(d.bone("neck"), Vector3.UP, Color("ffd070"), 16, 7.0)
		d.sound("sfx/freddy_fazbear/clamp", -4.0, 1.4)
	return {"secs": 1.8, "keys": [[0.08, {"head": [4, 0, 22], "arm_l": [30, 20]}], [0.35, {"head": [6, 0, 24], "jaw": 12}], [0.8, _with(SIT, {"hips_at": [0, -0.76, -0.2], "spine": [16, 0, 4], "chest": [12, 0, 4], "head": [34, 0, 16], "jaw": 26, "arm_l": [22, 20], "arm_r": [18, 22], "fore_l": 12, "fore_r": 10, "fist_l": 0.1, "fist_r": 0.1})],
			[1.2, {"head": [34, 0, 16]}], [1.25, {"head": [-14, -8, -10], "jaw": 40, "chest": [0, 0, 0], "arm_l": [70, 20]}], [1.31, {"head": [-10, 14, 8]}], [1.37, {"head": [-14, -10, -8]}], [1.62, {"head": [40, 0, 20], "jaw": 28, "chest": [16, 0, 5], "arm_l": [22, 22]}]],
		"cues": [[0.0, spark], _hear(0.05, "sfx/freddy_fazbear/power_down", 2.0), _drop(0.4, "R", Vector3(-0.4, 0, 0.2)), _fall(0.78, 1.2), [1.24, spark], _hear(1.26, "sfx/freddy_fazbear/servo", 0.0, 1.3)]}


# --- Heaven takes him. The light finds him on his knees, and up he goes with his arms wide open.
static func _harambe() -> Dictionary:
	var halo := func() -> Node3D: return Kit2.part(Kit2.hoop(0.16, 0.2), Kit.glow(Color("ffe27a"), 2.6))
	return {"secs": 2.1, "leaves": false, "keys": [[0.4, _with(KNEEL, {"hips_at": [0, -0.42, 0], "head": [24, 0, 0], "spine": [16, 0], "arm_l": [20, 20], "arm_r": [20, 20], "fore_l": 20, "fore_r": 20})], [0.65, {"head": [10, 0, 0]}],
			[1.0, {"head": [-30, 0, 0], "spine": [-6, 0], "chest": [-10, 0], "arm_l": [40, 80], "arm_r": [40, 80], "fore_l": 16, "fore_r": 16, "fist_l": 0, "fist_r": 0}], [1.5, {"hips_at": [0, 0, 0], "leg_l": [8, 6], "leg_r": [-2, 6], "shin_l": 14, "shin_r": 24, "foot_l": 40, "foot_r": 40, "head": [-24, 0, 0]}]],
		"path": [[0.85, [0, 0, 0], [0, 0, 0]], [2.15, [0, 0, 0], [0, 2.7, 0], "in"]],
		"props": [{"make": halo, "bone": "head", "at": Vector3(0, 0.05, 0.0), "times": [[0.8, 9.0]]}],
		"cues": [_fall(0.38, 0.9), _hear(0.55, "sfx/harambe/chest_beat", -10.0, 0.7), [0.6, func(d: Death) -> void:
			d.sound("sfx/miku/sparkle", 0.0, 0.6)
			var mat := _flat(Color(1.0, 0.92, 0.62, 0.0))
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			var shaft := MeshInstance3D.new()
			shaft.mesh = Kit2.tube(0.95 * d.tall(), 0.6 * d.tall(), 9.0, 40)
			(shaft.mesh as CylinderMesh).cap_top = false
			(shaft.mesh as CylinderMesh).cap_bottom = false
			shaft.material_override = mat
			shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			d.put(shaft, Transform3D(Basis.IDENTITY, d.f.global_position + Vector3.UP * 4.5))
			var tw := shaft.create_tween()
			tw.tween_property(mat, "albedo_color:a", 0.24, 0.35)
			tw.tween_interval(0.8)
			tw.tween_property(mat, "albedo_color:a", 0.0, 0.4)
			d.fx().light(d.spot(Vector3(0, 2.6, 0)), Color("ffe9a0"), 7.0, 7.0, 1.6)], [0.8, func(d: Death) -> void: d.f.empty_handed = true]], # The kid stays here.
		"each": func(d: Death, t: float) -> void:
			d.fade(smoothstep(1.55, 2.1, t))
			if t > 0.7 and Engine.get_physics_frames() % 6 == 0:
				d.fx().burst(d.spot(Vector3(0, 0.6, 0)), {"count": 4, "dir": Vector3.UP, "spread": 12.0, "speed": 2.5, "color": Color(2.0, 1.7, 0.8), "size": 0.06, "life": 1.0, "gravity": -1.0, "box": 0.6})}


# --- He was only ever a picture: he falls over, and somebody switches the old television off.
static func _jerma() -> Dictionary:
	return {"secs": 2.1, "leaves": false, "clip": FilmClip.cut(2.3, [["hurt", 0.0, 0.3], ["fly", 0.3, 0.55], ["lie", 0.55, 2.3]]),
		"cues": [_hear(0.0, "sfx/jerma/grunt", 0.0), _fall(0.55, 1.0), _hear(1.25, "sfx/jerma/power", -2.0, 1.5)],
		"each": func(d: Death, t: float) -> void:
			var b := d.body as FilmBody
			var s := b.height / 1.8
			var flat := smoothstep(1.3, 1.45, t)
			var thin := smoothstep(1.55, 1.75, t)
			b.quad.scale = Vector3(s * (1.0 + 0.25 * flat) * (1.0 - 0.97 * thin), s * lerpf(1.0, 0.03, flat), s * (1.0 + 0.25 * flat) * (1.0 - 0.97 * thin))
			b.quad.position.y = 0.32 * s * flat
			var snow := 0.35 * float(int(t * 40.0) % 3 == 0) if t > 1.05 and t < 1.3 else 0.0
			b._mat.set_shader_parameter("paint", Color(1, 1, 1, maxf(flat, snow)))
			b.quad.visible = t < 1.8,
		"after": func(d: Death) -> void:
			var b := d.body as FilmBody
			b.quad.scale = Vector3.ONE * b.height / 1.8
			b.quad.position = Vector3.ZERO
			b.quad.visible = true
			b._mat.set_shader_parameter("paint", Color(1, 1, 1, 0))}


# --- On foot, for mounted he refuses to. Gets one last swear word out, and falls on his face without bending a knee.
static func _kled() -> Dictionary:
	var path := [[0.0, [0, 0, 0], [0, 0, 0]]]
	for i in 7: # Hopping mad.
		path.append([0.12 + i * 0.09, [0, 0, 6 if i % 2 == 0 else -6], [0, 0.07 if i % 2 == 0 else 0.0, 0], "line"])
	path.append([0.82, [0, 9, 0], [0, 0, 0]])
	for i in range(1, 9): # About his own feet: this body has its middle there.
		path.append([0.82 + 0.4 * i / 8.0, [0, 9.0 - 97.0 * pow(i / 8.0, 2.0), 0], [0, 0.2 * pow(i / 8.0, 2.0), 0], "line"])
	path += [[1.31, [0, -80, 0], [0, 0.2, 0], "out"], [1.4, [0, -88, 0], [0, 0.2, 0], "in"]]
	return {"secs": 2.0, "clip": KledBody.act("Taunt", 2.0, 0.6, 2.2), "path": path, "cues": [_hear(0.05, "sfx/kled/leather", 0.0, 0.8), _say(0.3, "#$%!", Color("e8b84a"), 1.1, 1.0, 0.5), _fall(1.22, 1.0, Vector3(0, 0, 0.5))]}


# --- Nobody notices. She lets herself fall back into a bed of roses that wasn't there before.
static func _koishi() -> Dictionary:
	return {"secs": 1.7, "keys": [[0.3, {"arm_l": [6, 84], "arm_r": [6, 84], "fore_l": 8, "fore_r": 8, "fist_l": 0, "fist_r": 0, "head": [-12, 0, 8], "chest": [-8, 0]}], [0.5, {"up": true, "leg_l": [2, 4], "leg_r": [2, 4], "shin_l": 4, "shin_r": 4, "foot_l": 20, "foot_r": 24}],
			[1.02, {"head": [-4, 0, 0], "arm_l": [10, 100], "arm_r": [10, 100]}], [1.5, {"head": [2, 22, 0], "leg_r": [18, 12], "shin_r": 34, "fore_l": 30, "fore_r": 22}]],
		"path": _topple(0.42, 1.02, "back", 0.2, 2.0),
		"cues": [_drop(0.2, "R", Vector3(-0.4, 0, 0)), _hear(0.3, "sfx/koishi/aocf_bloom", -2.0), [0.45, func(d: Death) -> void: _roses(d)], [1.02, func(d: Death) -> void:
			d.sound("sfx/koishi/petals", 0.0)
			d.fx().dust(d.spot(Vector3(0, 0, -0.9)), 5)
			d.fx().burst(d.spot(Vector3(0, 0.3, -0.9)), {"count": 34, "dir": Vector3.UP, "spread": 60.0, "speed": 3.6, "color": Color("e0506e"), "add": false, "size": 0.12, "life": 1.3, "gravity": 2.6, "drag": 2.5, "grow": 0.9, "box": 0.6})]]}


static func _roses(d: Death) -> void:
	var red := [Kit.matte(Color("d8284a"), 0.6), Kit.matte(Color("e85a86"), 0.6), Kit.matte(Color("4a78d8"), 0.6)]
	var green := Kit.matte(Color("2f7a3c"), 0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 34:
		var a := i * 2.4
		var r := sqrt((i + 0.5) / 34.0)
		var tall := rng.randf_range(0.14, 0.26)
		var rose := Kit2.group([Kit2.part(Kit2.tube(0.008, 0.008, tall, 6), green, Vector3(0, tall * 0.5, 0)), Kit2.part(Kit2.ball(0.04), red[i % 3], Vector3(0, tall + 0.03, 0))])
		for k in 5: # Petals round the bud.
			var p := Kit2.part(Kit2.ball(0.04), red[i % 3], Vector3(cos(k * TAU / 5) * 0.035, tall + 0.015, sin(k * TAU / 5) * 0.035))
			p.scale = Vector3(1, 0.75, 1)
			rose.add_child(p)
		d.put(rose, Transform3D(Basis(Vector3.UP, a), d.spot(Vector3(cos(a) * r * 0.85, 0, sin(a) * r * 1.15 - 0.9))))
		rose.scale = Vector3.ONE * 0.01
		var tw := rose.create_tween()
		tw.tween_property(rose, "scale", Vector3.ONE * d.tall() * rng.randf_range(0.9, 1.3), 0.35).set_delay(rng.randf_range(0.0, 0.35)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- The swamp has him back: it opens under his feet, and the last anybody sees of him is a hand.
static func _ogreman() -> Dictionary:
	return {"secs": 2.0, "leaves": false, "keys": [[0.2, {"up": true, "head": [30, 0, 0], "arm_l": [30, 70], "arm_r": [30, 70], "fore_l": 30, "fore_r": 30, "fist_l": 0, "fist_r": 0}], [0.6, {"head": [-18, 14, 0], "arm_l": [60, 90], "arm_r": [100, 50], "shin_l": 30, "leg_l": [30, 10]}],
			[0.85, {"arm_l": [130, 50], "arm_r": [150, 30], "head": [-26, -14, 0]}], [1.1, {"arm_l": [90, 80], "arm_r": [176, 4], "fore_r": 6, "head": [-30, 0, 0]}], [1.3, {"arm_l": [150, 60], "hand_r": [0, 0, 24]}], [1.45, {"hand_r": [0, 0, -24]}], [1.6, {"hand_r": [0, 0, 24], "arm_l": [60, 40]}], [1.75, {"hand_r": [0, 0, 0], "fist_r": 0.6}]],
		"path": [[0.3, [0, 0, 0], [0, 0, 0]], [0.7, [0, 4, 0], [0, -0.45, 0], "in"], [1.75, [40, 0, 0], [0, -1.95, 0], "line"], [2.0, [46, 0, 0], [0, -2.6, 0], "in"]],
		"cues": [_hear(0.0, "sfx/ogreman/squelch", 2.0, 0.8), [0.05, func(d: Death) -> void:
			var pool := Mud.puddle(1.35)
			d.put(pool, Transform3D(Basis.IDENTITY, d.f.global_position + Vector3.UP * 0.02))
			var m := pool.get_child(0) as Node3D
			var big := 1.3 * d.tall()
			var tw := m.create_tween()
			tw.tween_property(m, "scale", Vector3(big, 0.5, big), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(1.5)
			tw.tween_property(m, "scale", Vector3(0.05, 0.4, 0.05), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)],
			_hear(0.75, "sfx/ogreman/bubble", 0.0), _hear(1.2, "sfx/ogreman/bubble", 0.0, 0.85), _hear(1.75, "sfx/ogreman/squelch", 0.0, 1.2)],
		"each": func(d: Death, t: float) -> void:
			if t > 0.35 and t < 1.9 and Engine.get_physics_frames() % 7 == 0:
				d.fx().burst(d.spot(Vector3(randf_range(-0.6, 0.6), 0.08, randf_range(-0.6, 0.6))), {"count": 6, "dir": Vector3.UP, "spread": 28.0, "speed": 2.8, "color": Color("4a4a1c"), "add": false, "size": 0.12, "life": 0.55, "gravity": 9.0, "grow": 0.7})}


# --- He sinks down, and Crazy Diamond bends over him with open hands. It can put everything right but him. It goes, and so does he.
static func _josuke() -> Dictionary:
	return {"secs": 2.0, "keys": [[0.15, {"spine": [14, 0], "chest": [10, 0], "head": [18, 0, 0], "arm_l": [30, 8], "fore_l": 96}], [0.5, _with(KNEEL, {"spine": [8, 0], "chest": [10, 0], "head": [20, 0, 4], "arm_l": [24, 4], "fore_l": 100, "arm_r": [6, 14], "fore_r": 14, "fist_l": 0.3, "fist_r": 0.3})],
			[0.95, {"head": [-10, -24, 0], "arm_r": [30, 34], "fore_r": 40, "fist_r": 0.1}], [1.2, {"head": [22, 0, 8], "arm_r": [4, 12], "fore_r": 10}], [1.55, _with(BELLY, {"hips_at": [0, -0.74, 0.35], "head": [-2, -48, 0], "arm_r": [140, 40], "arm_l": [14, 24], "fore_r": 50, "fore_l": 16})]],
		"cues": [[0.4, func(d: Death) -> void:
			var s: Body = d.f.get_meta("stand")
			s.position = Vector3(-0.75, 0.15, -0.35)
			s.rotation.y = deg_to_rad(-115.0)
			s.visible = true
			s.play(load("res://src/roster/josuke.gd")._POSES.mend)], _hear(0.4, "sfx/josuke/stand", -4.0), _hear(0.8, "sfx/josuke/mend", -2.0), _fall(1.5, 1.0, Vector3(0, 0, 0.8))],
		"each": func(d: Death, t: float) -> void:
			var s: Body = d.f.get_meta("stand")
			if t < 0.4 or t > 1.45:
				s.visible = false
				return
			s.fade(maxf(1.0 - smoothstep(0.4, 0.6, t), maxf(smoothstep(0.95, 1.4, t), 0.15)))
			s.animate(1.0 / Engine.physics_ticks_per_second, Vector3.ZERO, "ground", 0.0),
		"after": func(d: Death) -> void:
			var s: Body = d.f.get_meta("stand")
			s.visible = false
			s.rotation.y = 0.0}


# --- Something in him breaks: he stops in the middle of falling over, jerks from one impossible pose into the next, and goes out like a picture.
static func _rewrite_sonic() -> Dictionary:
	var jerk := func(d: Death, t: float) -> void:
		if t > 0.5 and t < 1.95:
			var wild := smoothstep(0.5, 1.8, t)
			if Engine.get_physics_frames() % 4 == 0:
				d.body.visible = randf() > 0.12 + 0.4 * wild
				d.fx().burst(d.middle() + Vector3(randf_range(-0.5, 0.5), randf_range(-0.6, 0.6), randf_range(-0.5, 0.5)), {"count": 3, "speed": 0.6, "color": [Color("ff1f2e"), Color("0a0adf"), Color(0.02, 0.0, 0.02)].pick_random(), "add": false, "size": 0.16, "life": 0.3, "gravity": -1.0, "box": 0.2})
		elif t >= 1.95:
			d.body.visible = false
	return {"secs": 2.0, "leaves": false, "keys": [[0.14, {"up": true, "spine": [-20, 0, 0], "chest": [-18, 0, 0], "head": [-24, 0, 0], "arm_l": [10, 60], "arm_r": [10, 60]}], [0.5, {"hips": [-26, 0, 0], "hips_at": [0, -0.12, -0.12], "arm_l": [60, 80], "arm_r": [60, 80], "head": [-30, 0, 0]}],
			[0.56, {"head": [0, 80, 30], "arm_l": [170, 10], "fore_l": 130}], [0.8, {"head": [0, 80, 30]}], [0.85, {"head": [40, -90, -30], "arm_r": [-90, 40], "spine": [40, 60, 0]}], [1.1, {"head": [40, -90, -30]}], [1.14, {"hips": [30, 0, 40], "chest": [-50, 0, 0], "arm_l": [90, 90], "arm_r": [170, 20], "head": [-60, 0, 0]}],
			[1.4, {"head": [-60, 0, 0]}], [1.44, {"head": [0, 180, 0], "hips": [0, 0, 0], "spine": [0, 0, 0], "chest": [0, 0, 0], "arm_l": [0, 90], "arm_r": [0, 90], "fore_l": 0, "fore_r": 0}], [1.95, {"head": [0, 180, 0]}]],
		"cues": [_hear(0.0, "sfx/rewrite_sonic/writhe", 0.0, 0.8), _hear(0.55, "sfx/rewrite_sonic/break", 0.0), _hear(0.85, "sfx/rewrite_sonic/break", 0.0, 0.8), _hear(1.13, "sfx/rewrite_sonic/break", 0.0, 1.3), _hear(1.43, "sfx/rewrite_sonic/break", 2.0, 0.6)],
		"each": jerk, "after": func(d: Death) -> void: d.body.visible = true}


# --- Throws up his arms, and falls into his pieces, as everybody does who is made of Lego. The studs are nobody's.
static func _yoda() -> Dictionary:
	return {"secs": 2.1, "leaves": false, "keys": [[0.08, {"spine": [-14, 0], "chest": [-12, 0], "head": [-24, 0, 0], "arm_l": [150, 40], "arm_r": [150, 40], "fore_l": 0, "fore_r": 0, "leg_l": [20, 14], "leg_r": [-20, 14]}], [0.2, {"head": [-30, 0, 14]}]],
		"cues": [[0.0, func(d: Death) -> void: d.f.get_meta("saber").out = 0.0], _drop(0.14, "R", Vector3(-0.5, 0, 0.3)), _hear(0.2, "sfx/tyler1/axe_fall", -8.0, 1.6), [0.2, func(d: Death) -> void:
			var bricks := Bricks.new()
			d.put(bricks, Transform3D.IDENTITY)
			bricks.burst("res://assets/weapons/yoda_pieces.glb", d.body.model.global_transform, d.f.global_position.y)
			d.body.model.visible = false
			d._hidden.append([d.body.model, 0.0, INF])]]}


# --- Straightens up once more, turns white from top to toe, and only the line round him is left. Then that goes, too.
static func _roaring_knight() -> Dictionary:
	const Frames := preload("res://src/roster/parts/knight_frames.gd")
	return {"secs": 2.1, "leaves": false, "steps": true, "keys": [[0.02, Frames.pose("hit", 0.3, {"up": true})], [0.3, Frames.pose("land", 0.34, {"up": true})], [0.5, Frames.pose("curl", 0.4, {"up": true})], [0.8, Frames.pose("burst", 0.46, {"up": true})], [1.5, Frames.pose("arms", 0.5, {"up": true})]],
		"cues": [_hear(0.0, "sfx/roaring_knight/hit_big", -4.0, 0.7), _hear(0.55, "sfx/roaring_knight/star", -2.0, 0.7), _hear(1.35, "sfx/roaring_knight/burst", -4.0, 0.8),
			[0.5, func(d: Death) -> void: d.fx().light(d.spot(Vector3(0, 1.4, 0)), Color.WHITE, 6.0, 6.0, 1.0)]],
		"each": func(d: Death, t: float) -> void:
			if d.body.has_meta("ink"):
				var ink: Node3D = d.body.get_meta("ink")
				ink.glare(smoothstep(0.25, 0.8, t) * (1.0 - smoothstep(1.2, 1.5, t)))
				ink.wild = smoothstep(0.4, 1.0, t)
			if d.body.has_meta("sword"): # In the frames after the first he has none.
				d.body.get_meta("sword").visible = t < 0.28
			d.fade(smoothstep(1.35, 1.95, t))
			if t > 1.2 and t < 1.8 and Engine.get_physics_frames() % 3 == 0:
				d.fx().burst(d.bone(["head", "spine.003", "hips", "forearm.L", "forearm.R", "shin.L", "shin.R"].pick_random()), {"count": 4, "dir": Vector3.UP, "spread": 60.0, "speed": 2.6, "color": Color(1.4, 1.4, 1.5), "size": 0.05, "stretch": 5.0, "life": 0.6, "gravity": -1.0, "box": 0.15}),
		"after": func(d: Death) -> void:
			if d.body.has_meta("ink"):
				d.body.get_meta("ink").glare(0.0)
				d.body.get_meta("sword").visible = true
				d.body.get_meta("ink").wild = 0.0}


# --- Throws his pan up in fright, and it does come down again.
static func _rat_chef() -> Dictionary:
	return {"secs": 1.75, "keys": [[0.16, {"arm_l": [150, 40], "arm_r": [165, 30], "fore_l": 20, "fore_r": 10, "fist_l": 0, "fist_r": 0, "spine": [-10, 0], "head": [-20, 0, 0], "jaw": 20}], [0.45, {"arm_l": [60, 60], "arm_r": [60, 60], "fore_l": 40, "fore_r": 40, "head": [-36, 0, 0]}], [0.74, {"head": [-34, 0, 0]}],
			[0.8, {"head": [24, 0, 0], "hips_at": [0, -0.2, 0], "spine": [12, 0], "arm_l": [10, 50], "arm_r": [10, 50]}], [0.95, {"head": [0, 0, 18], "hips_at": [0, -0.04, 0], "spine": [0, 0, 8]}], [1.1, {"head": [0, 0, -18], "spine": [2, 0, -10], "hips_at": [-0.04, -0.06, 0]}], [1.22, {"head": [6, 0, 14], "spine": [8, 0, 6]}],
			[1.52, _with(BELLY, {"hips": [58, 0, 0], "hips_at": [0, -0.52, 0.0], "spine": [18, 0], "chest": [12, 0], "head": [-10, 40, 0], "leg_l": [50, 10], "leg_r": [44, 10], "shin_l": 88, "shin_r": 84, "arm_l": [100, 30], "arm_r": [20, 30], "jaw": 14})]],
		"cues": [_hear(0.0, "sfx/rat_chef/squeak", 2.0), [0.14, func(d: Death) -> void:
			var pan: Node3D = d.f.get_meta("pan")
			var from := pan.global_transform
			var n := d.put(pan.duplicate(0), from)
			d.f.empty_handed = true
			pan.visible = false
			d._hidden.append([pan, 0.0, INF])
			d.sound("sfx/rat_chef/toss")
			var size := from.basis.get_scale()
			var turn := from.basis.orthonormalized()
			var top := d.spot(Vector3(0, 1.95, 0.05))
			var tw := n.create_tween()
			tw.tween_method(func(x: float) -> void:
				var p := from.origin.lerp(top, x) + Vector3.UP * 1.5 * 4.0 * x * (1.0 - x)
				n.global_transform = Transform3D((Basis(Vector3.RIGHT, TAU * 1.5 * x) * turn).scaled(size), p), 0.0, 1.0, 0.62)
			tw.tween_callback(func() -> void: d.fall(n, Vector3(0.7, 0, -0.2)))],
			[0.76, func(d: Death) -> void:
				d.sound("sfx/rat_chef/ding", 4.0, 0.8)
				d.sound("sfx/grand_dad/bonk", 0.0)
				d.body.squash(-0.3)
				d.fx().word("CLONK", d.spot(Vector3(0, 2.1, 0)), Color("f0e2c0"), 1.3, 0.6)
				d.fx().burst(d.spot(Vector3(0, 1.95, 0)), {"count": 12, "speed": 4.0, "color": Color(2.2, 1.9, 0.7), "size": 0.12, "life": 0.5, "gravity": 3.0})],
			_fall(1.5, 0.9, Vector3(0, 0, 0.6))]}


# --- Not dead, only full. Sits down, hiccups, falls back and snores.
static func _suika() -> Dictionary:
	var z := func(d: Death) -> void: d.fx().word("Z", d.bone("head", Vector3(0.1, 0.1, 0.35)), Color("ffd9a0"), 0.9, 0.5)
	return {"secs": 2.0, "keys": [[0.2, {"spine": [-4, 0, 12], "head": [-8, 0, 18], "arm_l": [10, 60], "arm_r": [10, 50], "hips_at": [0.05, -0.05, 0]}], [0.42, {"spine": [4, 0, -12], "head": [6, 0, -16], "hips_at": [-0.05, -0.12, 0]}], [0.7, _with(SIT, {"leg_l": [86, 28], "leg_r": [84, 28], "spine": [10, 0, 0], "head": [14, 0, 8], "arm_l": [30, 24], "arm_r": [30, 24], "fore_l": 20, "fore_r": 20})],
			[0.84, {"spine": [2, 0, 0], "head": [-10, 0, 0], "chest": [-8, 0]}], [0.94, {"spine": [12, 0, 0], "head": [12, 0, 0], "chest": [0, 0]}], [1.28, {"hips": [-86, 0, 0], "hips_at": [0, -0.82, -0.3], "leg_l": [4, 26], "leg_r": [16, 24], "shin_l": 4, "shin_r": 40, "spine": [0, 0, 0], "head": [-6, 0, 0], "arm_l": [20, 104], "arm_r": [20, 96], "fore_l": 30, "fore_r": 16, "fist_l": 0.2, "fist_r": 0.2, "jaw": 14}],
			[1.6, {"chest": [-12, 0], "head": [-8, 20, 0]}], [1.95, {"chest": [2, 0], "head": [-4, 24, 0]}]],
		"cues": [_fall(0.68, 0.7), _hear(0.82, "sfx/suika/hic", 3.0), _drop(0.95, "R", Vector3(-0.3, 0, 0)), _fall(1.27, 0.8, Vector3(0, 0, -0.6)), _drop(1.27, "L", Vector3(0.4, 0, 0)), [1.4, z], [1.65, z], [1.9, z]]}


# --- Hit from somewhere: a hitmarker, one last 360, and flat on his back.
static func _trickshot() -> Dictionary:
	var spin := [[0.12, [0, 0, 0], [0, 0, 0]], [0.45, [230, 0, 0], [0, 0.55, 0], "out"], [0.62, [360, 24, 0], [0, 0.4, -0.2], "line"]]
	for p: Array in [[0.78, [360, 62, 0], [0, -0.2, -0.6], "line"], [0.9, [360, 90, 0], [0, -0.77, -0.8], "line"], [1.0, [360, 86, 0], [0, -0.71, -0.8], "out"], [1.1, [360, 90, 0], [0, -0.77, -0.8], "in"]]:
		spin.append(p)
	return {"secs": 1.6, "keys": [[0.1, {"hips_at": [0, -0.14, 0], "spine": [-10, 20], "chest": [-8, 20], "head": [-20, 0, 0], "arm_l": [10, 40], "arm_r": [10, 40]}], [0.3, {"up": true, "hips_at": [0, 0, 0], "leg_l": [30, 14], "leg_r": [-10, 12], "shin_l": 50, "shin_r": 60, "foot_l": 30, "foot_r": 30, "arm_l": [10, 96], "arm_r": [10, 96], "fore_l": 14, "fore_r": 14, "spine": [-14, 0], "chest": [-10, 0]}],
			[0.9, {"leg_l": [10, 16], "leg_r": [4, 14], "shin_l": 12, "shin_r": 10, "spine": [0, 0], "chest": [0, 0], "head": [-6, 0, 0], "arm_l": [10, 110], "arm_r": [10, 70]}], [1.0, {"leg_l": [30, 16], "arm_l": [40, 110]}], [1.2, {"leg_l": [4, 20], "arm_l": [6, 118], "head": [-4, 34, 0]}]],
		"path": spin, "cues": [[0.0, func(d: Death) -> void:
			d.sound("sfx/trickshot/hitmarker", 6.0)
			var x := Node3D.new()
			for i in 4:
				var bar := Kit.bar(Vector3(0.035, 0.2, 0.004), _flat(Color.WHITE))
				var a := PI * 0.25 + i * PI * 0.5
				bar.transform = Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(cos(a), sin(a), 0) * 0.2)
				x.add_child(bar)
			var eye: Vector3 = d.f.global_basis.z
			var cam := d.f.get_viewport().get_camera_3d()
			if cam:
				eye = cam.global_position - d.f.center()
			d.put(x, Transform3D(Basis.looking_at(-eye if eye.length() > 0.1 else Vector3.FORWARD), d.f.center() + eye.normalized() * 0.7))
			var tw := x.create_tween()
			tw.tween_interval(0.35)
			tw.tween_callback(x.hide)], _drop(0.3, "R"), _drop(0.32, "L"), [0.05, func(d: Death) -> void:
				var arms: Object = d.f.get_meta("arms")
				d.drop([arms.pistols.R, arms.pistols.L], Vector3(0, 0, 0.6))], _hear(0.3, "sfx/trickshot/spin", 0.0), _fall(0.9, 1.1, Vector3(0, 0, -0.8)), _hear(1.15, "sfx/trickshot/sad_violin", -8.0)]}


# --- Sits down as if he had all the time in the world, looks at his watch once more, and his head sinks.
static func _vergil() -> Dictionary:
	var sit := _with(SIT, {"spine": [14, 0], "chest": [8, 0], "arm_l": [10, 24], "fore_l": 30, "fist_l": 0.2})
	var watch := _with(sit, {"arm_r": [50, -24], "fore_r": 92, "fist_r": 0.6, "head": [24, -10, 0]})
	return {"secs": 1.7, "keys": [[0.12, {"spine": [20, 0], "chest": [12, 0], "head": [16, 0, 0], "hips_at": [0, -0.08, 0]}], [0.4, _with(KNEEL, {"spine": [18, 0], "head": [10, 0, 0]})], [0.68, sit], [0.9, watch], [1.2, watch],
			[1.45, _with(sit, {"spine": [30, 0], "chest": [20, 0], "head": [44, 6, 0], "arm_r": [30, 14], "fore_r": 16, "fist_r": 0.1})]],
		"cues": [_drop(0.3, "L", Vector3(0.5, 0, 0.2)), _fall(0.68, 0.8), _hear(1.22, "sfx/vergil/click", 0.0, 0.7)]}


# --- Plants his sword, leans on it, and it doesn't hold.
static func _steve() -> Dictionary:
	var lean := {"spine": [26, 0], "chest": [16, 0], "head": [14, 0, 0], "arm_r": [70, -10], "fore_r": 40, "arm_l": [20, 14], "fore_l": 30}
	return {"secs": 1.5, "keys": [[0.12, {"spine": [16, 0], "head": [18, 0, 0]}], [0.4, _with(KNEEL, lean)], [0.75, _with(KNEEL, lean)], [1.1, BELLY]],
		"cues": [_hear(0.4, "sfx/steve/place", 2.0), [0.85, func(d: Death) -> void: d.drop([d.f.get_meta("sword")], Vector3(0, 0, 0.6))], _fall(1.1, 1.1, Vector3(0, 0, 0.8))]}


# --- Got robbed. The controller goes first, then the floor pays for it, and then he lies on it.
static func _lowtiergod() -> Dictionary:
	var up := {"spine": [-6, 0], "chest": [-12, 0], "head": [-22, 0, 0], "arm_l": [168, 20], "arm_r": [168, 20], "fore_l": 40, "fore_r": 40, "fist_l": 1, "fist_r": 1}
	var down := {"spine": [34, 0], "chest": [30, 0], "head": [-20, 0, 0], "arm_l": [64, 8], "arm_r": [64, 8], "fore_l": 6, "fore_r": 6}
	var keys := [[0.1, {"spine": [18, 0], "head": [20, 0, 0], "hips_at": [0, -0.1, 0]}], [0.32, _with(KNEEL, up)]]
	var cues := []
	for i in 3: # He got robbed, and the floor pays for it.
		keys.append_array([[0.42 + i * 0.24, down], [0.54 + i * 0.24, up]])
		cues.append(_fall(0.42 + i * 0.24, 0.6, Vector3(0, 0, 0.7)))
	keys.append([1.3, BELLY])
	cues.append_array([[0.42, func(d: Death) -> void:
		GamePad.shatter(d.f.arena, d.spot(Vector3(0, 0.15, 0.7)))
		d.sound("sfx/lowtiergod/smash", -2.0)], _fall(1.3, 1.1, Vector3(0, 0, 0.8))])
	return {"secs": 1.6, "keys": keys, "cues": cues}


# --- Clutches where it hurts, goes over backwards, and even then nobody gets to look for long: the watch still works.
static func _spy() -> Dictionary:
	return {"secs": 2.1, "leaves": false, "keys": [[0.12, {"spine": [16, 0], "chest": [14, 8], "head": [20, 0, 0], "arm_l": [50, -34], "fore_l": 100, "fist_l": 0.3, "arm_r": [10, 30], "fore_r": 30, "hips_at": [0, -0.06, 0]}],
			[0.42, {"spine": [-6, 0], "chest": [-10, 14], "head": [-22, 10, 8], "arm_r": [20, 60], "fore_r": 20, "fist_r": 0.1}], [0.62, {"up": true, "leg_l": [8, 6], "leg_r": [-4, 8], "shin_l": 10, "shin_r": 14, "foot_l": 18, "foot_r": 22}],
			[1.08, {"head": [-6, 30, 0], "arm_l": [30, 6], "fore_l": 96, "arm_r": [30, 96], "fore_r": 24, "leg_l": [22, 8], "shin_l": 40}]],
		"path": _topple(0.5, 1.08, "back"),
		"cues": [_drop(0.4, "R", Vector3(-0.5, 0, 0.2)), _fall(1.08, 1.0, Vector3(0, 0, -0.9)), _hear(1.3, "sfx/spy/cloak", -2.0)],
		"each": func(d: Death, t: float) -> void:
			d.fade(smoothstep(1.4, 2.0, t))
			if t > 1.35 and t < 1.9 and Engine.get_physics_frames() % 4 == 0:
				d.fx().burst(d.bone(["head", "spine.003", "hips", "shin.L", "shin.R"].pick_random()), {"count": 4, "speed": 0.8, "color": Color(1.0, 0.42, 0.38), "size": 0.06, "life": 0.5, "gravity": -1.5, "box": 0.25})}


# --- Divine light severed. He goes over sideways, stiff as a figure, and his legs don't know it yet.
static func _foxtrot() -> Dictionary:
	var keys := [[0.1, {"spine": [-8, 0], "chest": [-10, 0], "head": [-24, 0, 14], "arm_l": [10, 80], "arm_r": [10, 80], "fore_l": 8, "fore_r": 8, "fist_l": 0, "fist_r": 0}], [0.2, {"head": [-24, 0, -14]}], [0.3, {"head": [-24, 0, 12]}], [0.4, {"up": true, "head": [-24, 0, -8], "leg_l": [8, 4], "leg_r": [8, 4], "shin_l": 4, "shin_r": 4, "foot_l": 20, "foot_r": 20}]]
	for i in 6:
		var s := 1.0 if i % 2 == 0 else -1.0
		var much: float = [1.0, 1.0, 1.0, 0.8, 0.55, 0.3][i]
		keys.append([0.62 + i * 0.16, {"leg_l": [18 + 48 * s * much, 4], "leg_r": [18 - 48 * s * much, 4], "shin_l": 40 - 30 * s * much, "shin_r": 40 + 30 * s * much}])
	return {"secs": 1.75, "keys": keys, "path": _topple(0.42, 0.86, "right", 0.24, 5.0), "cues": [_say(0.05, "DIVINE LIGHT SEVERED", Color("ff3fd0"), 1.0, 2.0, 1.1), _drop(0.12, "gun", Vector3(0.4, 0, 0.4)), _fall(0.86, 1.0, Vector3(-0.9, 0, 0)), _say(1.35, "-$500", Color("8dff6a"), 1.2, 0.9, 0.6), _hear(1.35, "sfx/tyler1/powder", -10.0, 1.6)]}


# --- Down on his knees, both arms to the sky, and then his face finds the floor while the rest of him stays up.
static func _frank() -> Dictionary:
	return {"secs": 1.7, "keys": [[0.12, {"spine": [18, 0], "head": [20, 0, 0], "hips_at": [0, -0.1, 0]}], [0.4, _with(KNEEL, {"spine": [-12, 0], "chest": [-16, 0], "head": [-34, 0, 0], "arm_l": [150, 44], "arm_r": [150, 44], "fore_l": 14, "fore_r": 14, "fist_l": 0.1, "fist_r": 0.1, "jaw": 24})],
			[0.6, {"head": [-34, 0, 9], "arm_l": [156, 40], "arm_r": [146, 48]}], [0.8, {"head": [-34, 0, -9], "arm_l": [146, 48], "arm_r": [156, 40]}], [1.02, {"head": [-34, 0, 0]}],
			[1.32, {"hips": [48, 0, 0], "hips_at": [0, -0.44, 0.02], "leg_l": [52, 10], "leg_r": [46, 10], "shin_l": 94, "shin_r": 90, "spine": [34, 0], "chest": [20, 0], "head": [-12, 30, 0], "arm_l": [10, 30], "arm_r": [4, 26], "fore_l": 10, "fore_r": 14, "jaw": 0}], [1.44, {"hips_at": [0, -0.41, 0.02]}], [1.55, {"hips_at": [0, -0.44, 0.02]}]],
		"cues": [_fall(0.38, 0.8), _hear(1.3, "sfx/frank/flop", 3.0), _fall(1.32, 0.9, Vector3(0, 0, 0.7))]}


# --- One last backspin, and nobody stops it but the floor.
static func _pink() -> Dictionary:
	var path := [[0.1, [0, 0, 0], [0, 0, 0]], [0.36, [120, 90, 0], [0, -0.72, -0.2], "in"]]
	for i in range(1, 13):
		var x := i / 12.0
		path.append([0.36 + 1.3 * x, [120 + 1140.0 * (1.0 - pow(1.0 - x, 2.4)), 90, 0], [0, -0.72, -0.2], "line"])
	return {"secs": 1.85, "keys": [[0.14, {"up": true, "spine": [-8, 0], "head": [10, 0, 0], "arm_l": [60, 60], "arm_r": [60, 60]}], [0.4, {"leg_l": [104, 34], "leg_r": [70, 34], "shin_l": 60, "shin_r": 96, "spine": [30, 0], "chest": [20, 0], "head": [30, 0, 0], "arm_l": [70, 6], "arm_r": [70, 6], "fore_l": 100, "fore_r": 100}],
			[0.75, {"leg_l": [70, 40], "leg_r": [104, 40], "shin_l": 90, "shin_r": 50}], [1.15, {"leg_l": [96, 30], "leg_r": [84, 30], "shin_l": 60, "shin_r": 80}], [1.5, {"leg_l": [70, 40], "leg_r": [70, 40], "shin_l": 40, "shin_r": 40, "spine": [10, 0], "chest": [4, 0], "head": [8, 0, 0], "arm_l": [30, 50], "arm_r": [30, 50], "fore_l": 40, "fore_r": 40}],
			[1.72, {"leg_l": [4, 34], "leg_r": [4, 34], "shin_l": 4, "shin_r": 4, "spine": [0, 0], "chest": [0, 0], "head": [-4, 0, 0], "arm_l": [6, 92], "arm_r": [6, 92], "fore_l": 6, "fore_r": 6, "fist_l": 0, "fist_r": 0}]],
		"path": path, "cues": [_fall(0.36, 0.6), _hear(0.38, "sfx/frank/skid", -2.0), _hear(0.8, "sfx/frank/skid", -6.0, 0.8), _fall(1.72, 0.7)]}


# --- Turns belly up like something under a stone. The feet go on for a bit.
static func _salamander() -> Dictionary:
	var keys := [[0.12, {"up": true, "head": [-10, 0, 0], "arm_l": [60, 60], "arm_r": [60, 60], "fore_l": 60, "fore_r": 60, "fist_r": 0.1}], [0.45, {"hips": [0, 0, 0], "hips_at": [0, 0, 0], "spine": [2, 0], "chest": [2, 0], "head": [-4, 0, 0], "leg_l": [96, 30], "leg_r": [96, 30], "shin_l": 100, "shin_r": 100, "foot_l": 20, "foot_r": 20, "arm_l": [92, 24], "arm_r": [92, 24], "fore_l": 60, "fore_r": 60, "hand_l": 50, "hand_r": 50}]]
	for i in 7:
		var s := 1.0 if i % 2 == 0 else -1.0
		keys.append([0.62 + i * 0.09, {"leg_l": [96 + 16 * s, 30], "leg_r": [96 - 16 * s, 30], "shin_l": 100 - 24 * s, "shin_r": 100 + 24 * s, "arm_l": [92 - 14 * s, 24], "arm_r": [92 + 14 * s, 24]}])
	keys.append([1.36, {"leg_l": [104, 26], "leg_r": [104, 26], "shin_l": 116, "shin_r": 116, "arm_l": [96, 14], "arm_r": [96, 14], "fore_l": 96, "fore_r": 96}])
	keys.append([1.44, {"leg_l": [92, 32], "shin_l": 88}])
	keys.append([1.54, {"leg_l": [106, 26], "shin_l": 118}])
	return {"secs": 1.75, "keys": keys, "path": [[0.1, [0, 0, 0], [0, 0, 0]], [0.3, [0, 40, 0], [0, 0.1, -0.1], "out"], [0.5, [0, 94, 0], [0, -0.72, -0.2], "in"], [0.58, [0, 88, 0], [0, -0.67, -0.2], "out"], [0.66, [0, 92, 0], [0, -0.72, -0.2], "in"]],
		"cues": [_drop(0.1, "R", Vector3(-0.5, 0, 0.2)), _hear(0.05, "sfx/frank/squeak", 0.0, 0.8), _fall(0.5, 0.9), _hear(0.7, "sfx/frank/scratch", -8.0, 1.3), _hear(1.44, "sfx/frank/squeak", -8.0, 0.6)]}


# --- Stands still, hops, and falls out of the picture. Everybody knows this one.
static func _grand_dad() -> Dictionary:
	return {"secs": 2.0, "leaves": false, "keys": [[0.06, {"up": true, "spine": [-4, 0], "chest": [-4, 0], "head": [-8, 0, 0], "arm_l": [150, 34], "arm_r": [150, 34], "fore_l": 30, "fore_r": 30, "fist_l": 0, "fist_r": 0, "leg_l": [26, 30], "leg_r": [26, 30], "shin_l": 60, "shin_r": 60, "foot_l": 24, "foot_r": 24, "jaw": 24}], [0.5, {"jaw": 24}],
			[0.8, {"arm_l": [166, 30], "arm_r": [166, 30]}], [1.0, {"arm_l": [140, 40], "arm_r": [140, 40]}]],
		"path": [[0.45, [0, 0, 0], [0, 0, 0]], [0.8, [0, 0, 0], [0, 1.0, 0], "out"], [1.55, [0, 0, 0], [0, -3.4, 0], "in"]],
		"cues": [_hear(0.0, "sfx/grand_dad/glitch", -4.0), _drop(0.05, "R", Vector3(-0.5, 0, 0)), _hear(0.45, "sfx/grand_dad/zip", 0.0, 0.8), _hear(0.6, "sfx/grand_dad/note_do", 0.0), _hear(0.78, "sfx/grand_dad/note_ti", 0.0, 0.5), _hear(0.94, "sfx/grand_dad/note_la", 0.0, 0.5), _hear(1.1, "sfx/grand_dad/note_fa", 0.0, 0.5), _hear(1.3, "sfx/grand_dad/note_do", 0.0, 0.5)],
		"each": func(d: Death, t: float) -> void: d.body.turner.visible = t < 1.6,
		"after": func(d: Death) -> void: d.body.turner.visible = true}


# --- Old School RuneScape's own, picture by picture out of references/OSRS PK'er/death.gif: eight pictures, each at its own moment and nothing
# between them, then he lies there until he is simply not there any more. The empty bar over his head belongs to it.
static func _pker() -> Dictionary:
	var stand := {"up": true, "hips": [-4, 0], "hips_at": [0, 0.02, 0], "leg_l": [4, 4], "leg_r": [-8, 5], "shin_l": 6, "shin_r": 22, "foot_l": 26, "foot_r": 34, "fist_l": 0.7, "fist_r": 0.9}
	var one := _with(stand, {"spine": [-6, 0], "chest": [-4, 0], "head": [2, 0], "arm_r": [-4, 34], "fore_r": 26, "arm_l": [-6, 26], "fore_l": 18})
	var two := _with(stand, {"spine": [-8, 0], "chest": [-6, 0], "head": [-2, 0], "leg_r": [6, 5], "shin_r": 46, "arm_r": [-8, 54], "fore_r": [44, -10, 0], "arm_l": [-6, 42], "fore_l": 22})
	var three := _with(stand, {"spine": [-10, 0], "chest": [-8, 0], "head": [-8, 0], "arm_r": [-10, 66], "fore_r": [70, -40, 0], "arm_l": [-10, 60], "fore_l": [66, -40, 0]})
	var four := _with(stand, {"spine": [-13, 0], "chest": [-10, 0], "head": [-12, 0], "arm_r": [-14, 82], "fore_r": [66, -92, 0], "arm_l": [-14, 82], "fore_l": [78, -92, 0]})
	var five := {"up": true, "hips": [0, 0], "hips_at": [0, -0.08, 0.02], "spine": [-6, 0], "chest": [-4, 8], "head": [-6, 0], "leg_r": [26, 12], "shin_r": 6, "foot_r": -8, "leg_l": [-14, 8], "shin_l": 34, "foot_l": 26, "arm_r": [4, 56], "fore_r": 16, "arm_l": [4, 62], "fore_l": [112, -70, 0], "fist_l": 0.7, "fist_r": 0.9}
	var six := _with(five, {"hips_at": [0, -0.17, 0.03], "spine": [4, 0], "chest": [2, 4], "head": [4, 0], "leg_l": [-2, 8], "shin_l": 62, "shin_r": 26, "arm_r": [6, 50], "arm_l": [10, 58], "fore_l": [96, -50, 0]})
	var seven := _with(five, {"hips": [16, 0], "hips_at": [0, -0.33, 0.02], "spine": [22, 0], "chest": [14, 0], "head": [26, 0], "leg_r": [44, 10], "shin_r": 62, "leg_l": [20, 8], "shin_l": 92, "foot_l": 40, "foot_r": 0, "arm_r": [14, 44], "fore_r": 14, "arm_l": [14, 46], "fore_l": 18})
	var eight := {"up": true, "hips": [40, 0], "hips_at": [0, -0.46, 0], "spine": [30, 0], "chest": [18, 0], "head": [16, 0], "leg_l": [44, 9], "leg_r": [44, 9], "shin_l": 92, "shin_r": 92, "foot_l": 40, "foot_r": 40, "arm_r": [76, 30], "fore_r": 16, "arm_l": [76, 34], "fore_l": 14, "fist_l": 0.7, "fist_r": 0.9}
	var nine := _with(eight, {"hips": [50, 0], "hips_at": [0, -0.66, -0.12], "leg_l": [118, 12], "leg_r": [118, 12], "shin_l": 154, "shin_r": 154, "spine": [32, 0], "chest": [14, 0], "head": [22, 0], "arm_r": [104, 26], "fore_r": 40, "arm_l": [128, 20], "fore_l": 12})
	return {"secs": 1.0, "steps": true, "leaves": false, "keys": [[0.0, one], [0.1, two], [0.2, three], [0.3, four], [0.64, five], [0.72, six], [0.78, seven], [0.86, eight], [0.92, nine]],
		"cues": [[0.0, func(d: Death) -> void:
			var bar := Kit.bar(Vector3(0.5, 0.075, 0.001), _flat(Color("ff0000")))
			var mat := bar.material_override as StandardMaterial3D
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			d.put(bar, Transform3D(Basis.IDENTITY, d.bone("head") + Vector3.UP * 0.5))
			d.f.set_meta("bar", bar)]],
		"each": func(d: Death, t: float) -> void:
			var bar: Variant = d.f.get_meta("bar")
			if is_instance_valid(bar): # Over the highest part of him, whatever that is.
				bar.global_position = d.f.global_position + Vector3.UP * (maxf(d.bone("head", Vector3(0, 0.3, 0)).y, d.bone("hips", Vector3(0, 0.0, -0.1)).y + 0.1) - d.f.global_position.y + (0.14 if t < 0.86 else 0.5))
				bar.visible = not d.gone}


# --- One more. He is on the floor already, and he will do that push-up.
static func _tyler1() -> Dictionary:
	var down := {"up": true, "spine": [0, 0], "chest": [0, 0], "head": [-24, 0, 0], "arm_l": [34, 56], "arm_r": [34, 56], "fore_l": 118, "fore_r": 118, "fist_l": 0, "fist_r": 0, "leg_l": [0, 7], "leg_r": [0, 7], "shin_l": 0, "shin_r": 0, "foot_l": -10, "foot_r": -10}
	var keys := [[0.12, {"spine": [-10, 0], "head": [-14, 0, 0], "arm_l": [30, 60], "arm_r": [30, 60]}], [0.5, down], [0.68, down], [0.98, {"arm_l": [84, 16], "arm_r": [84, 16], "fore_l": 16, "fore_r": 16, "head": [-30, 0, 0], "jaw": 20}]]
	for i in 5:
		keys.append([1.04 + i * 0.06, {"arm_l": [84, 16 + 4 * (i % 2)], "arm_r": [84, 20 - 4 * (i % 2)], "spine": [0, 0, 2 if i % 2 else -2], "head": [-30, 0, 5 if i % 2 else -5]}])
	keys.append([1.5, _with(down, {"head": [-6, 50, 0], "jaw": 6, "arm_l": [60, 80], "fore_l": 60, "foot_l": 40, "foot_r": 40})])
	var path := _topple(0.16, 0.5, "front", 0.17, 3.0)
	for x: float in [0.0, 0.5, 1.0]:
		var p := _tipped("front", lerpf(90.0, 68.0, x), lerpf(0.17, 0.12, x))
		path.append([lerpf(0.7, 0.98, x), p[0], p[1], "line"])
	var held := _tipped("front", 67.0, 0.12)
	path.append([1.32, held[0], held[1]])
	path += _topple(1.33, 1.48, "front", 0.17, 2.0, 67.0)
	return {"secs": 1.65, "keys": keys, "path": path, "cues": [_drop(0.1, "R", Vector3(-0.5, 0, 0.2)), _drop(0.1, "L", Vector3(0.5, 0, 0.2)), _fall(0.5, 1.2, Vector3(0, 0, 0.9)), _say(0.95, "ONE MORE", Color("ff4a3a"), 1.2, 1.3, 0.5), _fall(1.48, 1.2, Vector3(0, 0, 0.9))]}


# --- An unhandled exception. He stops in the pose every model starts in, and falls over like one.
static func _yandere_dev() -> Dictionary:
	var t_pose := {"up": true, "hips": [0, 0, 0], "hips_at": [0, 0, 0], "spine": [0, 0, 0], "chest": [0, 0, 0], "neck": [0, 0, 0], "head": [0, 0, 0], "arm_l": [0, 90], "arm_r": [0, 90], "fore_l": 0, "fore_r": 0, "hand_l": 0, "hand_r": 0, "fist_l": 0, "fist_r": 0, "leg_l": [0, 0], "leg_r": [0, 0], "shin_l": 0, "shin_r": 0, "foot_l": 0, "foot_r": 0}
	return {"secs": 1.6, "steps": true, "keys": [[0.0, {}], [0.08, t_pose]], "path": _topple(0.8, 1.26, "left", 0.13, 0.0, 0.0, 62.0),
		"cues": [[0.0, func(d: Death) -> void:
			d.drop([d.f.get_meta("chalice")], Vector3(0.3, 0, 0.3))
			d.fx().burst(d.bone("hand.L"), {"count": 20, "speed": 3.0, "color": Color("f2f0e4"), "add": false, "size": 0.1, "life": 0.6, "gravity": 11.0, "grow": 0.7})], _hear(0.08, "sfx/yandere_dev/error", 2.0),
			_say(0.1, "NullReferenceException", Color("ff4a4a"), 0.9, 1.95, 1.2), _hear(1.26, "sfx/yandere_dev/clink", -2.0, 0.7), _fall(1.26, 0.8, Vector3(0.9, 0, 0))],
		"each": func(d: Death, t: float) -> void:
			if t > 0.3 and t < 0.75 and int(t * 30.0) % 4 == 0: # The physics don't agree with the floor.
				d.body.turner.position += Vector3(sin(t * 77.0) * 0.05, 0.03, 0)}


# --- Ninth life. Sits down, finishes the cigarette, and curls up round what is left of it.
static func _yani() -> Dictionary:
	var smoke := []
	for i in 7:
		smoke.append([0.78 + i * 0.06, "head", Vector3(0.0, -0.01, 0.17), Color(0.86, 0.86, 0.9, 0.5), 2, 0.8])
	return {"secs": 1.75, "keys": [[0.14, {"spine": [18, 0], "head": [10, 0, 0], "hips_at": [0, -0.1, 0]}], [0.46, _with(SIT, {"leg_l": [112, 10], "leg_r": [106, 8], "shin_l": 84, "shin_r": 76, "spine": [16, 0], "chest": [8, 0], "head": [6, 0, 0], "arm_l": [50, 14], "arm_r": [40, 14], "fore_l": 30, "fore_r": 34})],
			[0.66, {"chest": [-4, 0], "head": [-4, 0, 0]}], [0.82, {"head": [-28, 0, 6], "chest": [6, 0]}], [1.15, {"head": [-22, 0, 10]}],
			[1.52, {"hips": [0, 0, -86], "hips_at": [0.1, -0.83, 0.0], "leg_l": [92, 2], "leg_r": [104, 2], "shin_l": 112, "shin_r": 122, "spine": [34, 0], "chest": [22, 0], "head": [30, 0, 0], "arm_l": [70, 6], "arm_r": [58, 10], "fore_l": 104, "fore_r": 110, "fist_l": 0.7, "fist_r": 0.7}], [1.7, {"head": [36, 0, 0]}]],
		"puffs": smoke, "cues": [_fall(0.44, 0.5), _hear(0.8, "sfx/yani/exhale", 2.0), _fall(1.5, 0.5, Vector3(0.4, 0, 0)), _hear(1.6, "sfx/yani/sizzle", -4.0)]}


# --- Shows them both arms once more, and is counted out.
static func _zangief() -> Dictionary:
	var count := func(n: String) -> Callable: return func(d: Death) -> void:
		d.fx().word(n, d.spot(Vector3(0, 0.9, -0.6)), Color("ffe08a"), 2.0, 0.22)
		d.sound("sfx/zangief/flat", 0.0, 1.1)
	return {"secs": 1.95, "keys": [[0.14, {"spine": [16, 0], "head": [10, 0, 0], "hips_at": [0, -0.12, 0]}], [0.42, {"arm_l": [6, 92], "arm_r": [6, 92], "fore_l": [116, -90, 0], "fore_r": [116, -90, 0], "fist_l": 1, "fist_r": 1, "spine": [-8, 0], "chest": [-12, 0], "head": [-8, 0, 0], "hips_at": [0, -0.03, 0]}], [0.62, {"head": [-10, 0, 8]}],
			[0.72, {"up": true, "leg_l": [2, 12], "leg_r": [0, 12], "shin_l": 4, "shin_r": 4, "foot_l": 14, "foot_r": 14}], [1.04, {"arm_l": [6, 96], "arm_r": [6, 96], "fore_l": 10, "fore_r": 10, "fist_l": 0.2, "fist_r": 0.2, "chest": [0, 0], "spine": [0, 0], "head": [-4, 0, 0]}],
			[1.42, {"arm_r": [6, 96], "head": [-4, 0, 0]}], [1.56, {"arm_r": [74, 40], "fore_r": 30, "head": [24, 0, 0], "leg_l": [26, 12], "shin_l": 34}], [1.68, {"arm_r": [70, 44], "head": [20, 0, 0]}], [1.84, {"arm_r": [8, 90], "fore_r": 8, "head": [-4, 30, 0], "leg_l": [2, 14], "shin_l": 4}]],
		"path": _topple(0.66, 1.04, "back", 0.2, 5.0),
		"cues": [_hear(0.4, "sfx/zangief/grunt", 0.0), [1.04, func(d: Death) -> void:
			d.sound("sfx/zangief/land", 3.0)
			d.thud(1.8, Vector3(0, 0, -0.9))], [1.2, count.call("1")], [1.5, count.call("2")], [1.82, count.call("3")], _hear(1.95, "sfx/zangief/bell", 0.0)]}
