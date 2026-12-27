extends "res://src/roster/parts/guest.gd"
## The strongman. Everything he does is lifting, whirling and dropping, with chalk on his hands (parts/chalk.gd).
## His clips, effects and sounds (sfx/zangief) are his own.

const Chalk := preload("res://src/roster/parts/chalk.gd")
const Seismic := preload("res://src/roster/parts/seismic.gd")

const SWINGS := 6 ## Blows in one lariat.

## Holding somebody flat above his head.
const OVERHEAD := {"spine": -6, "chest": -8, "head": -14, "arm_l": [172, 16], "arm_r": [172, 16], "fore_l": 14, "fore_r": 14, "hand_l": -50, "hand_r": -50, "fist_l": 0.3, "fist_r": 0.3}
## Reaching for somebody, low.
const REACH := {"hips_at": [0, -0.2, 0.12], "spine": 20, "chest": 12, "head": -26, "arm_l": [72, 34], "arm_r": [72, 34], "fore_l": 24, "fore_r": 24, "fist_l": 0.1, "fist_r": 0.1,
	"leg_l": [50, 14, 10], "shin_l": 62, "leg_r": [-4, 16, 14], "shin_r": 46, "foot_r": 10}
## Somebody in his arms, about to be thrown.
const HUG := {"hips_at": [0, -0.22, 0], "hips": 4, "spine": 8, "chest": 6, "head": -10, "arm_l": [74, 6], "arm_r": [74, 6], "fore_l": 66, "fore_r": 66, "fist_l": 0.8, "fist_r": 0.8,
	"leg_l": [38, 18, 12], "leg_r": [38, 18, 12], "shin_l": 60, "shin_r": 60, "foot_l": -14, "foot_r": -14}
const ARCH := {"hips_at": [0, 0.02, -0.12], "hips": -30, "spine": -26, "chest": -20, "head": -26, "arm_l": [128, 6], "arm_r": [128, 6], "fore_l": 44, "fore_r": 44, "fist_l": 0.8, "fist_r": 0.8,
	"leg_l": [-14, 16, 10], "leg_r": [-14, 16, 10], "shin_l": 34, "shin_r": 34, "foot_l": 26, "foot_r": 26}
