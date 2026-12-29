extends "res://src/roster/parts/guest.gd"
## Touhou 7.5: the oni who gathers and scatters. Chains, a gourd that never empties, mountains thrown, and she grows.

const Rope := preload("res://src/roster/parts/rope.gd")
const Mist := preload("res://src/roster/parts/mist.gd")
const Flail := preload("res://src/roster/parts/suika_flail.gd")
const Seismic := preload("res://src/roster/parts/seismic.gd")
const RISE := 9.0 ## As mist: metres a second up and down.
const CEILING := 9.0 ## How high above the last floor she was on.
## Feet wide apart and nothing above them quite straight. tick() lets her sway in it.
const SWAY := {"hips": Vector3(0, 0, 3), "hips_at": Vector3(0, -0.06, 0), "spine": Vector3(3, 0, -5), "chest": Vector3(0, 6, -3), "head": Vector3(-6, -6, 9),
	"arm_l": Vector3(26, 34, 0), "fore_l": Vector3(44, 0, 0), "arm_r": Vector3(8, 28, 0), "fore_r": Vector3(26, 0, 0),
	"leg_l": Vector3(12, 15, 14), "leg_r": Vector3(-6, 17, 18), "shin_l": Vector3(20, 0, 0), "shin_r": Vector3(18, 0, 0)}


func setup() -> void:
	guest("SUIKA IBUKI", "Hasn't been sober in centuries.", "Brawler", Weight.MEDIUM, Color("ffa348"), 1.51, 0.4)
	stance = SWAY
	gait = {"stride": 2.5, "lean": 7.0, "twist": 14.0, "sway": 13.0, "lift": 0.075, "arm": 34.0, "elbow": 44.0, "spread": 34.0, "head": 4.0}
	sounds = {"punch": "sfx/suika/clunk", "punch_heavy": "sfx/suika/slam", "launch": "", "dash": "sfx/suika/dash", "whoosh": "", "ult_start": "sfx/suika/horn",
		"star": "", "power_down": ""}
	attack = [_yoyo(), _reel()]
	special = _togakushi()
	trick = _mist()
	power = _breath()
	gadget = Arts.shout(_ooe(), "MASSACRE ON MT. OOE", 0.1, 0.9)
	ult = Arts.shout(Arts.tune(Arts.ult(_missing_power()), "ult_suika", 6.0), "MISSING POWER", 0.0, 1.4)
	for m: Move in attack + [power]: # Whoever these kill falls down on the spot.
		m.drops = true


## Throws the weight at somebody and pulls it back out of them: it hits both ways, and the way back brings them along.
func _yoyo() -> Move:
	var back := {"spine": [-6, -10], "chest": [-10, -36], "head": [-2, 40], "arm_r": [150, 50], "fore_r": 90, "arm_l": [50, 30], "fore_l": 60}
	var out := {"spine": [16, 8], "chest": [14, 34], "head": [-24, -34], "arm_r": [94, -4], "fore_r": 0, "arm_l": [-20, 50], "fore_l": 30}
	var pull := {"spine": [-10, -8], "chest": [-12, -30], "head": [4, 28], "arm_r": [20, 34], "fore_r": 124, "arm_l": [60, 40], "fore_l": 30}
	return blow("Oni Chain", "Throws the weight, then pulls it back through them. It comes with company.", "CHAIN", 0.8, 0.58, 3.2, Clip.make(0.8, [[0.0, {}], [0.12, back], [0.2, out, "in"], [0.38, out, "line"], [0.46, pull, "in"], [0.62, pull], [0.8, {}]]), {"lunge": 2.4}) \
		.at(0.12, func(c: Cast) -> void: c.sound("fling", -3.0)) \
		.at(0.22, func(c: Cast) -> void:
			c.melee({"dmg": 4.8, "knock": 2.0, "lift": 0.2, "reach": 3.5, "arc": 50.0, "key": "out", "more": true, "sound": "sfx/suika/clunk"})
			c.f.body.squash(0.08)) \
		.at(0.38, func(c: Cast) -> void: c.sound("yank", -3.0)) \
		.at(0.44, func(c: Cast) -> void:
			c.melee({"dmg": 4.8, "knock": 10.0, "lift": 0.3, "reach": 3.5, "arc": 60.0, "key": "back", "dir": -c.flat(), "sound": "sfx/suika/clunk"})
			c.f.body.squash(-0.1))


