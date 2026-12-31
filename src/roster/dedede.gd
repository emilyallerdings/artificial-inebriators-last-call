extends "res://src/roster/parts/guest.gd"
## Kirby's rival: the hammer with a jet in it, Gordos, a deep breath, a very high jump, a Waddle Dee at his side, and the mask from Revenge of the King.

const TwoHander := preload("res://src/roster/parts/two_hander.gd")
const JetHammer := preload("res://src/roster/parts/jet_hammer.gd")
const SuckCone := preload("res://src/roster/parts/suck_cone.gd")
const Swallowed := preload("res://src/roster/parts/swallowed.gd")
const WaddleDee := preload("res://src/roster/parts/waddle_dee.gd")
const Seismic := preload("res://src/roster/parts/seismic.gd")

## How the hammer travels in each attack, so that a star always lands first. See two_hander.gd for the numbers.
const AROUND := [[0.0, -50, Vector3(-0.2, 0.9, 0.5), 82], [0.15, -70, Vector3(-0.24, 0.88, 0.44), 84], [0.24, -6, Vector3(-0.06, 0.9, 0.64), 88], [0.5, -6, Vector3(-0.06, 0.9, 0.64), 88], [0.62, 50, Vector3(0.02, 0.94, 0.5), 70], [0.8, 60, Vector3(-0.1, 1.0, 0.5), 40]]
const DOWN := [[0.0, 60, Vector3(-0.1, 1.0, 0.5), 10], [0.2, 150, Vector3(-0.08, 1.5, 0.24), 6], [0.28, 165, Vector3(-0.08, 1.56, 0.18), 4], [0.345, -14, Vector3(-0.04, 0.72, 0.66), 0], [0.39, -8, Vector3(-0.04, 0.77, 0.66), 0], [0.44, -14, Vector3(-0.04, 0.72, 0.66), 0],
	[0.64, -14, Vector3(-0.04, 0.72, 0.66), 0], [0.86, 60, Vector3(-0.1, 1.0, 0.5), 10]]
## Not before the Gordo is in the air: until then his left hand has that.
const BAT := [[0.27, -50, Vector3(-0.2, 1.0, 0.5), 80], [0.4, -108, Vector3(-0.32, 1.05, 0.36), 82], [0.49, -122, Vector3(-0.34, 1.05, 0.33), 82], [0.55, -4, Vector3(-0.08, 1.08, 0.6), 84], [0.6, 80, Vector3(0.2, 1.14, 0.48), 78], [0.78, 95, Vector3(0.22, 1.16, 0.44), 78], [0.95, 60, Vector3(0.0, 1.0, 0.5), 60]]
## Up over his shoulder, the fire past his head to the right, where whoever plays him sees it from behind; let go, and it goes back, down past his feet, up in front, over his head, and hangs there while he spins.
const JET := [[0.0, 30, Vector3(-0.24, 0.9, 0.44), -10], [0.12, 112, Vector3(-0.34, 1.14, 0.3), -14, 34], [0.2, 106, Vector3(-0.34, 1.14, 0.32), -14, 34], [0.235, 140, Vector3(-0.34, 1.1, 0.1), 10, 12], [0.27, 245, Vector3(-0.3, 0.98, 0.16), 48],
	[0.3, 340, Vector3(-0.12, 0.92, 0.5), 52], [0.335, 405, Vector3(-0.02, 1.1, 0.5), 44], [0.4, 450, Vector3(-0.02, 1.34, 0.34), 26], [0.6, 462, Vector3(-0.04, 1.36, 0.28), 14], [0.72, 420, Vector3(-0.14, 1.0, 0.46), 6], [0.95, 414, Vector3(-0.1, 1.0, 0.5), 6]]
## Both hands high on the way up, then the hammer held out ahead like a surfboard on the way down.
const FLOP := [[0.0, 60, Vector3(-0.1, 1.0, 0.5), 10], [0.17, 20, Vector3(-0.06, 0.8, 0.5), 6], [0.26, 100, Vector3(-0.06, 1.54, 0.3), 6], [0.78, 96, Vector3(-0.06, 1.54, 0.3), 6], [0.92, 6, Vector3(-0.05, 0.7, 0.72), 4], [1.8, 6, Vector3(-0.05, 0.62, 0.72), 4], [2.1, 60, Vector3(-0.1, 1.0, 0.5), 10]]
## Between moves: over his right shoulder, clear of his head.
const OVER_SHOULDER := [Vector3(-0.42, 0.86, 0.36), Vector3(-0.42, 0.64, -0.64), Vector3(0, 0.8, 1)]
const ROUND := [[0.0, -50, Vector3(-0.2, 0.9, 0.5), 84], [0.12, -8, Vector3(-0.06, 0.9, 0.62), 88], [4.3, -8, Vector3(-0.06, 0.9, 0.62), 88], [4.7, 50, Vector3(-0.1, 0.9, 0.5), 60]]


func setup() -> void:
	guest("KING DEDEDE", "The one and only king of Dream Land.", "Heavy", Weight.HEAVY, Color("ff5a4a"), 1.89, 0.6)
	# The heavy hits of his moves are the hammer; "launch" would only double them. Cast.sound() finds launch, slam and jet by itself.
	sounds = {"punch": "sfx/dedede/bop", "punch_heavy": "sfx/dedede/whack", "launch": "", "launcher": "sfx/dedede/swing", "whoosh": "sfx/dedede/swing",
		"grab": "sfx/dedede/gulp", "ult_start": "", "dash": "sfx/dedede/dash", "land": "sfx/dedede/land"}
	attack = [_or_jet(_all_the_way_round()), _or_jet(_slam()), _jet_hammer()]
	special = _gordo()
	trick = _inhale()
	power = _super_jump()
	gadget = _waddle_dee()
	ult = _mask()
	for m: Move in [attack[0], attack[1]]: # Whoever these kill falls down on the spot.
		m.drops = true


# --- The hammer, and the jet in it -----------------------------------------------------------------------------------

const WAITS := 0.1 ## This far into either swing it waits to see whether the button is let go...
const JET_AFTER := 0.5 ## ...and after this many seconds of holding it is the jet that comes.


## Either swing goes over into the Jet Hammer (the third of `attack`) when the button is held.
func _or_jet(m: Move) -> Move:
	m.with({"hold": WAITS, "hold_max": 1.0, "semi": true, "no_dodge": true})
	m.during(WAITS - 0.02, WAITS + 0.03, func(c: Cast, _dt: float) -> void:
		if c.released:
			return
		var held := c.t + c.charge * c.move.hold_max
		_firm(c)
		c.f.get_meta("hammer").set_meta("shiver", 0.5 * smoothstep(0.2, JET_AFTER, held))
		if c.mine() and held >= JET_AFTER - 0.001: # His own machine says so, all the others only wait for it.
			c.arena.cast_move.rpc(c.f.seat, 0, 2, c.f.global_position, c.f.intent.yaw, c.f.intent.pitch, c.target.seat if is_instance_valid(c.target) else -1, randi()))
	m.after(func(c: Cast) -> void: c.f.get_meta("hammer").set_meta("shiver", 0.0))
	return _keep_pose(m)