const BRIDGE := {"hips_at": [0, -0.3, -0.34], "hips": -66, "spine": -40, "chest": -30, "head": -34, "arm_l": [150, 8], "arm_r": [150, 8], "fore_l": 26, "fore_r": 26, "fist_l": 0.8, "fist_r": 0.8,
	"leg_l": [-12, 18, 10], "leg_r": [-12, 18, 10], "shin_l": 82, "shin_r": 82, "foot_l": 4, "foot_r": 4}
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
	attack = [_clap(), _axe()]
	special = _helicopter("Helicopter Slam", "Lifts somebody over his head, whirls up into the air with them like a rotor, and throws them into the floor.", "HELI", 6.0, 12.0, 21.0, 12.0, 0)
	trick = _lariat()
	power = _bellyflop()
	gadget = _palm()
	ult = Arts.tune(Arts.ult(_helicopter("Closing Act", "One suplex, another one the other way, and then the highest helicopter slam of the evening.", "ACT", 0.0, 38.0, 31.0, 17.0, 2)), "ult_zangief", 3.2)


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
			c.sound("thunder", 0.0)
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
		.at(0.1, func(c: Cast) -> void: c.sound("swing", 0.0, 0.85)) \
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
			c.sound("clinch", -8.0, 1.3)) \
		.at(0.18, func(c: Cast) -> void:
			c.data.whirl = Chalk.whirl(c.f, 2.3, 2.1, 1.0)
			c.sound("cyclone", 1.0)) \
		.during(0.18, 1.16, func(c: Cast, _dt: float) -> void: Kit2.twirl(c.f, _whirled(c.t))) \
		.every(0.24, 0.07, 12, func(c: Cast, _i: int) -> void: Chalk.sweep(c, 1.7)) \
		.every(0.27, 0.155, SWINGS, func(c: Cast, i: int) -> void:
			var last := i == SWINGS - 1
			c.melee({"dmg": 4.4 if last else 2.2, "knock": 16.0 if last else 1.5, "lift": 0.5, "reach": 3.0, "arc": 360.0, "flurry": not last, "key": "s%d" % i,
				"sound": "sfx/zangief/knockout" if last else "sfx/zangief/arm", "tag": "quake" if last else "arm"})
			c.sound("swing", -7.0, 1.0 + 0.06 * i)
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


# --- RMB and Q: the helicopter ----------------------------------------------------------------------------------------

const DROP := 0.62 ## Seconds for one suplex.


## Grab, (suplex each way), overhead, up like a rotor, down through the floor. `up`: how hard he jumps.
func _helicopter(label: String, info: String, icon: String, cd: float, dmg: float, knock: float, up: float, drops: int) -> Move:
	var lead := 0.2 + drops * DROP
	var leap := lead + 0.32
	var land := leap + up / 18.0 + 0.06
	var keys := [[0.0, {}], [0.13, REACH]]
	for i in drops:
		var t := 0.2 + i * DROP
		keys.append_array([[t + 0.1, HUG], [t + 0.26, ARCH, "in"], [t + 0.38, BRIDGE, "in"], [t + 0.5, BRIDGE]])
	var squat := OVERHEAD.duplicate()
	squat.merge({"hips_at": [0, -0.3, 0], "leg_l": [58, 22, 14], "leg_r": [58, 22, 14], "shin_l": 88, "shin_r": 88, "foot_l": -18, "foot_r": -18})
	var fly := OVERHEAD.duplicate()
	fly.merge({"hips_at": [0, 0.04, 0], "leg_l": [34, 10, 6], "leg_r": [-10, 10, 6], "shin_l": 74, "shin_r": 40, "foot_l": 36, "foot_r": 40})
	keys.append_array([[lead + 0.12, HUG], [lead + 0.24, squat], [leap + 0.06, fly, "in"], [land - 0.13, fly], [land, DRIVE, "in"], [land + 0.3, DRIVE], [land + 0.58, {}]])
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
			_hoist(c, who, lead, leap, land, drops)
			if c.data.has("got") and c.t > leap and c.mine() and c.t > land - 0.24:
				c.f.velocity.y = -30.0)
	for i in drops:
		m.at(0.36 + i * DROP, func(c: Cast) -> void: c.sound("swing", 0.0, 0.8))
		m.at(0.2 + i * DROP + 0.38, func(c: Cast) -> void:
			if not c.data.has("got"):
				return
			for v in Kit2.held(c):
				c.hit(v, {"dmg": dmg * 0.22, "knock": 0.0, "flurry": true, "key": "drop%d" % i, "sound": "sfx/zangief/flat"})
			var way := Basis(Vector3.UP, c.f.facing + PI * i) * Vector3(0, 0, 1.5)
			var at := Kit2.floor_at(c.arena, c.f.global_position + way)
			Seismic.hit(c.arena, at, Vector3.UP, 1.9, 0.12)
			Chalk.puff(c.fx(), at + Vector3.UP * 0.2, Vector3.UP, 14, 0.5, 5.0, 85.0))
	return m.at(leap, func(c: Cast) -> void:
			if c.data.has("got"):
				c.hop(up)
				c.sound("leap", 0.0, 0.95)
				c.sound("cyclone", 0.0, 1.1)
				c.fx().dust(c.f.global_position, 22)
				c.f.body.squash(0.25)
				c.data.whirl = Chalk.whirl(c.f, 1.9 if drops == 0 else 2.7, 3.3 if drops == 0 else 4.2, 2.0)) \
		.at(land, func(c: Cast) -> void:
			if not c.data.has("got"):
				return
			for v in Kit2.held(c):
				c.hit(v, {"dmg": dmg * (1.0 - 0.22 * drops), "knock": knock, "lift": 0.7, "dir": c.flat(), "key": "pile", "word": label.to_upper() + "!", "sound": "sfx/zangief/knockout", "tag": "quake"})
			c.blast({"radius": 3.0, "dmg": 5.0, "knock": 11.0, "lift": 0.5, "key": "near", "tag": "quake", "sound": "sfx/zangief/arm"})
			var at := Kit2.floor_at(c.arena, c.f.global_position + c.flat() * 0.7)
			Seismic.hit(c.arena, at, Vector3.UP, 3.4 if drops == 0 else 6.5, 0.3 if drops == 0 else 0.85)
			Chalk.puff(c.fx(), at + Vector3.UP * 0.3, Vector3.UP, 26, 0.8, 9.0, 85.0)
			Chalk.blow_out(c.data.get("whirl"), 0.35)
			c.f.body.squash(-0.35)
			c.sound("crunch", 4.0)
			if drops > 0: # Three rings of the bell: the fight is over.
				Sfx.at("sfx/zangief/bell", c.f.center(), 2.0)) \
		.after(func(c: Cast) -> void:
			Kit2.twirl(c.f, 0.0)
			Kit2.let_go(c)
			Chalk.hands(c.f, false)
			Chalk.blow_out(c.data.get("whirl")))


