extends "res://src/roster/parts/guest.gd"
## The chain-smoking cat girl from the manga: claws, smoke, and never without a cigarette (it is part of the model).

const Hands := preload("res://src/roster/parts/smoke_hands.gd")
const ASH := Color(0.72, 0.7, 0.68, 0.5)


func setup() -> void:
	guest("YANI NEKO", "Outside, on her ninth smoke break.", "Trickster", Weight.LIGHT, Color("c9b3a0"), 1.6, 0.38)
	attack = [_swat(), _swats(), _fit()]
	special = _second_hand_smoke()
	trick = Arts.hear(Arts.leap("Pounce", "A cat's jump: a long way, claws first.", "POUNCE", 6.0, 11.0, 15.0, 2.8, {"dmg": 10.0, "knock": 14.0}), "meow")
	power = _flicked_butts()
	gadget = Arts.hear(Arts.boost("Nicotine Rush", "One more, quickly: faster and meaner for four seconds.", "RUSH", 11.0, 4.0, {"speed": 1.4, "damage": 1.2, "haste": 1.4}), "smoke")
	ult = Arts.shout(Arts.tune(Arts.hear(Arts.ult(Arts.field("The Whole Carton", "Lights all of them at once. Nobody can breathe but her.", "CARTON", 0.0, {"radius": 7.0, "life": 5.5, "every": 0.5, "follow": true, "color": Color("8f8780"), "alpha": 0.4, "sound": "smoke", "pulse": func(th: Thing) -> void:
		th.cast.arena.fx.smoke(th.global_position + Vector3.UP, 5.5, Color(0.7, 0.68, 0.66, 0.4), 22, 1.4)
		if int(th.mem.n) % 3 == 1:
			Sfx.at("sfx/yani/cough", th.global_position, -3.0)}, {"dmg": 3.3, "knock": 2.0, "buff": ["choke", 0.7, {"speed": 0.55}]})), "angry_meow"), "ult_yani", 5.6), "SMOKE BREAK", 0.0, 1.4) \
		.at(0.2, func(c: Cast) -> void: c.f.buff("rush", 5.5, {"speed": 1.3, "damage": 1.2}))


const TEMPER := "One lazy paw. Two if they are still there. Then she loses it."


## Doesn't even look.
func _swat() -> Move:
	return blow("Cat Scratch", TEMPER, "PAW", 0.46, 0.31, 2.3, Clip.make(0.46, [[0.0, {}], [0.1, {"chest": [-4, 18], "spine": [-4, 6], "head": [-4, 40, -10], "arm_l": [104, 40], "fore_l": 100, "hand_l": 40, "fist_l": 0.5}],
		[0.155, {"chest": [4, -18], "spine": [2, -6], "head": [-4, 54, -12], "arm_l": [80, -14], "fore_l": 14, "hand_l": 20, "fist_l": 0.4}, "in"], [0.3, {"chest": [4, -18], "spine": [2, -6], "head": [-4, 54, -12], "arm_l": [66, -14], "fore_l": 20, "hand_l": 30, "fist_l": 0.4}], [0.46, {}]])) \
		.at(0.13, func(c: Cast) -> void:
			c.melee({"dmg": 4.2, "knock": 2.0, "lift": 0.2, "reach": 2.4, "sound": "sfx/yani/bap"})
			_marks(c, -1.0, 30.0)
			c.sound("whoosh", -8.0, 1.3))


