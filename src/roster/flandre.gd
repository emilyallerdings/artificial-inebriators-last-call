extends "res://src/roster/parts/guest.gd"
## Touhou 6: the Scarlet Devil's little sister. Hovers on her wings, breaks things with her bare hands, and lights the sword last.

const Laevateinn := preload("res://src/roster/parts/laevateinn.gd")
const RAINBOW: Array[Color] = [Color("ff4d5e"), Color("ff9a3c"), Color("ffe04a"), Color("5fe36a"), Color("4fb8ff"), Color("7a6bff"), Color("d36bff")]
const CLAW := Color("ff2238")
const EMBER := Color("ff6a1e")

## Her ultimate: how long she winds up, when the swing passes in front of her, and how far it burns.
const SWING := 1.2
const HIT := 1.28
const FAR := 6.4


func setup() -> void:
	guest("FLANDRE SCARLET", "495 years in the basement.", "Trickster", Weight.LIGHT, Color("ff3b4e"), 1.46, 0.38)
	gait = {"kind": "float", "high": 0.34}
	stance = {"arm_l": Vector3(8, 34, 0), "arm_r": Vector3(8, 34, 0), "fore_l": Vector3(34, 0, 0), "fore_r": Vector3(34, 0, 0), "fist_l": Vector3(0.2, 0, 0), "fist_r": Vector3(0.2, 0, 0)}
	attack = [_scratch(0), _scratch(1), _scratch(2), _scratch(3), _scratch(4), _tear()]
	special = Arts.hear(Arts.shots("Starbow Break", "Forbidden Barrage: seven crystals, one of every colour.", "STARBOW", 5.0, {}, 0), "crystal", 0.17) \
		.at(0.17, func(c: Cast) -> void:
			var from := c.f.muzzle()
			var way := (c.arena.aim_point(c.f) - from).normalized()
			for i in 7:
				c.shoot({"made": Props.gem.bind(RAINBOW[i], 1.3), "color": RAINBOW[i], "from": from, "dir": way.rotated(Vector3.UP, deg_to_rad((i - 3) * 9.0)), "dmg": 3.6, "knock": 4.0, "speed": 30.0, "life": 0.95}))
	trick = Arts.hear(Arts.blink("Bat Swarm", "Bursts into bats and is a vampire again somewhere else.", "BATS", 5.5, 8.0, {"dmg": 6.0}), "bats") \
		.at(0.05, func(c: Cast) -> void: c.fx().burst(c.f.center(), {"count": 26, "speed": 9.0, "color": Color(0.12, 0.02, 0.05, 0.95), "add": false, "size": 0.24, "life": 0.6, "gravity": -3.0, "grow": 0.4}))
	power = Arts.hear(Arts.shout(Arts.copies("Four of a Kind", "Taboo: for three and a half seconds there are four of her, and the other three shoot.", "x4", 13.0, 3, 3.5, 0.36,
		{"dmg": 0.8, "knock": 1.5, "stun": 0.08, "flurry": true, "speed": 27.0, "life": 1.3, "spread": 3.0, "colors": RAINBOW}), "FOUR OF A KIND", 0.0, 1.1), "four_of_a_kind")
	gadget = Arts.doom("Kyuu, Boom", "Finds the eye of whatever she aims at, and closes her fist.", "EYE", 8.0, 18.0, 0.85, {"dmg": 13.0, "word": "KYUU!"}, Props.eye.bind(color), "sfx/flandre/destroyed")
	ult = Arts.wield(Arts.shout(Arts.tune(Arts.ult(_laevateinn()), "ult_flandre", 2.6), "LAEVATEINN", 0.0, 1.3), "laevateinn")


func dress(f: Fighter, body: Body) -> void:
	var sword := Laevateinn.new()
	body.attach(sword, "DEF-hand.R", "blade", Vector3.ZERO, Vector3(0, -68, 0)) # In line with her arm: it goes where the arm swings.
	tuck_away(f, "laevateinn", sword)


# --- Bare hands ------------------------------------------------------------------------------------------------------

const TOYS := "Claws at it faster, and faster, and faster, and tears it in two. She never learned to be careful with toys."