## As long as he holds the hammer back for the jet, nobody knocks him out of it or grabs him. It hurts all the same.
static func _firm(c: Cast) -> void:
	Kit2.keep_buff(c.f, "charging", 0.12, {"anchored": true})


## One, two, one, two: the jet never comes by itself.
func version(_f: Fighter, slot: int, step: int) -> int:
	return step % 2 if slot == 0 else step


## A move's clock stands still while a button is held or he is still in the air; his pose waits with it.
static func _keep_pose(m: Move) -> Move:
	return m.during(0.0, m.duration, func(c: Cast, _dt: float) -> void:
		if c.f.body.clip == c.move.anim:
			c.f.body.clip_t = c.t)


## The hammer is heavier than it looks: it takes him all the way round with it.
func _all_the_way_round() -> Move:
	var wind := {"hips": [4, -26], "spine": [6, -20], "chest": [4, -26], "head": [-6, 56], "hips_at": [0, -0.08, -0.04], "leg_l": [34, 14, 8], "shin_l": 40, "leg_r": [-8, 16, 14], "shin_r": 34}
	var out := {"hips": [-6, 0], "spine": -10, "chest": -12, "head": [6, 0], "hips_at": [0, 0.02, -0.08], "leg_l": [18, 20, 8], "shin_l": 16, "leg_r": [4, 24, 14], "shin_r": 22, "foot_r": 20}
	var caught := {"hips": [8, 12], "spine": [12, 10], "chest": [6, 14], "head": [-14, -28], "hips_at": [0, -0.12, 0.08], "leg_l": [48, 18, 8], "shin_l": 56, "leg_r": [-18, 18, 14], "shin_r": 26, "foot_r": 20}
	var m := blow("Hammer Swing", "One swing of the royal hammer, all the way round. Hold for half a second and the jet in it fires up instead.", "HAMMER", 0.8, 0.56, 3.0,
			Clip.make(0.8, [[0.0, {}], [0.15, wind], [0.24, out, "in"], [0.48, out, "line"], [0.58, caught], [0.8, {}]], {"aims": false}))
	m.at(0.13, func(c: Cast) -> void: c.sound("heave", -1.0)) \
		.at(0.27, func(c: Cast) -> void:
			c.melee({"dmg": 6.5, "knock": 9.0, "lift": 0.4, "reach": 3.3, "arc": 360.0, "sound": "sfx/dedede/whack"})
			c.fx().slash(c.f, color, 3.1, -150.0, 30.0, 4.0, 0.24)) \
		.at(0.37, func(c: Cast) -> void: c.fx().slash(c.f, color, 3.1, 30.0, 210.0, 4.0, 0.24)) \
		.at(0.54, func(c: Cast) -> void:
			c.fx().dust(c.f.global_position + c.flat() * 0.5, 8)
			c.f.body.squash(-0.1))
	return pirouette(m, 0.15, 0.5)


## Up on his toes, over his head, and straight down with all of him behind it.
func _slam() -> Move:
	var up := {"hips_at": [0, 0.1, -0.05], "hips": -8, "spine": -12, "chest": -14, "head": 10, "leg_l": [26, 14, 8], "shin_l": 46, "foot_l": 30, "leg_r": [-10, 14, 12], "shin_r": 10, "foot_r": 40}
	var down := {"hips_at": [0, -0.22, 0.14], "hips": 14, "spine": 22, "chest": 16, "head": -32, "leg_l": [62, 18, 10], "shin_l": 74, "leg_r": [10, 20, 16], "shin_r": 60, "foot_r": 14}
	return blow("Hammer Slam", "Up on his toes, and straight down. Hold for the jet, as with the first swing.", "HAMMER", 0.86, 0.62, 3.0, Clip.make(0.86, [[0.0, {}], [0.2, up], [0.28, up, "line"], [0.345, down, "in"], [0.64, down], [0.86, {}]])) \
		.at(0.26, func(c: Cast) -> void: c.sound("heave", -5.0, 1.35)) \
		.at(0.34, func(c: Cast) -> void:
			c.melee({"dmg": 9.0, "knock": 15.0, "lift": 0.5, "reach": 3.2, "arc": 90.0, "sound": "sfx/dedede/whack"})
			c.fx().slash(c.f, color, 3.1, -60.0, 60.0, 84.0)
			c.sound("pound", 0.0)
			c.f.body.squash(-0.24)
			var at := Kit.floor_at(c.arena, c.f.global_position + c.flat() * 2.1)
			if absf(at.y - c.f.global_position.y) < 1.2:
				c.fx().dust(at, 14)
				c.fx().burst(at, {"count": 12, "dir": Vector3.UP, "spread": 46.0, "speed": 7.0, "color": Color(0.4, 0.36, 0.33), "add": false, "size": 0.13, "life": 0.6, "gravity": 20.0, "grow": 0.6}))


# --- Inhale ----------------------------------------------------------------------------------------------------------

const SUCKS := 12.0 ## Metres.
const NARROW := 1.1 ## Half as wide as the cone of air is at his mouth...
const SLOPE := 0.5 ## ...and how much wider it gets with every metre.
const BREATHES := 0.2 ## The moment on the timeline where he goes on until the button is let go.
const SPIT := 0.5 ## Then he shuts his mouth, and here it opens again.


## Where he breathes from. -Z is where he looks, but not too steeply.
static func _mouth(c: Cast) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(clampf(c.f.intent.pitch + 0.08, -0.5, 0.6), c.f.intent.yaw, 0.0)), c.f.muzzle(0.5, 0.0))


