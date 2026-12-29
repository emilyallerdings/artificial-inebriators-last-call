extends "res://src/roster/parts/guest.gd"
## Kirby's rival: the hammer, Gordos, a deep breath, and the mask from Revenge of the King.

const TwoHander := preload("res://src/roster/parts/two_hander.gd")

## How the hammer travels in each attack, so that a star always lands first. See two_hander.gd for the numbers.
const AROUND := [[0.0, -50, Vector3(-0.2, 0.9, 0.5), 82], [0.15, -70, Vector3(-0.24, 0.88, 0.44), 84], [0.24, -6, Vector3(-0.06, 0.9, 0.64), 88], [0.5, -6, Vector3(-0.06, 0.9, 0.64), 88], [0.62, 50, Vector3(0.02, 0.94, 0.5), 70], [0.8, 60, Vector3(-0.1, 1.0, 0.5), 40]]
const DOWN := [[0.0, 60, Vector3(-0.1, 1.0, 0.5), 10], [0.2, 150, Vector3(-0.08, 1.5, 0.24), 6], [0.28, 165, Vector3(-0.08, 1.56, 0.18), 4], [0.345, -14, Vector3(-0.04, 0.72, 0.66), 0], [0.39, -8, Vector3(-0.04, 0.77, 0.66), 0], [0.44, -14, Vector3(-0.04, 0.72, 0.66), 0],
	[0.64, -14, Vector3(-0.04, 0.72, 0.66), 0], [0.86, 60, Vector3(-0.1, 1.0, 0.5), 10]]
const BAT := [[0.0, -50, Vector3(-0.2, 1.0, 0.5), 80], [0.11, -115, Vector3(-0.32, 1.05, 0.36), 82], [0.17, -4, Vector3(-0.08, 1.08, 0.6), 84], [0.22, 80, Vector3(0.2, 1.14, 0.48), 78], [0.4, 95, Vector3(0.22, 1.16, 0.44), 78], [0.55, 60, Vector3(0.0, 1.0, 0.5), 60]]
const JET := [[0.0, -50, Vector3(-0.2, 0.9, 0.5), 80], [0.18, -135, Vector3(-0.36, 0.8, 0.3), 84], [0.21, -138, Vector3(-0.36, 0.8, 0.3), 84], [0.26, 0, Vector3(-0.06, 0.86, 0.64), 84], [0.31, 95, Vector3(0.22, 0.98, 0.46), 74], [0.5, 110, Vector3(0.24, 1.0, 0.4), 74], [0.7, 60, Vector3(0.0, 0.9, 0.5), 60]]
## Both hands high on the way up, then the hammer held out ahead like a surfboard on the way down.
const FLOP := [[0.0, 60, Vector3(-0.1, 1.0, 0.5), 10], [0.12, 100, Vector3(-0.06, 1.5, 0.3), 6], [0.5, 96, Vector3(-0.06, 1.54, 0.3), 6], [0.75, 6, Vector3(-0.05, 0.7, 0.72), 4], [1.5, 6, Vector3(-0.05, 0.62, 0.72), 4], [1.8, 60, Vector3(-0.1, 1.0, 0.5), 10]]
## Between moves: over his right shoulder, clear of his head.
const OVER_SHOULDER := [Vector3(-0.42, 0.86, 0.36), Vector3(-0.42, 0.64, -0.64), Vector3(0, 0.8, 1)]
const ROUND := [[0.0, -50, Vector3(-0.2, 0.9, 0.5), 84], [0.12, -8, Vector3(-0.06, 0.9, 0.62), 88], [1.96, -8, Vector3(-0.06, 0.9, 0.62), 88], [2.2, 50, Vector3(-0.1, 0.9, 0.5), 60]]