## Loses her balance, and makes a turn of it.
func _reel() -> Move:
	var tip := {"hips": [0, 0, 12], "spine": [6, -14, 10], "chest": [4, -26, 8], "head": [-6, 40, -20], "arm_r": [40, 90], "fore_r": 30, "arm_l": [30, 70], "fore_l": 40, "leg_l": [30, 6], "shin_l": 60, "leg_r": [4, 14, 10], "shin_r": 20, "hips_at": [0.08, -0.06, 0]}
	var round_ := {"hips": [-4, 0, -10], "spine": [-8, 0, -8], "chest": [-12, 0, -6], "head": [-18, 0, 18], "arm_r": [60, 88], "fore_r": 0, "arm_l": [80, 80], "fore_l": 20, "leg_l": [10, 18], "shin_l": 16, "leg_r": [34, 14], "shin_r": 70, "foot_l": 20, "hips_at": [-0.06, 0.0, 0]}
	var catch := {"hips": [10, 10, 6], "spine": [16, 6, 6], "chest": [8, 14, 6], "head": [-20, -20, 16], "arm_r": [60, 60], "fore_r": 40, "arm_l": [-10, 80], "fore_l": 20, "leg_l": [46, 16, 8], "shin_l": 50, "leg_r": [-14, 18, 12], "shin_r": 34, "hips_at": [0, -0.14, 0.06]}
	return pirouette(blow("Oni Chain", "Loses her balance and makes a turn of it, chain and all.", "CHAIN", 0.76, 0.54, 2.9, Clip.make(0.76, [[0.0, {}], [0.12, tip], [0.2, round_, "in"], [0.44, round_, "line"], [0.54, catch], [0.76, {}]], {"aims": false})), 0.12, 0.46) \
		.at(0.0, func(c: Cast) -> void: c.sound("hic", -7.0, 1.1)) \
		.at(0.1, func(c: Cast) -> void: c.sound("chain", -2.0)) \
		.at(0.26, func(c: Cast) -> void:
			c.melee({"dmg": 8.8, "knock": 13.0, "lift": 0.45, "reach": 3.2, "arc": 360.0, "sound": "sfx/suika/clunk"})
			c.fx().slash(c.f, color, 3.0, -150.0, 30.0, 6.0)
			c.fx().slash(c.f, color, 3.0, 30.0, 210.0, -6.0)
			c.f.body.squash(-0.12))


## Rocks fly together over her one open hand, and the lot goes over her head at somebody. She nearly goes with it.
func _togakushi() -> Move:
	var up := {"hips": [0, 0, -5], "spine": [-10, -10, -6], "chest": [-12, -20, -4], "head": [-14, 22, 8], "arm_r": [174, 10], "fore_r": 12, "hand_r": -50, "fist_r": 0, "arm_l": [30, 66], "fore_l": 30}
	var hurl := {"hips": [6, 0, 4], "spine": [20, 12, 6], "chest": [20, 26, 4], "head": [-26, -26, 4], "arm_r": [84, -10], "fore_r": 0, "hand_r": 20, "fist_r": 0, "arm_l": [-34, 48], "fore_l": 20}
	var over := {"hips": [8, 0, 6], "spine": [26, 16, 8], "chest": [22, 32, 4], "head": [-30, -30, 0], "arm_r": [44, -24], "fore_r": 10, "fist_r": 0.3, "arm_l": [-44, 56], "fore_l": 16}
	return Arts._move("Throwing Mt. Togakushi", "Gathers a mountain in one hand and throws it.", "MOUNTAIN", 6.0, 0.5, 24.0, Clip.make(0.5, [[0.0, {}], [0.07, up], [0.12, up], [0.18, hurl, "in"], [0.34, over], [0.5, {}]]), {"reach_min": 2.0, "walk": 0.6}) \
		.at(0.0, func(c: Cast) -> void:
			c.sound("boulder", -2.0)
			var rock: Node3D = Props.boulder(0.7)
			c.arena.add_child(rock)
			c.data.rock = rock
			_grow(c)
			c.fx().dust(c.f.global_position, 10)) \
		.during(0.0, 0.17, func(c: Cast, _dt: float) -> void: _grow(c)) \
		.at(0.17, func(c: Cast) -> void:
			c.data.rock.queue_free()
			c.data.erase("rock")
			c.sound("fling", -5.0, 0.8)
			c.shoot({"made": Props.boulder.bind(0.7), "color": Color("9c9184"), "dmg": 14.0, "knock": 17.0, "speed": 21.0, "up": 4.0, "gravity": 15.0, "life": 1.8, "radius": 0.9, "spin": 240.0,
				"from": c.f.muzzle(), "sound": "", "on_end": _crumble})) \
		.after(func(c: Cast) -> void:
			if c.data.has("rock"):
				c.data.rock.queue_free())