## For as long as the button is held, everybody in the cone of air is pulled toward his mouth, the closer the harder. Whoever gets there is
## swallowed. When he lets go he spits them out, as stars (parts/swallowed.gd).
func _inhale() -> Move:
	var m := blow("Inhale", "Hold to breathe in everything in front of him, slowly walking. Whoever ends up in his mouth is swallowed whole. Let go, and they come out as a star.", "INHALE", 0.92, 0.8, 11.0, null)
	m.with({"cooldown": 9.0, "walk": 0.25, "tough": true, "lunge": 0.0, "hold": BREATHES, "hold_max": 3.0})
	# Belly and chest out while the air goes in, and his legs are free to walk; then a gulp that sits him down, cheeks full, and all of him thrown behind the spit.
	var open := {"spine": -14, "chest": -18, "head": 14, "arm_l": [-26, 52], "fore_l": 34, "fist_l": 0.2, "arm_r": [30, 62]}
	var full := {"spine": -20, "chest": -26, "head": 22, "arm_l": [-34, 62], "fore_l": 30, "fist_l": 0.1, "arm_r": [30, 70]}
	var gulp := {"hips": 0, "spine": -4, "chest": -6, "head": 20, "hips_at": [0, -0.14, -0.04], "arm_l": [24, 34], "fore_l": 84, "fist_l": 0.8, "arm_r": [30, 64], "leg_l": [40, 22, 14], "shin_l": 60, "leg_r": [14, 24, 18], "shin_r": 50}
	var back := {"hips": -12, "spine": -16, "chest": -20, "head": 6, "hips_at": [0, -0.06, -0.12], "arm_l": [10, 50], "fore_l": 70, "fist_l": 1.0, "arm_r": [30, 64], "leg_l": [30, 22, 14], "shin_l": 40, "leg_r": [6, 24, 18], "shin_r": 40}
	var spit := {"hips": 20, "spine": 18, "chest": 16, "head": -40, "hips_at": [0, -0.08, 0.16], "arm_l": [-50, 40], "fore_l": 16, "arm_r": [44, 74], "leg_l": [52, 16, 10], "shin_l": 52, "leg_r": [-22, 16, 14], "shin_r": 20, "foot_r": 30}
	m.anim = Clip.make(0.92, [[0.0, {}], [0.14, open], [BREATHES, full, "line"], [0.92, full, "line"]])
	var out := Clip.make(0.92, [[0.0, full], [BREATHES, full, "line"], [0.28, gulp], [SPIT - 0.12, gulp, "line"], [SPIT - 0.05, back], [SPIT, spit, "in"], [SPIT + 0.16, spit, "line"], [0.92, {}]])
	m.at(0.1, func(c: Cast) -> void: c.data.wind = SuckCone.begin(c, _mouth, SUCKS, 0.4, SLOPE))
	m.during(0.1, BREATHES + 0.02, func(c: Cast, dt: float) -> void:
		if c.released and c.t > BREATHES:
			return
		c.data.gasp = c.data.get("gasp", 0.0) - dt
		if c.data.gasp <= 0.0:
			c.data.gasp = 0.5
			c.sound("inhale", 2.0, 1.0 + 0.05 * sin(c.charge * 9.0))
		_breathe(c, dt))
	m.during(0.0, m.duration, func(c: Cast, _dt: float) -> void:
		if c.f.body.clip == m.anim and c.data.has("shut"):
			c.f.body.clip = out
		if c.f.body.clip in [m.anim, out]:
			c.f.body.clip_t = c.t)
	m.at(BREATHES + 0.03, func(c: Cast) -> void:
		if is_instance_valid(c.data.get("wind")):
			c.data.wind.shut()
		if Kit2.held(c).is_empty(): # Nothing but air.
			c.finish()
			return
		c.data.shut = true
		c.sound("gulp", 2.0, 0.85)
		c.f.body.squash(-0.3))
	m.at(SPIT, func(c: Cast) -> void:
		var all := Kit2.held(c)
		for i in all.size(): # Several of them fly side by side.
			var dir := c.flat().rotated(Vector3.UP, deg_to_rad(14.0) * (i - (all.size() - 1) * 0.5))
			c.hit(all[i], {"dmg": 1.0, "knock": 23.0, "lift": 0.12, "dir": dir, "key": "spit", "tag": "spat", "word": "PTOO!", "tint": Color("ffd84a"), "melee": false, "buff": ["starred", 1.3, {"helpless": true, "gravity": 0.4}]})
		c.f.unbuff("full")
		c.f.body.squash(0.3)
		c.fx().burst(c.f.muzzle(0.8, 0.0), {"count": 18, "dir": c.flat(), "spread": 24.0, "speed": 13.0, "color": Color("ffd84a"), "size": 0.16, "stretch": 3.0, "life": 0.35, "gravity": 0.0})
		_shake(c, 0.2)
		c.sound("spit", 2.0))
	return m.after(func(c: Cast) -> void:
		c.f.unbuff("full")
		Kit2.let_go(c))


## One tick of it. The machine of whoever is in the wind moves them, his own decides who has got to his mouth.
func _breathe(c: Cast, dt: float) -> void:
	var from := _mouth(c)
	var way := -from.basis.z
	for v in c.arena.targets(c.f):
		if v.state == Fighter.S.HELD or v.untouchable() or v.ulting() or v.flag("anchored") or v.flag("braced"):
			continue
		var to := v.center() - from.origin
		var ahead := to.dot(way)
		if ahead < -0.6 or ahead > SUCKS + v.radius() or (to - way * ahead).length() > NARROW + maxf(ahead, 0.0) * SLOPE + v.radius() or c.arena.wall_between(from.origin, v.center()):
			continue
		if to.length() < 1.35 + v.radius() and c.t > 0.16:
			var stay := (1.0 - c.charge) * c.move.hold_max + 0.8 # Until he lets go, however long that takes.
			c.hit(v, {"dmg": 2.0, "knock": 0.0, "hold": stay, "flurry": true, "melee": false, "key": "swallow", "tag": "swallowed", "sound": "sfx/dedede/gulp",
				"buff": ["inside", stay, {"only": c.f.seat, "unseen": true}]})
			continue
		v.drawn = -to.normalized() * lerpf(21.0, 11.0, clampf(ahead / SUCKS, 0.0, 1.0)) * smoothstep(0.14, 0.3, c.t)
	c.data.puff = c.data.get("puff", 0.0) - dt
	if c.data.puff <= 0.0: # Streaks of air and whatever lies on the floor.
		c.data.puff = 0.07
		for k in 3:
			var far := randf_range(0.45, 1.0) * SUCKS
			var a := randf() * TAU
			var at := from * (Vector3(cos(a), sin(a), 0) * randf_range(0.2, 0.9) * (NARROW + far * SLOPE) + Vector3(0, 0, -far))
			c.fx().burst(at, {"count": 1, "dir": from.origin - at, "spread": 1.0, "speed": far * 3.6, "color": Color(1.0, 1.0, 1.0, 0.75), "size": 0.09, "stretch": 9.0, "life": 0.3, "gravity": 0.0, "drag": 0.0})
		var low := Kit.floor_at(c.arena, c.f.global_position + c.flat() * randf_range(2.0, SUCKS * 0.8) + c.flat().cross(Vector3.UP) * randf_range(-1.5, 1.5))
		if absf(low.y - c.f.global_position.y) < 1.5:
			c.fx().burst(low + Vector3.UP * 0.15, {"count": 2, "dir": from.origin - low, "spread": 8.0, "speed": 11.0, "color": Color(0.85, 0.82, 0.78, 0.4), "add": false, "size": 0.35, "life": 0.45, "gravity": 0.0, "grow": 0.4, "drag": 0.0})