## Where the one he holds is at every moment, and how far he has turned himself.
static func _hoist(c: Cast, who: Array[Fighter], lead: float, leap: float, land: float, drops: int) -> void:
	var t := c.t
	if t < lead and drops > 0: # Over his head backwards; the next one goes back to where they stood.
		var i := clampi(int((t - 0.2) / DROP), 0, drops - 1)
		var s := t - 0.2 - i * DROP
		var x := clampf((s - 0.12) / 0.26, 0.0, 1.0)
		x = x * x * (3.0 - 2.0 * x)
		var lie := smoothstep(0.46, DROP, s) # He turns round to them and picks them up again.
		Kit2.twirl(c.f, 180.0 * i + 180.0 * lie)
		for v in who:
			var a := x * PI
			if x < 1.0:
				var from := 0.95 if i == 0 else 1.2
				Chalk.place(c, v, cos(a) * lerpf(from, 1.5, x), lerpf(1.05, 0.35, x * x) + sin(a) * 1.65, 180.0 * i, x * 180.0 - (0.0 if i == 0 else 60.0 * (1.0 - x)), true)
			else:
				Chalk.place(c, v, -lerpf(1.5, 1.2, lie), lerpf(0.35, 1.05, lie), 180.0 * i, 180.0 + 60.0 * lie, true)
		return
	var base := 180.0 * drops
	var up := smoothstep(lead + 0.02, lead + 0.24, t)
	var spin := 0.0
	if t > lead + 0.22: # The rotor starts on the ground.
		var x := clampf((t - lead - 0.22) / (land - 0.1 - lead - 0.22), 0.0, 1.0)
		spin = 360.0 * roundf(3.0 + 2.2 * (land - leap - 0.7)) * lerpf(x * x, x, 0.45)
	Kit2.twirl(c.f, base + spin)
	var down := clampf((t - land + 0.13) / 0.13, 0.0, 1.0)
	down *= down
	for v in who:
		Chalk.place(c, v, lerpf(lerpf(0.95, 0.0, up), 1.0, down), lerpf(lerpf(1.05, 2.62, up), 0.35, down), base + spin, 90.0 * up)


# --- F: the belly flop ------------------------------------------------------------------------------------------------

static var _FLAT := Clip.make(0.75, [[0.0, {"hips_at": [0, -0.72, 0], "hips": 88, "spine": -4, "chest": -4, "head": -30, "arm_l": [92, 78], "arm_r": [92, 78], "fore_l": 10, "fore_r": 10, "fist_l": 0, "fist_r": 0,
		"leg_l": [-2, 28, 10], "leg_r": [-2, 28, 10], "shin_l": 2, "shin_r": 2, "foot_l": 60, "foot_r": 60}, "line"],
	[0.3, {"hips_at": [0, -0.72, 0], "hips": 88, "spine": -4, "chest": -4, "head": -40, "arm_l": [92, 78], "arm_r": [92, 78], "fore_l": 10, "fore_r": 10, "fist_l": 0, "fist_r": 0,
		"leg_l": [-2, 28, 10], "leg_r": [-2, 28, 10], "shin_l": 2, "shin_r": 2, "foot_l": 60, "foot_r": 60}],
	[0.5, {"hips_at": [0, -0.42, 0], "hips": 44, "spine": 12, "chest": 6, "head": -40, "arm_l": [84, 24], "arm_r": [84, 24], "fore_l": 30, "fore_r": 30, "leg_l": [100, 18, 10], "shin_l": 112, "leg_r": [16, 18, 10], "shin_r": 84, "foot_r": 20}, "line"],
	[0.75, {}]], {"aims": false})