## Each one quicker than the one before: down from the right, down from the left, and up from below in between.
func _scratch(i: int) -> Move:
	var q: float = [1.0, 0.82, 0.66, 0.54, 0.46][i] # How long it takes.
	var high := {"chest": [-4, -40], "spine": [-4, -10], "arm_r": [128, 62], "fore_r": 74, "hand_r": [-30, 0, 0], "fist_r": 0.3, "arm_l": [40, 30], "fore_l": 60, "head": [0, 36, 10]}
	var low := {"chest": [16, 42], "spine": [12, 12], "arm_r": [56, -34], "fore_r": 16, "hand_r": [20, 0, 0], "fist_r": 0.45, "arm_l": [-34, 42], "fore_l": 50, "head": [-16, -36, -8]}
	var under := {"chest": [18, -30], "spine": [14, -10], "arm_r": [-6, 40], "fore_r": 40, "hand_r": [30, 0, 0], "fist_r": 0.3, "arm_l": [30, 34], "fore_l": 70, "head": [-22, 26, 12]}
	var over := {"chest": [-10, 36], "spine": [-6, 10], "arm_r": [138, -18], "fore_r": 24, "hand_r": [-20, 0, 0], "fist_r": 0.45, "arm_l": [-30, 40], "fore_l": 50, "head": [2, -30, -10]}
	var rising := i >= 2
	var a := under if rising else high
	var b := over if rising else low
	var clip := Clip.make(0.42 * q, [[0.0, {}], [0.1 * q, a], [0.16 * q, b, "in"], [0.3 * q, b], [0.42 * q, {}]])
	var way := -1.0 if i % 2 else 1.0
	return blow("Rough Play", TOYS, "CLAW", 0.42 * q, 0.3 * q, 2.4, clip.mirrored() if i % 2 else clip, {"lunge": 3.6}) \
		.at(0.125 * q, func(c: Cast) -> void:
			c.melee({"dmg": 3.3, "knock": 2.0, "lift": 0.3, "reach": 2.7, "flurry": i > 1, "sound": "sfx/flandre/rip"})
			var tilt := -40.0 if rising else 36.0
			for k in 4: # One mark for each finger.
				c.fx().slash(c.f, CLAW, 2.65 - 0.17 * k, (-62.0 + 5.0 * k) * way, (58.0 + 5.0 * k) * way, (tilt + 5.0 * k) * way, 0.16 + 0.02 * k, 0.72 - 0.045 * k)
			c.f.body.squash(-0.06)
			c.sound("swipe", -4.0, 1.0 + 0.09 * i))


## Both sets of claws in, and out to the sides: whatever was in between is in two pieces now.
func _tear() -> Move:
	var back := {"spine": -12, "chest": -16, "head": [-4, 0, 14], "arm_l": [96, 84], "arm_r": [96, 84], "fore_l": 60, "fore_r": 60, "hand_l": -30, "hand_r": -30, "fist_l": 0.2, "fist_r": 0.2, "hips_at": [0, 0.2, -0.1], "leg_l": [36, 8, 0], "shin_l": 90, "leg_r": [16, 8, 0], "shin_r": 80, "foot_l": 30, "foot_r": 30}
	var closed := {"spine": 14, "chest": 14, "head": -20, "arm_l": [84, -34], "arm_r": [84, -34], "fore_l": 26, "fore_r": 26, "fist_l": 0.7, "fist_r": 0.7, "hips_at": [0, 0.02, 0.2], "leg_l": [44, 8, 0], "shin_l": 60, "leg_r": [-24, 8, 0], "shin_r": 40, "foot_l": 30, "foot_r": 36}
	var torn := {"spine": -4, "chest": -14, "head": [-10, 0, -14], "arm_l": [78, 96], "arm_r": [78, 96], "fore_l": 6, "fore_r": 6, "fist_l": 0.6, "fist_r": 0.6, "hips_at": [0, 0.1, 0.14], "leg_l": [30, 14, 0], "shin_l": 54, "leg_r": [-14, 14, 0], "shin_r": 50, "foot_l": 30, "foot_r": 36}
	return blow("Rough Play", TOYS, "CLAW", 0.72, 0.5, 2.5, Clip.make(0.72, [[0.0, {}], [0.12, back], [0.17, closed, "in"], [0.25, closed, "line"], [0.3, torn, "in"], [0.52, torn], [0.72, {}]])) \
		.at(0.16, func(c: Cast) -> void:
			c.melee({"dmg": 2.5, "knock": 0.5, "lift": 0.0, "reach": 2.7, "key": "in", "sound": "sfx/flandre/rip"})
			c.sound("swipe", -3.0, 1.4)) \
		.at(0.29, func(c: Cast) -> void:
			c.melee({"dmg": 7.0, "knock": 15.0, "lift": 0.5, "reach": 2.9, "arc": 130.0, "key": "out", "sound": "punch_heavy"})
			for k in 3:
				for way: float in [-1.0, 1.0]:
					c.fx().slash(c.f, CLAW, 2.8 - 0.2 * k, 4.0 * way, 84.0 * way, (18.0 + 14.0 * k) * way, 0.22, 0.7 - 0.04 * k)
			var at := c.f.center() + c.flat() * 1.5
			for g in [RAINBOW[c.rng.randi() % 7], RAINBOW[c.rng.randi() % 7], CLAW]: # Bits of her wings.
				c.fx().burst(at, {"count": 6, "speed": 8.0, "color": Color(g.r, g.g, g.b, 0.9), "size": 0.09, "stretch": 2.0, "life": 0.5, "gravity": 12.0, "grow": 0.5})
			c.f.body.squash(0.16)
			c.sound("shred", -1.0))