## Inside him, while they are.
func holds(f: Fighter, v: Fighter) -> Variant:
	if f.alive() and v.has_buff("inside"):
		return f.global_position + Basis(Vector3.UP, f.facing) * Vector3(0, 0.25, -0.35)
	return super.holds(f, v)


func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	super.on_hit(f, v, tag)
	if tag == "swallowed":
		Swallowed.begin(v, f)
		f.buff("full", 4.5, {"wide": 1.35})
		f.body.squash(-0.25)
	elif tag == "spat": # Out in front of him, not in the middle of him.
		v.global_position = f.global_position + f.aim().slide(Vector3.UP).normalized() * 0.9 + Vector3.UP * 0.3
	elif tag == "flat":
		Sfx.at("sfx/dedede/pound", v.center(), 2.0, 0.7)
		v.body.squash(-0.35)


## As in Super Smash Bros. Ultimate: the hammer goes up over his shoulder and cracks open, and the jet in it burns the hotter the longer he
## holds it (three stages). Let go, and it takes him along: back, down, and up through whoever is in front, once round, and he comes to a halt.
func _jet_hammer() -> Move:
	const REACH := 3.6
	const HIT := 0.3
	# Feet wide apart, leaning into it, teeth together; then low and all of him behind it; then hanging on to it.
	var up := {"hips": [4, -16], "spine": [2, -10], "chest": [-2, -16], "head": [2, 40], "hips_at": [0, -0.06, -0.06], "leg_l": [34, 16, 8], "shin_l": 38, "leg_r": [-20, 20, 14], "shin_r": 24, "foot_r": 14}
	var back := {"hips": [-4, -34], "spine": [-6, -18], "chest": [-8, -28], "head": [6, 66], "hips_at": [0, -0.08, -0.16], "leg_l": [44, 14, 8], "shin_l": 40, "leg_r": [-4, 20, 16], "shin_r": 46}
	var low := {"hips": [26, 6], "spine": [18, 6], "chest": [12, 10], "head": [-44, -16], "hips_at": [0, -0.2, 0.2], "leg_l": [62, 16, 10], "shin_l": 66, "leg_r": [-34, 16, 14], "shin_r": 18, "foot_r": 36}
	var high := {"hips": [-10, 20], "spine": [-10, 10], "chest": [-16, 16], "head": [-4, -30], "hips_at": [0, 0.06, 0.12], "leg_l": [6, 10, 6], "shin_l": 8, "foot_l": 24, "leg_r": [42, 26, 14], "shin_r": 60, "foot_r": 20}
	var stop := {"hips": [16, 8], "spine": [16, 6], "chest": [10, 8], "head": [-20, -10], "hips_at": [0, -0.16, 0.06], "leg_l": [50, 20, 10], "shin_l": 62, "leg_r": [-8, 24, 16], "shin_r": 44}
	var m := blow("Jet Hammer", "Hold the attack button to fire up the jet in the hammer, let go to swing it. The hotter it burns, the further it carries him and the harder it hits.", "JET", 0.95, 0.68, REACH,
			Clip.make(0.95, [[0.0, {}], [0.12, up], [JetHammer.LET_GO, up, "line"], [0.235, back], [HIT, low, "in"], [0.38, high], [0.6, high, "line"], [0.72, stop], [0.95, {}]]))
	m.with({"hold": JetHammer.LET_GO, "hold_max": 3.0, "lunge": 0.0, "walk": 0.6, "tough": true, "semi": true, "no_dodge": true})
	# Every tick of the holding (its clock stops up to a tick or two after LET_GO): the dust his feet kick up, and a jolt for each stage.
	m.during(0.12, JetHammer.LET_GO + 0.05, func(c: Cast, _dt: float) -> void:
		if c.released:
			return
		_firm(c)
		var heat := JetHammer.heat(c)
		var stage := JetHammer.stage(c)
		c.f.get_meta("hammer").set_meta("shiver", 0.25 + heat)
		if stage > int(c.data.get("stage", 0)):
			c.data.stage = stage
			var at: Transform3D = c.f.get_meta("jet").mouth()
			c.fx().burst(at.origin, {"count": 16 + 14 * stage, "dir": at.basis.y, "spread": 40.0, "speed": 9.0 + 4.0 * stage, "color": Color(0.3, 1.4, 2.4), "size": 0.15, "stretch": 3.0, "life": 0.35, "gravity": 0.0})
			c.fx().ring(at.origin, 0.9 + 0.6 * stage, Color("8fe6ff"), 0.25, at.basis.y.normalized())
			c.f.body.squash(-0.08 * stage)
			Sfx.at("sfx/dedede/jet_up_%d" % stage, c.f.center(), 0.0)
			_shake(c, 0.12 * stage)
		if stage == 2 and Engine.get_physics_frames() % 6 == 0:
			_shake(c, 0.035)
		if Engine.get_physics_frames() % (9 - 2 * stage) == 0 and c.f.is_on_floor():
			_kick_up(c, 3 + 3 * stage, 3.0 + 5.0 * heat))
	m.during(0.0, 0.12, func(c: Cast, _dt: float) -> void: _firm(c))
	m.at(0.05, func(c: Cast) -> void: c.sound("jet_open", 0.0))
	# Let go: the jet has him.
	m.at(JetHammer.LET_GO + 0.02, func(c: Cast) -> void:
		var heat := JetHammer.heat(c)
		c.f.get_meta("hammer").set_meta("shiver", 0.0)
		c.dash(c.flat() * lerpf(9.0, 25.0, heat), 0.12, false) # In two parts, or it would come with the wind of a dodge.
		c.sound("jet_blast", -5.0 + 5.0 * heat, 1.15 - 0.15 * heat)
		c.sound("heave", -4.0)
		if c.f.is_on_floor():
			_kick_up(c, 8 + int(10.0 * heat), 5.0 + 5.0 * heat)
		_shake(c, 0.1 + 0.2 * heat))
	m.at(JetHammer.LET_GO + 0.13, func(c: Cast) -> void: c.dash(c.flat() * lerpf(7.0, 17.0, JetHammer.heat(c)), 0.13))
	m.during(HIT - 0.02, HIT + 0.1, func(c: Cast, _dt: float) -> void:
		var heat := JetHammer.heat(c)
		var full := JetHammer.stage(c) == 2
		c.melee({"slot": 1, "dmg": lerpf(12.0, 26.0, heat), "knock": lerpf(16.5, 23.0, heat), "lift": 0.55, "reach": REACH, "arc": 130.0, "dir": c.flat(), "tint": Color("4fc8ff"),
			"sound": "sfx/dedede/big_hit" if heat > 0.45 else "sfx/dedede/whack", "word": "JET HAMMER!" if full else ""}))
	m.at(HIT, func(c: Cast) -> void:
		var heat := JetHammer.heat(c)
		var ahead := c.f.global_position + c.flat() * 1.7
		c.f.body.squash(0.12 + 0.2 * heat)
		c.fx().burst(ahead + Vector3.UP * 0.4, {"count": 10 + int(26.0 * heat), "dir": c.flat() + Vector3.UP * 0.9, "spread": 32.0, "speed": 7.0 + 9.0 * heat, "color": Color(0.25, 1.3, 2.4), "size": 0.2, "life": 0.45, "gravity": -2.0, "drag": 5.0})
		if c.f.is_on_floor():
			c.fx().dust(ahead, 6 + int(8.0 * heat), c.flat()))
	m.at(0.62, func(c: Cast) -> void: c.sound("jet_close", -4.0))
	m.at(0.7, func(c: Cast) -> void:
		if c.f.is_on_floor():
			c.fx().dust(c.f.global_position, 6))
	m.after(func(c: Cast) -> void: c.f.get_meta("hammer").set_meta("shiver", 0.0))
	return _keep_pose(pirouette(m, 0.36, 0.68))