func setup() -> void:
	guest("KING DEDEDE", "The one and only king of Dream Land.", "Heavy", Weight.HEAVY, Color("ff5a4a"), 1.89, 0.6)
	# The heavy hits of his moves are the hammer; "launch" would only double them. Cast.sound() finds launch, slam and jet by itself.
	sounds = {"punch": "sfx/dedede/bop", "punch_heavy": "sfx/dedede/whack", "launch": "", "launcher": "sfx/dedede/swing", "whoosh": "sfx/dedede/swing",
		"grab": "sfx/dedede/gulp", "ult_start": "", "dash": "sfx/dedede/dash", "land": "sfx/dedede/land"}
	attack = [_all_the_way_round(), _slam()]
	special = Arts.hear(Arts.shots("Gordo Throw", "Bats a spiky Gordo across the room. Hit it and it goes back.", "GORDO", 5.5, {"made": Props.gordo, "color": Color("e8c94e"), "dmg": 12.0, "knock": 15.0, "speed": 21.0, "up": 5.0, "gravity": 17.0,
		"life": 2.6, "bounces": 4, "bounce": 0.85, "radius": 0.55, "spin": 420.0, "bat": true}), "hammer", 0.1)
	trick = _inhale()
	# At bat: weight on the back foot, a step into it, and the hammer carries his shoulders on round.
	var stand := {"hips": [2, -30], "spine": [-4, -16], "chest": [-6, -26], "head": [2, 62], "hips_at": [0, -0.05, -0.1], "leg_l": [36, 12, 10], "shin_l": 44, "leg_r": [-10, 18, 16], "shin_r": 36}
	var hit := {"hips": [6, 10], "spine": [8, 6], "chest": [8, 10], "head": [-14, -20], "hips_at": [0, -0.1, 0.1], "leg_l": [40, 16, 10], "shin_l": 44, "leg_r": [-24, 16, 14], "shin_r": 24, "foot_r": 26}
	var through := {"hips": [4, 30], "spine": [2, 16], "chest": [-4, 28], "head": [-4, -60], "hips_at": [0, -0.06, 0.12], "leg_l": [34, 16, 10], "shin_l": 34, "leg_r": [-26, 14, 14], "shin_r": 30, "foot_r": 34}
	special.anim = Clip.make(0.55, [[0.0, {}], [0.11, stand], [0.17, hit, "in"], [0.23, through], [0.4, through, "line"], [0.55, {}]])
	power = Arts.leap("Super Dedede Jump", "Jumps out of sight and comes down belly first.", "JUMP", 6.5, 14.0, 9.0, 3.8, {"dmg": 9.0, "knock": 17.0}) \
		.every(0.1, 0.1, 6, func(c: Cast, _i: int) -> void: c.fx().burst(c.f.global_position, {"count": 3, "speed": 2.0, "color": Color("ffd84a"), "size": 0.2, "life": 0.5, "gravity": 0.0}))
	# Landing jumps the clock to 1.45, so the flop has to last at least that long.
	var up := {"hips": -6, "spine": -10, "chest": -12, "head": -8, "leg_l": [20, 14], "shin_l": 50, "leg_r": [-14, 14], "shin_r": 30, "foot_l": 30, "foot_r": 40}
	var flop := {"hips": 46, "spine": 12, "chest": 6, "head": -44, "leg_l": [-26, 24], "shin_l": 22, "leg_r": [-26, 24], "shin_r": 22, "foot_l": 40, "foot_r": 40}
	var flat := flop.duplicate()
	flat.merge({"hips": 58, "hips_at": [0, -0.3, 0.05]}, true)
	power.anim = Clip.make(1.7, [[0.0, {}], [0.12, up], [0.5, up, "line"], [0.75, flop, "in"], [1.44, flop, "line"], [1.45, flat], [1.55, flat, "line"], [1.7, {}]], {"aims": false})
	gadget = _jet_hammer()
	ult = Arts.shout(Arts.tune(Arts.ult(Arts.spin("Masked Dedede", "The mask goes on: a storm of electric hammer swings, then the finish.", "MASK", 0.0, 11, 4.0, 1.8)), "ult_dedede", 3.0), "MASKED DEDEDE", 0.0, 1.3) \
		.every(0.14, 0.16, 11, func(c: Cast, i: int) -> void:
			c.fx().sparks(c.f.center(), Basis(Vector3.UP, i * 1.3) * Vector3.FORWARD, Color("7ab8ff"), 12, 15.0)) \
		.at(0.1, func(c: Cast) -> void: c.sound("storm", -4.0)) \
		.at(1.74, func(c: Cast) -> void:
			c.blast({"radius": 5.0, "dmg": 9.0, "knock": 25.0, "lift": 0.6, "key": "finish"})
			c.fx().explosion(c.f.center(), 4.0, Color("7ab8ff"))
			c.sound("big_hit", 3.0))
	Arts.wield(ult, "mask")
	var lean := {"spine": -8, "chest": -10, "head": 6, "leg_l": [10, 14], "leg_r": [-6, 14]}
	ult.anim = Clip.make(2.1, [[0.0, {}], [0.12, lean], [1.96, lean, "line"], [2.1, {}]], {"aims": false})
	for m: Move in attack: # Whoever these kill falls down on the spot.
		m.drops = true