## The mountain in the making: over her fist, then on its way to where the shot starts.
func _grow(c: Cast) -> void:
	if not c.data.has("rock"):
		return
	var rock: Node3D = c.data.rock
	var hand := c.f.global_position + (Vector3.UP * height * 1.34 + Basis(Vector3.UP, c.f.intent.yaw) * Vector3(0.2, 0, 0.15)) * c.f.size()
	rock.global_position = hand.lerp(c.f.muzzle(), smoothstep(0.11, 0.17, c.t))
	rock.basis = Basis(Vector3(1, 0.4, 0).normalized(), c.t * 9.0).scaled(Vector3.ONE * lerpf(0.15, 1.0, smoothstep(0.0, 0.11, c.t)))
	c.fx().burst(hand, {"count": 3, "speed": 5.0, "color": Color("8d8377"), "add": false, "size": 0.16, "life": 0.25, "gravity": 6.0, "grow": 0.3})


## The mountain comes apart on whatever it met.
static func _crumble(c: Cast, at: Vector3) -> void:
	c.sound("rock") if c.f.center().distance_to(at) < 1.0 else Sfx.at("sfx/suika/rock", at)
	c.fx().burst(at, {"count": 26, "speed": 9.0, "color": Color("857b6f"), "add": false, "size": 0.26, "life": 0.9, "gravity": 20.0, "grow": 0.5})
	c.fx().dust(at, 22)


## Leans back, too far, and there is nothing there to fall over any more.
func _mist() -> Move:
	var lean := {"hips": [-4, 0, 6], "spine": [-14, 8, 8], "chest": [-16, 10, 6], "head": [-24, 0, 16], "arm_l": [36, 70], "fore_l": 20, "arm_r": [-16, 74], "fore_r": 14, "fist_r": 0.1}
	var gone := {"hips": [-6, 0, 8], "spine": [-20, 14, 10], "chest": [-20, 16, 8], "head": [-34, 0, 20], "arm_l": [70, 96], "fore_l": 6, "arm_r": [40, 100], "fore_r": 6, "fist_r": 0}
	var m: Move = Arts.boost("Mist", "Turns into mist: nobody can see her in it, she is hard to hurt, and she flies. Jump goes up, and in the air she goes where she looks.", "MIST", 9.0, 2.2,
		{"unseen": true, "vanish": true, "taken": 0.25, "speed": 1.5, "tough": true})
	m.anim = Clip.make(0.45, [[0.0, {}], [0.1, lean], [0.2, gone, "line"], [0.34, gone], [0.45, {}]], {"aims": false})
	return m.at(0.06, func(c: Cast) -> void: c.sound("mist", -1.0)) \
		.at(0.15, func(c: Cast) -> void: c.fx().smoke(c.f.center(), 2.0, Color(0.95, 0.8, 0.85, 0.5), 26, 1.6))