func _bellyflop() -> Move:
	var crouch := {"hips_at": [0, -0.3, -0.05], "hips": 10, "spine": 22, "chest": 12, "head": -30, "arm_l": [-50, 24], "arm_r": [-50, 24], "fore_l": 20, "fore_r": 20, "leg_l": [66, 14, 8], "leg_r": [66, 14, 8],
		"shin_l": 100, "shin_r": 100, "foot_l": -20, "foot_r": -20}
	var rise := {"hips": 4, "spine": -14, "chest": -14, "head": -6, "arm_l": [176, 30], "arm_r": [176, 30], "fore_l": 10, "fore_r": 10, "fist_l": 0, "fist_r": 0, "leg_l": [-10, 10, 4], "leg_r": [-22, 10, 4],
		"shin_l": 24, "shin_r": 40, "foot_l": 46, "foot_r": 46}
	var low := STAR.duplicate()
	low.merge({"hips_at": [0, -0.72, 0], "hips": 86}, true) # On his belly by the time the floor is there.
	return Move.new("Falling Statue", "Jumps, spreads out, and lets all of him land on you at once.").time(2.2, 1.85).with({"cooldown": 6.5, "reach": 6.6, "icon": "FLOP", "walk": 0.3,
			"anim": Clip.make(2.2, [[0.0, {}], [0.1, crouch], [0.2, rise, "in"], [0.36, rise], [0.5, STAR], [0.78, low, "line"], [1.6, low], [2.2, {}]], {"aims": false})}) \
		.at(0.1, func(c: Cast) -> void:
			c.dash(c.flat() * 10.0, 0.55, false)
			c.hop(11.0)
			c.f.body.squash(0.25)
			c.fx().dust(c.f.global_position, 14)
			c.sound("leap")
			Chalk.hands(c.f, true)) \
		.at(0.5, func(c: Cast) -> void: c.sound("swing", 0.0, 0.65)) \
		.during(0.37, 1.55, func(c: Cast, dt: float) -> void:
			if c.data.has("down"):
				return
			if c.mine() and c.t > 0.52:
				c.f.velocity.y -= 34.0 * dt
			if not c.f.grounded():
				return
			c.data.down = true
			c.blast({"radius": 3.8, "dmg": 12.0, "knock": 15.0, "lift": 0.65, "key": "land", "sound": "sfx/zangief/knockout", "tag": "quake"})
			c.f.body.play(_FLAT)
			var at := Kit2.floor_at(c.arena, c.f.global_position)
			Seismic.hit(c.arena, at, Vector3.UP, 2.8, 0.18)
			for i in 10: # The air has to go somewhere: out from under him on all sides.
				var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 10.0)
				Chalk.puff(c.fx(), at + out * 0.9 + Vector3.UP * 0.15, out + Vector3.UP * 0.12, 4, 0.5, 9.0, 16.0)
			c.f.body.squash(-0.2)
			c.sound("flat", 4.0)
			c.t = maxf(c.t, 1.55)) \
		.after(func(c: Cast) -> void: Chalk.hands(c.f, false))


# --- R: the chalk palm ------------------------------------------------------------------------------------------------

func _palm() -> Move:
	var clap := {"spine": 2, "chest": -4, "head": -4, "arm_l": [74, -24], "arm_r": [74, -24], "fore_l": 34, "fore_r": 34, "fist_l": 0, "fist_r": 0}
	var draw := {"hips_at": [0, -0.2, -0.08], "hips": [2, -24], "spine": [6, -20], "chest": [2, -34], "head": [-6, 60], "arm_r": [-30, 40], "fore_r": 122, "hand_r": -60, "fist_r": 0, "arm_l": [88, 10], "fore_l": 8, "fist_l": 0,
		"leg_l": [40, 14, 8], "shin_l": 54, "leg_r": [-10, 20, 24], "shin_r": 50}
	var push := {"hips_at": [0, -0.28, 0.2], "hips": [10, 20], "spine": [12, 18], "chest": [8, 34], "head": [-20, -56], "arm_r": [88, -4], "fore_r": 0, "hand_r": -78, "fist_r": 0, "arm_l": [-40, 46], "fore_l": 70, "fist_l": 1,
		"leg_l": [66, 12, 8], "shin_l": 68, "leg_r": [-34, 14, 20], "shin_r": 16, "foot_r": 30}
	return Move.new("Chalk Wall", "Claps chalk into his hands and shoves a cloud of it ahead. Shots get stuck in it, and people get shoved.").time(0.72, 0.52) \
		.with({"cooldown": 6.0, "reach": 5.1, "icon": "CHALK", "walk": 0.0, "anim": Clip.make(0.72, [[0.0, {}], [0.05, {"arm_l": [70, 40], "arm_r": [70, 40], "fore_l": 20, "fore_r": 20, "fist_l": 0, "fist_r": 0}], [0.09, clap, "in"],
			[0.18, draw], [0.27, push, "in"], [0.52, push], [0.72, {}]])}) \
		.at(0.08, func(c: Cast) -> void:
			c.sound("clap", 2.0)
			Chalk.hands(c.f, true)
			Chalk.puff(c.fx(), c.f.muzzle(0.75), Vector3.UP, 9, 0.32, 3.5, 180.0)) \
		.at(0.16, func(c: Cast) -> void:
			c.dash(c.flat() * 17.0, 0.3, false)
			c.sound("swing", 0.0, 0.8)) \
		.at(0.25, func(c: Cast) -> void:
			c.sound("palm", 1.0)
			Chalk.puff(c.fx(), c.f.muzzle(1.5), c.flat(), 14, 0.5, 17.0, 26.0)) \
		.every(0.27, 0.05, 4, func(c: Cast, _i: int) -> void: Chalk.puff(c.fx(), c.f.muzzle(1.7), c.flat(), 3, 0.42, 14.0, 34.0)) \
		.during(0.1, 0.5, func(c: Cast, _dt: float) -> void:
			if c.t > 0.18:
				c.melee({"dmg": 10.0, "knock": 15.0, "lift": 0.55, "reach": 2.5, "arc": 170.0, "sound": "sfx/zangief/knockout", "tag": "quake"})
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
