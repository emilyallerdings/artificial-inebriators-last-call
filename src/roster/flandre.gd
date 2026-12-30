extends "res://src/roster/parts/guest.gd"
## Touhou 6: the Scarlet Devil's little sister. Hovers on her wings, breaks things with her bare hands, and lights the sword last.

const Laevateinn := preload("res://src/roster/parts/laevateinn.gd")
const Bats := preload("res://src/roster/parts/flandre_bats.gd")
const RAINBOW: Array[Color] = [Color("ff4d5e"), Color("ff9a3c"), Color("ffe04a"), Color("5fe36a"), Color("4fb8ff"), Color("7a6bff"), Color("d36bff")]
const Embers := preload("res://src/roster/parts/ember_row.gd")
const Double := preload("res://src/roster/parts/double.gd")
const CLAW := Color("ff2238")
const EMBER := Color("ff6a1e")

## Her ultimate: how long she winds up, how long the sweep takes, how far it goes to either side (degrees), how far it burns, when
## she is done, and how many rows of embers it leaves.
const SWING := 0.95
const SWEEP := 0.5
const SIDE := 100.0
const FAR := 12.0
const END := 2.25
const ROWS := 13


func setup() -> void:
	guest("FLANDRE SCARLET", "495 years in the basement.", "Trickster", Weight.LIGHT, Color("ff3b4e"), 1.46, 0.38)
	tough = 110.0
	ult_time = 36.0 # A quarter faster than everybody.
	gait = {"kind": "float", "high": 0.34}
	stance = {"arm_l": Vector3(8, 34, 0), "arm_r": Vector3(8, 34, 0), "fore_l": Vector3(34, 0, 0), "fore_r": Vector3(34, 0, 0), "fist_l": Vector3(0.2, 0, 0), "fist_r": Vector3(0.2, 0, 0)}
	# Claws instead of fists, and she never touches the floor: wingbeats instead of steps, jumps and landings.
	sounds = {"punch": "sfx/flandre/claw", "punch_heavy": "sfx/flandre/tear", "launch": "", "dash": "sfx/flandre/dash", "whoosh": "",
		"jump": "sfx/flandre/dash", "land": "sfx/flandre/dash", "step": "", "ult_start": "sfx/flandre/spell_card"}
	attack = [_scratch(0), _scratch(1), _scratch(2), _scratch(3), _scratch(4), _tear()]
	special = _starbow()
	trick = _bat_swarm()
	power = _four_of_a_kind()
	gadget = _kyuu()
	ult = Arts.wield(Arts.shout(Arts.tune(Arts.ult(_laevateinn()), "ult_flandre", 2.6), "LAEVATEINN", 0.0, 1.3), "laevateinn")
	for m: Move in attack + [special, trick, power]: # Whoever these kill falls down on the spot.
		m.drops = true


func dress(f: Fighter, body: Body) -> void:
	# In the air her legs hang and trail: nobody with wings runs up there.
	body.hang = {"leg_l": Vector3(12, 2, 0), "leg_r": Vector3(-6, 3, 0), "shin_l": Vector3(26, 0, 0), "shin_r": Vector3(46, 0, 0), "foot_l": Vector3(36, 0, 0), "foot_r": Vector3(36, 0, 0)}
	var sword := Laevateinn.new()
	body.attach(sword, "DEF-hand.R", "blade", Vector3.ZERO, Vector3(0, -68, 0)) # In line with her arm: it goes where the arm swings.
	tuck_away(f, "laevateinn", sword)
	var eye := Props.eye(color)
	body.attach(eye, "DEF-hand.R", "blade", Vector3(-0.02, 0.1, 0.02), Vector3.ZERO, 0.24)
	tuck_away(f, "eye", eye)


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
		.at(0.08 * q, func(c: Cast) -> void: c.sound("swipe", -5.0, 1.0 + 0.09 * i)) \
		.at(0.125 * q, func(c: Cast) -> void:
			c.melee({"dmg": 3.3, "knock": 2.0, "lift": 0.3, "reach": 2.7, "flurry": i > 1, "sound": "sfx/flandre/claw"})
			var tilt := -40.0 if rising else 36.0
			for k in 4: # One mark for each finger.
				c.fx().slash(c.f, CLAW, 2.65 - 0.17 * k, (-62.0 + 5.0 * k) * way, (58.0 + 5.0 * k) * way, (tilt + 5.0 * k) * way, 0.16 + 0.02 * k, 0.72 - 0.045 * k)
			c.f.body.squash(-0.06))