# --- The ultimate ----------------------------------------------------------------------------------------------------

## It catches fire and the fire grows while she coils up behind it; then one sweep from her right to her left.
func _laevateinn() -> Move:
	var fist := {"fist_l": 0.95, "fist_r": 0.95}
	var show := {"spine": -6, "chest": [-8, 10], "head": [-12, 0], "arm_r": [165, 16], "fore_r": 8, "arm_l": [20, 60], "fore_l": 30, "hips_at": [0, 0.42, 0], "leg_l": [12, 4, 0], "leg_r": [24, 4, 0], "shin_l": 24, "shin_r": 60, "foot_l": 34, "foot_r": 34}
	var coil := {"hips": [4, -34, 0], "spine": [4, -34], "chest": [2, -44], "head": [-4, 78], "arm_r": [70, 88], "fore_r": 12, "arm_l": [84, -34], "fore_l": 66, "hips_at": [0, 0.7, -0.15], "leg_l": [46, 6, 0], "leg_r": [-12, 8, 0], "shin_l": 80, "shin_r": 52, "foot_l": 34, "foot_r": 34}
	var tense := coil.duplicate()
	tense.merge({"spine": [6, -42], "chest": [4, -52], "head": [-6, 92], "arm_r": [66, 100], "hips_at": [0, 0.78, -0.24]}, true)
	var through := {"hips": [8, 34, 0], "spine": [14, 36], "chest": [12, 48], "head": [-14, -70], "arm_r": [84, -52], "fore_r": 10, "arm_l": [-30, 60], "fore_l": 30, "hips_at": [0, 0.3, 0.3], "leg_l": [-14, 8, 0], "leg_r": [44, 8, 0], "shin_l": 56, "shin_r": 60, "foot_l": 34, "foot_r": 34}
	var rest := through.duplicate()
	rest.merge({"chest": [14, 56], "arm_r": [76, -60], "hips_at": [0, 0.24, 0.34]}, true)
	var mid := tense.duplicate()
	mid.merge({"hips": [8, 0, 0], "spine": [10, -8], "chest": [8, -6], "head": [-14, 14], "arm_r": [82, 24], "fore_r": 6, "hips_at": [0, 0.46, 0.1]}, true)
	for p: Dictionary in [show, coil, tense, mid, through, rest]:
		p.merge(fist)
	var clip := Clip.make(2.2, [[0.0, {}], [0.28, show], [0.5, show, "line"], [0.86, coil], [SWING, tense, "line"], [SWING + 0.05, mid, "in"], [SWING + 0.13, through, "line"], [1.75, rest], [2.2, {}]], {"aims": false})
	var m := Move.new("Laevateinn", "It takes a second to catch fire. Then she swings it, and everything in front of her burns.") \
		.time(2.2, 1.9).with({"reach": 5.2, "icon": "BLAZE", "walk": 0.3, "hover": true, "anim": clip})
	m.during(0.0, 2.2, func(c: Cast, _dt: float) -> void:
		var hot := smoothstep(0.15, 1.0, c.t) * (1.0 - smoothstep(1.55, 2.05, c.t))
		var sword: Node3D = c.f.get_meta("laevateinn")
		sword.light(hot, 0.3 + 3.9 * hot)
		if c.t > 0.25 and c.t < 1.7 and Engine.get_physics_frames() % 3 == 0: # Sparks and tongues all along it.
			var at := sword.global_transform * Vector3(0, 0, 1.0 + c.rng.randf() * 3.4 * hot)
			c.fx().burst(at, {"count": 4, "box": 0.25, "speed": 2.4, "color": Color(1.8, 0.5, 0.08, 0.6), "size": 0.2, "life": 0.45, "gravity": -5.0, "grow": 0.3}))
	m.at(0.0, func(c: Cast) -> void: c.sound("spell_card", -3.0))
	m.at(0.3, func(c: Cast) -> void:
		c.sound("sfx/rat_chef/flames", 0.0, 0.8)
		c.fx().light(c.f.top(), EMBER, 8.0, 9.0, 0.9)
		c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 2.6, EMBER, 0.5))
	m.at(0.86, func(c: Cast) -> void: c.fx().light(c.f.center() - c.flat(), EMBER, 10.0, 10.0, 0.5))
	m.at(SWING, func(c: Cast) -> void:
		if c.mine():
			c.lunge(2.5, 0.12)
		c.sound("whoosh", 4.0, 0.55)
		c.sound("critical", -4.0))
	for i in 11: # A wall of fire follows the blade round.
		m.at(SWING + 0.02 + 0.012 * i, func(c: Cast) -> void:
			var way := c.flat().rotated(Vector3.UP, deg_to_rad(-95.0 + 19.0 * i))
			for far: float in [2.4, 4.2, 5.8]:
				c.fx().burst(c.f.center() + way * far, {"count": 9, "box": 0.7, "dir": way + Vector3.UP * 0.5, "spread": 32.0, "speed": 7.0, "color": Color(1.7, 0.42, 0.06, 0.6), "size": 0.5, "stretch": 1.8, "life": 0.6, "gravity": -5.0, "drag": 4.0, "grow": 0.2})
			if i % 2 == 0:
				var floor_ := Kit.floor_at(c.arena, c.f.global_position + way * 4.6)
				c.fx().burst(floor_, {"count": 14, "burst": 0.1, "box": 0.8, "dir": Vector3.UP, "spread": 20.0, "speed": 3.0, "color": Color(1.7, 0.42, 0.06, 0.6), "size": 0.4, "stretch": 1.8, "life": 0.9, "gravity": -3.0, "grow": 0.2})
				c.fx().smoke(c.f.center() + way * 5.0, 0.8, Color(0.16, 0.12, 0.12, 0.3), 4, 1.2))
	m.at(HIT, func(c: Cast) -> void:
		c.melee({"dmg": 48.0, "knock": 28.0, "lift": 0.45, "reach": FAR, "arc": 200.0, "height": 3.4, "fire": true, "buff": ["burn", 2.5, {"color": EMBER}], "word": "BURN!", "sound": "punch_heavy"})
		c.fx().slash(c.f, Color("ff3c12"), FAR, -100.0, 100.0, 6.0, 0.45)
		c.fx().slash(c.f, Color("ff8a2a"), FAR * 0.86, -100.0, 100.0, 3.0, 0.38)
		c.fx().slash(c.f, Color("ffe08a"), FAR * 0.7, -95.0, 95.0, 0.0, 0.28)
		c.fx().explosion(c.f.center() + c.flat() * 3.2, 3.2, EMBER)
		c.f.body.squash(-0.2)
		c.sound("explosion", 1.0, 0.8))
	m.after(func(c: Cast) -> void: c.f.get_meta("laevateinn").light(0.0, 1.0))
	return m