## Bap bap, straight from the shoulder, ears back.
func _swats() -> Move:
	var right := {"chest": [8, 20], "spine": [6, 6], "head": [-14, -20], "arm_r": [92, -10], "fore_r": 10, "hand_r": 30, "fist_r": 0.4, "arm_l": [70, 20], "fore_l": 124, "hand_l": 50, "fist_l": 0.5}
	var left := {"chest": [8, -20], "spine": [6, -6], "head": [-14, 20], "arm_l": [92, -10], "fore_l": 10, "hand_l": 30, "fist_l": 0.4, "arm_r": [70, 20], "fore_r": 124, "hand_r": 50, "fist_r": 0.5}
	return blow("Cat Scratch", TEMPER, "PAWS", 0.46, 0.33, 2.3, Clip.make(0.46, [[0.0, {}], [0.05, left], [0.095, right, "in"], [0.15, right], [0.205, left, "in"], [0.32, left], [0.46, {}]])) \
		.every(0.09, 0.11, 2, func(c: Cast, i: int) -> void:
			c.melee({"dmg": 2.6, "knock": 1.5, "lift": 0.2, "reach": 2.4, "key": "b%d" % i, "sound": "sfx/yani/bap"})
			_marks(c, -1.0 if i else 1.0, 50.0)
			c.sound("whoosh", -8.0, 1.45))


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
	return blow("Both Paws", TEMPER, "HISS", 0.96, 0.76, 2.4, Clip.make(0.96, keys)) \
		.at(0.03, func(c: Cast) -> void: c.sound("hiss", -3.0)) \
		.every(0.26, 0.07, 7, func(c: Cast, i: int) -> void:
			var last := i == 6
			c.melee({"dmg": 2.6 if last else 1.6, "knock": 11.0 if last else 1.0, "lift": 0.3, "reach": 2.6, "arc": 120.0, "key": "f%d" % i, "flurry": not last, "sound": "sfx/yani/bap"})
			_marks(c, -1.0 if i % 2 else 1.0, 20.0 + 15.0 * (i % 4))
			c.sound("whoosh", -10.0, 1.4 + 0.06 * i))


## Three thin scratches in the air.
func _marks(c: Cast, way: float, tilt: float) -> void:
	for k in 3:
		c.fx().slash(c.f, color, 2.3 - 0.18 * k, (-46.0 + 6.0 * k) * way, (42.0 + 6.0 * k) * way, tilt * way, 0.14 + 0.02 * k, 0.7 - 0.05 * k)


func dress(f: Fighter, body: Body) -> void:
	f.set_meta("hands", Hands.give(f, body, special.anim, power.anim, Props.cigarette.bind(0.42)))


## Takes the cigarette out of her mouth, leans back with a chest full of it, blows, and puts it back in.
func _second_hand_smoke() -> Move:
	var full := {"spine": [-6, -4], "chest": [-14, -10], "head": [-10, 8], "arm_l": [6, 18], "fore_l": 40, "fist_r": 0.75, "two_r": 0.85}
	var blow := {"spine": [12, 4], "chest": [14, 8], "head": [-18, -10], "arm_l": [-18, 24], "fore_l": 46, "fist_r": 0.75, "two_r": 0.85}
	var hold := {"chest": [2, 0], "head": [-4, 0], "fist_r": 0.75, "two_r": 0.85}
	var clip := Clip.make(1.2, [[0.0, {}], [0.12, hold], [0.2, hold, "line"], [0.32, full], [0.4, blow, "in"], [0.88, blow, "line"], [1.04, hold, "line"], [1.09, hold, "line"], [1.2, {}]])
	return Move.new("Second-Hand Smoke", "Takes the cigarette out, blows a cloud right in somebody's face, and puts it back in.") \
		.time(1.2, 0.98).with({"cooldown": 5.0, "reach": 6.0, "icon": "SMOKE", "walk": 0.5, "anim": clip}) \
		.at(0.36, func(c: Cast) -> void: c.sound("smoke")) \
		.every(0.38, 0.1, 6, func(c: Cast, i: int) -> void:
			var last := i == 5
			var h := {"dmg": 1.8, "reach": 6.0, "arc": 55.0, "stun": 0.2, "melee": false, "key": "c%d" % i, "flurry": not last, "knock": 11.0 if last else 0.8, "buff": ["cough", 1.4, {"speed": 0.65}]}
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
			c.shoot({"from": from, "made": _butt, "trail": false, "color": Color("ff7a2e"), "dmg": 4.2, "knock": 4.0, "speed": 32.0, "up": 1.5, "gravity": 8.0, "life": 1.0, "spin": 900.0,
				"buff": ["burn", 0.8, {"color": Color("ff6a2a")}], "on_tick": func(s: Shot, _dt: float) -> void: s._look.scale = Vector3.ONE * clampf(0.25 + (1.0 - s.life) * 7.0, 0.25, 1.0)}) # Hand-sized at first.
			c.fx().burst(from, {"count": 6, "dir": c.aim(), "spread": 30.0, "speed": 4.0, "color": Color("ff7a2e"), "size": 0.035, "life": 0.35})
			c.sound("whoosh", -4.0, 1.3))