## Both sets of claws in, and out to the sides: whatever was in between is in two pieces now.
func _tear() -> Move:
	var back := {"spine": -12, "chest": -16, "head": [-4, 0, 14], "arm_l": [96, 84], "arm_r": [96, 84], "fore_l": 60, "fore_r": 60, "hand_l": -30, "hand_r": -30, "fist_l": 0.2, "fist_r": 0.2, "hips_at": [0, 0.2, -0.1], "leg_l": [36, 8, 0], "shin_l": 90, "leg_r": [16, 8, 0], "shin_r": 80, "foot_l": 30, "foot_r": 30}
	var closed := {"spine": 14, "chest": 14, "head": -20, "arm_l": [84, -34], "arm_r": [84, -34], "fore_l": 26, "fore_r": 26, "fist_l": 0.7, "fist_r": 0.7, "hips_at": [0, 0.02, 0.2], "leg_l": [44, 8, 0], "shin_l": 60, "leg_r": [-24, 8, 0], "shin_r": 40, "foot_l": 30, "foot_r": 36}
	var torn := {"spine": -4, "chest": -14, "head": [-10, 0, -14], "arm_l": [78, 96], "arm_r": [78, 96], "fore_l": 6, "fore_r": 6, "fist_l": 0.6, "fist_r": 0.6, "hips_at": [0, 0.1, 0.14], "leg_l": [30, 14, 0], "shin_l": 54, "leg_r": [-14, 14, 0], "shin_r": 50, "foot_l": 30, "foot_r": 36}
	return blow("Rough Play", TOYS, "CLAW", 0.72, 0.5, 2.5, Clip.make(0.72, [[0.0, {}], [0.12, back], [0.17, closed, "in"], [0.25, closed, "line"], [0.3, torn, "in"], [0.52, torn], [0.72, {}]])) \
		.at(0.16, func(c: Cast) -> void:
			c.melee({"dmg": 2.5, "knock": 0.5, "lift": 0.0, "reach": 2.7, "key": "in", "more": true, "sound": "sfx/flandre/claw"})
			c.sound("swipe", -4.0, 1.4)) \
		.at(0.29, func(c: Cast) -> void:
			c.melee({"dmg": 7.0, "knock": 15.0, "lift": 0.5, "reach": 2.9, "arc": 130.0, "key": "out", "sound": "sfx/flandre/tear"})
			for k in 3:
				for way: float in [-1.0, 1.0]:
					c.fx().slash(c.f, CLAW, 2.8 - 0.2 * k, 4.0 * way, 84.0 * way, (18.0 + 14.0 * k) * way, 0.22, 0.7 - 0.04 * k)
			var at := c.f.center() + c.flat() * 1.5
			for g in [RAINBOW[c.rng.randi() % 7], RAINBOW[c.rng.randi() % 7], CLAW]: # Bits of her wings.
				c.fx().burst(at, {"count": 6, "speed": 8.0, "color": Color(g.r, g.g, g.b, 0.9), "size": 0.09, "stretch": 2.0, "life": 0.5, "gravity": 12.0, "grow": 0.5})
			c.f.body.squash(0.16)
			c.sound("swipe", 0.0, 0.7))


# --- Spell cards -----------------------------------------------------------------------------------------------------

