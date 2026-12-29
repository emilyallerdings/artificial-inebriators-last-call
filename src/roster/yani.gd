extends "res://src/roster/parts/guest.gd"
## The chain-smoking cat girl from the manga: claws, smoke, and never without a cigarette (it is part of the model).

const Hands := preload("res://src/roster/parts/smoke_hands.gd")
const ASH := Color(0.72, 0.7, 0.68, 0.5)


func setup() -> void:
	guest("YANI NEKO", "Outside, on her ninth smoke break.", "Trickster", Weight.LIGHT, Color("c9b3a0"), 1.6, 0.38)
	tough = 130.0
	speed = 10.2 # Light ones have 9.2.
	# Slouches, one paw hung in front of her, the other forgotten at her side. Runs low, like something that is after a bird.
	stance = {"spine": Vector3(13, 0, 0), "chest": Vector3(9, 5, 0), "head": Vector3(-17, -5, 5), "arm_l": Vector3(4, 13, 0), "fore_l": Vector3(26, 0, 0), "fist_l": Vector3(0.35, 0, 0),
		"arm_r": Vector3(24, 10, 0), "fore_r": Vector3(98, 0, 0), "hand_r": Vector3(46, 0, 0), "fist_r": Vector3(0.45, 0, 0),
		"leg_l": Vector3(14, 6, 8), "leg_r": Vector3(-5, 8, 14), "shin_l": Vector3(20, 0, 0), "shin_r": Vector3(18, 0, 0)}
	gait = {"kind": "flow", "stride": 2.9, "leg": 47.0, "knee": 86.0, "lift": 0.035, "lean": 21.0, "twist": 8.0, "sway": 7.0, "arm": 30.0, "elbow": 88.0, "spread": 9.0, "head": -5.0}
	sounds = {"punch": "sfx/yani/bap", "punch_heavy": "sfx/yani/rake", "launch": "", "slam": "", "dash": "sfx/yani/leap", "whoosh": "", "jump": "sfx/yani/swipe", "land": "sfx/yani/land", "ult_start": "sfx/yani/carton"}
	attack = [_swat(), _swats(), _fit()]
	special = _second_hand_smoke()
	trick = _pounce()
	power = _flicked_butts()
	gadget = _nicotine_rush()
	ult = _whole_carton()
	for m: Move in attack + [special, power]: # Whoever these kill falls down on the spot.
		m.drops = true


## All four feet off the floor, stretched out long; comes down claws first and lands on her paws.
func _pounce() -> Move:
	var gather := {"hips": [34, 0], "hips_at": [0, -0.3, -0.06], "spine": [18, 0], "chest": [10, 0], "head": [-54, 0], "arm_l": [72, 10], "arm_r": [72, 10], "fore_l": 40, "fore_r": 40, "hand_l": -20, "hand_r": -20, "fist_l": 0.2, "fist_r": 0.2,
		"leg_l": [100, 14, 8], "leg_r": [92, 14, 8], "shin_l": 112, "shin_r": 108, "foot_l": -8, "foot_r": -4}
	var long := {"hips": [66, 0], "hips_at": [0, 0, 0], "spine": [-6, 0], "chest": [-8, 0], "head": [-44, 0], "arm_l": [160, 8], "arm_r": [160, 8], "fore_l": 12, "fore_r": 12, "hand_l": -10, "hand_r": -10, "fist_l": 0.2, "fist_r": 0.2,
		"leg_l": [-14, 5], "leg_r": [4, 5], "shin_l": 18, "shin_r": 46, "foot_l": 40, "foot_r": 40}
	var claws := {"hips": [38, 0], "hips_at": [0, 0, 0], "spine": [16, 0], "chest": [12, 0], "head": [-46, 0], "arm_l": [104, 16], "arm_r": [104, 16], "fore_l": 26, "fore_r": 26, "hand_l": 34, "hand_r": 34, "fist_l": 0.3, "fist_r": 0.3,
		"leg_l": [78, 10], "leg_r": [62, 10], "shin_l": 84, "shin_r": 88, "foot_l": 10, "foot_r": 10}
	var up := Clip.make(1.7, [[0.0, {}], [0.07, gather], [0.17, long], [0.46, long], [0.64, claws, "in"], [1.7, claws]], {"aims": false})
	var paws := gather.merged({"hips": [44, 0], "hips_at": [0, -0.4, 0], "arm_l": [44, 12], "arm_r": [44, 12], "fore_l": 14, "fore_r": 14, "hand_l": -40, "hand_r": -40}, true)
	var down := Clip.make(0.6, [[0.0, claws], [0.07, paws], [0.26, paws, "line"], [0.6, {}, "line"]], {"aims": false})
	var m := Arts.leap("Pounce", "A cat's jump: a long way, claws first.", "POUNCE", 6.0, 11.0, 15.0, 2.8, {"dmg": 10.0, "knock": 14.0})
	m.anim = up
	return m.at(0.0, func(c: Cast) -> void: c.sound("pounce")) \
		.during(0.35, 1.7, func(c: Cast, _dt: float) -> void: # The leap above has just found the floor.
			if c.data.has("down") and not c.data.has("crouched"):
				c.data.crouched = true
				c.f.body.play(down)
				_marks(c, 1.0, 50.0))