## The hammer is heavier than it looks: it takes him all the way round with it.
func _all_the_way_round() -> Move:
	var wind := {"hips": [4, -26], "spine": [6, -20], "chest": [4, -26], "head": [-6, 56], "hips_at": [0, -0.08, -0.04], "leg_l": [34, 14, 8], "shin_l": 40, "leg_r": [-8, 16, 14], "shin_r": 34}
	var out := {"hips": [-6, 0], "spine": -10, "chest": -12, "head": [6, 0], "hips_at": [0, 0.02, -0.08], "leg_l": [18, 20, 8], "shin_l": 16, "leg_r": [4, 24, 14], "shin_r": 22, "foot_r": 20}
	var caught := {"hips": [8, 12], "spine": [12, 10], "chest": [6, 14], "head": [-14, -28], "hips_at": [0, -0.12, 0.08], "leg_l": [48, 18, 8], "shin_l": 56, "leg_r": [-18, 18, 14], "shin_r": 26, "foot_r": 20}
	var m := blow("Hammer Swing", "One swing of the royal hammer, all the way round. It is hard to stop once it goes.", "HAMMER", 0.8, 0.56, 3.0,
			Clip.make(0.8, [[0.0, {}], [0.15, wind], [0.24, out, "in"], [0.48, out, "line"], [0.58, caught], [0.8, {}]], {"aims": false}))
	m.at(0.1, func(c: Cast) -> void: c.sound("heave", -1.0)) \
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
	return blow("Hammer Slam", "Up on his toes, and straight down.", "HAMMER", 0.86, 0.62, 3.0, Clip.make(0.86, [[0.0, {}], [0.2, up], [0.28, up, "line"], [0.345, down, "in"], [0.64, down], [0.86, {}]])) \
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


