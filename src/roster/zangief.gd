extends "res://src/roster/parts/guest.gd"
## The strongman. Everything he does is lifting, whirling and dropping, with chalk on his hands (parts/chalk.gd).
## His clips, effects and sounds (sfx/zangief) are his own.

const Chalk := preload("res://src/roster/parts/chalk.gd")
const Seismic := preload("res://src/roster/parts/seismic.gd")
const Grip := preload("res://src/roster/parts/zangief_grip.gd")
const Ring := preload("res://src/roster/parts/storm_stage.gd")

const SWINGS := 6 ## Blows in one lariat.

## Holding somebody flat above his head, one hand under each end of them.
const OVERHEAD := {"spine": -6, "chest": -8, "head": -14, "arm_l": [174, 24], "arm_r": [174, 24], "fore_l": 8, "fore_r": 8, "hand_l": -60, "hand_r": -60, "fist_l": 0.25, "fist_r": 0.25}
## Reaching for somebody, low.
const REACH := {"hips_at": [0, -0.2, 0.12], "spine": 20, "chest": 12, "head": -26, "arm_l": [72, 34], "arm_r": [72, 34], "fore_l": 24, "fore_r": 24, "fist_l": 0.1, "fist_r": 0.1,
	"leg_l": [50, 14, 10], "shin_l": 62, "leg_r": [-4, 16, 14], "shin_r": 46, "foot_r": 10}
## Somebody in his arms, about to be thrown.
const HUG := {"hips_at": [0, -0.22, 0], "hips": 4, "spine": 8, "chest": 6, "head": -10, "arm_l": [62, 16], "arm_r": [62, 16], "fore_l": 44, "fore_r": 44, "fist_l": 0.5, "fist_r": 0.5,
	"leg_l": [38, 18, 12], "leg_r": [38, 18, 12], "shin_l": 60, "shin_r": 60, "foot_l": -14, "foot_r": -14}
## Everything thrown at the floor.
const DRIVE := {"hips_at": [0, -0.42, 0.05], "hips": 12, "spine": 30, "chest": 22, "head": -34, "arm_l": [58, 18], "arm_r": [58, 18], "fore_l": 6, "fore_r": 6, "fist_l": 0.6, "fist_r": 0.6,
	"leg_l": [70, 26, 16], "leg_r": [58, 26, 16], "shin_l": 96, "shin_r": 96, "foot_l": -10, "foot_r": -4}
## Flat in the air like a starfish.
const STAR := {"hips": 74, "spine": -8, "chest": -10, "head": -34, "arm_l": [96, 74], "arm_r": [96, 74], "fore_l": 8, "fore_r": 8, "fist_l": 0, "fist_r": 0,
	"leg_l": [-14, 26, 10], "leg_r": [-14, 26, 10], "shin_l": 12, "shin_r": 12, "foot_l": 50, "foot_r": 50}


func setup() -> void:
	guest("ZANGIEF", "The Red Cyclone. For Mother Russia!", "Heavy", Weight.HEAVY, Color("e23b32"), 2.1, 0.6)
	stance = {"hips_at": Vector3(0, -0.07, 0), "spine": Vector3(12, 0, 0), "chest": Vector3(6, 0, 0), "head": Vector3(-14, 0, 0), "arm_l": Vector3(42, 42, 0), "arm_r": Vector3(34, 44, 0),
		"fore_l": Vector3(72, 0, 0), "fore_r": Vector3(78, 0, 0), "fist_l": Vector3(0.25, 0, 0), "fist_r": Vector3(0.25, 0, 0), "leg_l": Vector3(26, 17, 12), "leg_r": Vector3(-4, 19, 18),
		"shin_l": Vector3(32, 0, 0), "shin_r": Vector3(30, 0, 0)}
	gait = {"stride": 2.1, "lean": 8.0, "twist": 13.0, "sway": 8.0, "lift": 0.07, "arm": 34.0, "elbow": 62.0, "spread": 30.0}
	sounds = {"punch": "sfx/zangief/arm", "punch_heavy": "sfx/zangief/shove", "launch": "", "dash": "sfx/zangief/haul", "whoosh": "", "jump": "sfx/zangief/leap", "land": "sfx/zangief/land", "ult_start": "sfx/zangief/ding"}
	attack = [_clap(), _axe()]
	special = _helicopter("Helicopter Slam", "Lifts somebody over his head, whirls up into the air with them like a rotor, and throws them into the floor.", "HELI", 6.0, 12.0, 21.0, 12.0)
	trick = _lariat()
	power = _bellyflop()
	gadget = _palm()
	ult = Arts.ult(_storm())


func dress(f: Fighter, body: Body) -> void:
	Chalk.dress(f, body)
	if is_instance_valid(f) and f.arena: # Not in the menus.
		Seismic.rehearse(f.arena)


# --- Mouse 1: the clap and the axe ------------------------------------------------------------------------------

## Arms out as wide as a door, and shut. Whoever is in between hears nothing else for a while.
func _clap() -> Move:
	var wide := {"hips": [-4, 0], "spine": -8, "chest": -18, "head": [2, 0], "arm_l": [84, 88], "arm_r": [84, 88], "fore_l": 12, "fore_r": 12, "hand_l": -30, "hand_r": -30, "fist_l": 0, "fist_r": 0}
	var shut := {"hips": [6, 0], "spine": 16, "chest": 16, "head": [-24, 0], "arm_l": [88, -14], "arm_r": [88, -14], "fore_l": 14, "fore_r": 14, "hand_l": 0, "hand_r": 0, "fist_l": 0, "fist_r": 0}
	return blow("Iron Hands", "Opens his arms like a door, and shuts it on somebody.", "CLAP", 0.62, 0.44, 2.5, Clip.make(0.62, [[0.0, {}], [0.15, wide], [0.19, wide, "line"], [0.24, shut, "in"], [0.42, shut], [0.62, {}]])) \
		.at(0.0, func(c: Cast) -> void: Chalk.hands(c.f, true)) \
		.at(0.13, func(c: Cast) -> void: c.sound("swing", -2.0, 0.95)) \
		.at(0.23, func(c: Cast) -> void:
			c.melee({"dmg": 8.6, "knock": 6.0, "lift": 0.2, "reach": 2.7, "arc": 130.0, "sound": "sfx/zangief/jab", "tag": "hand"})
			var at := c.f.muzzle(1.1, 0.0)
			for way: float in [-1.0, 1.0]: # The chalk goes out between his palms, up and down and ahead.
				Chalk.puff(c.fx(), at, Vector3.UP * way + c.flat() * 0.3, 4, 0.22, 6.0, 26.0)
			Chalk.puff(c.fx(), at, c.flat(), 4, 0.2, 7.0, 30.0)
			c.sound("clap")
			c.f.body.squash(-0.14)) \
		.after(func(c: Cast) -> void: Chalk.hands(c.f, false))