## Both paws round the lighter, one deep drag, and her eyes go wide.
func _nicotine_rush() -> Move:
	var hunch := {"spine": [22, 0], "chest": [18, 0], "head": [2, 0], "fist_l": 0.35, "fist_r": 0.6}
	var wide := {"spine": [-8, 0], "chest": [-14, 0], "head": [-16, 0], "arm_l": [-26, 34], "arm_r": [-26, 34], "fore_l": 44, "fore_r": 44, "hand_l": -20, "hand_r": -20, "fist_l": 0.1, "fist_r": 0.1}
	return Move.new("Nicotine Rush", "One more, quickly: faster and meaner for four seconds.") \
		.time(0.45, 0.36).with({"cooldown": 11.0, "reach": 9.0, "icon": "RUSH", "walk": 0.8, "anim": Clip.make(0.8, [[0.0, {}], [0.09, hunch], [0.27, hunch, "line"], [0.36, wide, "in"], [0.56, wide, "line"], [0.8, {}]], {"aims": false})}) \
		.at(0.05, func(c: Cast) -> void: c.sound("lighter")) \
		.at(0.1, func(c: Cast) -> void:
			c.sound("drag", -1.0)
			c.fx().burst(_lips(c), {"count": 9, "dir": Vector3.UP, "spread": 25.0, "speed": 1.6, "color": Color("ff9a3a"), "size": 0.05, "life": 0.25, "gravity": -2.0})) \
		.at(0.15, func(c: Cast) -> void: c.f.buff("Nicotine Rush", 4.0, {"speed": 1.4, "damage": 1.2, "haste": 1.4, "color": color})) \
		.at(0.35, func(c: Cast) -> void: # Out of her nose, both ways, and down past her knees.
			var side := c.flat().cross(Vector3.UP)
			for way: float in [-1.0, 1.0]:
				c.fx().burst(_lips(c), {"count": 12, "dir": (c.flat() + side * way * 0.9 + Vector3.DOWN * 0.7).normalized(), "spread": 9.0, "speed": 5.0, "color": Color(ASH, 0.6), "add": false, "size": 0.22, "life": 0.6, "gravity": -0.6, "drag": 4.0, "grow": 3.0})
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 2.2, color, 0.4))


func _lips(c: Cast) -> Vector3:
	return c.f.get_meta("hands").lips()


