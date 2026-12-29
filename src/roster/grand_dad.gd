extends "res://src/roster/parts/guest.gd"
## 7 GRAND DAD, the bootleg cartridge: a plumber's face on a caveman, and the scream it got out of a streamer.

const Roller := preload("res://src/roster/parts/roller.gd")


func setup() -> void:
	guest("GRAND DAD", "7 GRAND DAD. FLEENTSTONES?!", "Brawler", Weight.HEAVY, Color("ff9a3c"), 1.8, 0.5)
	# A caveman: hunched, arms wide of a big belly, the club low and out to the side instead of in front of his face.
	stance = {"spine": Vector3(11, 0, 0), "chest": Vector3(5, 0, 0), "head": Vector3(-13, 0, 0), "arm_l": Vector3(12, 34, 0), "arm_r": Vector3(-6, 38, 0), "fore_l": Vector3(58, 0, 0), "fore_r": Vector3(54, 0, 0), "fist_l": Vector3(0.6, 0, 0)}
	gait = {"stride": 1.9, "lean": 9.0, "sway": 6.0, "lift": 0.07, "arm": 30.0, "elbow": 46.0, "spread": 36.0}
	sounds = {"punch": "sfx/grand_dad/knock", "punch_heavy": "sfx/grand_dad/bonk", "launch": "sfx/grand_dad/zip", "dash": "sfx/grand_dad/feet", "whoosh": "", "ult_start": ""} # His song and his scream are the fanfare.
	attack = [_bowl(0), _bowl(1), _bowl(2), _bowl(3), _bowl(4), _bowl(5), _strike()]
	special = _club()
	trick = _car()
	power = _cartridge()
	gadget = _scream()
	ult = _title()
	for m: Move in attack + [power]: # Whoever these kill falls down on the spot.
		m.drops = true

const HAND := 60.0 ## Wrist, sideways: brings the club in line with the arm instead of across it.
const BOWLING := "Rolls a ball in a straight line along whatever floor there is: up slopes, down steps, off ledges, through everybody. The seventh is the big one."
const TEAL := Color("49c6c0")
const SCALE: Array[String] = ["do", "re", "mi", "fa", "so", "la", "ti"]