## Both feet planted, one arm all the way up, and down like an axe into a log.
func _axe() -> Move:
	var up := {"hips_at": [0, 0.03, -0.05], "hips": [-6, -16], "spine": [-12, -10], "chest": [-16, -22], "head": [6, 40], "arm_r": [196, 18], "fore_r": 52, "fist_r": 0, "arm_l": [96, 6], "fore_l": 14, "fist_l": 0,
		"leg_l": [44, 12, 8], "shin_l": 40, "leg_r": [-14, 14, 14], "shin_r": 20, "foot_r": 24}
	var down := {"hips_at": [0, -0.24, 0.16], "hips": [14, 14], "spine": [28, 12], "chest": [22, 22], "head": [-40, -34], "arm_r": [46, -14], "fore_r": 4, "fist_r": 0, "arm_l": [-44, 34], "fore_l": 60,
		"leg_l": [62, 14, 8], "shin_l": 70, "leg_r": [-20, 16, 16], "shin_r": 34, "foot_r": 26}
	return Move.new("Timber Chop", "One arm goes up like an axe and comes down like one.").time(0.7, 0.52).with({"reach": 2.6, "lunge": 3.2, "icon": "CHOP", "walk": 0.08,
			"anim": Clip.make(0.7, [[0.0, {}], [0.17, up], [0.235, down, "in"], [0.48, down], [0.7, {}]])}) \
		.at(0.0, func(c: Cast) -> void: Chalk.hands(c.f, true)) \
		.at(0.08, func(c: Cast) -> void: _shout(c, "grunt", -5.0)) \
		.at(0.16, func(c: Cast) -> void: c.sound("haul", -1.0)) \
		.at(0.22, func(c: Cast) -> void:
			c.melee({"dmg": 10.35, "knock": 14.0, "lift": 0.45, "reach": 2.8, "sound": "sfx/zangief/chop", "tag": "quake"})
			Chalk.swing(c.f, 2.5, -95.0, 60.0, -82.0)
			Chalk.puff(c.fx(), c.f.global_position + c.flat() * 1.5 + Vector3.UP * 0.3, Vector3.UP, 9, 0.4, 3.0, 80.0)
			c.f.body.squash(-0.2)) \
		.after(func(c: Cast) -> void: Chalk.hands(c.f, false))


# --- E: the lariat ----------------------------------------------------------------------------------------------------

## How far he has turned: slow to start, then a blur, and round to the front again.
static func _whirled(t: float) -> float:
	var x := clampf((t - 0.2) / 0.92, 0.0, 1.0)
	return 360.0 * 4.0 * lerpf(x, x * x * (3.0 - 2.0 * x), 0.6)