## White dust from under his feet, blown out behind him.
static func _kick_up(c: Cast, count: int, speed: float) -> void:
	c.fx().burst(c.f.global_position - c.flat() * 0.45 + Vector3.UP * 0.12, {"count": count, "dir": Vector3.UP * 0.35 - c.flat(), "spread": 24.0, "speed": speed, "color": Color(0.97, 0.97, 1.0, 0.85), "add": false,
		"size": 0.6, "life": 0.55, "gravity": -0.8, "grow": 2.2, "drag": 5.0})


static func _shake(c: Cast, much: float) -> void:
	for w: Variant in c.arena.views: # Not always a View: the attack showcase looks on as well.
		w.shake_at(c.f.center(), much)


const BATS := 0.55 ## The hammer meets the Gordo.
const TOSSES := 0.2 ## It leaves his hand.


## Heavy and slow: out it comes, he tosses it up, winds up and bats it, and it hops on ahead in the direction it was hit, always as high and
## as far, until it meets somebody. Whoever hits him before that stops it.
func _gordo() -> Move:
	const SPEED := 11.0
	# At bat: weight on the back foot, a step into it, and the hammer carries his shoulders on round.
	var shows := {"hips": [4, 8], "spine": [6, 6], "chest": [4, 10], "head": [6, 14], "hips_at": [0, -0.14, 0], "arm_l": [58, 14], "fore_l": 62, "hand_l": -40, "fist_l": 0.2, "leg_l": [40, 16, 10], "shin_l": 56, "leg_r": [16, 18, 14], "shin_r": 48}
	var toss := {"hips": [-4, 4], "spine": [-8, 0], "chest": [-12, 0], "head": [-22, 6], "hips_at": [0, 0.05, 0], "arm_l": [152, 12], "fore_l": 14, "hand_l": -30, "fist_l": 0.0, "leg_l": [14, 14, 10], "shin_l": 14, "leg_r": [-6, 18, 14], "shin_r": 12, "foot_r": 24}
	var stand := {"hips": [2, -30], "spine": [-4, -16], "chest": [-6, -26], "head": [-6, 62], "hips_at": [0, -0.05, -0.1], "leg_l": [36, 12, 10], "shin_l": 44, "leg_r": [-10, 18, 16], "shin_r": 36}
	var back := stand.duplicate()
	back.merge({"hips": [0, -36], "chest": [-8, -34], "head": [0, 70], "hips_at": [0, -0.1, -0.16], "leg_l": [58, 12, 10], "shin_l": 62}, true)
	var hit := {"hips": [6, 10], "spine": [8, 6], "chest": [8, 10], "head": [-14, -20], "hips_at": [0, -0.1, 0.1], "leg_l": [40, 16, 10], "shin_l": 44, "leg_r": [-24, 16, 14], "shin_r": 24, "foot_r": 26}
	var through := {"hips": [4, 30], "spine": [2, 16], "chest": [-4, 28], "head": [-4, -60], "hips_at": [0, -0.06, 0.12], "leg_l": [34, 16, 10], "shin_l": 34, "leg_r": [-26, 14, 14], "shin_r": 30, "foot_r": 34}
	var m := Move.new("Gordo Throw", "Tosses up a heavy spiky Gordo and bats it. It hops along ahead of him, slowly, and whoever it meets is sent flying. Hit it and it goes back.").time(0.95, 0.8).with({"cooldown": 5.5, "reach": 16.0, "reach_min": 2.0, "icon": "GORDO", "walk": 0.6,
		"anim": Clip.make(0.95, [[0.0, {}], [0.1, shows], [0.15, shows, "line"], [TOSSES + 0.03, toss, "in"], [0.28, toss, "line"], [0.4, stand], [0.49, back, "line"], [BATS, hit, "in"], [BATS + 0.06, through], [0.78, through, "line"], [0.95, {}]])})
	m.at(0.04, func(c: Cast) -> void:
		var n := Props.gordo()
		c.data.gordo = n
		c.arena.add_child(n)
		_juggle(c)
		n.reset_physics_interpolation()
		c.fx().burst(n.global_position, {"count": 8, "speed": 3.5, "color": Color(1, 1, 1, 0.8), "add": false, "size": 0.4, "life": 0.35, "gravity": -0.5, "grow": 1.5, "drag": 5.0})
		c.sound("bop", -6.0, 0.8))
	m.during(0.04, BATS, func(c: Cast, _dt: float) -> void: _juggle(c))
	m.at(TOSSES, func(c: Cast) -> void:
		c.f.body.squash(0.1)
		c.sound("heave", -5.0, 1.2))
	m.at(BATS - 0.07, func(c: Cast) -> void: c.sound("hammer"))
	m.at(BATS, func(c: Cast) -> void:
		if is_instance_valid(c.data.get("gordo")):
			c.data.gordo.queue_free()
		var from := c.f.muzzle()
		var to := c.arena.aim_point(c.f, 24.0, SPEED) - from
		var over := Vector2(to.x, to.z).length()
		var rise := clampf(to.y / maxf(over, 0.2), -0.5, 1.0)
		var dir := (Vector3(to.x, 0, to.z).normalized() if over > 0.3 else c.flat()) + Vector3.UP * rise # As fast over the ground wherever he looks.
		c.shoot({"made": Props.gordo, "scale": GORDO, "color": Color("e8c94e"), "from": from, "dir": dir, "speed": SPEED * dir.length(), "up": clampf(over / SPEED * 10.0, 1.5, 5.0), "gravity": 20.0, "life": 9.0, "bounces": 16, "bounce": 1.0, "hop": 7.5, "steady": true,
			"radius": 0.75, "spin": -260.0, "bat": true, "dmg": 20.0, "knock": 24.0, "lift": 0.45, "sound": "sfx/dedede/big_hit", "word": "GORDO!",
			"on_bounce": func(s: Shot) -> void:
				Sfx.at("sfx/dedede/pound", s.global_position, -7.0, 1.25)
				c.fx().dust(s.global_position, 6)})
		c.fx().light(from, Color("e8c94e"), 4.0, 4.0, 0.1)
		c.sound("launcher", -2.0))
	return m.after(func(c: Cast) -> void: # Knocked out of it: so is the Gordo.
		if is_instance_valid(c.data.get("gordo")):
			c.data.gordo.queue_free())