## All seven crystals sweep out of one backhand, from her left to her right.
func _starbow() -> Move:
	var wound := {"hips": [0, 16, 0], "spine": [4, 14], "chest": [10, 34], "head": [-4, -56, 8], "arm_r": [92, -48], "fore_r": 84, "hand_r": [24, 0, 0], "fist_r": 0.7, "arm_l": [36, 40], "fore_l": 70, "hips_at": [0, 0.3, -0.08], "leg_l": [34, 6, 0], "shin_l": 78, "leg_r": [4, 4, 0], "shin_r": 40, "foot_l": 34, "foot_r": 34}
	var flung := {"hips": [0, -16, 0], "spine": [-4, -14], "chest": [-8, -30], "head": [2, 50, -8], "arm_r": [94, 56], "fore_r": 4, "hand_r": [-26, 0, 0], "fist_r": 0.0, "arm_l": [-28, 46], "fore_l": 26, "hips_at": [0, 0.44, 0.06], "leg_l": [-12, 6, 0], "shin_l": 44, "leg_r": [18, 6, 0], "shin_r": 58, "foot_l": 36, "foot_r": 36}
	var m := Arts.shots("Starbow Break", "Forbidden Barrage: seven crystals, one of every colour.", "STARBOW", 5.0, {}, 0)
	m.anim = Clip.make(0.5, [[0.0, {}], [0.1, wound], [0.17, flung, "in"], [0.32, flung], [0.5, {}]])
	return m.at(0.17, func(c: Cast) -> void:
		var from := c.f.muzzle()
		var way := (c.arena.aim_point(c.f, 28.0, 30.0) - from).normalized()
		c.sound("starbow")
		for i in 7:
			c.shoot({"made": Props.gem.bind(RAINBOW[i], 1.3), "color": RAINBOW[i], "from": from, "dir": way.rotated(Vector3.UP, deg_to_rad((i - 3) * 9.0)), "dmg": 3.6, "knock": 4.0, "speed": 30.0, "life": 0.95, "sound": "sfx/flandre/shard"}))


## Folds up, comes apart into bats, and is put together again where they went.
func _bat_swarm() -> Move:
	const FAR := 8.0
	const BITE := 0.6 ## How near counts.
	var folded := {"spine": 24, "chest": 22, "head": 16, "arm_l": [70, -30], "arm_r": [70, -30], "fore_l": 124, "fore_r": 124, "fist_l": 0.6, "fist_r": 0.6, "hips_at": [0, 0.36, 0], "leg_l": [70, 0, 0], "leg_r": [64, 0, 0], "shin_l": 116, "shin_r": 116, "foot_l": 34, "foot_r": 34}
	var open := {"spine": -10, "chest": -12, "head": [-4, 0, -14], "arm_l": [-34, 52], "arm_r": [-34, 52], "fore_l": 14, "fore_r": 14, "fist_l": 0.05, "fist_r": 0.05, "hips_at": [0, 0.44, 0], "leg_l": [22, 6, 0], "leg_r": [-10, 6, 0], "shin_l": 64, "shin_r": 40, "foot_l": 36, "foot_r": 36}
	return Move.new("Bat Swarm", "Bursts into bats, which bite everybody they fly through, and is a vampire again somewhere else.").time(0.35, 0.28) \
		.with({"cooldown": 5.5, "reach": FAR, "reach_min": 1.0, "icon": "BATS", "walk": 0.8, "anim": Clip.make(0.35, [[0.0, {}], [0.05, folded], [0.14, folded, "line"], [0.2, open], [0.27, open], [0.35, {}]], {"aims": false})}) \
		.at(0.05, func(c: Cast) -> void:
			var from := c.f.center()
			var way := c.f.intent.move.normalized() if c.f.pad and c.f.intent.move.length() > 0.3 else c.flat()
			var wall := c.arena.ray(from, from + way * (FAR + 0.8))
			var go := FAR if wall.is_empty() else maxf(from.distance_to(wall.position) - 0.9, 0.0)
			Bats.fly(c, from, from + way * go, 0.09)
			for v in c.arena.targets(c.f): # Everybody on the way. The burst at the end leaves them alone, so nobody is pushed by both.
				var tall := Vector3.UP * v.def.height * 0.38 * v.size()
				var near := Geometry3D.get_closest_points_between_segments(from, from + way * go, v.center() - tall, v.center() + tall)
				if near[0].distance_to(near[1]) <= BITE + v.radius():
					c.hit(v, {"dmg": 9.0, "knock": 0.0, "lift": 0.0, "stun": 0.15, "melee": false, "sound": "sfx/flandre/claw"})
					c.fx().burst(v.center(), {"count": 8, "speed": 5.0, "color": Color(CLAW, 0.9), "size": 0.1, "stretch": 2.0, "life": 0.4, "gravity": 8.0})
			c.fx().smoke(from, 0.7, Color(0.16, 0.02, 0.06, 0.5), 8, 0.5)
			c.f.body.visible = false
			if c.mine():
				c.f.global_position += way * go
				c.f.stand_up()
				c.f.reset_physics_interpolation()
			c.sound("bats")) \
		.at(0.14, func(c: Cast) -> void:
			c.f.body.visible = true
			c.f.body.squash(0.2)
			c.fx().ring(c.f.center(), 1.8, CLAW, 0.25)
			c.blast({"radius": 2.0, "knock": 8.0, "dmg": 6.0})) \
		.after(func(c: Cast) -> void: c.f.body.visible = true)