## A fan of lit ones in each paw, crossed over her chest, then everything out.
func _whole_carton() -> Move:
	var shut := {"spine": [16, 0], "chest": [18, 0], "head": [8, 0], "arm_l": [70, -24], "arm_r": [70, -24], "fore_l": 104, "fore_r": 104, "fist_l": 0.9, "fist_r": 0.9}
	var open := {"spine": [-10, 0], "chest": [-18, 0], "head": [-26, 0, 6], "arm_l": [58, 74], "arm_r": [58, 74], "fore_l": 38, "fore_r": 38, "fist_l": 0.9, "fist_r": 0.9}
	var m := Arts.ult(Arts.field("The Whole Carton", "Lights all of them at once. Nobody can breathe but her.", "CARTON", 0.0, {"radius": 7.0, "life": 5.5, "every": 0.5, "follow": true, "color": Color("8f8780"), "alpha": 0.4, "sound": "smoke", "pulse": func(th: Thing) -> void:
		th.cast.arena.fx.smoke(th.global_position + Vector3.UP, 5.5, Color(0.7, 0.68, 0.66, 0.24), 18, 1.4)}, # Thin enough to see who is in it.
		{"dmg": 5.3, "knock": 2.0, "sound": "", "tag": "smoked", "buff": ["choke", 0.7, {"speed": 0.55}]}))
	m.anim = Clip.make(1.0, [[0.0, {}], [0.09, shut], [0.17, shut, "line"], [0.25, open, "in"], [0.72, open, "line"], [1.0, {}]], {"aims": false})
	return Arts.shout(Arts.tune(m, "ult_yani", 5.6), "SMOKE BREAK", 0.0, 1.4) \
		.at(0.2, func(c: Cast) -> void: c.f.buff("rush", 5.5, {"speed": 1.3, "damage": 1.2}))


## Whoever breathes her smoke coughs, but not over their own coughing.
func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	if tag != "smoked":
		return
	var coughs: Dictionary = f.mem.get_or_add("coughs", {})
	if f.arena.clock - float(coughs.get(victim.seat, -9.0)) < 1.4 and f.arena.clock >= float(coughs.get(victim.seat, -9.0)):
		return
	coughs[victim.seat] = f.arena.clock
	Sfx.at("sfx/yani/cough", victim.top(), -2.0)


const TEMPER := "One lazy paw. Two if they are still there. Then she loses it."


## Doesn't even look.
func _swat() -> Move:
	return blow("Cat Scratch", TEMPER, "PAW", 0.46, 0.31, 3.3, Clip.make(0.46, [[0.0, {}], [0.1, {"chest": [-4, 18], "spine": [-4, 6], "head": [-4, 40, -10], "arm_l": [104, 40], "fore_l": 100, "hand_l": 40, "fist_l": 0.5}],
		[0.155, {"chest": [4, -18], "spine": [2, -6], "head": [-4, 54, -12], "arm_l": [80, -14], "fore_l": 14, "hand_l": 20, "fist_l": 0.4}, "in"], [0.3, {"chest": [4, -18], "spine": [2, -6], "head": [-4, 54, -12], "arm_l": [66, -14], "fore_l": 20, "hand_l": 30, "fist_l": 0.4}], [0.46, {}]])) \
		.at(0.13, func(c: Cast) -> void:
			c.melee({"dmg": 5.2, "knock": 2.0, "lift": 0.2, "reach": 3.4, "sound": "sfx/yani/bap"})
			_marks(c, -1.0, 30.0)) \
		.at(0.09, func(c: Cast) -> void: c.sound("swipe", -8.0))


## Bap bap, straight from the shoulder, ears back.
func _swats() -> Move:
	var right := {"chest": [8, 20], "spine": [6, 6], "head": [-14, -20], "arm_r": [92, -10], "fore_r": 10, "hand_r": 30, "fist_r": 0.4, "arm_l": [70, 20], "fore_l": 124, "hand_l": 50, "fist_l": 0.5}
	var left := {"chest": [8, -20], "spine": [6, -6], "head": [-14, 20], "arm_l": [92, -10], "fore_l": 10, "hand_l": 30, "fist_l": 0.4, "arm_r": [70, 20], "fore_r": 124, "hand_r": 50, "fist_r": 0.5}
	return blow("Cat Scratch", TEMPER, "PAWS", 0.46, 0.33, 3.3, Clip.make(0.46, [[0.0, {}], [0.05, left], [0.095, right, "in"], [0.15, right], [0.205, left, "in"], [0.32, left], [0.46, {}]])) \
		.every(0.09, 0.11, 2, func(c: Cast, i: int) -> void:
			c.melee({"dmg": 3.6, "knock": 1.5, "lift": 0.2, "reach": 3.4, "key": "b%d" % i, "sound": "sfx/yani/bap"})
			_marks(c, -1.0 if i else 1.0, 50.0)) \
		.every(0.05, 0.11, 2, func(c: Cast, _i: int) -> void: c.sound("swipe", -9.0, 1.15))


