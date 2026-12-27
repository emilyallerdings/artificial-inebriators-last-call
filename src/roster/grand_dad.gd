extends "res://src/roster/parts/guest.gd"
## 7 GRAND DAD, the bootleg cartridge: a plumber's face on a caveman, and the scream it got out of a streamer.

const Roller := preload("res://src/roster/parts/roller.gd")


func setup() -> void:
	guest("GRAND DAD", "7 GRAND DAD. FLEENTSTONES?!", "Brawler", Weight.HEAVY, Color("ff9a3c"), 1.8, 0.5)
	attack = [_bowl(0), _bowl(1), _bowl(2), _bowl(3), _bowl(4), _bowl(5), _strike()]
	special = _club()
	trick = Arts.wield(Arts.rush("Footmobile", "Runs people over in a car with no floor.", "YABBA", 6.5, 21.0, 0.6, {"dmg": 11.0, "knock": 16.0, "reach": 2.4}), "car")
	power = Arts.hear(Arts.shots("Bootleg Cartridge", "Throws the game itself. Whoever it hits starts to glitch.", "7 IN 1", 6.5, {"made": Props.file.bind("weapons/cartridge", 3.2), "color": Color("9a7bd0"), "dmg": 7.0, "knock": 4.0, "speed": 34.0, "life": 0.9, "spin": 800.0,
		"buff": ["glitch", 1.8, {"speed": 0.45, "damage": 0.75, "color": Color("c04aff")}], "word": "GLITCHED"}), "whoosh")
	gadget = Arts.shout(Arts.hear(Arts.pulse("GRAND DAD?!", "Screams the title. Nobody is ready for it.", "?!", 7.0, 5.0, {"dmg": 8.0, "knock": 16.0}), "voice/grand_dad/kill", 0.1), "GRAND DAD?!", 0.12, 1.5)
	ult = Arts.shout(Arts.tune(Arts.ult(Arts.fall("7 GRAND DAD", "Seven of his heads fall from the title screen. The last one is the big one.", "7", 0.0, {"made": Props.file.bind("fighters/grand_dad_head", 4.5), "count": 7, "step": 0.22, "spread": 3.0, "radius": 2.6, "lead": 0.8, "spin": 5.0, "noise": "sfx/grand_dad/bonk"},
		{"dmg": 3.0, "knock": 5.0, "stun": 0.3, "flurry": true}, {"flurry": false, "dmg": 24.0, "knock": 24.0, "word": "7 GRAND DAD"})), "ult_grand_dad", 3.4), "7 GRAND DAD", 0.0, 1.5)


const BOWLING := "Rolls a ball in a straight line along whatever floor there is: up slopes, down steps, off ledges, through everybody. The seventh is the big one."
const TEAL := Color("49c6c0")


## Four steps in one, on tiptoe, out of the left hand (the club is in the other): right foot ahead, the left one swept behind it.
static func _delivery(secs: float, off: float, deep := 1.0) -> Clip:
	var back := {"hips_at": [0, 0.02, -0.04], "spine": [16, 0], "chest": [12, 24], "head": [-24, -18], "arm_l": [-74, 6], "fore_l": 0, "arm_r": [30, 54], "fore_r": 60, "leg_r": [34, 4], "shin_r": 58, "foot_r": 30, "leg_l": [-6, 6], "shin_l": 6, "foot_l": 40}
	var go := {"hips_at": [0, -0.26 * deep, 0.1], "spine": [32 * deep, 0], "chest": [18, -8], "head": [-40, 4], "arm_l": [34, 0], "fore_l": 0, "arm_r": [-24, 66], "fore_r": 40, "leg_r": [66, 4], "shin_r": 76, "leg_l": [-34, -20], "shin_l": 34, "foot_l": 40}
	var done := {"hips_at": [0, -0.2 * deep, 0.12], "spine": [22 * deep, 0], "chest": [6, -22], "head": [-24, 14], "arm_l": [150, -8], "fore_l": 34, "arm_r": [-30, 70], "fore_r": 40, "leg_r": [58, 4], "shin_r": 66, "leg_l": [-40, -26], "shin_l": 44, "foot_l": 46}
	return Clip.make(secs, [[0.0, {}], [off * 0.62, back], [off, go, "in"], [off + 0.09, done], [secs - 0.16, done, "line"], [secs, {}]])


## Slower than any bullet, but it goes on for as long as there is a floor.
func _ball(c: Cast, size: float, o: Dictionary) -> void:
	var high := 0.13 * size
	var shot := {"made": Props.file.bind("weapons/bowling_ball", size), "color": TEAL, "trail": false, "speed": 20.0, "life": 2.6, "pierce": true, "ghost": true, "radius": high + 0.2, "lift": 0.0, "spin": rad_to_deg(-20.0 / high),
		"from": c.f.global_position + c.flat() * 0.9 + Vector3.UP * (high + 0.05), "dir": c.flat(), "tag": "ball", "on_tick": Roller.roll.bind(high)}
	shot.merge(o, true)
	var s := c.shoot(shot)
	s.sound("sfx/grand_dad/roll", -4.0)
	c.sound("sfx/grand_dad/drop", -2.0)
	c.fx().dust(c.f.global_position + c.flat() * 0.9, 3, c.flat())