func _lariat() -> Move:
	var coil := {"hips_at": [0, -0.24, 0], "hips": [6, -20], "spine": [18, -22], "chest": [10, -30], "head": [-20, 46], "arm_l": [70, -26], "arm_r": [30, -30], "fore_l": 70, "fore_r": 80, "fist_l": 1, "fist_r": 1,
		"leg_l": [44, 14, 8], "leg_r": [30, 18, 16], "shin_l": 66, "shin_r": 64, "foot_l": -16, "foot_r": -10}
	var wide := func(up: float, left: bool) -> Dictionary: # Arms out like the crossbar of a carousel, one foot after the other.
		return {"hips_at": [0, up, 0], "hips": [0, 0, 4.0 if left else -4.0], "spine": -3, "chest": -7, "head": -2, "arm_l": [0, 91], "arm_r": [0, 91], "fore_l": 3, "fore_r": 3, "fist_l": 1, "fist_r": 1,
			"leg_l": [30.0 if left else 2.0, 14, 8], "leg_r": [2.0 if left else 30.0, 14, 8], "shin_l": 52 if left else 8, "shin_r": 8 if left else 52, "foot_l": 34 if left else 12, "foot_r": 12 if left else 34}
	var keys := [[0.0, {}], [0.15, coil], [0.24, wide.call(0.03, true), "in"]]
	for i in 6:
		keys.append([0.38 + 0.13 * i, wide.call(0.05 if i % 2 else 0.0, i % 2 == 1), "line"])
	keys.append([1.16, {"hips_at": [0, -0.2, 0], "hips": [6, 10], "spine": [12, 8], "chest": [6, 14], "head": [-16, -20], "arm_l": [-10, 84], "arm_r": [40, 78], "fore_l": 6, "fore_r": 6, "fist_l": 1, "fist_r": 1,
		"leg_l": [48, 24, 10], "leg_r": [4, 26, 16], "shin_l": 62, "shin_r": 44}])
	keys.append([1.27, keys[-1][1]])
	keys.append([1.5, {}])
	return Move.new("Carousel Lariat", "Both arms out and round he goes. Everybody close gets an arm across the chest, again and again.").time(1.5, 1.24) \
		.with({"cooldown": 7.0, "reach": 3.0, "icon": "LARIAT", "walk": 0.85, "tough": true, "turn": false, "anim": Clip.make(1.5, keys, {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			Chalk.hands(c.f, true)
			_shout(c, "grunt", -5.0)) \
		.at(0.18, func(c: Cast) -> void:
			c.data.whirl = Chalk.whirl(c.f, 2.3, 2.1, 1.0)
			c.sound("lariat", 1.0)) \
		.during(0.18, 1.16, func(c: Cast, _dt: float) -> void: Kit2.twirl(c.f, _whirled(c.t))) \
		.every(0.24, 0.07, 12, func(c: Cast, _i: int) -> void: Chalk.sweep(c, 1.7)) \
		.every(0.27, 0.155, SWINGS, func(c: Cast, i: int) -> void:
			var last := i == SWINGS - 1
			c.melee({"dmg": 4.4 if last else 2.2, "knock": 16.0 if last else 1.5, "lift": 0.5, "reach": 3.0, "arc": 360.0, "flurry": not last, "key": "s%d" % i,
				"sound": "sfx/zangief/clothesline" if last else "sfx/zangief/arm", "tag": "quake" if last else "arm"})
			if last:
				for w: Variant in c.arena.views:
					w.shake_at(c.f.global_position, 0.3)) \
		.at(1.12, func(c: Cast) -> void:
			Chalk.blow_out(c.data.get("whirl"), 0.4)
			c.fx().dust(c.f.global_position, 16)
			c.f.body.squash(-0.18)) \
		.after(func(c: Cast) -> void:
			Kit2.twirl(c.f, 0.0)
			Chalk.hands(c.f, false)
			Chalk.blow_out(c.data.get("whirl")))


# --- RMB: the helicopter ----------------------------------------------------------------------------------------

## Grab, overhead, up like a rotor, down through the floor. `up`: how hard he jumps.
func _helicopter(label: String, info: String, icon: String, cd: float, dmg: float, knock: float, up: float) -> Move:
	var lead := 0.2
	var leap := lead + 0.32
	var land := leap + up / 18.0 + 0.06
	var keys := [[0.0, {}], [0.13, REACH]]
	var squat := OVERHEAD.duplicate()
	squat.merge({"hips_at": [0, -0.3, 0], "leg_l": [58, 22, 14], "leg_r": [58, 22, 14], "shin_l": 88, "shin_r": 88, "foot_l": -18, "foot_r": -18})
	var fly := OVERHEAD.duplicate()
	fly.merge({"hips_at": [0, 0.04, 0], "leg_l": [34, 10, 6], "leg_r": [-10, 10, 6], "shin_l": 74, "shin_r": 40, "foot_l": 36, "foot_r": 40})
	keys.append_array([[lead + 0.1, HUG], [lead + 0.24, squat], [leap + 0.06, fly, "in"], [land - 0.13, fly], [land, DRIVE, "in"], [land + 0.3, DRIVE], [land + 0.58, {}]])
	var m := Move.new(label, info).time(land + 0.58, land + 0.4).with({"cooldown": cd, "reach": 2.4, "icon": icon, "lunge": 3.2, "walk": 0.2, "tough": true, "turn": false,
			"anim": Clip.make(land + 0.58, keys, {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void: Chalk.hands(c.f, true)) \
		.at(0.05, func(c: Cast) -> void: c.sound("swing", -3.0, 0.9)) \
		.at(0.14, func(c: Cast) -> void:
			c.melee({"dmg": 2.0, "knock": 0.0, "reach": 2.6, "arc": 120.0, "hold": land + 0.3, "flurry": true, "key": "grab", "sound": "sfx/zangief/clinch"})) \
		.during(0.15, land, func(c: Cast, _dt: float) -> void:
			var who := Kit2.held(c)
			if not who.is_empty():
				c.data.got = true
			elif c.t > 0.34 and not c.data.has("got"):
				c.f.body.stop() # Thin air.
				c.finish()
				return
			_hoist(c, who, lead, leap, land)
			if c.data.has("got") and c.t > leap and c.mine() and c.t > land - 0.24:
				c.f.velocity.y = -30.0)
	return m.at(lead + 0.06, func(c: Cast) -> void:
			if c.data.has("got"):
				_shout(c, "heave", -2.0)) \
		.at(leap, func(c: Cast) -> void:
			if c.data.has("got"):
				c.hop(up)
				c.sound("leap", 0.0, 0.95)
				c.sound("rotor", 1.0, 1.05)
				c.fx().dust(c.f.global_position, 22)
				c.f.body.squash(0.25)
				c.data.whirl = Chalk.whirl(c.f, 1.9, 3.3, 2.0)) \
		.at(land, func(c: Cast) -> void:
			if not c.data.has("got"):
				return
			for v in Kit2.held(c):
				c.hit(v, {"dmg": dmg, "knock": knock, "lift": 0.7, "dir": c.flat(), "key": "pile", "word": label.to_upper() + "!", "sound": "sfx/zangief/flat", "tag": "quake"})
			c.blast({"radius": 3.0, "dmg": 5.0, "knock": 11.0, "lift": 0.5, "key": "near", "tag": "quake", "sound": "sfx/zangief/arm"})
			var at := Kit2.floor_at(c.arena, c.f.global_position + c.flat() * 0.7)
			_quake(c, at, 3.4, 0.3)
			Chalk.puff(c.fx(), at + Vector3.UP * 0.3, Vector3.UP, 26, 0.8, 9.0, 85.0)
			Chalk.blow_out(c.data.get("whirl"), 0.35)
			c.f.body.squash(-0.35)
			c.sound("crunch", 4.0)) \
		.at(land + 0.04, func(c: Cast) -> void: Kit2.let_go(c)) \
		.after(func(c: Cast) -> void:
			Kit2.twirl(c.f, 0.0)
			Kit2.let_go(c)
			Chalk.hands(c.f, false)
			Chalk.blow_out(c.data.get("whirl")))


# --- Q: the Bolshoi Storm Buster ----------------------------------------------------------------------------------------
# His Critical Art in Street Fighter 6 (the owner's wish, 2026-12-29, https://www.youtube.com/watch?v=jdW8UmSMF7k), beat for beat and about twice as fast:
# roars, takes them by the head and puts them down, shows himself to the house, pulls them up by the wrist and onto his shoulders, spins up
# to the lights with them upside down, and sits down. The ring round it and its cameras are parts/storm_stage.gd.

const CATCH := 0.3
const SLAM := 1.62
const UP := 4.08
const CRASH := 5.55
const LET_GO := 6.15

const ROARS := {"hips_at": [0, -0.16, 0], "hips": -6, "spine": -8, "chest": -12, "head": -6, "arm_l": [150, 52], "arm_r": [150, 52], "fore_l": 62, "fore_r": 62, "fist_l": 0.35, "fist_r": 0.35,
	"leg_l": [24, 30, 16], "leg_r": [18, 30, 18], "shin_l": 44, "shin_r": 40, "jaw": 24}
const BY_THE_HEAD := {"hips_at": [0, -0.1, 0], "spine": 10, "chest": [6, 14], "head": [-4, -6], "arm_r": [78, -4], "fore_r": 34, "hand_r": 30, "fist_r": 0.3, "arm_l": [40, 40], "fore_l": 80, "fist_l": 1,
	"leg_l": [34, 18, 12], "leg_r": [2, 20, 18], "shin_l": 40, "shin_r": 36}
const LIFTS_HEAD := {"hips_at": [0, -0.04, -0.05], "spine": -8, "chest": [-12, -22], "head": [0, 14], "arm_r": [128, 8], "fore_r": 40, "hand_r": 30, "fist_r": 0.3, "arm_l": [30, 46], "fore_l": 90, "fist_l": 1,
	"leg_l": [30, 18, 12], "leg_r": [-10, 20, 18], "shin_l": 30, "shin_r": 34}
const PUTS_DOWN := {"hips_at": [0, -0.4, 0.14], "hips": 20, "spine": 32, "chest": [24, 20], "head": -30, "arm_r": [52, 0], "fore_r": 4, "fist_r": 0.4, "arm_l": [-40, 40], "fore_l": 60, "fist_l": 1,
	"leg_l": [76, 20, 12], "leg_r": [16, 24, 18], "shin_l": 84, "shin_r": 80, "foot_r": 20}
const FLEX := {"hips_at": [0, -0.08, 0], "spine": -4, "chest": -12, "head": -8, "arm_l": [84, 84], "arm_r": [84, 84], "fore_l": 118, "fore_r": 118, "fist_l": 1, "fist_r": 1,
	"leg_l": [16, 24, 14], "leg_r": [8, 24, 18], "shin_l": 26, "shin_r": 26}
const SALUTE := {"hips_at": [0, -0.06, 0], "spine": [-6, 6], "chest": [-12, 14], "head": [-16, 18], "arm_l": [168, 26], "fore_l": 12, "fist_l": 1, "arm_r": [40, 10], "fore_r": 112, "fist_r": 1,
	"leg_l": [22, 22, 14], "leg_r": [2, 24, 18], "shin_l": 30, "shin_r": 26}
const TAKES_WRIST := {"hips_at": [0, -0.42, 0], "hips": 26, "spine": 34, "chest": [22, 16], "head": -26, "arm_r": [66, 4], "fore_r": 10, "fist_r": 0.9, "arm_l": [30, 40], "fore_l": 60, "fist_l": 0.6,
	"leg_l": [80, 24, 14], "leg_r": [60, 26, 18], "shin_l": 92, "shin_r": 88}
const YANKS := {"hips_at": [0, -0.02, -0.08], "spine": -10, "chest": [-14, -20], "head": [4, 14], "arm_r": [172, 14], "fore_r": 22, "fist_r": 0.9, "arm_l": [50, 20], "fore_l": 70, "fist_l": 0.4,
	"leg_l": [28, 20, 12], "leg_r": [-8, 22, 18], "shin_l": 30, "shin_r": 28}
const ON_SHOULDERS := {"hips_at": [0, -0.12, 0], "spine": 14, "chest": 4, "head": -22, "arm_l": [96, 72], "arm_r": [96, 72], "fore_l": 74, "fore_r": 74, "fist_l": 0.6, "fist_r": 0.6,
	"leg_l": [26, 24, 14], "leg_r": [16, 24, 18], "shin_l": 44, "shin_r": 40, "jaw": 14}
const HUG_UPSIDE_DOWN := {"hips": 4, "spine": 4, "chest": 2, "head": -16, "arm_l": [70, -6], "arm_r": [70, -6], "fore_l": 62, "fore_r": 62, "fist_l": 0.6, "fist_r": 0.6}


static func _sits() -> Dictionary:
	var p := HUG_UPSIDE_DOWN.duplicate()
	p.merge({"hips_at": [0, -0.86, -0.1], "hips": -6, "spine": 14, "chest": 8, "head": -10, "leg_l": [92, 30, 14], "leg_r": [92, 30, 14], "shin_l": 14, "shin_r": 14, "foot_l": -20, "foot_r": -20}, true)
	return p


func _storm() -> Move:
	var squat := ON_SHOULDERS.duplicate()
	squat.merge({"hips_at": [0, -0.42, 0], "leg_l": [70, 26, 14], "leg_r": [70, 26, 18], "shin_l": 104, "shin_r": 104, "foot_l": -24, "foot_r": -24}, true)
	var fly := HUG_UPSIDE_DOWN.duplicate()
	fly.merge({"leg_l": [38, 12, 6], "leg_r": [-6, 12, 6], "shin_l": 84, "shin_r": 50, "foot_l": 40, "foot_r": 40}, true)
	var sits := _sits()
	var keys := [[0.0, {}], [0.14, REACH], [CATCH, REACH], [0.46, ROARS, "in"], [1.0, ROARS], [1.1, BY_THE_HEAD, "line"], [1.34, BY_THE_HEAD], [1.5, LIFTS_HEAD], [SLAM, PUTS_DOWN, "in"], [1.86, PUTS_DOWN],
		[2.12, FLEX], [2.38, FLEX], [2.52, SALUTE, "over"], [2.8, SALUTE], [2.92, TAKES_WRIST], [3.1, TAKES_WRIST], [3.28, YANKS, "in"], [3.46, ON_SHOULDERS], [3.84, ON_SHOULDERS], [3.94, squat], [UP - 0.04, squat],
		[UP + 0.12, fly, "in"], [CRASH - 0.16, fly], [CRASH, sits, "in"], [LET_GO + 0.15, sits], [LET_GO + 0.62, {}]]
	var m := Move.new("Bolshoi Storm Buster", "Grabs somebody close. Then it is his show: a slam, a pose for the house, and a spinning piledriver from under the lights.").time(LET_GO + 0.62, LET_GO + 0.5) \
		.with({"reach": 2.4, "icon": "STORM", "lunge": 3.2, "walk": 0.0, "tough": true, "turn": false, "anim": Clip.make(LET_GO + 0.62, keys, {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void: Chalk.hands(c.f, true)) \
		.at(0.05, func(c: Cast) -> void: c.sound("swing", -3.0, 0.9)) \
		.during(0.14, CATCH, _snatch) \
		.during(0.16, LET_GO, _perform) \
		.at(0.46, func(c: Cast) -> void:
			if _ring(c):
				_shout(c, "roar", 2.0)
				for w: Variant in c.arena.views:
					w.shake_at(c.f.global_position, 0.5)) \
		.every(0.42, 0.1, 6, func(c: Cast, i: int) -> void: # Burning, as in the film.
			var ring := _ring(c)
			if ring:
				ring.put(func() -> void:
					var side := 1.0 if i % 2 else -1.0
					c.fx().sparks(ring.to_global(Vector3(side * 1.3, 0.4, -0.5)), Vector3.UP, Color("ff9a2a"), 12, 9.0))) \
		.at(1.1, func(c: Cast) -> void: _heard(c, "clinch", 0.0)) \
		.at(1.42, func(c: Cast) -> void:
			if _ring(c):
				_shout(c, "grunt", -2.0)) \
		.at(SLAM, _put_down) \
		.at(2.0, func(c: Cast) -> void: _heard(c, "crowd", 0.0)) \
		.at(2.5, func(c: Cast) -> void:
			_heard(c, "swing", -5.0)
			var ring := _ring(c)
			if ring:
				ring.put(func() -> void: Chalk.puff(c.fx(), ring.to_global(Vector3(0.6, 2.5, 0)), Vector3.UP, 7, 0.25, 3.0, 70.0))) \
		.at(2.94, func(c: Cast) -> void: _heard(c, "jab", -1.0)) \
		.at(3.14, func(c: Cast) -> void: _heard(c, "haul", 0.0)) \
		.at(3.44, func(c: Cast) -> void: _heard(c, "arm", 0.0)) \
		.at(3.88, func(c: Cast) -> void:
			if _ring(c):
				_shout(c, "heave", 2.0)) \
		.at(UP, func(c: Cast) -> void:
			var ring := _ring(c)
			if ring == null:
				return
			c.sound("leap", 1.0, 0.95)
			c.sound("rotor", 2.0, 0.9)
			ring.put(func() -> void: c.fx().dust(c.f.global_position, 24))
			c.data.whirl = Chalk.whirl(c.f, 1.9, 3.4, 2.0)
			ring.show_here(c.data.whirl)) \
		.at(4.85, func(c: Cast) -> void: Chalk.blow_out(c.data.get("whirl"), 0.4)) \
		.at(5.22, func(c: Cast) -> void: # On the way down it is over them.
			var ring := _ring(c)
			if ring == null:
				return
			_heard(c, "swing", 2.0)
			c.data.dive = Chalk.whirl(c.f, 1.2, 2.6, -3.0)
			ring.show_here(c.data.dive)) \
		.at(CRASH, _sit_down) \
		.at(LET_GO, _finish) \
		.at(LET_GO + 0.05, func(c: Cast) -> void: Kit2.let_go(c)) \
		.after(func(c: Cast) -> void:
			Kit2.twirl(c.f, 0.0)
			c.f.body.position = Vector3.ZERO
			Kit2.let_go(c)
			Chalk.hands(c.f, false)
			Chalk.blow_out(c.data.get("whirl"))
			Chalk.blow_out(c.data.get("dive"))
			var ring := _ring(c)
			if ring:
				if c.t < LET_GO and is_instance_valid(ring.v) and ring.v.state == Fighter.S.HELD and ring.v.held_by == c.f:
					ring.v.stun = 0.0 # Cut short: they are free at once.
				ring.close())
	return m


## The ring, once he has somebody. null: he hasn't, or no longer.
static func _ring(c: Cast) -> Ring:
	return c.data.ring if is_instance_valid(c.data.get("ring")) else null


static func _heard(c: Cast, event: String, db: float) -> void:
	if _ring(c):
		c.sound(event, db)


## One person, the nearest in front of him.
static func _snatch(c: Cast, _dt: float) -> void:
	if not c.mine() or c.landed > 0:
		return
	var best: Fighter = null
	for v in c.arena.targets(c.f):
		var d := (v.global_position - c.f.global_position) * Vector3(1, 0, 1)
		if absf(v.global_position.y - c.f.global_position.y) > 2.4 or d.length() - v.radius() > 2.6 * c.f.size() or (d.length() > 0.9 and c.flat().angle_to(d) > 1.05) or c.arena.wall_between(c.f.center(), v.center()):
			continue
		if best == null or d.length() < best.global_position.distance_to(c.f.global_position):
			best = v
	if best:
		c.hit(best, {"dmg": 2.0, "knock": 0.0, "hold": 3.0, "flurry": true, "key": "grab", "sound": "sfx/zangief/clinch"})


## Every tick of it, on every machine.
static func _perform(c: Cast, _dt: float) -> void:
	var who := Kit2.held(c)
	if who.is_empty():
		if c.data.has("ring") or c.t > CATCH + 0.12: # Thin air, or somebody took them away.
			c.f.body.stop()
			c.finish()
		return
	var v := who[0]
	if not c.data.has("ring"):
		c.t = maxf(c.t, CATCH) # The same for everybody from here on.
		c.f.body.clip_t = c.t
		var way := (v.global_position - c.f.global_position) * Vector3(1, 0, 1)
		if way.length() > 0.1:
			c.f.facing = atan2(-way.x, -way.z)
		for one: Fighter in [c.f, v]:
			one.buff("ring", LET_GO + 1.0, {"only": c.f.seat})
		c.data.ring = Ring.open(c, v)
		Chalk.hands(c.f, false)
		c.data.room = _room(c)
		Kit2.jam(c, "music/ult_zangief", LET_GO)
	var t := c.t
	if c.mine():
		c.f.velocity = Vector3(0, minf(c.f.velocity.y, 0.0), 0)
	var high := 0.0
	if t > UP and t < CRASH: # Up slowly to a stop under the lights, and down all at once.
		var top: float = c.data.room
		high = top * (1.0 - pow(1.0 - clampf((t - UP) / 0.95, 0.0, 1.0), 2.4)) if t < 5.2 else top * (1.0 - pow(clampf((t - 5.2) / (CRASH - 5.2), 0.0, 1.0), 2.0))
	c.data.ring.high = high
	c.f.body.position = Vector3.UP * high
	if is_instance_valid(c.data.get("whirl")):
		c.data.whirl.position.y = maxf(high - 2.7, 0.0) # The wind trails after them.
	if is_instance_valid(c.data.get("dive")):
		c.data.dive.position.y = high + 1.5
	var spin := 0.0
	if t < UP: # His back to them, then round to the front again, one arm up.
		spin = 200.0 * smoothstep(1.86, 2.1, t) + 160.0 * smoothstep(2.3, 2.54, t)
	else:
		var x := clampf((t - UP) / (CRASH - 0.05 - UP), 0.0, 1.0)
		spin = 360.0 * 5.0 * lerpf(x, x * x, 0.35)
	Kit2.twirl(c.f, spin)
	_place(c, v, t, high, spin if t >= UP else 0.0)


## How far up there is room for both of them, in metres.
static func _room(c: Cast) -> float:
	var from := c.f.global_position + Vector3.UP * 1.2
	var roof := c.arena.ray(from, from + Vector3.UP * 11.0)
	return clampf((roof.position.y - from.y if not roof.is_empty() else 11.0) - 2.6, 1.0, 6.5)


## Where they are and how they lie: [when, their middle, where the head points, where they look].
static func _place(c: Cast, v: Fighter, t: float, high: float, spin: float) -> void:
	var tall := v.def.height
	var half := tall * 0.5
	var near := c.f.radius() + v.def.radius
	var upside := Vector3(0, half + 0.03, 0.42)
	var by_head := Vector3(0, maxf(1.55 - half * 0.62, half * 0.86), near + 0.25 - clampf(0.97 - half, 0.0, 0.3) * 0.78) # The short ones hang from his hand.
	var keys := [
		[1.0, Vector3(0, half, near + 0.35), Vector3.UP, Vector3.FORWARD],
		[1.12, by_head, Vector3(0, 0.62, -0.78), Vector3(0, -0.78, -0.62)],
		[1.34, by_head, Vector3(0, 0.62, -0.78), Vector3(0, -0.78, -0.62)],
		[1.5, Vector3(-0.1, half + 0.35, near + 0.05), Vector3(0, 1, -0.15), Vector3(0, -0.15, -1)],
		[SLAM, Vector3(0, half * 0.9, near + 0.25), Vector3(0, -0.92, -0.4), Vector3(0, 0.4, -0.92)],
		[1.72, Vector3(0, half * 0.75, near + 0.4), Vector3(0, -0.8, -0.6), Vector3(0, 0.6, -0.8)],
		[1.94, Vector3(0, 0.22, near + 0.75), Vector3(-0.8, 0, -0.6), Vector3.UP],
		[2.86, Vector3(0, 0.22, near + 0.75), Vector3(-0.8, 0, -0.6), Vector3.UP],
		[3.1, Vector3(-0.1, 0.3, near + 0.5), Vector3(-0.7, 0.25, -0.65), Vector3(-0.1, 1, 0)],
		[3.28, Vector3(-0.25, half + 0.3, near + 0.05), Vector3(-0.2, 1, -0.1), Vector3(0, 0, -1)],
		[3.46, Vector3(0, 1.92, -0.14), Vector3(-1, 0.06, 0), Vector3(0, -1, 0)],
		[3.84, Vector3(0, 1.9, -0.14), Vector3(-1, 0.06, 0), Vector3(0, -1, 0)],
		[3.94, Vector3(0, 1.58, -0.02), Vector3(-1, 0.06, 0), Vector3(0, -1, 0)],
		[UP, Vector3(0, 1.58, -0.02), Vector3(-1, 0.06, 0), Vector3(0, -1, 0)],
		[UP + 0.22, upside + Vector3(0, 0.3, 0), Vector3.DOWN, Vector3.FORWARD],
		[CRASH - 0.1, upside + Vector3(0, 0.3, 0), Vector3.DOWN, Vector3.FORWARD],
		[CRASH, upside, Vector3.DOWN, Vector3.FORWARD],
	]
	var i := 0
	while i < keys.size() - 1 and float(keys[i + 1][0]) <= t:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[mini(i + 1, keys.size() - 1)]
	var x := clampf((t - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0)
	x = x * x * (3.0 - 2.0 * x)
	var how := Basis(_turned(a).slerp(_turned(b), x))
	Grip.put(c, v, (a[1] as Vector3).lerp(b[1], x) + Vector3.UP * high, how, spin)


static func _turned(key: Array) -> Quaternion:
	var up := (key[2] as Vector3).normalized()
	var face := key[3] as Vector3
	return Grip.pose(up, (face - up * face.dot(up)).normalized()).orthonormalized().get_rotation_quaternion()


## By the head, into the floor. It never ends them: the show goes on.
static func _put_down(c: Cast) -> void:
	var ring := _ring(c)
	if ring == null:
		return
	for v in Kit2.held(c):
		c.data.owes = 33.0
		c.hit(v, {"dmg": minf(10.0, maxf(v.health - 1.0, 0.0) / maxf(c.f.stat("damage") * v.stat("taken"), 0.1)), "knock": 0.0, "hold": 4.9, "flurry": true, "key": "slam", "sound": "sfx/zangief/flat"})
	var at := ring.to_global(Vector3(0, 0, 1.6))
	_quake(c, at, 1.9, 0.12)
	c.sound("rubble", -4.0)
	ring.put(func() -> void:
		Chalk.puff(c.fx(), at + Vector3.UP * 0.1, Vector3.UP, 7, 0.22, 4.0, 88.0)
		c.fx().sparks(at + Vector3.UP * 0.4, Vector3.UP, Color.WHITE, 16, 10.0))
	c.f.body.squash(-0.15)


## The floor gives way. They stay in it for a moment.
static func _sit_down(c: Cast) -> void:
	var ring := _ring(c)
	if ring == null:
		return
	for v in Kit2.held(c):
		var most := maxf(v.health - 1.0, 0.0) / maxf(c.f.stat("damage") * v.stat("taken"), 0.1)
		var now := minf(27.0, most)
		c.data.owes = 33.0 - now
		c.hit(v, {"dmg": now, "knock": 0.0, "hold": 1.5, "flurry": true, "key": "crash", "sound": "sfx/zangief/flat"})
	var near := {"radius": 3.0, "dmg": 5.0, "knock": 11.0, "lift": 0.5, "key": "near", "tag": "quake", "sound": "sfx/zangief/arm", "skip": ring.v}
	c.blast(near)
	var at := Kit2.floor_at(c.arena, c.f.global_position)
	_quake(c, at, 6.5, 0.85)
	ring.put(func() -> void:
		c.fx().sparks(at + Vector3.UP * 0.3, Vector3.UP, Color("ffb02a"), 40, 16.0))
	Chalk.blow_out(c.data.get("dive"), 0.35)
	c.f.body.squash(-0.3)
	c.sound("crunch", 6.0, 0.86)


## And over they go. The rest of what it costs them comes now, so whoever it ends goes flying.
static func _finish(c: Cast) -> void:
	if _ring(c) == null:
		return
	for v in Kit2.held(c):
		c.hit(v, {"dmg": float(c.data.get("owes", 6.0)), "knock": 31.0, "lift": 0.7, "dir": Basis(Vector3.UP, c.f.facing) * Vector3.FORWARD, "key": "pile", "last": true, "word": "STORM BUSTER!", "sound": "sfx/zangief/shove", "tag": "quake"})
	c.sound("bell", 2.0)
	c.sound("crowd", -3.0)
	c.data.ring.close()


## Where the one he holds is at every moment, and how far he has turned himself.
static func _hoist(c: Cast, who: Array[Fighter], lead: float, leap: float, land: float) -> void:
	var t := c.t
	var palms := Grip.hands(c.f)
	var up := smoothstep(0.0, 0.12, t - lead)
	var high := smoothstep(0.08, 0.24, t - lead)
	var spin := 0.0
	if t > lead + 0.22: # The rotor starts on the ground.
		var x := clampf((t - lead - 0.22) / (land - 0.1 - lead - 0.22), 0.0, 1.0)
		spin = 360.0 * roundf(3.0 + 2.2 * (land - leap - 0.7)) * lerpf(x * x, x, 0.45)
	Kit2.twirl(c.f, spin)
	var flat := Grip.pose(Vector3.RIGHT, Vector3.UP) # Across his hands, on their back.
	var stood := Grip.tipped(0.0, true)
	for v in who:
		var tall := v.def.height
		var mid := Vector3(0, tall * 0.5, c.f.radius() + 0.55).lerp(palms - stood.y * 0.15, up)
		mid = mid.lerp(palms + Vector3.UP * 0.2, high)
		var how := Basis(stood.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), high))
		mid.y = maxf(mid.y, tall * 0.5 * absf(how.y.y) + 0.22)
		Grip.put(c, v, mid, how, spin)


## The floor breaks, with his own sounds for it instead of the usual ones.
static func _quake(c: Cast, at: Vector3, radius: float, power: float) -> void:
	Seismic.prepare()
	Seismic._lay(c.arena, at, Vector3.UP, radius, power)
	for w: Variant in c.arena.views:
		w.shake_at(at, 0.4 + 0.6 * power)
	if power > 0.45: # It goes on rumbling for a moment.
		for i in 3:
			c.fx().get_tree().create_timer(0.22 + 0.16 * i).timeout.connect(func() -> void:
				var arena := Arena.current
				for w: Variant in arena.views if arena else []:
					w.shake_at(at, 0.22 * power))


## A shout of effort, unless he is saying something already.
static func _shout(c: Cast, event: String, db: float) -> void:
	if not Sfx.talking(c.f):
		c.sound(event, db)


# --- F: the belly flop ------------------------------------------------------------------------------------------------

static var _FLAT := Clip.make(0.75, [[0.0, {"hips_at": [0, -0.78, 0], "hips": 88, "spine": -4, "chest": -4, "head": -30, "arm_l": [92, 78], "arm_r": [92, 78], "fore_l": 10, "fore_r": 10, "fist_l": 0, "fist_r": 0,
		"leg_l": [-2, 28, 10], "leg_r": [-2, 28, 10], "shin_l": 2, "shin_r": 2, "foot_l": 60, "foot_r": 60}, "line"],
	[0.3, {"hips_at": [0, -0.78, 0], "hips": 88, "spine": -4, "chest": -4, "head": -40, "arm_l": [92, 78], "arm_r": [92, 78], "fore_l": 10, "fore_r": 10, "fist_l": 0, "fist_r": 0,
		"leg_l": [-2, 28, 10], "leg_r": [-2, 28, 10], "shin_l": 2, "shin_r": 2, "foot_l": 60, "foot_r": 60}],
	[0.5, {"hips_at": [0, -0.42, 0], "hips": 44, "spine": 12, "chest": 6, "head": -40, "arm_l": [84, 24], "arm_r": [84, 24], "fore_l": 30, "fore_r": 30, "leg_l": [100, 18, 10], "shin_l": 112, "leg_r": [16, 18, 10], "shin_r": 84, "foot_r": 20}, "line"],
	[0.75, {}]], {"aims": false})


func _bellyflop() -> Move:
	var crouch := {"hips_at": [0, -0.3, -0.05], "hips": 10, "spine": 22, "chest": 12, "head": -30, "arm_l": [-50, 24], "arm_r": [-50, 24], "fore_l": 20, "fore_r": 20, "leg_l": [66, 14, 8], "leg_r": [66, 14, 8],
		"shin_l": 100, "shin_r": 100, "foot_l": -20, "foot_r": -20}
	var rise := {"hips": 4, "spine": -14, "chest": -14, "head": -6, "arm_l": [176, 30], "arm_r": [176, 30], "fore_l": 10, "fore_r": 10, "fist_l": 0, "fist_r": 0, "leg_l": [-10, 10, 4], "leg_r": [-22, 10, 4],
		"shin_l": 24, "shin_r": 40, "foot_l": 46, "foot_r": 46}
	var low := STAR.duplicate()
	low.merge({"hips_at": [0, -0.78, 0], "hips": 86}, true) # On his belly by the time the floor is there.
	return Move.new("Falling Statue", "Jumps, spreads out, and lets all of him land on you at once.").time(2.2, 1.85).with({"cooldown": 6.5, "reach": 6.6, "icon": "FLOP", "walk": 0.3,
			"anim": Clip.make(2.2, [[0.0, {}], [0.1, crouch], [0.2, rise, "in"], [0.36, rise], [0.5, STAR], [0.78, low, "line"], [1.6, low], [2.2, {}]], {"aims": false})}) \
		.at(0.1, func(c: Cast) -> void:
			c.dash(c.flat() * 10.0, 0.55, false)
			c.hop(11.0)
			c.f.body.squash(0.25)
			c.fx().dust(c.f.global_position, 14)
			c.sound("leap")
			Chalk.hands(c.f, true)) \
		.at(0.3, func(c: Cast) -> void: _shout(c, "roar", -3.0)) \
		.during(0.37, 1.55, func(c: Cast, dt: float) -> void:
			if c.data.has("down"):
				return
			if c.mine() and c.t > 0.52:
				c.f.velocity.y -= 34.0 * dt
			if not c.f.grounded():
				return
			c.data.down = true
			c.blast({"radius": 3.8, "dmg": 12.0, "knock": 15.0, "lift": 0.65, "key": "land", "sound": "sfx/zangief/shove", "tag": "quake"})
			c.f.body.play(_FLAT)
			var at := Kit2.floor_at(c.arena, c.f.global_position)
			_quake(c, at, 2.8, 0.18)
			c.sound("rubble", -3.0)
			for i in 10: # The air has to go somewhere: out from under him on all sides.
				var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 10.0)
				Chalk.puff(c.fx(), at + out * 0.9 + Vector3.UP * 0.15, out + Vector3.UP * 0.12, 4, 0.5, 9.0, 16.0)
			c.f.body.squash(-0.2)
			c.sound("belly", 3.0)
			c.t = maxf(c.t, 1.55)) \
		.after(func(c: Cast) -> void: Chalk.hands(c.f, false))


# --- R: the chalk palm ------------------------------------------------------------------------------------------------

func _palm() -> Move:
	var clap := {"spine": 2, "chest": -4, "head": -4, "arm_l": [74, -24], "arm_r": [74, -24], "fore_l": 34, "fore_r": 34, "fist_l": 0, "fist_r": 0}
	var draw := {"hips_at": [0, -0.2, -0.08], "hips": [2, -24], "spine": [6, -20], "chest": [2, -34], "head": [-6, 60], "arm_r": [-30, 40], "fore_r": 122, "hand_r": -60, "fist_r": 0, "arm_l": [88, 10], "fore_l": 8, "fist_l": 0,
		"leg_l": [40, 14, 8], "shin_l": 54, "leg_r": [-10, 20, 24], "shin_r": 50}
	var push := {"hips_at": [0, -0.28, 0.2], "hips": [10, 20], "spine": [12, 18], "chest": [8, 34], "head": [-20, -56], "arm_r": [116, -8], "fore_r": 0, "hand_r": -78, "fist_r": 0, "arm_l": [-40, 46], "fore_l": 70, "fist_l": 1,
		"leg_l": [66, 12, 8], "shin_l": 68, "leg_r": [-34, 14, 20], "shin_r": 16, "foot_r": 30}
	return Move.new("Chalk Wall", "Claps chalk into his hands and shoves a cloud of it ahead. Shots get stuck in it, and people get shoved.").time(0.72, 0.52) \
		.with({"cooldown": 6.0, "reach": 5.1, "icon": "CHALK", "walk": 0.0, "anim": Clip.make(0.72, [[0.0, {}], [0.04, {"arm_l": [70, 40], "arm_r": [70, 40], "fore_l": 20, "fore_r": 20, "fist_l": 0, "fist_r": 0}], [0.075, clap, "in"],
			[0.145, draw], [0.2, push, "in"], [0.52, push], [0.72, {}]])}) \
		.at(0.08, func(c: Cast) -> void:
			c.sound("chalk", 1.0)
			Chalk.hands(c.f, true)
			Chalk.puff(c.fx(), c.f.muzzle(0.75), Vector3.UP, 9, 0.32, 3.5, 180.0)) \
		.at(0.16, func(c: Cast) -> void:
			c.dash(c.flat() * 17.0, 0.12, false)
			c.sound("palm", 1.0)) \
		.every(0.28, 0.12, 2, func(c: Cast, i: int) -> void: # In short steps: a long one leaves red pictures of him in the chalk.
			if not c.data.has("met"):
				c.dash(c.flat() * 17.0, 0.12 - 0.06 * i, false)) \
		.at(0.2, func(c: Cast) -> void:
			Chalk.puff(c.fx(), c.f.muzzle(1.5), c.flat(), 14, 0.5, 17.0, 26.0)) \
		.every(0.22, 0.05, 5, func(c: Cast, _i: int) -> void: Chalk.puff(c.fx(), c.f.muzzle(1.7), c.flat(), 3, 0.42, 14.0, 34.0)) \
		.during(0.1, 0.5, func(c: Cast, _dt: float) -> void:
			if c.t > 0.18:
				var shoved := c.melee({"dmg": 10.0, "knock": 15.0, "lift": 0.55, "reach": 2.5, "arc": 170.0, "sound": "sfx/zangief/shove", "tag": "quake"})
				if not shoved.is_empty(): # He stops against them, or he would run right through.
					c.data.met = true
					c.dash(c.flat() * 3.0, 0.12)
			for s: Shot in c.arena.shots.values():
				if s.owner_f in c.arena.enemies(c.f) and s.global_position.distance_to(c.f.muzzle(1.0)) < 1.9:
					Chalk.puff(c.fx(), s.global_position, Vector3.UP, 10, 0.4, 4.0, 180.0)
					s.o.erase("blast")
					s.end(s.global_position, Vector3.UP)) \
		.after(func(c: Cast) -> void: Chalk.hands(c.f, false))


# --- Every blow -------------------------------------------------------------------------------------------------------

func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	if tag in ["hand", "arm", "quake"]: # "quake" also keeps the usual ring of light away.
		var dir := victim.global_position - f.global_position
		dir.y = 0.0
		Chalk.smack(f.arena.fx, victim.center() - dir.normalized() * victim.radius() * 0.7, dir.normalized(), tag == "quake")


# --- As a computer player --------------------------------------------------------------------------------------------

## All he has to do is get there. The statue drops him on them, chalk stops what they shoot, the lariat is for more than one.
func habits(f: Fighter, b: Bot) -> void:
	b.want = {1: 2.0, 2: 2.0 if b.around(3.2) > 1 else 0.6, 4: 2.0 if b.far > 3.0 else 0.4, 5: 1.0}
	b.from[4] = Vector2(2.5, 7.4)
	b.want[3] = 3.0
	b.guard = b.can(5)


func answer(_f: Fighter, b: Bot, _v: Fighter, slot: int) -> int:
	return Intent.GADGET if slot < 0 and b.can(5) else 0