## Head back, a mouthful out of the gourd; then it all comes out again on fire, a little to the left, a little to the right.
func _breath() -> Move:
	var swig := {"spine": [-8, 0], "chest": [-12, 6], "head": [-24, 0], "arm_l": [104, -34], "fore_l": [112, -90], "arm_r": [-10, 40], "fore_r": 30}
	var one := {"hips": [4, 0, 3], "spine": [14, 0, -5], "chest": [16, 9, -3], "head": [-20, -4, 6], "arm_l": [20, 70], "fore_l": 26, "arm_r": [-30, 44], "fore_r": 24}
	var two := {"hips": [4, 0, -3], "spine": [16, 0, 6], "chest": [18, -9, 3], "head": [-24, 4, -6], "arm_l": [14, 78], "fore_l": 20, "arm_r": [-36, 52], "fore_r": 20}
	var burp := {"spine": [4, 0, 4], "chest": [-4, 0, 4], "head": [-14, 0, 12], "arm_l": [20, 50], "fore_l": 40, "arm_r": [74, -14], "fore_r": 118}
	var m: Move = Arts._move("Fire Breath", "A mouthful from the Ibuki gourd, and a spark.", "SAKE", 6.0, 1.05, 5.5, Clip.make(1.05, [[0.0, {}], [0.09, swig], [0.12, swig], [0.17, one, "in"], [0.38, two, "line"], [0.6, one, "line"], [0.8, two, "line"], [0.92, burp], [1.05, {}]]), {"walk": 0.5}) \
		.at(0.0, func(c: Cast) -> void: c.sound("swig", -2.0)) \
		.at(0.14, func(c: Cast) -> void: c.sound("fire", 1.0))
	return m.every(0.16, 0.1, 7, func(c: Cast, i: int) -> void:
		var last := i == 6
		c.melee({"dmg": 1.7, "knock": 13.0 if last else 0.8, "reach": 5.5, "arc": 55.0, "stun": 0.2, "melee": false, "key": "c%d" % i, "flurry": not last, "sound": "sfx/suika/scorch" if last else "sfx/suika/singe"})
		var mouth := c.f.head_point() + c.aim() * 0.28 * c.f.size()
		Kit2.flame(c.fx(), mouth, c.aim(), 5.0, 17.0)
		c.fx().burst(mouth, {"count": 12, "dir": c.aim(), "spread": 13.0, "speed": 17.0, "color": Color(3.0, 1.2, 0.25), "size": 0.09, "stretch": 5.0, "life": 0.4, "gravity": -2.0, "drag": 4.0})
		c.fx().light(mouth + c.aim() * 1.4, Color("ff8a3a"), 5.0, 7.0, 0.14)
		if last:
			c.fx().smoke(mouth + c.aim() * 0.5, 0.5, Color(0.25, 0.22, 0.22, 0.45), 8, 0.9))


const OOE := [0.5, 0.92] ## The two small slams.
const OOE_UP := 1.26
const OOE_LAND := 1.9


## Takes somebody by the feet: into the floor in front of her, into the floor behind her, and then up, round, and down for good.
func _ooe() -> Move:
	var grab := {"hips": [8, 0, 0], "spine": [16, 0, 4], "chest": [14, 0, 0], "head": [-24, 0, 6], "arm_l": [70, 26], "arm_r": [70, 26], "fore_l": 14, "fore_r": 14, "fist_l": 0.3, "fist_r": 0.3, "hips_at": [0, -0.12, 0.05]}
	var high := {"hips": [-3, 0, 4], "spine": [-10, 0, 6], "chest": [-12, 0, 4], "head": [-4, 0, 10], "arm_l": [172, 12], "arm_r": [172, 12], "fore_l": 12, "fore_r": 12, "hips_at": [0, 0.0, 0], "leg_l": [10, 18, 14], "leg_r": [-8, 18, 16]}
	var down := {"hips": [16, 0, 0], "spine": [28, 0, -4], "chest": [22, 0, 0], "head": [-34, 0, -6], "arm_l": [66, 16], "arm_r": [66, 16], "fore_l": 4, "fore_r": 4, "hips_at": [0, -0.2, 0.02], "leg_l": [46, 18, 14], "shin_l": 58, "leg_r": [6, 20, 16], "shin_r": 46}
	var spin := {"hips": [0, 0, -5], "spine": [-6, 0, -6], "chest": [-10, 0, -4], "head": [-6, 0, -8], "arm_l": [174, 14], "arm_r": [174, 14], "fore_l": 6, "fore_r": 6, "leg_l": [34, 14], "shin_l": 70, "leg_r": [-6, 10], "shin_r": 24, "foot_l": 24, "foot_r": 30, "hips_at": [0, 0, 0]}
	var reel := {"hips": [4, 0, -8], "spine": [10, 0, -8], "chest": [6, 0, -4], "head": [-16, 0, 16], "arm_l": [16, 74], "arm_r": [6, 80], "fore_l": 24, "fore_r": 20, "hips_at": [0.05, -0.1, 0], "leg_l": [18, 20, 14], "shin_l": 30, "leg_r": [-4, 22, 16], "shin_r": 24}
	var clip := Clip.make(2.3, [[0.0, {}], [0.14, grab], [0.3, high], [0.42, high, "line"], [0.5, down, "in"], [0.58, down], [0.76, high], [0.84, high, "line"], [0.92, down, "in"], [1.0, down], [1.18, high], [1.3, spin], [1.78, spin, "line"], [OOE_LAND, down, "in"], [2.04, down], [2.16, reel], [2.3, {}]], {"aims": false})
	var m: Move = Arts._move("Mt. Ooe", "Massacre on Mt. Ooe: slam, slam, and then the big one.", "OOE", 7.5, 2.3, 2.4, clip, {"lunge": 3.2, "walk": 0.2, "tough": true, "turn": false}) \
		.at(0.14, func(c: Cast) -> void:
			c.melee({"dmg": 1.6, "knock": 0.0, "reach": 2.6, "arc": 120.0, "hold": OOE_LAND + 0.3, "flurry": true, "key": "grab", "sound": "sfx/suika/grip"})) \
		.during(0.15, OOE_LAND, _swing)
	for i in 2:
		m.at(OOE[i], func(c: Cast) -> void:
			var v: Fighter = null
			for who in Kit2.held(c):
				v = who
				c.hit(who, {"dmg": 1.95, "knock": 0.0, "flurry": true, "key": "drop%d" % i, "sound": ""})
			if v == null:
				return
			c.sound("slam", 1.0)
			_break(c, _under(c, 1.3 if i == 0 else -1.3), 1.9, 0.12)
			c.f.body.squash(-0.2))
	return m.at(OOE_UP, func(c: Cast) -> void:
			if c.data.has("got"):
				c.hop(11.0)
				c.sound("leap", 0.0)
				c.fx().dust(c.f.global_position, 14)) \
		.at(OOE_LAND, func(c: Cast) -> void:
			for v in Kit2.held(c):
				c.hit(v, {"dmg": 4.9, "knock": 19.0, "lift": 0.7, "dir": c.flat(), "key": "pile", "word": "MT. OOE!", "sound": ""})
			c.blast({"radius": 3.0, "dmg": 4.0, "knock": 11.0, "lift": 0.5, "key": "near", "sound": "sfx/suika/slam"})
			_break(c, _under(c, 0.8), 4.0, 0.3)
			c.fx().light(c.f.global_position + Vector3.UP, color, 8.0, 9.0, 0.25)
			c.f.body.squash(-0.35)
			c.sound("ooe", 3.0)) \
		.after(func(c: Cast) -> void:
			Kit2.twirl(c.f, 0.0)
			Kit2.let_go(c))