## Back up, a hiss, and both paws faster than anybody can count.
func _fit() -> Move:
	var arch := {"hips": [-6, 0], "spine": [26, 0], "chest": [20, 0], "head": [-40, 0], "arm_l": [110, 40], "arm_r": [110, 40], "fore_l": 100, "fore_r": 100, "hand_l": 50, "hand_r": 50, "fist_l": 0.2, "fist_r": 0.2}
	var keys := [[0.0, {}], [0.12, arch], [0.22, arch, "line"]]
	for i in 7:
		var s := 1.0 if i % 2 == 0 else -1.0
		var one := "r" if i % 2 == 0 else "l"
		var two := "l" if i % 2 == 0 else "r"
		keys.append([0.265 + i * 0.07, {"spine": [14, 4 * s], "chest": [12, 16 * s], "head": [-24, -10 * s, 6 * s], "arm_" + one: [98 - 14 * (i % 3), -10], "fore_" + one: 8, "hand_" + one: 20, "arm_" + two: [96, 26], "fore_" + two: 112, "hand_" + two: 50, "fist_l": 0.2, "fist_r": 0.2}, "in"])
	keys.append_array([[0.8, keys[-1][1]], [0.96, {}]])
	return blow("Both Paws", TEMPER, "HISS", 0.96, 0.76, 3.4, Clip.make(0.96, keys)) \
		.at(0.03, func(c: Cast) -> void: c.sound("hiss", -3.0)) \
		.every(0.26, 0.07, 7, func(c: Cast, i: int) -> void:
			var last := i == 6
			c.melee({"dmg": 3.6 if last else 2.6, "knock": 11.0 if last else 1.0, "lift": 0.3, "reach": 3.6, "arc": 120.0, "key": "f%d" % i, "flurry": not last, "sound": "sfx/yani/rake" if last else "sfx/yani/bap"})
			_marks(c, -1.0 if i % 2 else 1.0, 20.0 + 15.0 * (i % 4)))


## Three thin scratches in the air.
func _marks(c: Cast, way: float, tilt: float) -> void:
	for k in 3:
		c.fx().slash(c.f, color, 3.3 - 0.18 * k, (-46.0 + 6.0 * k) * way, (42.0 + 6.0 * k) * way, tilt * way, 0.14 + 0.02 * k, 0.7 - 0.05 * k)


func dress(f: Fighter, body: Body) -> void:
	f.set_meta("hands", Hands.give(f, body, {"drag": special.anim, "flick": power.anim, "light": gadget.anim, "carton": ult.anim}, Props.cigarette.bind(0.42)))


## Takes the cigarette out of her mouth, leans back with a chest full of it, blows, and puts it back in.
func _second_hand_smoke() -> Move:
	var full := {"spine": [-6, -4], "chest": [-14, -10], "head": [-10, 8], "arm_l": [6, 18], "fore_l": 40, "fist_r": 0.75, "two_r": 0.85}
	var blow := {"spine": [12, 4], "chest": [14, 8], "head": [-18, -10], "arm_l": [-18, 24], "fore_l": 46, "fist_r": 0.75, "two_r": 0.85}
	var hold := {"chest": [2, 0], "head": [-4, 0], "fist_r": 0.75, "two_r": 0.85}
	var clip := Clip.make(1.2, [[0.0, {}], [0.12, hold], [0.2, hold, "line"], [0.32, full], [0.4, blow, "in"], [0.88, blow, "line"], [1.04, hold, "line"], [1.09, hold, "line"], [1.2, {}]])
	return Move.new("Second-Hand Smoke", "Takes the cigarette out, blows a cloud right in somebody's face, and puts it back in.") \
		.time(1.2, 0.98).with({"cooldown": 5.0, "reach": 6.0, "icon": "SMOKE", "walk": 0.5, "anim": clip}) \
		.at(0.02, func(c: Cast) -> void: c.sound("drag", -4.0, 1.3)) \
		.at(0.38, func(c: Cast) -> void: c.sound("exhale")) \
		.every(0.38, 0.1, 6, func(c: Cast, i: int) -> void:
			var last := i == 5
			var h := {"dmg": 1.8, "reach": 6.0, "arc": 55.0, "stun": 0.2, "melee": false, "key": "c%d" % i, "flurry": not last, "knock": 11.0 if last else 0.8, "sound": "sfx/yani/cough" if last else "", "buff": ["cough", 1.4, {"speed": 0.65}]}
			if last:
				h.word = "*COUGH*"
			c.melee(h)
			var from: Vector3 = c.f.get_meta("hands").lips()
			c.fx().burst(from, {"count": 14, "dir": c.aim(), "spread": 16.0, "speed": 16.0, "color": Color(ASH, 0.6), "add": false, "size": 0.5, "life": 0.9, "gravity": -0.8, "drag": 5.0, "grow": 4.0})
			c.fx().smoke(from + c.aim() * (1.0 + 0.85 * i), 0.9 + 0.28 * i, Color(ASH, 0.62), 14, 2.0)) # What hangs in the air.