const GORDO := 1.35 ## How big it is.


## Where the Gordo is before he hits it: over his left hand, up, and down again to where the hammer meets it.
static func _juggle(c: Cast) -> void:
	if not is_instance_valid(c.data.get("gordo")):
		return
	var n: Node3D = c.data.gordo
	var big := c.f.size()
	var hand := c.f.global_position + Basis(Vector3.UP, c.f.facing) * Vector3(-0.5, 1.35, -0.95) * big
	var k := clampf((c.t - TOSSES) / (BATS - TOSSES), 0.0, 1.0)
	n.global_position = hand.lerp(c.f.muzzle(), k) + Vector3.UP * (4.0 * 1.5 * k * (1.0 - k) + 0.25 * smoothstep(0.1, TOSSES, c.t)) * big
	n.scale = Vector3.ONE * GORDO * big * lerpf(0.25, 1.0, smoothstep(0.02, 0.12, c.t))
	n.rotation = Vector3(-TAU * 1.5 * k, c.f.facing, 0.0)


# --- Super Dedede Jump -----------------------------------------------------------------------------------------------

const LEAVES := 0.2 ## His feet are off the floor.
const DIVES := 0.85 ## Over the top, belly first from here.
const WAITS_FOR_FLOOR := 1.5
const LANDS := 1.6 ## Landing puts the clock here.
const CRATER := 5.5 ## Metres around him where it throws people.


## Out of sight and back down, belly first. Whoever is right under him is flattened for a while, everybody else around is thrown.
func _super_jump() -> Move:
	var crouch := {"hips": 16, "spine": 14, "chest": 10, "head": -24, "hips_at": [0, -0.3, -0.04], "leg_l": [62, 20, 12], "shin_l": 92, "leg_r": [50, 20, 12], "shin_r": 88}
	var up := {"hips": -6, "spine": -10, "chest": -14, "head": -10, "leg_l": [30, 14], "shin_l": 70, "leg_r": [-18, 14], "shin_r": 34, "foot_l": 30, "foot_r": 40}
	var over := {"hips": 10, "spine": 14, "chest": 10, "head": -26, "leg_l": [70, 20], "shin_l": 96, "leg_r": [60, 20], "shin_r": 96}
	var flop := {"hips": 62, "spine": 6, "chest": 2, "head": -48, "leg_l": [-24, 28], "shin_l": 18, "leg_r": [-24, 28], "shin_r": 18, "foot_l": 40, "foot_r": 40}
	var flat := flop.duplicate()
	flat.merge({"hips": 76, "hips_at": [0, -0.42, 0.05], "head": -56}, true)
	var bounce := flat.duplicate()
	bounce.merge({"hips": 70, "hips_at": [0, -0.3, 0.05]}, true)
	var m := Move.new("Super Dedede Jump", "Jumps out of sight and comes down belly first. Whoever is right under him is flattened, everybody around is sent flying.").time(2.2, 1.95).with({"cooldown": 8.0, "reach": 10.0, "icon": "JUMP", "walk": 0.3, "tough": true,
		"anim": Clip.make(2.2, [[0.0, {}], [0.14, crouch], [0.18, crouch, "line"], [0.24, up, "in"], [0.62, up, "line"], [0.78, over], [0.9, flop, "in"], [LANDS - 0.01, flop, "line"], [LANDS + 0.02, flat], [LANDS + 0.12, bounce], [LANDS + 0.2, flat, "in"], [LANDS + 0.32, flat, "line"], [2.2, {}]], {"aims": false})})
	m.at(0.02, func(c: Cast) -> void:
		c.f.body.squash(-0.3)
		c.sound("heave", 0.0, 1.2)
		if c.f.is_on_floor():
			c.fx().dust(c.f.global_position, 8))
	m.at(LEAVES, func(c: Cast) -> void:
		var far := 7.0
		if is_instance_valid(c.target) and c.target.alive():
			far = clampf(((c.target.global_position - c.f.global_position) * Vector3(1, 0, 1)).length(), 0.0, 11.0)
		c.dash(c.flat() * far, 0.98, false)
		c.hop(24.0)
		c.f.body.squash(0.35)
		var at := c.f.global_position + Vector3.UP * 0.1
		c.fx().dust(at, 26)
		c.fx().smoke(at, 1.6, Color(0.95, 0.94, 1.0, 0.5), 16, 0.8)
		c.fx().ring(at, 3.4, Color("ffd84a"), 0.35)
		c.fx().ring(at + Vector3.UP * 0.8, 1.9, Color.WHITE, 0.28)
		_stars(c.arena, at, 6, 7.0)
		_shake(c, 0.35)
		c.sound("launch", 2.0)
		c.sound("warp_star", -7.0, 1.25))
	pirouette(m, LEAVES + 0.02, 0.72, 720.0)
	m.during(LEAVES, WAITS_FOR_FLOOR + 0.05, func(c: Cast, dt: float) -> void:
		if c.data.has("down"):
			return
		if Engine.get_physics_frames() % 2 == 0: # Stars in his wake on the way up, streaks of air on the way down.
			var tail := c.f.center()
			if c.t < DIVES:
				c.fx().burst(tail, {"count": 3, "speed": 2.5, "color": Color("ffd84a"), "size": 0.24, "life": 0.6, "gravity": 0.0, "box": 0.5})
				c.fx().burst(tail, {"count": 2, "dir": Vector3.DOWN, "spread": 8.0, "speed": 3.0, "color": Color(1, 1, 1, 0.55), "add": false, "size": 0.6, "life": 0.45, "gravity": 0.0, "grow": 0.3, "box": 0.35})
			else:
				c.fx().burst(tail + Vector3.UP * 0.4, {"count": 5, "dir": Vector3.UP, "spread": 5.0, "speed": 15.0, "color": Color(2.4, 1.3, 0.5), "size": 0.08, "stretch": 14.0, "life": 0.28, "gravity": 0.0, "box": 0.8})
		if c.t < DIVES:
			return
		if not c.data.has("dive"):
			c.data.dive = true
			c.f.body.squash(0.3)
			c.sound("heave", 2.0, 0.8)
			var under := Kit.floor_at(c.arena, c.f.global_position)
			Kit.warn(c, under, CRATER, 0.4, color)
			c.fx().ring(c.f.center(), 1.6, Color.WHITE, 0.2)
			if c.mine():
				c.f.velocity.y = minf(c.f.velocity.y, -8.0)
		if c.mine():
			c.f.velocity.y = maxf(c.f.velocity.y - 80.0 * dt, -48.0)
		if not c.f.grounded():
			var fell: float = c.data.get("fell", 0.0) # Off a ledge it takes longer: the move waits for the floor, but not for ever.
			if c.t > WAITS_FOR_FLOOR and fell < 3.0:
				c.data.fell = fell + dt
				c.t = WAITS_FOR_FLOOR
			return
		c.data.down = true
		c.t = LANDS
		_belly_flop(c))
	m.at(LANDS + 0.3, func(c: Cast) -> void: # Bounces back off them, onto his feet.
		if c.data.has("down"):
			c.dash(-c.flat() * 7.0, 0.3, false)
			c.hop(5.0)
			c.f.body.squash(0.2))
	return _keep_pose(m)