## Three more of her step out of her, and each throws crystals with a hand of her own until her time is up.
func _four_of_a_kind() -> Move:
	const LIFE := 3.5
	const EVERY := 0.36
	const PLACES: Array[Vector3] = [Vector3(-2.0, 0.1, 0.3), Vector3(2.0, 0.1, 0.3), Vector3(0.0, 0.1, 1.9)]
	var shut := {"spine": 14, "chest": 16, "head": [18, 0, 0], "arm_l": [58, -36], "arm_r": [58, -36], "fore_l": 112, "fore_r": 112, "fist_l": 0.4, "fist_r": 0.4, "hips_at": [0, 0.26, 0], "leg_l": [40, 0, 0], "leg_r": [36, 0, 0], "shin_l": 84, "shin_r": 84, "foot_l": 34, "foot_r": 34}
	var split := {"spine": -8, "chest": -14, "head": [-10, 0, 14], "arm_l": [14, 104], "arm_r": [14, 104], "fore_l": 10, "fore_r": 10, "hand_l": -20, "hand_r": -20, "fist_l": 0.0, "fist_r": 0.0, "hips_at": [0, 0.5, 0], "leg_l": [6, 16, 0], "leg_r": [30, 10, 0], "shin_l": 30, "shin_r": 80, "foot_l": 36, "foot_r": 36}
	# Shorter than the time between two shots, or every throw would be cut off by the next.
	var throw := Clip.make(0.33, [[0.0, {"chest": [-4, -24], "arm_r": [120, 46], "fore_r": 88, "fist_r": 0.6, "head": [0, 18]}], [0.07, {"chest": [10, 24], "arm_r": [86, 8], "fore_r": 6, "fist_r": 0.05, "arm_l": [-14, 40], "head": [-4, -18]}], [0.18, {"chest": [8, 20], "arm_r": [78, 8], "fore_r": 12, "fist_r": 0.1, "arm_l": [-10, 38], "head": [-4, -14]}], [0.33, {}]])
	var throws: Array[Clip] = [throw.mirrored(), throw, throw]
	return Move.new("Four of a Kind", "Taboo: for three and a half seconds there are four of her. The other three look just like her, and each goes after somebody.").time(0.7, 0.56) \
		.with({"cooldown": 13.0, "reach": 14.0, "icon": "x4", "walk": 0.4, "anim": Clip.make(0.7, [[0.0, {}], [0.13, shut], [0.2, split, "in"], [0.5, split], [0.7, {}]], {"aims": false})}) \
		.at(0.2, func(c: Cast) -> void:
			c.sound("four_of_a_kind")
			var look := Node3D.new()
			c.thing({"at": c.f.global_position, "look": look, "life": LIFE, "tick": func(t: Thing, dt: float) -> void:
				if not is_instance_valid(c.f) or not c.f.alive():
					t.finish()
					return
				t.mem.wait = t.mem.get("wait", 0.3) - dt
				var fire: bool = t.mem.wait <= 0.0
				if fire:
					t.mem.wait = EVERY
				for i in look.get_child_count():
					var b := look.get_child(i) as Double
					b.step(dt)
					if not fire or (b.target == null and c.arena.aimed_at(c.f) == null):
						continue # Nobody to throw at.
					b.play(throws[i % 3])
					var from := b.hands()
					var way := c.arena.aim_point(c.f, 35.0, 27.0) - from
					if b.target: # Where they will be by the time it gets there.
						way = b.target.center() + b.target.velocity * (from.distance_to(b.target.center()) / 27.0) * 0.6 - from
					var paint := RAINBOW[(i + int(t.age / EVERY)) % RAINBOW.size()]
					c.shoot({"dmg": 0.8, "knock": 1.5, "stun": 0.08, "flurry": true, "speed": 27.0, "life": 1.3, "spread": 2.0, "sound": "sfx/flandre/shard",
						"from": from, "source": b.middle(), "dir": way, "color": paint, "made": Props.gem.bind(paint, 1.2)})
					Sfx.at("sfx/flandre/danmaku", from, -13.0),
				"end": func(_t: Thing) -> void:
					for b: Node3D in look.get_children():
						c.arena.fx.smoke(b.global_position + Vector3.UP, 0.8, Color(CLAW, 0.4), 8, 0.6)
						c.arena.fx.burst(b.global_position + Vector3.UP, {"count": 8, "speed": 5.0, "color": RAINBOW[b.get_index() * 2], "size": 0.09, "stretch": 2.0, "life": 0.5, "gravity": 9.0})})
			for i in 3:
				var b := Double.new()
				look.add_child(b)
				b.start(c.f, i, PLACES[i])
			for paint in RAINBOW:
				c.fx().burst(c.f.center(), {"count": 5, "speed": 8.0, "color": paint, "size": 0.1, "stretch": 2.0, "life": 0.5, "gravity": 6.0}))