## Whoever she has by the feet goes where her hands go: up, down, round. Only looks; in the game they stay at the hold point.
func _swing(c: Cast, _dt: float) -> void:
	var who := Kit2.held(c)
	if not who.is_empty():
		c.data.got = true
	elif c.t > 0.34 and not c.data.has("got"):
		c.finish()
		return
	var t := c.t
	var turn := 180.0 * smoothstep(0.58, 0.82, t) + 180.0 * smoothstep(1.0, 1.22, t) + 720.0 * smoothstep(OOE_UP, OOE_LAND - 0.12, t)
	Kit2.twirl(c.f, turn)
	if c.mine() and c.data.has("got") and t > OOE_LAND - 0.24:
		c.f.velocity.y = -30.0
	var drop := maxf(maxf(_dip(t, OOE[0], 0.1), _dip(t, OOE[1], 0.1)), _dip(t, OOE_LAND, 1.0)) # 0: over her head, 1: in the floor.
	var tilt := deg_to_rad(lerpf(90.0, -14.0, drop))
	var yaw := c.f.facing + deg_to_rad(turn)
	for v in who:
		var half: float = v.def.height * v.size() * 0.5
		var reach := lerpf(height * 0.42, height * 0.3, drop) * c.f.size() + half
		var mid := c.f.global_position + Vector3.UP * height * 0.72 * c.f.size() + Basis(Vector3.UP, yaw) * Vector3(0, sin(tilt), -cos(tilt)) * reach
		mid.y = lerpf(mid.y, c.f.global_position.y + v.radius(), drop) # A giant lets them all the way down, too.
		var x := smoothstep(0.16, 0.3, t)
		Kit2.carry(c, v, (mid - Vector3.UP * v.def.height * 0.5 - v.global_position) * x, Vector3((rad_to_deg(tilt) - 90.0) * x, rad_to_deg(yaw), 0))


## 0 to 1 in the last tenth of a second before `at`, 1 for `stay`, and up again.
static func _dip(t: float, at: float, stay: float) -> float:
	return smoothstep(at - 0.1, at, t) * (1.0 - smoothstep(at + stay, at + stay + 0.16, t))