func _belly_flop(c: Cast) -> void:
	var at := c.f.global_position
	if c.mine():
		c.dash(Vector3.ZERO, 0.25, false)
		for v in c.arena.targets(c.f): # Right under him.
			var d := v.global_position - at
			if absf(d.y) < 1.6 and Vector2(d.x, d.z).length() < 1.3 + v.radius():
				c.hit(v, {"dmg": 18.0, "knock": 1.0, "stun": 0.4, "key": "land", "tag": "flat", "word": "FLATTENED!", "sound": "sfx/dedede/big_hit", "buff": ["flattened", 3.0, {"speed": 0.5, "tall": 0.2, "wide": 1.7}]})
		c.blast({"at": at + Vector3.UP * 0.5, "radius": CRATER, "dmg": 12.0, "knock": 23.0, "lift": 0.6, "key": "land"})
	Seismic.hit(c.arena, at, Vector3.UP, 2.7, 0.3) # Not deeper, or nobody sees who lies flat in it.
	for i in 3:
		c.fx().ring(at + Vector3.UP * (0.1 + 0.25 * i), CRATER * (1.15 - 0.3 * i), [Color.WHITE, Color("ffd84a"), color][i], 0.32 + 0.1 * i)
	for i in 14: # A wall of dust rolling outward.
		var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 14.0)
		c.fx().burst(at + out * 0.9 + Vector3.UP * 0.25, {"count": 3, "dir": out + Vector3.UP * 0.25, "spread": 10.0, "speed": 13.0, "color": Color(0.95, 0.92, 0.88, 0.6), "add": false, "size": 0.75, "life": 0.7, "gravity": -0.6, "grow": 2.4, "drag": 7.0})
	c.fx().light(at + Vector3.UP, Color("ffd84a"), 8.0, 9.0, 0.2)
	_stars(c.arena, at + Vector3.UP * 0.3, 14, 12.0)
	c.f.body.squash(-0.35)
	c.sound("slam", 3.0, 0.75)
	c.sound("pound", 2.0, 0.8)


## Plump stars that fly out to all sides, tumble and shrink away.
static func _stars(arena: Arena, at: Vector3, count: int, speed: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var gold := Kit.glow(Color("ffd84a"), 1.3)
	for i in count:
		var s := MeshInstance3D.new()
		s.mesh = Swallowed.star()
		s.material_override = gold
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arena.fx.add_child(s)
		var v := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + randf() * 0.6) / count) * speed * randf_range(0.6, 1.0) + Vector3.UP * speed * randf_range(0.5, 0.95)
		var size := randf_range(0.35, 0.7)
		var turn := randf_range(-9.0, 9.0)
		var fly := func(t: float) -> void:
			s.global_transform = Transform3D(Basis(Vector3.UP, atan2(v.x, v.z)) * Basis(Vector3.BACK, turn * t) * Basis.from_scale(Vector3.ONE * size * (1.0 - t * t) + Vector3.ONE * 0.001), at + v * t * (1.0 - 0.25 * t) + Vector3.DOWN * 9.0 * t * t)
		fly.call(0.0)
		var tw := s.create_tween()
		tw.tween_method(fly, 0.0, 1.0, randf_range(0.75, 1.05))
		tw.tween_callback(s.queue_free)


# --- Waddle Dee ------------------------------------------------------------------------------------------------------

func _waddle_dee() -> Move:
	var call_ := {"spine": -6, "chest": [-8, -8], "head": [-8, 14], "arm_l": [150, 26], "fore_l": 20, "fist_l": 0.0}
	return Move.new("Waddle Dee", "Calls a Waddle Dee with a spear. It stays by his side and pokes whoever comes near, until somebody beats it. Up to five at a time.").time(0.5, 0.3).with({"cooldown": WaddleDee.AGAIN, "reach": 14.0, "icon": "DEE", "walk": 0.8,
			"anim": Clip.make(0.5, [[0.0, {}], [0.13, call_], [0.34, call_, "line"], [0.5, {}]])}) \
		.at(0.14, func(c: Cast) -> void: WaddleDee.come(c))


func ready(f: Fighter, slot: int) -> bool:
	return slot != 5 or WaddleDee.all(f).size() < WaddleDee.MOST


# --- Masked Dedede ---------------------------------------------------------------------------------------------------

const SPINS := 0.2
const SPUN := 4.2