## The eye of whatever she looks at lies in her palm; then the hand shuts.
func _kyuu() -> Move:
	const WAIT := 0.85
	var palm := {"spine": 2, "chest": [6, 14], "head": [12, -10, 12], "arm_r": [40, 16], "fore_r": [62, 0, 0], "hand_r": [-24, 0, 0], "fist_r": 0.12, "arm_l": [-18, 42], "fore_l": 24, "fist_l": 0.1}
	var gaze := palm.duplicate()
	gaze.merge({"chest": [2, 18], "head": [-2, -16, -14], "arm_r": [58, 10], "fore_r": [46, 0, 0], "fist_r": 0.3}, true)
	var crush := gaze.duplicate()
	crush.merge({"spine": 8, "chest": [16, 8], "head": [-10, -8, -6], "arm_r": [62, 18], "fore_r": [96, 0, 0], "hand_r": [20, 0, 0], "fist_r": 1.0, "arm_l": [-32, 52], "fist_l": 0.8}, true)
	var m := Arts.doom("Kyuu, Boom", "Finds the eye of whatever she aims at, and closes her fist.", "EYE", 8.0, 18.0, WAIT, {"dmg": 13.0, "word": "KYUU!", "sound": ""}, Props.eye.bind(color), "sfx/flandre/destroyed")
	m.anim = Clip.make(WAIT + 0.2, [[0.0, {}], [0.14, palm], [0.4, palm, "line"], [WAIT - 0.1, gaze], [WAIT, crush, "in"], [WAIT + 0.1, crush], [WAIT + 0.2, {}]])
	return m.at(0.11, func(c: Cast) -> void:
		if c.data.has("eye"):
			(c.f.get_meta("eye") as Node3D).visible = true
			c.sound("eye", -4.0)) \
		.at(WAIT - 0.03, func(c: Cast) -> void:
			var eye: Node3D = c.f.get_meta("eye")
			if eye.visible:
				eye.visible = false
				c.fx().burst(eye.global_position, {"count": 10, "speed": 3.5, "color": Color(CLAW, 0.8), "size": 0.08, "life": 0.4, "gravity": 9.0})
				c.sound("squeeze", -2.0)) \
		.after(func(c: Cast) -> void: (c.f.get_meta("eye") as Node3D).visible = false)


# --- The ultimate ----------------------------------------------------------------------------------------------------