## The floor so far in front of her.
static func _under(c: Cast, ahead: float) -> Vector3:
	return Kit.floor_at(c.arena, c.f.global_position + Basis(Vector3.UP, c.f.facing) * Vector3(0, 0.3, -ahead * c.f.size()))


## The floor breaks, with sounds of her own instead of the shared ones in Seismic.hit().
static func _break(c: Cast, at: Vector3, radius: float, power: float) -> void:
	Seismic.prepare()
	Seismic._lay(c.arena, at, Vector3.UP, radius, power)
	for w: Variant in c.arena.views:
		w.shake_at(at, 0.4 + 0.6 * power)


## Pulls herself together, small, and then there is a great deal more of her.
func _missing_power() -> Move:
	var small := {"hips": [14, 0, 0], "spine": [28, 0, 0], "chest": [22, 0, 0], "head": [18, 0, 0], "arm_l": [66, 0], "arm_r": [66, -14], "fore_l": 96, "fore_r": 124, "hips_at": [0, -0.24, 0], "leg_l": [62, 14, 14], "leg_r": [44, 16, 16], "shin_l": 92, "shin_r": 88}
	var big := {"hips": [-4, 0, 4], "spine": [-14, 0, 4], "chest": [-18, 0, 0], "head": [-20, 0, 6], "arm_l": [60, 78], "arm_r": [60, 82], "fore_l": 52, "fore_r": 70, "fist_r": 1, "hips_at": [0, -0.08, 0], "leg_l": [22, 26, 18], "leg_r": [-8, 28, 20], "shin_l": 30, "shin_r": 24}
	var m: Move = Arts.boost("Missing Power", "Gathers herself until she fills the room, for six seconds.", "GIANT", 0.0, 6.0, {"size": 2.0, "damage": 1.4, "knock": 1.3, "taken": 0.6, "speed": 0.9, "tough": true})
	m.anim = Clip.make(0.8, [[0.0, {}], [0.1, small], [0.16, small], [0.32, big, "over"], [0.6, big], [0.8, {}]], {"aims": false})
	return m.at(0.0, func(c: Cast) -> void: c.sound("charge", -4.0)) \
		.at(0.15, func(c: Cast) -> void: c.sound("grow", 1.0)) \
		.at(0.35, func(c: Cast) -> void:
			c.sound("quake", 2.0)
			c.blast({"radius": 6.0, "dmg": 11.0, "knock": 20.0, "lift": 0.6, "sound": ""})
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 6.0, Color("a65bff"), 0.5)
			_break(c, _under(c, 0.0), 4.4, 0.2))


## Mist flies: jump takes her up, and in the air she goes where she looks, or hangs there. Owner's machine only.
func drive(f: Fighter, dt: float) -> bool:
	if f.is_on_floor() or not f.mem.has("ground"):
		f.mem.ground = f.global_position.y
	if not f.has_buff("Mist") or f.state != Fighter.S.FREE or f.dodge_t > 0.0 or f._dash_left > 0.0 or f.flag("root"):
		return false
	var up := f.intent.held & Intent.JUMP != 0
	if f.is_on_floor() and not up:
		return false
	f._buffer.erase(Intent.JUMP)
	f._coyote = 0.0
	f._air_jumps = 1 # Still there when she is herself again.
	var walk := f.cast.move.pace(f.cast.slot) if f.cast else 1.0
	var pitch := signf(f.intent.pitch) * maxf(absf(f.intent.pitch) - 0.2, 0.0) # The usual view is a little downwards.
	var climb := f.intent.move.dot(Vector3(-sin(f.intent.yaw), 0, -cos(f.intent.yaw))) * sin(pitch) * speed * f.stat("speed")
	if up:
		climb = RISE
	elif f.pad and f.pad.sinks():
		climb = -RISE
	climb = clampf(climb, -RISE, RISE * clampf((float(f.mem.ground) + CEILING - f.global_position.y) / 2.0, 0.0, 1.0))
	var flat := Vector3(f.velocity.x, 0, f.velocity.z).move_toward(f.intent.move * speed * f.stat("speed") * walk, 60.0 * f.stat("grip") * dt)
	f.velocity = Vector3(flat.x, move_toward(f.velocity.y, climb, 60.0 * dt), flat.z)
	f._fall = 0.0
	return true