## Faster and faster for four seconds, and every blow a little harder than the one before; then the finish.
func _mask() -> Move:
	const BLUE := Color("7ab8ff")
	var grown := func(t: float) -> float: return clampf((t - SPINS) / (SPUN - SPINS), 0.0, 1.0) # How far he has got, 0-1.
	var lean := {"spine": -8, "chest": -10, "head": 6, "leg_l": [10, 14], "leg_r": [-6, 14]}
	var m := Arts.ult(Move.new("Masked Dedede", "The mask goes on, and he spins faster and faster for four seconds. The longer he spins, the harder it hits; then the finish.").time(4.75, 4.6).with({"reach": 4.2, "icon": "MASK", "walk": 0.9, "turn": false,
		"anim": Clip.make(4.75, [[0.0, {}], [0.12, lean], [4.35, lean, "line"], [4.75, {}]], {"aims": false})}))
	Arts.shout(Arts.tune(m, "ult_dedede", 5.4), "MASKED DEDEDE", 0.0, 1.3)
	m.during(SPINS, SPUN + 0.1, func(c: Cast, dt: float) -> void:
		var k: float = grown.call(c.t)
		c.f.facing += dt * lerpf(9.0, 44.0, k * k * 0.5 + k * 0.5)
		if k > 0.55 and Engine.get_physics_frames() % 5 == 0:
			_shake(c, 0.05 + 0.13 * (k - 0.55))
		if Engine.get_physics_frames() % 4 == 0: # Dust thrown off to all sides, more and more.
			var out := Vector3.FORWARD.rotated(Vector3.UP, c.f.facing)
			c.fx().burst(c.f.global_position + out * 1.2 + Vector3.UP * 0.15, {"count": 1 + int(4.0 * k), "dir": out + Vector3.UP * 0.3, "spread": 14.0, "speed": 5.0 + 9.0 * k, "color": Color(0.9, 0.92, 1.0, 0.5), "add": false, "size": 0.5, "life": 0.5, "gravity": -0.8, "grow": 2.0, "drag": 5.0}))
	m.at(SPINS, func(c: Cast) -> void: SuckCone.whirl(c, 3.4, 1.7, 4.0, func(c2: Cast) -> float: return grown.call(c2.t) if c2.t < SPUN + 0.08 else 0.0))
	var t := SPINS + 0.08
	var i := 0
	while t < SPUN:
		var k: float = grown.call(t)
		var n := i
		m.at(t, func(c: Cast) -> void:
			var far := lerpf(3.8, 4.8, k)
			c.melee({"dmg": lerpf(1.0, 3.6, k), "knock": 1.5, "reach": far, "arc": 360.0, "flurry": true, "key": "s%d" % n, "tint": BLUE})
			c.fx().slash(c.f, color.lerp(BLUE, k).lerp(Color.WHITE, 0.4 * k), far, -175.0, 175.0, 6.0 + 5.0 * sin(n * 1.7) * k, 0.2, 0.4 + 0.5 * (n % 3) * k, 1.0 + 0.8 * k)
			c.fx().sparks(c.f.center(), Basis(Vector3.UP, n * 1.3) * Vector3.FORWARD, BLUE, 6 + int(12.0 * k), 11.0 + 9.0 * k)
			if n % 3 == 0:
				c.fx().ring(c.f.global_position + Vector3.UP * 0.12, far * (0.8 + 0.4 * k), BLUE, 0.3)
				c.fx().light(c.f.center(), BLUE, 2.0 + 5.0 * k, 6.0 + 3.0 * k, 0.15)
			c.sound("whoosh", -5.0 + 3.0 * k, 0.75 + 0.85 * k))
		t += lerpf(0.36, 0.1, pow(k, 0.8))
		i += 1
	for j in 3: # The electricity rises with it.
		m.at([0.1, 1.9, 3.1][j], func(c: Cast) -> void: c.sound("storm", -6.0 + 2.5 * j, 1.0 + 0.25 * j))
	m.at(SPUN + 0.08, func(c: Cast) -> void:
		c.blast({"radius": 6.0, "dmg": 14.0, "knock": 27.0, "lift": 0.6, "key": "finish"})
		c.fx().explosion(c.f.center(), 5.0, BLUE)
		for j in 3:
			c.fx().ring(c.f.center(), 4.0 + 1.5 * j, [Color.WHITE, BLUE, color][j], 0.3 + 0.1 * j, Vector3(0.3 * (j - 1), 1, 0.2))
		_stars(c.arena, c.f.center(), 10, 11.0)
		c.f.body.squash(-0.3)
		_shake(c, 0.8)
		c.sound("big_hit", 3.0))
	return Arts.wield(m, "mask")



## The bars on its button, while he holds it; and how many Waddle Dees he has.
func stage(f: Fighter, slot: int) -> Vector2i:
	if slot == 5:
		var dees := WaddleDee.all(f).size()
		return Vector2i(dees, WaddleDee.MOST) if dees > 0 else Vector2i.ZERO
	if slot != 0 or f.cast == null or f.cast.move.icon != "JET" or f.cast.released:
		return Vector2i.ZERO
	return Vector2i(JetHammer.stage(f.cast) + 1, 3)


func dress(f: Fighter, body: Body) -> void:
	var hammer := (Keep.file("res://assets/weapons/dedede_hammer.glb") as PackedScene).instantiate() as Node3D
	hammer.position.z = 0.24
	hammer.scale = Vector3.ONE * 0.81
	var held := Node3D.new()
	held.add_child(hammer)
	var jet := JetHammer.inside(f, held, hammer)
	TwoHander.carry(f, body, held, {0: AROUND, 1: DOWN, 2: JET, 10: BAT, 30: ROUND, 40: FLOP}, OVER_SHOULDER).soft = 0.12
	jet.light_up()
	if f.arena: # Not in the menus.
		Seismic.rehearse(f.arena)
	f.set_meta("hammer", held)
	f.set_meta("jet", jet)
	var steel := Kit.matte(Color("8d95a5"), 0.35)
	var mask := Kit2.group([Kit.bar(Vector3(0.62, 0.46, 0.08), steel)])
	for i in 5: # The slits.
		var slit := Kit.bar(Vector3(0.05, 0.26, 0.02), Kit.glow(Color("ffd23a"), 2.0))
		slit.position = Vector3((i - 2) * 0.11, 0.02, 0.05)
		mask.add_child(slit)
	tuck_away(f, "mask", body.attach(mask, "DEF-head", "blade", Vector3(0, 0.22, 0.52)))


# --- As a computer player --------------------------------------------------------------------------------------------

## Whether his spin has got hold of them.
static func _reeling(f: Fighter, v: Fighter) -> bool:
	return v.alive() and v.last_hit_by == f.seat and v.state == Fighter.S.HURT


## Slow, so he sends his Waddle Dee ahead, throws while they are far and breathes them in when they are close enough. The basic attack is
## mostly a tap; now and then he holds on to it until the jet is hot.
func habits(f: Fighter, b: Bot) -> void:
	b.want = {1: 1.6 if b.far > 4.0 else 0.4, 2: 1.5, 4: 1.5 if b.busy(b.goal) or b.around(5.0) > 1 else 0.7, 5: 3.0}
	b.anywhere = [5]
	b.from[2] = Vector2(1.0, 11.0)
	b.from[3] = Vector2(0.0, 4.5)
	b.from[4] = Vector2(0.0, 11.0)
	if b.doing(4): # A dash would end the jump. Only if there is nothing at all to come down on does he save himself.
		b.stick()
		b.sees_it_through = f.velocity.y > -3.0 or b.lands()
	elif b.doing(3): # Every blow stuns them for a moment, so he goes where they go, until the finish.
		if not _reeling(f, b.goal):
			for v in f.arena.enemies(f):
				if _reeling(f, v) and v.global_position.distance_to(f.global_position) < 6.0 and not f.arena.wall_between(f.center(), v.center()):
					b.turn_to(v)
					break
		b.stick()
		b.sees_it_through = true
	if b.doing(2) and not f.cast.released:
		var inside := not Kit2.held(f.cast).is_empty()
		if not (inside and f.cast.charge > 0.12) and f.cast.charge < (0.8 if b.far < SUCKS else 0.3):
			b.hold = Intent.TRICK
	elif b.doing(0) and not f.cast.released:
		if f.cast.move.icon == "JET":
			if b.sight and f.cast.charge < (0.1 if b.far < 3.0 else 0.36):
				b.hold = Intent.ATTACK
		elif f.cast.id % 100 < (45 if b.far > 2.6 else 15):
			b.hold = Intent.ATTACK