## Everybody ahead is drawn in on one long breath, swallowed, and spat out with a star behind them.
func _inhale() -> Move:
	const REACH := 6.5
	var m := Arts.inhale("Inhale", "Breathes people in and spits them out as a star.", "INHALE", 7.0, REACH, 11.0, 21.0)
	m.events.clear()
	# Belly and chest out while the air goes in, a gulp that sits him down, and all of him thrown behind the spit.
	var open := {"hips": -8, "spine": -12, "chest": -16, "head": 14, "hips_at": [0, 0.0, 0.04], "arm_l": [-26, 52], "fore_l": 34, "fist_l": 0.2, "arm_r": [30, 62], "leg_l": [22, 18, 12], "shin_l": 22, "leg_r": [0, 20, 16], "shin_r": 16}
	var full := {"hips": -14, "spine": -18, "chest": -22, "head": 22, "hips_at": [0, 0.03, 0.08], "arm_l": [-34, 62], "fore_l": 30, "fist_l": 0.1, "arm_r": [30, 70], "leg_l": [28, 18, 12], "shin_l": 22, "leg_r": [2, 20, 16], "shin_r": 10, "foot_r": 10}
	var gulp := {"hips": 0, "spine": -4, "chest": -6, "head": 20, "hips_at": [0, -0.14, -0.04], "arm_l": [24, 34], "fore_l": 84, "fist_l": 0.8, "arm_r": [30, 64], "leg_l": [40, 22, 14], "shin_l": 60, "leg_r": [14, 24, 18], "shin_r": 50}
	var spit := {"hips": 20, "spine": 18, "chest": 16, "head": -40, "hips_at": [0, -0.08, 0.16], "arm_l": [-50, 40], "fore_l": 16, "arm_r": [44, 74], "leg_l": [52, 16, 10], "shin_l": 52, "leg_r": [-22, 16, 14], "shin_r": 20, "foot_r": 30}
	m.anim = Clip.make(1.45, [[0.0, {}], [0.14, open], [0.74, full, "line"], [0.84, gulp], [1.0, gulp, "line"], [1.1, spit, "in"], [1.26, spit, "line"], [1.45, {}]])
	return m.at(0.1, func(c: Cast) -> void: c.sound("inhale", 0.0)) \
		.every(0.12, 0.08, 8, func(c: Cast, i: int) -> void:
			if c.mine():
				for v in c.arena.targets(c.f):
					var d := v.global_position - c.f.global_position
					if d.length() < REACH and absf(d.y) < 2.5 and c.flat().angle_to(d * Vector3(1, 0, 1)) < 0.75 and not c.arena.wall_between(c.f.center(), v.center()):
						c.hit(v, {"dmg": 0.3, "knock": 6.0, "lift": 0.1, "stun": 0.2, "dir": -d, "melee": false, "flurry": true, "key": "in%d" % i, "sound": ""})
			for k in 3:
				var off := Vector3(c.rng.randf_range(-1.4, 1.4), c.rng.randf_range(-0.8, 1.2), 0)
				var from := c.f.muzzle() + Basis(Vector3.UP, c.f.intent.yaw) * (off + Vector3(0, 0, -REACH * 0.8))
				c.fx().burst(from, {"count": 3, "dir": c.f.muzzle() - from, "spread": 4.0, "speed": REACH * 3.0, "color": Color(1.0, 1.0, 1.0, 0.6), "size": 0.12, "stretch": 5.0, "life": 0.28, "gravity": 0.0, "drag": 0.0})) \
		.at(0.78, func(c: Cast) -> void:
			c.melee({"dmg": 1.0, "knock": 0.0, "reach": 2.6, "arc": 130.0, "hold": 0.9, "flurry": true, "key": "swallow", "sound": "sfx/dedede/gulp"})) \
		.at(1.1, func(c: Cast) -> void:
			for v in Kit2.held(c):
				c.hit(v, {"dmg": 11.0, "knock": 21.0, "lift": 0.3, "dir": c.flat(), "key": "spit", "word": "PTOO!"})
			c.shoot({"made": Props.star.bind(Color("ffd84a"), 0.45), "color": Color("ffd84a"), "speed": 30.0, "life": 0.7, "dmg": 5.0, "knock": 8.0})
			c.f.body.squash(0.25)
			c.sound("spit"))