## Computer players float a little above the floor, and over the edge back up.
func bot_holds(f: Fighter) -> int:
	return Intent.JUMP if f.has_buff("Mist") and f.global_position.y < float(f.mem.get("ground", f.global_position.y)) + 1.5 else 0


## Mountains from afar, fire and chains up close. Mist takes her across the room, or away when it gets too much.
func habits(f: Fighter, b: Bot) -> void:
	var hurt := Bot.life(f) < 0.3
	var giant := f.has_buff("Missing Power")
	b.want = {1: 1.8 if b.far > 6.0 else 0.2, 2: 0.0 if giant else (3.0 if hurt and b.near < 5.0 else (1.2 if b.far > 7.0 else 0.0)), 4: 1.6, 5: 1.5}
	b.from[2] = Vector2(0.0, 20.0)
	b.from[3] = Vector2(0.0, 7.0)
	if hurt and f.has_buff("Mist"):
		b.go = b.away()


## Her outline in the skirt, [height, radius]: chains lie on it instead of hanging through it.
const SHELL: PackedVector2Array = [Vector2(0.26, 0.36), Vector2(0.55, 0.27), Vector2(0.72, 0.19), Vector2(0.84, 0.105), Vector2(1.05, 0.1)]


func dress(f: Fighter, body: Body) -> void:
	body.attach(Props.gourd(), "DEF-hand.L")
	var iron := Kit.matte(Color("c3c6cf"), 0.35)
	# The chains modelled onto her are one stiff piece with her clothes. Swapped for the same ones with physics.
	for m: MeshInstance3D in body.model.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var was := m.mesh.surface_get_material(i)
			if was and was.resource_name == "Material34":
				var gone := StandardMaterial3D.new()
				gone.albedo_color = Color(0, 0, 0, 0)
				gone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				gone.alpha_scissor_threshold = 1.0
				m.set_surface_override_material(i, gone)
	for side: Array in [["L", 0.369], ["R", -0.367]]:
		_loop(body, "DEF-forearm." + side[0], Vector3(side[1], 1.045, -0.015), 0.036, Vector3(0, 0, 90), iron)
		_chain(body, "DEF-forearm." + side[0], Vector3(side[1], 1.045, -0.05), iron, 7)
	_loop(body, "DEF-hips", Vector3(-0.022, 0.842, 0.1), 0.022, Vector3(40, 0, 0), iron)
	_loop(body, "DEF-hips", Vector3(-0.047, 0.849, -0.055), 0.022, Vector3(-40, 0, 0), iron)
	_chain(body, "DEF-hips", Vector3(-0.022, 0.825, 0.112), iron, 6)
	var belt := _chain(body, "DEF-hips", Vector3(-0.028, 0.825, 0.112), iron, 17)
	belt.to = Rope.follow(body, "DEF-hips", Vector3(-0.055, 0.838, -0.066))
	# The one she fights with: a weight on a long chain from her right fist.
	var flail := Flail.make_flail(body, "DEF-hand.R", _fist(body), Rope.links(0.125, 0.062, 0.0105, Kit.matte(Color("8f939b"), 0.35)), 30, 0.088) # About as long as her swing reaches.
	flail.shell = SHELL
	flail.weight = Kit2.part(Kit2.ball(0.12), Kit.matte(Color("d9a441"), 0.4))
	flail.weight.top_level = true
	flail.weight.layers = 2
	flail.weight.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	flail.weight_size = 0.12
	flail.add_child(flail.weight)
	f.set_meta("flail", flail)


func _fist(body: Body) -> Vector3:
	return body.poser.sk.get_bone_global_rest(body.poser._find("DEF-hand.R")).origin + Vector3(-0.07, -0.02, 0.02)


func _chain(body: Body, bone: String, at: Vector3, iron: Material, count: int) -> MultiMeshInstance3D:
	var r := Rope.hang(body, bone, at, Rope.links(0.044, 0.022, 0.0037, iron), count, 0.0315)
	r.rigid = true
	r.shell = SHELL
	return r


func _loop(body: Body, bone: String, at: Vector3, r: float, turn: Vector3, iron: Material) -> void:
	var rest := body.poser.sk.get_bone_global_rest(body.poser._find(bone))
	var s := body.socket(bone)
	var ring := Kit2.part(Kit2.hoop(r - 0.007, r), iron)
	ring.layers = 2
	s.add_child(ring)
	ring.transform = (rest * s.transform).affine_inverse() * Transform3D(Basis.from_euler(turn * PI / 180.0), at)