## With a thin trail: the usual one would hide the hand it comes from.
static func _butt() -> Node3D:
	var n := Props.cigarette(2.6)
	n.add_child(Fx.trail(Color("ff7a2e"), 0.045))
	return n


## Right, left, right: held up between the fingers and snapped away.
func _flicked_butts() -> Move:
	var keys := [[0.0, {}]]
	for k: Array in Hands.FLICKS:
		var way := 1.0 if k[1] == "R" else -1.0
		var cocked := {"spine": 4, "chest": [2, -12 * way], "head": [-4, 10 * way], "fist_l": 0.75, "fist_r": 0.75}
		var out := {"spine": 6, "chest": [6, 16 * way], "head": [-6, -14 * way], "fist_l": 0.75, "fist_r": 0.75, "two_" + str(k[1]).to_lower(): 1.0}
		keys.append_array([[k[0] - 0.05, cocked], [k[0], out, "in"], [k[0] + 0.05, out]])
	keys.append([0.8, {}])
	return Move.new("Flicked Butts", "Three lit ends, flicked one after another.") \
		.time(0.8, 0.62).with({"cooldown": 5.0, "reach": 24.0, "reach_min": 2.0, "icon": "FLICK", "walk": 0.6, "anim": Clip.make(0.8, keys)}) \
		.every(Hands.FLICKS[0][0], Hands.FLICKS[1][0] - Hands.FLICKS[0][0], Hands.FLICKS.size(), func(c: Cast, i: int) -> void:
			var from: Vector3 = c.f.get_meta("hands").from_hand(Hands.FLICKS[i][1])
			c.shoot({"from": from, "made": _butt, "trail": false, "color": Color("ff7a2e"), "dmg": 4.2, "knock": 4.0, "speed": 32.0, "up": 1.5, "gravity": 8.0, "life": 1.0, "spin": 900.0, "sound": "sfx/yani/sizzle",
				"buff": ["burn", 0.8, {"color": Color("ff6a2a")}], "on_tick": func(s: Shot, _dt: float) -> void: s._look.scale = Vector3.ONE * clampf(0.25 + (1.0 - s.life) * 7.0, 0.25, 1.0)}) # Hand-sized at first.
			c.fx().burst(from, {"count": 6, "dir": c.aim(), "spread": 30.0, "speed": 4.0, "color": Color("ff7a2e"), "size": 0.035, "life": 0.35})
			c.sound("flick"))


# --- As a computer player --------------------------------------------------------------------------------------------

## One more cigarette, then a pounce, and smoke in their faces. She flicks the rest at people who keep away.
func habits(f: Fighter, b: Bot) -> void:
	var quick := f.has_buff("Nicotine Rush")
	b.want = {5: 2.0 if b.sight and not quick else 0.0, 2: 2.0, 1: 1.6, 4: 1.5 if b.far > 7.0 else 0.0}
	b.from[5] = Vector2(3.0, 14.0)
	b.from[2] = Vector2(3.5, 9.5)
	b.want[3] = 1.0 if b.near < 5.0 else 0.0
	if f.has_buff("rush"): # The cloud goes where she goes.
		b.keep = Vector2(0.0, 2.0)