## It catches fire and the fire grows while she coils up behind it; then one sweep from her right to her left.
func _laevateinn() -> Move:
	var fist := {"fist_l": 0.95, "fist_r": 0.95}
	var show := {"spine": -6, "chest": [-8, 10], "head": [-12, 0], "arm_r": [165, 16], "fore_r": 8, "arm_l": [20, 60], "fore_l": 30, "hips_at": [0, 0.42, 0], "leg_l": [12, 4, 0], "leg_r": [24, 4, 0], "shin_l": 24, "shin_r": 60, "foot_l": 34, "foot_r": 34}
	var coil := {"hips": [4, -34, 0], "spine": [4, -34], "chest": [2, -44], "head": [-4, 78], "arm_r": [70, 88], "fore_r": 12, "arm_l": [84, -34], "fore_l": 66, "hips_at": [0, 0.7, -0.15], "leg_l": [46, 6, 0], "leg_r": [-12, 8, 0], "shin_l": 80, "shin_r": 52, "foot_l": 34, "foot_r": 34}
	var tense := coil.duplicate()
	tense.merge({"spine": [6, -42], "chest": [4, -52], "head": [-6, 92], "arm_r": [66, 100], "hips_at": [0, 0.78, -0.24]}, true)
	var through := {"hips": [8, 22, 0], "spine": [14, 22], "chest": [12, 30], "head": [-14, -52], "arm_r": [84, -46], "fore_r": 10, "arm_l": [-30, 60], "fore_l": 30, "hips_at": [0, 0.3, 0.3], "leg_l": [-14, 8, 0], "leg_r": [44, 8, 0], "shin_l": 56, "shin_r": 60, "foot_l": 34, "foot_r": 34}
	var rest := through.duplicate()
	rest.merge({"chest": [16, 36], "arm_r": [72, -52], "hips_at": [0, 0.24, 0.34]}, true)
	var mid := tense.duplicate()
	mid.merge({"hips": [8, 0, 0], "spine": [10, -8], "chest": [8, -6], "head": [-14, 14], "arm_r": [82, 24], "fore_r": 6, "hips_at": [0, 0.46, 0.1]}, true)
	for p: Dictionary in [show, coil, tense, mid, through, rest]:
		p.merge(fist)
	var over := SWING + SWEEP
	var clip := Clip.make(END, [[0.0, {}], [0.24, show], [0.4, show, "line"], [0.7, coil], [SWING, tense, "line"], [SWING + SWEEP * 0.5, mid, "in"], [over, through, "line"], [over + 0.45, rest], [END, {}]], {"aims": false})
	var m := Move.new("Laevateinn", "It takes a moment to catch fire. Then one giant sweep burns everything in front of her, and the embers it leaves behind drift on.") \
		.time(END, END - 0.3).with({"reach": 10.0, "icon": "BLAZE", "walk": 0.3, "hover": true, "anim": clip})
	m.during(0.0, END, func(c: Cast, _dt: float) -> void:
		var hot := smoothstep(0.12, 0.8, c.t) * (1.0 - smoothstep(over + 0.05, over + 0.4, c.t))
		var grown := smoothstep(0.62, SWING, c.t) # From a burning sword to something much too big for her.
		var sword: Node3D = c.f.get_meta("laevateinn")
		sword.light(hot, 0.3 + (3.2 + (FAR - 4.8) * grown) * hot, 1.0 + 1.1 * grown)
		sword.scale = Vector3.ONE * clampf(minf(c.t / 0.14, (END - c.t) / 0.16), 0.01, 1.0) # Grows into her hand, and out of it again.
		if c.t > 0.25 and c.t < over + 0.2 and Engine.get_physics_frames() % 3 == 0: # Sparks and tongues all along it.
			var at := sword.global_transform * Vector3(0, 0, 1.0 + c.rng.randf() * (3.4 + (FAR - 5.0) * grown) * hot)
			c.fx().burst(at, {"count": 4, "box": 0.25 + 0.3 * grown, "speed": 2.4, "color": Color(1.8, 0.5, 0.08, 0.6), "size": 0.2 + 0.15 * grown, "life": 0.45, "gravity": -5.0, "grow": 0.3}))
	m.at(0.3, func(c: Cast) -> void:
		c.sound("ignite")
		c.fx().light(c.f.top(), EMBER, 8.0, 9.0, 0.9)
		c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 2.6, EMBER, 0.5))
	m.at(0.66, func(c: Cast) -> void: c.fx().light(c.f.center() - c.flat(), EMBER, 10.0, 14.0, 0.5))
	m.at(SWING, func(c: Cast) -> void:
		c.data.ahead = c.flat() # The sweep goes round this, however she turns meanwhile.
		c.data.was = -SIDE
		c.data.rest = (c.f.get_meta("laevateinn") as Node3D).transform
		c.sound("fire_swing", 1.0, 0.85))
	m.during(SWING, over, func(c: Cast, _dt: float) -> void: _sweep(c))
	for i in ROWS: # Fire goes up behind the blade, and a row of embers stays where it was.
		var deg := lerpf(-SIDE, SIDE, (i + 0.5) / ROWS)
		m.at(SWING + SWEEP * (i + 0.5) / ROWS, func(c: Cast) -> void:
			var way: Vector3 = (c.data.ahead as Vector3).rotated(Vector3.UP, deg_to_rad(deg))
			Embers.leave(c, i, way, way + Vector3.UP.cross(way) * 0.5, 2.4, FAR)
			for far: float in [3.5, 6.5, 9.5]:
				c.fx().burst(c.f.center() + way * far, {"count": 7, "box": 0.9, "dir": way + Vector3.UP * 0.5, "spread": 32.0, "speed": 6.0, "color": Color(1.5, 0.42, 0.05, 0.75), "add": false, "size": 0.7, "life": 0.45, "gravity": -5.0, "drag": 4.0, "grow": 0.3})
			if i % 3 == 0 and i > 0: # The glow of the stretch it has just come through.
				c.fx().slash(c.f, Color("ff3c12"), FAR, deg - 62.0, deg, 0.0, 0.4)
				c.fx().slash(c.f, Color("ff8a2a"), FAR * 0.8, deg - 56.0, deg, 0.0, 0.3)
			if i % 3 == 1:
				c.sound("danmaku", -8.0, 0.8 + 0.03 * i))
	m.at(SWING + SWEEP * 0.5, func(c: Cast) -> void:
		if c.mine():
			c.arena.whack(c.f, c.f.global_position + (c.data.ahead as Vector3) * 5.0 + Vector3.UP, 7.0, {"dmg": 60.0, "knock": 28.0})
		c.fx().light(c.f.center() + (c.data.ahead as Vector3) * 5.0, EMBER, 14.0, 18.0, 0.6)
		c.f.body.squash(-0.2)
		c.sound("blaze", 2.0))
	m.at(over, func(c: Cast) -> void: (c.f.get_meta("laevateinn") as Node3D).transform = c.data.rest)
	m.after(func(c: Cast) -> void:
		c.f.get_meta("laevateinn").light(0.0, 1.0)
		c.f.get_meta("laevateinn").scale = Vector3.ONE)
	return m