## Every machine: the swaying, the mist, a giant's steps, and the weight on the chain.
func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	Seismic.rehearse(f.arena)
	_sway(f, dt)
	var mist := f.has_buff("Mist") and f.alive()
	if mist and not f.has_meta("mist"):
		f.set_meta("mist", Mist.wrap(f, Color(0.93, 0.84, 0.89, 0.42)))
	if f.has_meta("mist"):
		for m: GPUParticles3D in f.get_meta("mist"):
			m.emitting = mist
	if f.mem.get("misty", false) and not mist and f.alive(): # Herself again.
		Sfx.at("sfx/suika/reform", f.center(), -2.0)
		f.arena.fx.smoke(f.center(), 1.0, Color(0.95, 0.8, 0.85, 0.4), 12, 0.8)
	f.mem.misty = mist
	var giant := f.has_buff("Missing Power") and f.alive()
	if giant:
		_stomp(f, dt)
	elif f.mem.get("giant", false) and f.alive():
		Sfx.at("sfx/suika/reform", f.center(), 0.0, 0.75)
		f.arena.fx.smoke(f.center(), 1.4, Color(0.95, 0.8, 0.85, 0.4), 16, 0.9)
	f.mem.giant = giant
	_throw(f)


## Standing still is the hardest part.
func _sway(f: Fighter, dt: float) -> void:
	f.mem.reel = float(f.mem.get("reel", f.seat * 1.7)) + dt
	var a := sin(float(f.mem.reel) * 1.5)
	var b := sin(float(f.mem.reel) * 2.3 + 1.0)
	var s := f.body.stance
	s.hips = SWAY.hips + Vector3(0, 0, 3.0 * a)
	s.hips_at = SWAY.hips_at + Vector3(-0.035 * a, 0, 0.015 * b)
	s.spine = SWAY.spine + Vector3(3.0 * b, 0, 4.0 * a)
	s.head = SWAY.head + Vector3(-3.0 * b, 0, -8.0 * a)
	s.arm_l = SWAY.arm_l + Vector3(4.0 * b, -6.0 * a, 0)
	s.arm_r = SWAY.arm_r + Vector3(-4.0 * b, 7.0 * a, 0)


## A giant doesn't tiptoe.
func _stomp(f: Fighter, dt: float) -> void:
	var fast := Vector2(f.velocity.x, f.velocity.z).length()
	if not f.grounded() or fast < 1.5:
		return
	f.mem.stride = float(f.mem.get("stride", 0.0)) + fast * dt
	if f.mem.stride > 2.1:
		f.mem.stride = 0.0
		Sfx.at("sfx/suika/stomp", f.global_position, -3.0)
		f.arena.fx.dust(f.global_position, 6)


## The weight goes with the blow: out to where it hits and back through it, or once round her. Then it falls on its own.
func _throw(f: Fighter) -> void:
	var flail: MultiMeshInstance3D = f.get_meta("flail")
	var c := f.cast
	flail.pull = Vector3.INF
	if c == null or c.slot != 0:
		return
	var t := c.t
	var at := Vector3.ZERO # Right, up and ahead of her, in metres.
	var high := height * 0.62
	if c.move == attack[0]:
		if t > 0.54:
			return
		var back := Vector3(0.5, high + 0.75, -0.9)
		var out := Vector3(0.0, high + clampf(c.aim().y + 0.2, -0.1, 0.5) * 3.0, 3.0)
		if t < 0.38:
			at = back.lerp(out, smoothstep(0.12, 0.2, t))
		else:
			at = out.lerp(Vector3(0.45, 0.7, 0.2), smoothstep(0.38, 0.5, t))
	else:
		if t < 0.03 or t > 0.5:
			return
		var turn := deg_to_rad(360.0 * (smoothstep(0.12, 0.46, t) - 0.369)) # In front of her as it hits, at 0.26.
		var far := 2.7 * smoothstep(0.03, 0.16, t)
		at = Vector3(-sin(turn) * far, high + 0.22 * sin(turn * 1.0 + 0.6), cos(turn) * far)
	flail.throw_to(f.global_position + Basis(Vector3.UP, f.intent.yaw) * Vector3(at.x, at.y, -at.z) * f.size())