## The jet lights while he winds up, and burns out of the back of the hammer until it has gone round.
func _jet_hammer() -> Move:
	const REACH := 3.4
	var m := Arts.windup("Jet Hammer", "Hold to fire up the hammer's jet, let go to swing it.", "JET", 6.5, 9.0, REACH)
	m.events.clear()
	# Sat low against the pull while it burns; then it goes, and he goes with it.
	var brace := {"hips": [10, -34], "spine": [10, -18], "chest": [8, -28], "head": [-14, 66], "hips_at": [0, -0.17, -0.12], "leg_l": [56, 16, 10], "shin_l": 72, "leg_r": [0, 22, 18], "shin_r": 58}
	var go := {"hips": [16, 6], "spine": [14, 6], "chest": [10, 10], "head": [-28, -18], "hips_at": [0, -0.12, 0.16], "leg_l": [48, 16, 10], "shin_l": 50, "leg_r": [-34, 16, 14], "shin_r": 26, "foot_r": 34}
	var dragged := {"hips": [6, 40], "spine": [4, 20], "chest": [-4, 32], "head": [-6, -70, 6], "hips_at": [0.05, -0.05, 0.22], "leg_l": [30, 18, 10], "shin_l": 30, "leg_r": [-38, 20, 14], "shin_r": 44, "foot_r": 40}
	m.anim = Clip.make(0.7, [[0.0, {}], [0.18, brace], [0.21, brace, "line"], [0.26, go, "in"], [0.33, dragged], [0.52, dragged, "line"], [0.7, {}]])
	return m.at(0.14, func(c: Cast) -> void: c.sound("jet", -3.0)) \
		.at(0.26, func(c: Cast) -> void:
			c.melee({"dmg": 6.5 * (1.0 + 1.6 * c.charge), "knock": 11.0 + 11.0 * c.charge, "lift": 0.45, "reach": REACH, "arc": 120.0,
				"sound": "sfx/dedede/big_hit" if c.charge > 0.5 else "sfx/dedede/whack", "word": "FULL SWING" if c.charge > 0.9 else ""})
			c.fx().slash(c.f, c.f.def.color, REACH * (1.0 + 0.3 * c.charge), -70.0, 70.0, 0.0)
			c.f.body.squash(0.1 + 0.2 * c.charge)
			c.sound("jet_swing", 0.0, 1.0 - 0.15 * c.charge)) \
		.during(0.16, 0.28, func(c: Cast, _dt: float) -> void:
			if Engine.get_physics_frames() % 3 == 0:
				var hammer := (c.f.get_meta("hammer") as Node3D).global_transform
				var back := -hammer.basis.y.normalized() # It flies face first, so the fire comes out behind.
				Kit2.flame(c.fx(), hammer * Vector3(0, -0.35, 0.95), back, 1.0 + 1.4 * c.charge))


func dress(f: Fighter, body: Body) -> void:
	var hammer := (Keep.file("res://assets/weapons/dedede_hammer.glb") as PackedScene).instantiate() as Node3D
	hammer.position.z = 0.24
	hammer.scale = Vector3.ONE * 0.81
	var held := Node3D.new()
	held.add_child(hammer)
	TwoHander.carry(f, body, held, {0: AROUND, 1: DOWN, 10: BAT, 30: ROUND, 40: FLOP, 50: JET}, OVER_SHOULDER)
	f.set_meta("hammer", held)
	var steel := Kit.matte(Color("8d95a5"), 0.35)
	var mask := Kit2.group([Kit.bar(Vector3(0.62, 0.46, 0.08), steel)])
	for i in 5: # The slits.
		var slit := Kit.bar(Vector3(0.05, 0.26, 0.02), Kit.glow(Color("ffd23a"), 2.0))
		slit.position = Vector3((i - 2) * 0.11, 0.02, 0.05)
		mask.add_child(slit)
	tuck_away(f, "mask", body.attach(mask, "DEF-head", "blade", Vector3(0, 0.22, 0.52)))


# --- As a computer player --------------------------------------------------------------------------------------------

## Slow, so he throws while they are far and breathes them in when they are close enough; the jet hammer swings when it is hot.
func habits(f: Fighter, b: Bot) -> void:
	b.want = {1: 1.8 if b.far > 6.0 else 0.3, 2: 1.5, 4: 1.5 if b.busy(b.goal) or b.around(5.0) > 1 else 0.7, 5: 1.2}
	b.from[2] = Vector2(2.0, 6.5)
	b.from[3] = Vector2(0.0, 3.6)
	if b.doing(5) and b.sight and f.cast.charge < (0.45 if b.far < 3.0 else 0.95):
		b.hold = Intent.GADGET