## One bar of a real xylophone. Not through Sfx.at, which plays everything a little too high or low: a scale has to be in tune.
func _note(c: Cast, i: int, db: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.clip("sfx/grand_dad/note_" + SCALE[i])
	p.bus = &"Sfx"
	p.unit_size = 14.0
	p.max_distance = 90.0
	p.volume_db = db
	c.arena.add_child(p)
	p.global_position = c.f.center()
	p.play()
	p.finished.connect(p.queue_free)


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
	s.sound("sfx/grand_dad/roll", -7.0)
	c.sound("sfx/grand_dad/drop", -4.0)
	c.fx().dust(c.f.global_position + c.flat() * 0.9, 3, c.flat())


func _bowl(i: int) -> Move:
	return Arts.wield(blow("Bowling Night", BOWLING, "BOWL", 0.62, 0.44, 22.0, _delivery(0.62, 0.21), {"lunge": 0.0, "walk": 0.75}) \
		.at(0.21, func(c: Cast) -> void:
			(c.f.get_meta("ball") as Node3D).visible = false
			_ball(c, 2.3, {"dmg": 5.5, "knock": 1.0, "sound": "sfx/grand_dad/pin"})
			_note(c, i, -3.0)), "ball") # Up the scale, one short of the top.


## Six ordinary ones lead up to this one.
func _strike() -> Move:
	return Arts.wield(blow("Bowling Night", BOWLING, "7", 0.9, 0.62, 22.0, _delivery(0.9, 0.34, 1.25), {"lunge": 0.0, "walk": 0.6}) \
		.at(0.0, func(c: Cast) -> void: c.sound("tiptoe", -7.0)) \
		.at(0.34, func(c: Cast) -> void:
			(c.f.get_meta("ball") as Node3D).visible = false
			_ball(c, 4.0, {"dmg": 9.0, "knock": 2.5, "word": "STRIKE!", "sound": "sfx/grand_dad/strike"})
			_note(c, 6, -1.0)
			c.f.body.squash(-0.14)), "ball")


## Up on his toes with his elbows out, like somebody playing a xylophone made of heads: six little knocks, and then the one that counts.
func _club() -> Move:
	const FIRST := 0.1
	const EVERY := 0.125
	const LAST := 1.12
	var keys := [[0.0, {}]]
	for i in 6:
		var side := -1.0 if i % 2 else 1.0
		var up := {"spine": [2, 0, 4 * side], "chest": [2, -14 * side, 5 * side], "head": [-6, 10 * side, -12 * side], "arm_r": [56, 74 if i % 2 == 0 else 60], "fore_r": 56, "arm_l": [50, 50], "fore_l": 100, "hips": [0, 0, -5 * side]}
		var down := {"spine": [10, 0, 4 * side], "chest": [10, 10 * side, 5 * side], "head": [-16, -8 * side, -12 * side], "arm_r": [66, 24 if i % 2 == 0 else -2], "fore_r": 6, "hand_r": [0, 0, HAND], "arm_l": [50, 56], "fore_l": 106, "hips": [0, 0, -5 * side]}
		keys.append([FIRST + EVERY * i - 0.045, up])
		keys.append([FIRST + EVERY * i + 0.01, down, "in"])
	var high := {"hips_at": [0, 0.12, -0.05], "hips": -8, "spine": -16, "chest": [-20, 0], "head": [12, 0], "arm_r": [186, 16], "fore_r": 34, "arm_l": [180, 14], "fore_l": 40, "leg_l": [20, 8], "shin_l": 60, "leg_r": [-8, 8], "shin_r": 8, "foot_r": 46, "foot_l": 30}
	var low := {"hips_at": [0, -0.24, 0.14], "hips": 14, "spine": 28, "chest": [22, 0], "head": [-34, 0], "arm_r": [62, 0], "fore_r": 0, "arm_l": [62, 0], "fore_l": 0, "leg_l": [60, 16, 8], "shin_l": 74, "leg_r": [4, 18, 14], "shin_r": 60, "foot_r": 16}
	keys.append_array([[LAST - 0.17, high], [LAST - 0.05, high, "line"], [LAST + 0.005, low, "in"], [LAST + 0.24, low], [LAST + 0.45, {}]])
	return Move.new("Caveman Club", "Six little knocks on tiptoe, and then the one that counts. Seven, of course.").time(LAST + 0.45, LAST + 0.2) \
		.with({"cooldown": 5.5, "reach": 2.8, "lunge": 4.0, "walk": 0.6, "icon": "BONK", "anim": Clip.make(LAST + 0.45, keys)}) \
		.every(FIRST, EVERY, 6, func(c: Cast, i: int) -> void:
			var side := -1.0 if i % 2 else 1.0
			c.melee({"dmg": 1.5, "knock": 0.6, "lift": 0.0, "reach": 2.8, "arc": 100.0, "flurry": true, "key": "knock%d" % i, "sound": "sfx/grand_dad/knock"})
			c.fx().slash(c.f, color, 2.4, -40.0, 34.0, 80.0 + 14.0 * side, 0.1)
			_note(c, i, 0.0)
			c.f.body.squash(0.05 * side)) \
		.at(0.83, func(c: Cast) -> void: c.sound("wind", -7.0)) \
		.at(LAST, func(c: Cast) -> void:
			c.melee({"dmg": 12.0, "knock": 10.5, "lift": 0.45, "reach": 3.0, "arc": 110.0, "key": "seventh", "word": "7", "sound": "sfx/grand_dad/seventh"})
			c.fx().slash(c.f, color, 2.8, -70.0, 60.0, 86.0)
			c.fx().dust(c.f.global_position + c.flat() * 1.6, 12)
			c.sound("swing", -3.0)
			_note(c, 6, 1.0)
			c.f.body.squash(-0.24))


## Hands on the wheel, and the feet do the driving.
func _car() -> Move:
	const SECS := 0.6
	var keys := [[0.0, {}]]
	for i in 11:
		var a := "l" if i % 2 else "r"
		var b := "r" if i % 2 else "l"
		keys.append([0.05 + 0.06 * i, {"hips_at": [0, -0.02 - 0.03 * (i % 2), 0], "spine": [12, 0], "chest": [8, 0], "head": [-16, 0, 4 if i % 2 else -4], "arm_l": [62, -2], "arm_r": [62, -2], "fore_l": 26, "fore_r": 26, "fist_l": 1, "fist_r": 1,
			"leg_" + a: [58, 4], "shin_" + a: 52, "foot_" + a: -10, "leg_" + b: [-38, 4], "shin_" + b: 34, "foot_" + b: 34}, "line"])
	keys.append([SECS + 0.2, {}])
	return Arts.wield(Move.new("Footmobile", "Runs people over in a car with no floor.").time(SECS + 0.2, (SECS + 0.2) * 0.8) \
		.with({"cooldown": 6.5, "reach": 21.0 * SECS, "icon": "YABBA", "walk": 0.0, "anim": Clip.make(SECS + 0.2, keys, {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void: c.voice("trick")) \
		.at(0.06, func(c: Cast) -> void:
			c.dash(c.flat() * 21.0, SECS, false) # Makes the sound of his feet.
			c.sound("car", -3.0)) \
		.during(0.06, SECS + 0.08, func(c: Cast, _dt: float) -> void:
			c.melee({"dmg": 11.0, "knock": 10.0, "lift": 0.55, "reach": 2.4, "arc": 170.0, "sound": "sfx/grand_dad/run_over"})
			if int(c.t * 60.0) % 5 == 0:
				c.fx().dust(c.f.global_position - c.flat(), 3, -c.flat())) \
		.during(0.0, SECS + 0.2, func(c: Cast, _dt: float) -> void: # Rears up as it sets off, and rattles.
			var car := c.f.get_meta("car") as Node3D
			var rear := 0.16 * smoothstep(0.0, 0.1, c.t) * (1.0 - smoothstep(0.1, 0.34, c.t))
			car.rotation = Vector3(rear, 0, 0.02 * sin(c.t * 90.0))
			car.position.y = rear * 0.95 + 0.03 * absf(sin(c.t * 50.0))), "car", "club")


## Skimmed like a flat stone, backhand, from the left: it is in his hand until it flies.
func _cartridge() -> Move:
	var back := {"spine": [8, -8], "chest": [8, -34], "head": [-10, 34], "arm_l": [40, -44], "fore_l": 78, "arm_r": [-14, 44], "fore_r": 50, "leg_l": [30, 8], "shin_l": 34, "leg_r": [-14, 12], "shin_r": 30, "hips_at": [0, -0.09, -0.05]}
	var out := {"spine": [12, 8], "chest": [6, 34], "head": [-12, -34], "arm_l": [86, 26], "fore_l": 4, "fist_l": 0.1, "arm_r": [-34, 50], "fore_r": 40, "leg_l": [44, 8], "shin_l": 46, "leg_r": [-28, 12], "shin_r": 26, "hips_at": [0, -0.12, 0.1]}
	return Arts.wield(Move.new("Bootleg Cartridge", "Throws the game itself. Whoever it hits starts to glitch.").time(0.5, 0.4) \
		.with({"cooldown": 6.5, "reach": 24.0, "reach_min": 2.0, "icon": "7 IN 1", "walk": 0.6, "anim": Clip.make(0.5, [[0.0, {}], [0.12, back], [0.17, out, "in"], [0.34, out], [0.5, {}]])}) \
		.at(0.17, func(c: Cast) -> void:
			(c.f.get_meta("cartridge") as Node3D).visible = false
			var from := c.f.muzzle(0.6, -0.25)
			c.shoot({"from": from, "made": Props.file.bind("weapons/cartridge", 3.2), "color": Color("9a7bd0"), "dmg": 7.0, "knock": 2.5, "speed": 34.0, "life": 0.9, "spin": 800.0,
				"buff": ["glitch", 1.8, {"speed": 0.45, "damage": 0.75, "color": Color("c04aff")}], "word": "GLITCHED", "sound": "sfx/grand_dad/glitch"})
			c.fx().ring(from + c.flat() * 0.3, 0.5, Color("9a7bd0"), 0.15, c.aim())
			c.sound("fling", -2.0)), "cartridge")


## Breathes in, and then the whole body is behind it: head out, arms thrown back, shaking.
func _scream() -> Move:
	var keys := [[0.0, {}], [0.15, {"hips_at": [0, 0.03, -0.08], "spine": [-14, 0], "chest": [-16, 0], "head": [-4, 0], "arm_l": [40, 40], "arm_r": [-10, 64], "fore_l": 110, "fore_r": 44, "leg_l": [18, 10], "shin_l": 20, "leg_r": [-6, 12], "shin_r": 12}]]
	for i in 5:
		var side := 1.0 if i % 2 == 0 else -1.0
		keys.append([0.22 + 0.06 * i, {"hips_at": [0, -0.16, 0.08], "spine": [24, 0], "chest": [14, 0], "head": [-36, 5 * side, 7 * side], "arm_l": [-38, 46], "arm_r": [-38, 46], "fore_l": 14, "fore_r": 14, "fist_l": 0.0, "leg_l": [40, 14, 8], "shin_l": 52, "leg_r": [-6, 18, 14], "shin_r": 46}, "in" if i == 0 else "line"])
	keys.append([0.6, {}])
	return Arts.shout(Move.new("GRAND DAD?!", "Screams the title. Nobody is ready for it.").time(0.6, 0.48) \
		.with({"cooldown": 7.0, "reach": 5.0 * 0.85, "icon": "?!", "walk": 0.45, "anim": Clip.make(0.6, keys, {"aims": false})}) \
		.at(0.1, func(c: Cast) -> void: c.voice("kill")) \
		.at(0.22, func(c: Cast) -> void:
			c.blast({"radius": 5.0, "dmg": 8.0, "knock": 10.0, "lift": 0.5, "sound": "sfx/grand_dad/take"}) # Everybody's face when they hear it.
			c.fx().ring(c.f.global_position + Vector3.UP * 0.3, 5.0, color, 0.35)
			c.f.body.squash(0.2)) \
		.every(0.22, 0.08, 3, func(c: Cast, i: int) -> void: c.fx().ring(c.f.muzzle(0.9 + 0.7 * i, 0.0), 1.0 + 0.7 * i, color, 0.25, c.flat())), "GRAND DAD?!", 0.12, 1.5)


## Calls his own heads down: on his toes with the club at the sky, and then he brings it all down.
func _title() -> Move:
	var sky := {"hips_at": [0, 0.06, 0], "spine": [-10, 0], "chest": [-14, 0], "head": [-24, 0], "arm_l": [160, 30], "arm_r": [160, 34], "fore_l": 8, "fore_r": 8, "hand_r": [0, 0, HAND], "fist_l": 0.0, "leg_l": [6, 10], "shin_l": 6, "foot_l": 40, "leg_r": [-4, 12], "shin_r": 6, "foot_r": 40}
	var again: Dictionary = sky.merged({"arm_l": [168, 16], "arm_r": [168, 18], "hips_at": [0, 0.02, 0]}, true)
	var bring := {"hips_at": [0, -0.2, 0.08], "spine": [22, 0], "chest": [16, 0], "head": [-28, 0], "arm_l": [60, 24], "arm_r": [60, 24], "fore_l": 8, "fore_r": 8, "hand_r": [0, 0, HAND], "fist_l": 0.0, "leg_l": [44, 14, 8], "shin_l": 60, "leg_r": [4, 16, 14], "shin_r": 54}
	var m := Arts.ult(Arts.fall("7 GRAND DAD", "Seven of his heads fall from the title screen. The last one is the big one.", "7", 0.0, {"made": Props.file.bind("fighters/grand_dad_head", 4.5), "count": 7, "step": 0.22, "spread": 3.0, "radius": 2.6, "lead": 0.8, "spin": 5.0, "noise": "",
		"after": func(c: Cast, place: Vector3) -> void:
			c.data.fell = int(c.data.get("fell", 0)) + 1
			Sfx.at("sfx/grand_dad/big_head" if c.data.fell == 7 else "sfx/grand_dad/bonk", place, 2.0 if c.data.fell == 7 else -2.0)},
		{"dmg": 3.0, "knock": 3.0, "stun": 0.3, "flurry": true, "sound": ""}, {"flurry": false, "dmg": 24.0, "knock": 15.0, "word": "7 GRAND DAD"}))
	m.anim = Clip.make(0.7, [[0.0, {}], [0.16, sky], [0.27, again, "line"], [0.38, sky, "line"], [0.44, sky], [0.51, bring, "in"], [0.6, bring], [0.7, {}]], {"aims": false})
	return Arts.shout(Arts.tune(m, "ult_grand_dad", 3.4), "7 GRAND DAD", 0.0, 1.5)


func dress(f: Fighter, body: Body) -> void:
	f.set_meta("club", body.attach("branch_club", "DEF-hand.R", "blade", Vector3(-0.11, -0.02, 0.0))) # The middle of his big glove.
	tuck_away(f, "cartridge", body.attach(Props.file("weapons/cartridge", 3.2), "DEF-hand.L", "blade", Vector3(0.08, 0.0, 0.12)))
	tuck_away(f, "ball", body.attach("bowling_ball", "DEF-hand.L", "blade", Vector3.ZERO, Vector3.ZERO, 1.9))
	var car := Props.footmobile()
	body.add_child(car)
	tuck_away(f, "car", car)


# --- As a computer player --------------------------------------------------------------------------------------------

## Bowls from a distance. Who comes too close gets screamed at, and the club if they are still there; the car takes him in or out.
func habits(f: Fighter, b: Bot) -> void:
	b.keep = Vector2(6.0, 12.0)
	b.want = {5: 4.0 if b.near < 4.0 else 0.0, 1: 2.0 if b.far < 4.0 else 0.3, 2: 1.0 if b.far > 5.0 else 0.0, 4: 1.3 if b.far > 4.0 else 0.0}
	b.want[3] = 0.0 if b.far < 3.0 else (3.0 if b.busy(b.goal) else 0.7)