## The blade on its way round. It hits whoever it passes, so the far side has a moment longer.
static func _sweep(c: Cast) -> void:
	var now := lerpf(-SIDE, SIDE, clampf((c.t - SWING) / SWEEP, 0.0, 1.0))
	var was: float = c.data.was
	c.data.was = now
	var ahead: Vector3 = c.data.ahead
	var sword: Node3D = c.f.get_meta("laevateinn")
	var size := sword.scale
	sword.global_basis = Basis.looking_at(-ahead.rotated(Vector3.UP, deg_to_rad(now)), Vector3.UP) # +Z along the blade.
	sword.scale = size
	if not c.mine():
		return
	for v in c.arena.targets(c.f):
		var d := v.global_position - c.f.global_position
		var flat_d := Vector3(d.x, 0.0, d.z)
		var far := flat_d.length()
		if absf(d.y) > 3.4 or far - v.radius() > FAR or c.arena.wall_between(c.f.center(), v.center()):
			continue
		var at := rad_to_deg(ahead.signed_angle_to(flat_d, Vector3.UP))
		var wide := rad_to_deg(atan2(v.radius() + 0.4, maxf(far, 0.5))) # Their shoulders and the width of the fire.
		if far < 1.2 or (at > was - wide and at < now + wide):
			c.hit(v, {"dmg": 60.0, "knock": 28.0, "lift": 0.45, "fire": true, "buff": ["burn", 2.5, {"color": EMBER}], "word": "BURN!", "sound": "sfx/flandre/scorch"})


# --- As a computer player --------------------------------------------------------------------------------------------

## In and out as bats. With little health left she lets the barrage and her sisters do it.
func habits(f: Fighter, b: Bot) -> void:
	var hurt := Bot.life(f) < 0.3
	if hurt:
		b.keep = Vector2(7.0, 12.0)
	b.want = {1: 1.5 if b.far > 5.0 else 0.2, 2: 0.0 if hurt else 1.2, 4: 2.0 if b.sight else 0.0, 5: 2.0 if b.busy(b.goal) or hurt else 0.7}
	b.from[2] = Vector2(2.0, 8.0) # Right through them.
	if f.ult >= 100.0: # Nothing comes before it: up to somebody, and out with it.
		b.keep = Vector2(0.0, 7.0)
		b.want[3] = 8.0
		b.from[3] = Vector2(0.0, 10.5)