func _bowl(i: int) -> Move:
	return Arts.wield(blow("Bowling Night", BOWLING, "BOWL", 0.62, 0.44, 22.0, _delivery(0.62, 0.21), {"lunge": 0.0, "walk": 0.75}) \
		.at(0.21, func(c: Cast) -> void:
			(c.f.get_meta("ball") as Node3D).visible = false
			_ball(c, 2.3, {"dmg": 5.5, "knock": 1.5, "sound": "sfx/grand_dad/pin"})
			c.sound("tok", -8.0, pow(2.0, [0, 2, 4, 5, 7, 9][i] / 12.0))), "ball") # Up the scale, one short of the top.


## Six ordinary ones lead up to this one.
func _strike() -> Move:
	return Arts.wield(blow("Bowling Night", BOWLING, "7", 0.9, 0.62, 22.0, _delivery(0.9, 0.34, 1.25), {"lunge": 0.0, "walk": 0.6}) \
		.at(0.34, func(c: Cast) -> void:
			(c.f.get_meta("ball") as Node3D).visible = false
			_ball(c, 4.0, {"dmg": 9.0, "knock": 4.0, "word": "STRIKE!", "sound": "sfx/grand_dad/strike"})
			c.sound("tok", -4.0, pow(2.0, 11.0 / 12.0))
			c.f.body.squash(-0.14)), "ball")


## Up on his toes with his elbows out, like somebody playing a xylophone made of heads: six little knocks, and then the one that counts.
func _club() -> Move:
	const FIRST := 0.1
	const EVERY := 0.125
	const LAST := 1.12
	var keys := [[0.0, {}]]
	for i in 6:
		var side := -1.0 if i % 2 else 1.0
		var up := {"spine": [2, 0, 4 * side], "chest": [2, -14 * side, 5 * side], "head": [-6, 10 * side, -12 * side], "arm_r": [118, 34 if i % 2 == 0 else -6], "fore_r": 84, "arm_l": [50, 50], "fore_l": 110, "hips": [0, 0, -5 * side]}
		var down := {"spine": [10, 0, 4 * side], "chest": [10, 10 * side, 5 * side], "head": [-16, -8 * side, -12 * side], "arm_r": [82, 14 if i % 2 == 0 else -22], "fore_r": 18, "arm_l": [50, 56], "fore_l": 116, "hips": [0, 0, -5 * side]}
		keys.append([FIRST + EVERY * i - 0.045, up])
		keys.append([FIRST + EVERY * i + 0.01, down, "in"])
	var high := {"hips_at": [0, 0.12, -0.05], "hips": -8, "spine": -16, "chest": [-20, 0], "head": [12, 0], "arm_r": [200, 8], "fore_r": 60, "arm_l": [196, 8], "fore_l": 60, "leg_l": [20, 8], "shin_l": 60, "leg_r": [-8, 8], "shin_r": 8, "foot_r": 46, "foot_l": 30}
	var low := {"hips_at": [0, -0.24, 0.14], "hips": 14, "spine": 28, "chest": [22, 0], "head": [-34, 0], "arm_r": [56, 0], "fore_r": 0, "arm_l": [56, 0], "fore_l": 0, "leg_l": [60, 16, 8], "shin_l": 74, "leg_r": [4, 18, 14], "shin_r": 60, "foot_r": 16}
	keys.append_array([[LAST - 0.17, high], [LAST - 0.05, high, "line"], [LAST + 0.005, low, "in"], [LAST + 0.24, low], [LAST + 0.45, {}]])
	return Move.new("Caveman Club", "Six little knocks on tiptoe, and then the one that counts. Seven, of course.").time(LAST + 0.45, LAST + 0.2) \
		.with({"cooldown": 5.5, "reach": 2.8, "lunge": 4.0, "walk": 0.6, "icon": "BONK", "anim": Clip.make(LAST + 0.45, keys)}) \
		.every(FIRST, EVERY, 6, func(c: Cast, i: int) -> void:
			var side := -1.0 if i % 2 else 1.0
			c.melee({"dmg": 1.5, "knock": 1.0, "lift": 0.0, "reach": 2.8, "arc": 100.0, "flurry": true, "key": "knock%d" % i, "sound": "sfx/grand_dad/knock"})
			c.fx().slash(c.f, color, 2.4, -40.0, 34.0, 80.0 + 14.0 * side, 0.1)
			c.sound("tok", -3.0, pow(2.0, [0, 2, 4, 5, 7, 9][i] / 12.0))
			c.f.body.squash(0.05 * side)) \
		.at(LAST, func(c: Cast) -> void:
			c.melee({"dmg": 12.0, "knock": 17.0, "lift": 0.45, "reach": 3.0, "arc": 110.0, "key": "seventh", "word": "7", "sound": "sfx/grand_dad/seventh"})
			c.fx().slash(c.f, color, 2.8, -70.0, 60.0, 86.0)
			c.fx().dust(c.f.global_position + c.flat() * 1.6, 12)
			c.sound("whoosh", 0.0, 0.7)
			c.sound("tok", 0.0, pow(2.0, 11.0 / 12.0))
			c.f.body.squash(-0.24))


func dress(f: Fighter, body: Body) -> void:
	body.attach("branch_club", "DEF-hand.R", "blade", Vector3(-0.11, -0.02, 0.0)) # The middle of his big glove.
	tuck_away(f, "ball", body.attach("bowling_ball", "DEF-hand.L", "blade", Vector3.ZERO, Vector3.ZERO, 1.9))
	var car := Props.footmobile()
	body.add_child(car)
	tuck_away(f, "car", car)
