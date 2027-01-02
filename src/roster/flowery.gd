extends "res://src/roster/parts/guest.gd"
## Flowery: all charm, no manners. Jarona and Ja-Orange start exactly alike, and only the end of the word tells who is coming: he
## himself, straight ahead, or his friend the mouse, from the side. He moves like an old game, twelve pictures a second.

const Look := preload("res://src/roster/parts/flowery_look.gd")
const Mouse := preload("res://src/roster/parts/glove_mouse.gd")
const Power := preload("res://src/roster/parts/flower_power.gd")
const Chatter := preload("res://src/roster/parts/chatter.gd")
const SUN := Color("ffd23c")
const LEAF := Color("7fc23a")
const PEACH := Color("ff8a5c")

## How long the powers of the seven flowers stay with him.
const POWERED := 10.0
const PUSH := 0.4 ## How much of a blow's knockback gets through to him while he has the power.
const HEALS_TO := 0.5 ## Share of his health he has at least once he asks for it.
## The speed dash: twelve metres and a half.
const DASH := 48.0
const DASH_FOR := 0.26

const COIL := {"hips": [-14, 34], "spine": [14, 14], "chest": [12, 10], "head": [-10, -50], "hips_at": [0, -0.16, -0.16], "leg_r": [104, 10], "shin_r": 132, "foot_r": 20, "leg_l": [22, 12], "shin_l": 44, "foot_l": -10,
	"arm_r": [-46, 34], "fore_r": 60, "arm_l": [96, 20], "fore_l": 30, "fist_l": 0.0, "fist_r": 1.0}
const FLYING := {"hips": [-34, 26], "spine": [16, 0], "chest": [10, 0], "head": [18, -24], "hips_at": [0, 0.2, 0.1], "leg_r": [60, 4], "shin_r": 0, "foot_r": -16, "leg_l": [66, 14], "shin_l": 128, "foot_l": 30,
	"arm_r": [-52, 40], "fore_r": 16, "arm_l": [40, 66], "fore_l": 46, "fist_l": 1.0, "fist_r": 1.0}
const LANDING := {"hips": [10, 0], "spine": [18, 0], "head": [-20, 0], "hips_at": [0, -0.26, 0], "leg_r": [62, 8], "shin_r": 74, "leg_l": [-22, 10], "shin_l": 60, "arm_l": [10, 70], "arm_r": [-30, 60], "fore_l": 20, "fore_r": 20}
const SPRINT := {"hips": [30, 0], "spine": [20, 0], "chest": [10, 0], "head": [-46, 0], "hips_at": [0, -0.14, 0], "arm_l": [-62, 22], "arm_r": [-62, 22], "fore_l": 6, "fore_r": 6, "fist_l": 0.0, "fist_r": 0.0}

static var _KICK := Clip.make(0.8, [[0.0, FLYING], [0.42, FLYING, "line"], [0.52, LANDING], [0.8, {}]], {"aims": false})
## The end of it, from the moment he is in them or has flown far enough.
static var _KICKED := Clip.make(0.5, [[0.0, FLYING], [0.16, FLYING, "line"], [0.26, LANDING], [0.34, LANDING], [0.5, {}]], {"aims": false})
## What he does when it was the mouse's turn: up out of the crouch and a finger at them.
static var _FOOLED := Clip.make(0.5, [[0.0, COIL], [0.07, {"chest": [6, 26], "arm_r": [94, 4], "fore_r": 0, "two_r": 0.5, "arm_l": [-20, 44], "fore_l": 92, "fist_l": 1, "head": [-2, -22, 8]}],
	[0.38, {"chest": [6, 26], "arm_r": [96, 4], "fore_r": 0, "two_r": 0.5, "arm_l": [-20, 44], "fore_l": 92, "fist_l": 1, "head": [-2, -22, 8]}], [0.5, {}]])

var _strong_kick: Move
var _strong_mouse: Move


func setup() -> void:
	guest("FLOWERY", "All smiles. Look behind you.", "Trickster", Weight.LIGHT, SUN, 1.84, 0.4)
	tough = 100.0
	stance = {"hips": Vector3(0, -14, 3), "spine": Vector3(-2, 4, -2), "chest": Vector3(-4, 6, 0), "head": Vector3(2, 8, 5), "arm_l": Vector3(-14, 40, 0), "fore_l": Vector3(88, 0, 0), "arm_r": Vector3(10, 14, 0), "fore_r": Vector3(26, 0, 0),
		"leg_l": Vector3(12, 8, 10), "leg_r": Vector3(-6, 9, 16), "shin_l": Vector3(12, 0, 0), "shin_r": Vector3(8, 0, 0), "foot_l": Vector3(-2, 0, 0), "foot_r": Vector3(-4, 0, 0), "hips_at": Vector3(0, -0.02, 0),
		"fist_l": Vector3(1, 0, 0), "fist_r": Vector3(0, 0, 0)}
	gait = {"fps": 12.0, "stride": 3.7, "leg": 52.0, "knee": 92.0, "lift": 0.09, "lean": 17.0, "twist": 14.0, "sway": 5.0, "arm": 58.0, "elbow": 70.0, "spread": 16.0}
	sounds = {"punch": "sfx/flowery/slap", "punch_heavy": "sfx/flowery/heel", "launch": "", "dash": "sfx/flowery/gust", "whoosh": "", "jump": "sfx/flowery/hop", "ult_start": "sfx/flowery/ask"}
	attack = [_step_dance(0), _step_dance(1), _sweep(), _axe_kick()]
	special = _jarona(false)
	trick = _speed_dash()
	power = _jarona(true)
	_strong_kick = _jarona(false, true)
	_strong_mouse = _jarona(true, true)
	gadget = _roots()
	ult = Arts.shout(Arts.ult(_lend_me_your_power()), "LEND ME YOUR POWER!", 0.0, 1.3)
	for m: Move in attack + [gadget]: # Whoever these kill falls down on the spot.
		m.drops = true


func dress(f: Fighter, body: Body) -> void:
	f.set_meta("look", Look.on(body))
	f.set_meta("power", Power.on(f, body))
	f.set_meta("chatter", Chatter.on(f))
	for m in body.materials:
		m.metallic_specular = 0.15
		m.emission_enabled = true # Painted shadows already: a little of his own light keeps his colours clear in dark bars.
		m.emission = Color.BLACK
		m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.22


func pick(f: Fighter, slot: int, step: int) -> Move:
	if f.has_buff("flower_power"):
		if slot == 1:
			return _strong_kick
		if slot == 4:
			return _strong_mouse
	return super(f, slot, step)


## He has something to say about most of what lands, once he is done shouting.
func on_hit(f: Fighter, _victim: Fighter, tag: String) -> void:
	var talk: Node = f.get_meta("chatter")
	match tag:
		"kick": talk.remark("kick_hit", 0.6, 1.8)
		"mouse": talk.remark("mouse_hit", 0.7, 1.8)
		"roots": talk.remark("roots_hit", 0.5, 2.2)
		_:
			if f.cast and f.cast.slot == 0:
				talk.remark("hit", 0.5)


## Of what he leaves behind him: his own colours, or those of all seven.
static func _color(c: Cast, i: int) -> Color:
	return Power.COLORS[posmod(i, 7)] if c.f.has_buff("flower_power") else [SUN, PEACH, LEAF][posmod(i, 3)]


static func _petals(c: Cast, at: Vector3, count := 8, dir := Vector3.UP, speed := 4.0) -> void:
	for k: Color in [SUN, PEACH]:
		c.fx().burst(at, {"count": count, "dir": dir, "spread": 50.0, "speed": speed, "color": k, "size": 0.13, "life": 0.6, "gravity": 3.0, "add": false})


## Exactly where he looks. On the floor there is no down, so there a look at the ground is a level kick.
static func _kick_way(c: Cast) -> Vector3:
	var a := c.aim().normalized()
	if absf(a.y) < 0.06 or (a.y < 0.0 and c.f.is_on_floor()):
		return c.flat()
	return a


## Bots and ultimates don't run off the map. True if there is nothing to stand on ahead.
static func _edge(c: Cast, way: Vector3) -> bool:
	var p := c.f.global_position + way * 1.8 + Vector3.UP
	return c.arena.ray(p, p + Vector3.DOWN * 12.0).is_empty()


# --- Mouse 1: quick, quick, slow, slow ---------------------------------------------------------------------------------

const DANCE := "Quick, quick, slow, slow: a petal, another petal, a heel round the ankles, and the same heel from above."


## A new picture just before a blow lands. The blow stops him for a moment, and he would stand through that still winding up.
static func _picture(c: Cast) -> void:
	c.f.body._since = maxf(c.f.body._since, 1.0 / 12.0)


## The backs of his hands, flicked out from the hip while he turns his shoulders like a dancer.
func _step_dance(i: int) -> Move:
	var wind := {"chest": [0, 38, 6], "spine": [0, 10], "head": [0, -30, 10], "arm_r": [70, -46], "fore_r": 96, "fist_r": 0.1, "arm_l": [-20, 36], "fore_l": 70}
	var flick := {"chest": [6, 10, -6], "spine": [8, 6], "head": [-6, -4, -8], "arm_r": [90, 2], "fore_r": 0, "hand_r": -34, "fist_r": 0, "arm_l": [10, 34], "fore_l": 100}
	var clip := Clip.make(0.3, [[0.0, wind], [0.03, wind], [0.07, flick, "in"], [0.125, flick, "line"],
		[0.17, {"chest": [-2, -26, -8], "spine": [2, -10], "head": [0, 32, -12], "arm_r": [86, 56], "fore_r": 6, "hand_r": -20, "fist_r": 0, "arm_l": [26, 26], "fore_l": 100}], [0.21, {"chest": [-2, -26, -8], "spine": [2, -10], "head": [0, 32, -12], "arm_r": [84, 58], "fore_r": 10, "hand_r": -10, "fist_r": 0, "arm_l": [26, 26], "fore_l": 100}], [0.3, {}]])
	var way := 1.0 if i == 0 else -1.0
	return blow("Right Petal" if i == 0 else "Left Petal", DANCE, "PETAL", 0.3, 0.21, 2.4, clip.mirrored() if i == 1 else clip) \
		.at(0.02, func(c: Cast) -> void: c.f.get_meta("chatter").grunt("swing", 0.6)) \
		.at(0.07, _picture) \
		.at(0.09, func(c: Cast) -> void:
			c.melee({"dmg": 4.0, "knock": 2.0, "lift": 0.35, "reach": 2.6, "sound": "sfx/flowery/slap"})
			c.fx().slash(c.f, SUN, 2.4, 50.0 * way, -70.0 * way, -8.0 * way, 0.16)
			_petals(c, c.f.center() + c.flat() * 1.1, 3, c.flat(), 5.0)
			c.sound("petal_swing", -4.0, 1.15))


## Down on one knee and all the way round with the other leg out.
func _sweep() -> Move:
	var tuck := {"hips_at": [0, -0.3, 0], "hips": [10, -20], "spine": [18, -16], "chest": [8, -14], "head": [-22, 40], "leg_l": [66, 10], "shin_l": 112, "foot_l": 10, "leg_r": [40, 16], "shin_r": 96, "arm_l": [40, 40], "arm_r": [30, 60], "fore_l": 50, "fore_r": 40}
	var out := {"hips_at": [0, -0.42, 0], "hips": [0, 0, 8], "spine": [20, 10], "chest": [6, 14], "head": [-22, -10], "leg_l": [78, 14], "shin_l": 128, "foot_l": 18, "leg_r": [58, 34], "shin_r": 2, "foot_r": -10, "arm_l": [60, 50], "arm_r": [-30, 66], "fore_l": 20, "fore_r": 16}
	return pirouette(blow("Thorn Heel", DANCE, "HEEL", 0.52, 0.38, 2.5, Clip.make(0.52, [[0.0, {}], [0.08, tuck], [0.14, out, "in"], [0.34, out, "line"], [0.52, {}]], {"aims": false})), 0.08, 0.36) \
		.at(0.16, _picture) \
		.at(0.18, func(c: Cast) -> void:
			c.melee({"dmg": 6.0, "knock": 4.0, "lift": 0.7, "reach": 2.7, "arc": 360.0, "height": 1.8, "sound": "sfx/flowery/ankle"})
			c.fx().slash(c.f, PEACH, 2.6, -160.0, 20.0, 0.0, 0.2, 0.16)
			c.fx().slash(c.f, SUN, 2.6, 20.0, 200.0, 0.0, 0.24, 0.16)
			_petals(c, c.f.global_position + Vector3.UP * 0.25, 7, Vector3.UP, 5.0)
			c.sound("sweep", -1.0))


## Straight up past his ear, a smile, and down on somebody's shoulder.
func _axe_kick() -> Move:
	var up := {"hips_at": [0, 0.03, -0.04], "hips": [-14, 0], "spine": [10, 0], "chest": [6, 0], "head": [6, 0, 12], "leg_r": [142, 4], "shin_r": 4, "foot_r": -16, "leg_l": [-12, 6], "shin_l": 8, "foot_l": 26, "arm_l": [20, 84], "arm_r": [-10, 80], "fore_l": 14, "fore_r": 14}
	var down := {"hips_at": [0, -0.08, 0.16], "hips": [12, 0], "spine": [10, 0], "chest": [8, 0], "head": [-24, 0], "leg_r": [58, 4], "shin_r": 2, "foot_r": -22, "leg_l": [-26, 8], "shin_l": 34, "foot_l": 20, "arm_l": [-40, 50], "arm_r": [-44, 56], "fore_l": 20, "fore_r": 20}
	return blow("Thorn Heel", DANCE, "HEEL", 0.68, 0.48, 2.4, Clip.make(0.68, [[0.0, {}], [0.14, up], [0.19, up, "line"], [0.235, down, "in"], [0.48, down], [0.68, {}]])) \
		.at(0.08, func(c: Cast) -> void:
			c.f.get_meta("chatter").grunt("heel", 0.75)
			c.sound("heel_swing", -3.0)) \
		.at(0.23, _picture) \
		.at(0.25, func(c: Cast) -> void:
			c.melee({"dmg": 9.5, "knock": 13.0, "lift": 0.4, "reach": 2.6, "arc": 90.0, "sound": "sfx/flowery/heel"})
			c.fx().slash(c.f, SUN, 2.6, -80.0, 50.0, 88.0)
			_petals(c, c.f.center() + c.flat() * 1.2, 9, Vector3.DOWN + c.flat(), 6.0)
			c.sound("stamp", -5.0)
			c.f.body.squash(-0.16))


# --- Moves -----------------------------------------------------------------------------------------------------------

## Jarona and Ja-Orange. Up to GO both are the same to the eye and to the ear, "Ja-" included; keep it that way. Hold to wind up,
## let go to say it. Dodging out of it before GO costs next to nothing: that is the third thing it can turn out to be.
func _jarona(orange: bool, strong := false) -> Move:
	var wound := 0.03 if strong else 0.06
	var say := wound + 0.018 # The tick after it at the earliest, or he would say it before he is let go.
	var go := say + (0.085 if strong else 0.18) # The recordings part about a fifth of a second in. With all the power there is no time for that.
	var full := 0.2 if strong else 0.5
	var more := 1.35 if strong else 1.0
	var slot := 4 if orange else 1
	var shiver := COIL.duplicate()
	shiver.merge({"spine": [17, 17], "chest": [15, 13], "hips_at": [0.02, -0.19, -0.19], "leg_r": [110, 14], "arm_r": [-54, 40]}, true)
	var keys := [[0.0, COIL if strong else {}], [0.05, COIL]] # At once: there is only time for two or three pictures.
	for i in 16:
		keys.append([0.05 + 0.085 * (i + 1), shiver if i % 2 == 0 else COIL, "hold"])
	var m := Move.new("Ja-Orange", "Starts exactly like Jarona, but an orange mouse with a huge boxing glove jumps in from the side instead.") if orange \
		else Move.new("Jarona", "Hold to wind up, let go to fly in foot first, wherever you look, up in the air too. Dodge out of it to fake: it is ready again at once.")
	m.time(go + (0.5 if orange else 0.68), go + (0.18 if orange else 0.48)) \
		.with({"cooldown": (2.4 if strong else 8.0) if orange else (1.5 if strong else 5.0), "reach": 13.0 if orange else 6.5 * more, "reach_min": 1.0, "walk": 0.25, "hold": wound, "hold_max": full, "hover": true,
			"icon": "MOUSE" if orange else "KICK", "anim": Clip.make(1.45, keys, {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void: c.sound("coil", -2.0)) \
		.during(0.02, say, func(c: Cast, dt: float) -> void: # Goes on for as long as he holds it.
			c.data.wait = c.data.get("wait", 0.0) - dt
			if c.data.wait <= 0.0:
				c.data.wait = 0.17
				c.data.turn = c.data.get("turn", 0) + 1
				var foot := c.f.global_position + Vector3.UP * 0.5 + c.flat() * 0.3
				c.fx().ring(foot, 0.7 + c.charge, _color(c, c.data.turn) if strong else SUN, 0.16, c.flat())
				_petals(c, foot, 2 + int(4.0 * c.charge), Vector3.UP, 2.5)
				c.sound("wind", -8.0, 0.8 + 0.8 * c.charge)) \
		.at(say, func(c: Cast) -> void:
			c.voice("orange" if orange else ("jarona_strong" if strong else "jarona"))
			c.f.body.squash(-0.2)
			c.fx().ring(c.f.center(), 1.8 + c.charge, SUN, 0.22, c.flat())
			c.fx().light(c.f.center(), SUN, 5.0, 5.0, 0.2)) \
		.after(func(c: Cast) -> void:
			if not c.data.has("gone"):
				_kidding.call_deferred(c, slot)) # The dodge that ended it only begins after this.
	if orange:
		return m.at(go, func(c: Cast) -> void:
			c.data.gone = true
			c.f.body.play(_FOOLED)
			c.f.body.squash(0.2)
			var side := 90.0 if c.rng.randf() < 0.5 else -90.0
			Mouse.call_in(c, _mark(c, 22.0), Kit.aim_floor(c, 9.0), side, 0.34 if strong else 0.44, {"dmg": (13.0 + 7.0 * c.charge) * more, "knock": (14.5 + 6.0 * c.charge) * more, "lift": 0.45, "sound": "sfx/flowery/glove_hit", "word": "SQUEAK!", "tag": "mouse"}))
	return m.at(go, func(c: Cast) -> void:
			c.data.gone = true
			c.data.way = _kick_way(c)
			c.data.until = go + 0.2 + 0.16 * c.charge
			c.f.body.play(_KICK)
			c.f.body.squash(0.2)
			c.dash(c.data.way * 34.0 * more, 0.2 + 0.16 * c.charge, false)
			if absf(c.data.way.y) < 0.01:
				c.hop(1.5)
			c.fx().dust(c.f.global_position, 12, -c.data.way)
			c.fx().ring(c.f.center(), 1.6 + c.charge, SUN, 0.25, c.data.way)
			c.sound("kick_go", 0.0, 1.1 - 0.2 * c.charge)) \
		.during(go, go + 0.42, func(c: Cast, _dt: float) -> void:
			if not c.data.has("until") or c.data.has("met"):
				return
			if c.t > c.data.until:
				c.data.met = true
				c.f.body.play(_KICKED)
				if c.data.way.y > 0.01: # He doesn't go on into the sky.
					c.dash(c.data.way * Vector3(1, 0, 1) * 10.0, 0.02)
					c.hop(c.data.way.y * 7.0)
				return
			if c.data.way.y < -0.01 and c.f.is_on_floor(): # Down as far as there is, then along it.
				c.data.way = c.flat() if absf(c.data.way.y) > 0.97 else Vector3(c.data.way.x, 0, c.data.way.z).normalized()
				c.dash(c.data.way * 34.0 * more, c.data.until - c.t, false)
				c.fx().dust(c.f.global_position, 8, c.data.way)
			c.f.body.turner.rotation.x = asin(clampf(c.data.way.y, -1.0, 1.0)) * 0.8 # Foot first, whichever way that is.
			c.f.facing = atan2(-c.data.way.x, -c.data.way.z)
			var tick := Engine.get_physics_frames()
			if tick % (2 if strong else 4) == 0:
				c.f.get_meta("look").ghost(c.fx(), _color(c, tick / 2) if strong else SUN, 0.32 if strong else 0.22)
				_petals(c, c.f.center(), 2, -c.data.way, 5.0)
			if c.f.bot and c.data.way.y < 0.2 and _edge(c, (c.data.way * Vector3(1, 0, 1)).normalized()):
				c.dash(Vector3.ZERO, 0.02, false)
			var hit_ := c.melee({"dmg": (13.0 + 8.0 * c.charge) * more, "knock": (14.0 + 7.0 * c.charge) * more, "lift": 0.42, "reach": 1.7 * more, "arc": 160.0, "dir": c.data.way, "tag": "kick", "sound": "sfx/flowery/kick_hit", "word": "FULL BLOOM!" if c.charge > 0.9 else ""})
			if not hit_.is_empty(): # He stops in them, not behind them.
				c.data.met = true
				c.f.body.play(_KICKED)
				c.dash(c.data.way * 5.0, 0.1))


## Called off by a dodge of his own, not by somebody's fist or a fall off the map.
static func _kidding(c: Cast, slot: int) -> void:
	if not is_instance_valid(c.f) or not c.f.alive() or c.f.dodge_t <= 0.0:
		return
	c.f.cooldowns[slot] = minf(c.f.cooldowns[slot], 0.5)
	c.voice("kidding")
	c.fx().word("JA-ST KIDDING", c.f.top() + Vector3.UP * 0.3, SUN, 0.9, 0.7)


## Straight through the room, the way he is running, or where he looks.
func _speed_dash() -> Move:
	var anim := Clip.make(0.44, [[0.0, SPRINT], [0.3, SPRINT, "line"], [0.44, {}]], {"aims": false})
	# His legs go round like a wheel.
	for i in 4:
		var p := SPRINT.duplicate()
		p.merge({"leg_l": [70 if i % 2 == 0 else -50, 4], "leg_r": [-50 if i % 2 == 0 else 70, 4], "shin_l": 60 if i % 2 == 0 else 40, "shin_r": 40 if i % 2 == 0 else 60})
		anim.keys.insert(i + 1, Clip.make(1.0, [[0.02 + i * 0.075, p, "hold"]]).keys[0])
	anim.keys[0] = [0.0, anim.keys[1][1], "line"]
	anim.keys[5] = [0.3, anim.keys[4][1], "line"]
	anim.legs = true
	return Move.new("Speed Dash", "Twelve metres in a blink, the way he is running, then quicker for a moment. Any attack cuts it short.").time(0.44, 0.14) \
		.with({"cooldown": 3.2, "reach": 15.0, "reach_min": 5.0, "walk": 0.0, "turn": false, "hover": true, "icon": "DASH", "anim": anim}) \
		.at(0.02, func(c: Cast) -> void:
			var way := c.flat()
			if c.mine():
				if (c.f.pad or c.f.bot) and c.f.intent.move.length() > 0.3:
					way = (c.f.intent.move * Vector3(1, 0, 1)).normalized()
				c.dash(way * DASH, DASH_FOR, false)
				c.f.facing = atan2(-way.x, -way.z)
			c.f.buff("quick_feet", 1.5, {"speed": 1.4})
			c.fx().dust(c.f.global_position, 16)
			c.fx().ring(c.f.center(), 2.2, SUN, 0.28, way)
			_petals(c, c.f.center(), 10, Vector3.UP, 5.0)
			c.f.body.squash(-0.25)
			c.f.get_meta("chatter").grunt("dash", 0.8)
			c.sound("dash_go")) \
		.during(0.02, 0.02 + DASH_FOR, func(c: Cast, _dt: float) -> void:
			var v := c.f.velocity * Vector3(1, 0, 1)
			if v.length() < 5.0:
				return
			if c.f.bot and _edge(c, v.normalized()):
				c.dash(Vector3.ZERO, 0.02, false)
			if Engine.get_physics_frames() % 2 == 0:
				c.f.get_meta("look").ghost(c.fx(), _color(c, Engine.get_physics_frames() / 2), 0.32)
				c.fx().sparks(c.f.global_position + Vector3.UP * 0.15, -v.normalized() + Vector3.UP * 0.3, SUN, 3, 7.0))


static func _mark(c: Cast, far: float) -> Fighter:
	var v := c.target
	return v if is_instance_valid(v) and v.alive() and v.global_position.distance_to(c.f.global_position) < far else null


## Holds them where they are for a moment, so that a kick or a mouse finds them.
func _roots() -> Move:
	return Move.new("All Flowers Have Roots", "Roots break out of the floor where he aims and hold whoever stands there.").time(0.6, 0.45) \
		.with({"cooldown": 9.0, "reach": 12.0, "walk": 0.2, "icon": "ROOTS", "anim": Clip.make(0.6, [[0.0, {}], [0.1, {"spine": [-10, 0], "head": [-6, 0], "leg_r": [86, 8], "shin_r": 100, "leg_l": [0, 6], "shin_l": 8, "arm_l": [120, 50], "arm_r": [120, 50], "fore_l": 40, "fore_r": 40, "fist_l": 0}],
			[0.17, {"spine": [22, 0], "chest": [12, 0], "head": [-24, 0], "hips_at": [0, -0.24, 0], "leg_r": [48, 10], "shin_r": 66, "leg_l": [30, 12], "shin_l": 70, "arm_l": [30, 60], "arm_r": [30, 60], "fore_l": 10, "fore_r": 10, "fist_l": 0}, "in"],
			[0.44, {"spine": [20, 0], "chest": [12, 0], "head": [-24, 0], "hips_at": [0, -0.22, 0], "leg_r": [46, 10], "shin_r": 64, "leg_l": [30, 12], "shin_l": 68, "arm_l": [34, 60], "arm_r": [34, 60], "fore_l": 10, "fore_r": 10, "fist_l": 0}], [0.6, {}]], {"aims": false})}) \
		.at(0.2, func(c: Cast) -> void:
			var at := Kit.aim_floor(c, 13.0)
			c.f.body.squash(-0.25)
			c.fx().dust(c.f.global_position, 10)
			c.sound("stamp", -5.0, 1.2)
			Sfx.at("sfx/flowery/creep", at, -5.0) # Something is on its way down there.
			c.voice("roots")
			Kit.warn(c, at, 2.1, 0.45, LEAF)
			c.thing({"at": at, "life": 0.45, "end": func(th: Thing) -> void:
				c.blast({"at": th.global_position + Vector3.UP * 0.8, "radius": 2.0, "dmg": 8.0, "knock": 0.5, "lift": 0.0, "stun": 0.3, "melee": false, "flurry": true, "tag": "roots", "sound": "sfx/flowery/root_hit", "key": th.key, "buff": ["rooted", 1.2, {"root": true, "color": LEAF}]})
				_grow(c, th.global_position)
				Sfx.at("sfx/flowery/root_grow", th.global_position, 2.0)}))


## Eight roots round the place. Each winds up out of the floor by itself, twelve pictures a second, round whoever stands there.
static func _grow(c: Cast, at: Vector3) -> void:
	var bark := Kit.matte(Color("4a3020"))
	var green := Kit.matte(LEAF.darkened(0.2))
	for i in 8:
		var root := _root(i, bark, green)
		c.fx().add_child(root)
		root.global_position = at
		root.visible = false
		var t := root.create_tween()
		t.tween_interval((i * 3 % 8) / 40.0 + 0.001) # Not all at once.
		t.tween_callback(root.show)
		for x: float in [0.3, 0.7, 1.12, 0.95, 1.0]:
			t.tween_callback(root.set_scale.bind(Vector3(1, x, 1)))
			t.tween_interval(1.0 / 12.0)
		t.tween_interval(0.68)
		for x: float in [0.8, 0.45, 0.15]:
			t.tween_callback(root.set_scale.bind(Vector3(1, x, 1)))
			t.tween_interval(1.0 / 12.0)
		t.tween_callback(root.queue_free)
	c.fx().dust(at, 14)
	c.fx().burst(at + Vector3.UP * 0.1, {"count": 16, "dir": Vector3.UP, "spread": 40.0, "speed": 5.5, "color": Color("4a3020"), "size": 0.12, "life": 0.6, "gravity": 14.0, "add": false})
	_petals(c, at + Vector3.UP * 0.4, 8)


## One root: thick at the floor, winding inward, with two leaves and a green tip.
static func _root(i: int, bark: Material, green: Material) -> Node3D:
	const PARTS := 7
	var n := Node3D.new()
	var angle := TAU * i / 8.0 + 0.3 * sin(i * 7.0)
	var out := 1.45 if i % 2 == 0 else 1.0
	var tall := 1.35 if i % 2 == 0 else 1.05
	var turn := 0.9 if i % 4 < 2 else -0.9
	var from := Vector3.BACK.rotated(Vector3.UP, angle) * out + Vector3.DOWN * 0.1
	for k in PARTS:
		var x := (k + 1.0) / PARTS
		var to := Vector3.BACK.rotated(Vector3.UP, angle + turn * x * x + 0.1 * sin(x * 9.0 + i)) * (out - 0.6 * x * x + 0.07 * sin(x * 8.0 + i)) + Vector3.UP * tall * sin(x * 1.75)
		var up := (to - from).normalized()
		var thick := lerpf(0.13, 0.02, x - 1.0 / PARTS)
		var bit := Kit2.part(Kit2.tube(thick, lerpf(0.13, 0.02, x), from.distance_to(to) + 0.03, 7), green if k == PARTS - 1 else bark, (from + to) * 0.5)
		bit.basis = Basis(Quaternion(Vector3.UP, up))
		n.add_child(bit)
		if k == 2 or k == 4:
			var leaf := Kit2.part(Kit2.ball(0.1), green, to + up.cross(Vector3.UP).normalized() * 0.12)
			leaf.basis = Basis(Quaternion(Vector3.UP, up)) * Basis.from_scale(Vector3(1.3, 0.25, 0.7))
			n.add_child(leaf)
		from = to
	return n


## The seven flowers give him their souls, one by one. With all of them inside he floats and shines, and both Jaronas are quicker,
## stronger and back almost at once. Whoever throws him out of it early only spares himself the blast.
func _lend_me_your_power() -> Move:
	const FULL := 2.45
	var ask := {"spine": [-8, 0], "chest": [-12, 0], "head": [-20, 0], "arm_l": [58, 74], "arm_r": [58, 74], "fore_l": 24, "fore_r": 24, "fist_l": 0, "fist_r": 0, "leg_l": [10, 6], "shin_l": 26, "leg_r": [-4, 6], "shin_r": 44, "foot_l": 30, "foot_r": 34}
	var more := ask.duplicate()
	more.merge({"chest": [-16, 0], "head": [-26, 0], "arm_l": [66, 82], "arm_r": [66, 82], "shin_l": 34, "shin_r": 54}, true)
	var curl := {"spine": [26, 0], "chest": [20, 0], "head": [18, 0], "arm_l": [50, -14], "arm_r": [50, -14], "fore_l": 120, "fore_r": 120, "fist_l": 1, "fist_r": 1, "leg_l": [70, 6], "shin_l": 100, "leg_r": [62, 6], "shin_r": 104}
	var burst := {"spine": [-16, 0], "chest": [-20, 0], "head": [-24, 0], "arm_l": [96, 84], "arm_r": [96, 84], "fore_l": 4, "fore_r": 4, "fist_l": 0, "fist_r": 0, "leg_l": [6, 18], "shin_l": 10, "leg_r": [2, 18], "shin_r": 16, "foot_l": 34, "foot_r": 34}
	return Move.new("Lend Me Your Power", "The souls of seven flowers go into him, and he is back to half health if he had less. For ten seconds he floats, and Jarona and Ja-Orange are faster, stronger and ready again almost at once, and blows hardly move him.").time(FULL + 0.55, FULL + 0.25) \
		.with({"reach": 9.0, "walk": 0.35, "hover": true, "icon": "POWER", "anim": Clip.make(FULL + 0.55, [[0.0, {}], [0.25, ask], [0.8, more], [1.35, ask], [1.9, more], [FULL - 0.2, curl], [FULL - 0.06, curl], [FULL - 0.02, burst, "in"], [FULL + 0.35, burst], [FULL + 0.55, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.buff("asking", FULL, {"taken": 0.5, "push": PUSH})
			_recover(c)
			c.f.get_meta("power").gather(c)) \
		.at(FULL, func(c: Cast) -> void:
			_powered(c)
			c.blast({"radius": 5.0, "through": true, "dmg": 14.0, "knock": 17.0, "lift": 0.45, "sound": "sfx/flowery/burst_hit"})
			for i in 7:
				c.fx().ring(c.f.center(), 2.0 + i * 0.6, Power.COLORS[i], 0.3 + i * 0.05)
				c.fx().burst(c.f.center(), {"count": 10, "dir": Vector3.UP, "spread": 180.0, "speed": 9.0, "color": Power.COLORS[i], "size": 0.15, "life": 0.7, "gravity": 3.0})
			c.fx().dust(c.f.global_position, 20)
			c.f.body.squash(-0.3)
			c.sound("powered", 3.0)
			c.sound("bloom", -4.0, 1.1)) \
		.after(func(c: Cast) -> void: _powered(c))


## Up to half of his health. More than that stays as it is.
static func _recover(c: Cast) -> void:
	var half := c.f.whole() * HEALS_TO
	if not c.f.alive() or c.f.health >= half:
		return
	c.fx().burst(c.f.center(), {"count": 24, "dir": Vector3.UP, "spread": 40.0, "speed": 3.5, "color": LEAF, "size": 0.16, "life": 0.9, "gravity": -2.0, "box": 0.6})
	c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 1.8, LEAF, 0.4)
	if c.arena.host():
		c.arena.set_health.rpc(c.f.seat, half)


static func _powered(c: Cast) -> void:
	if c.data.has("full") or not c.f.alive() or c.f.health <= 0.0:
		return
	c.data.full = true
	c.f.get_meta("power").full()
	c.f.buff("flower_power", POWERED, {"speed": 1.2, "gravity": 0.75, "push": PUSH})
	c.f.cooldowns[1] = 0.0
	c.f.cooldowns[4] = 0.0


# --- As a computer player --------------------------------------------------------------------------------------------

## Two kicks from a few steps away are his whole trade, so that is where he stays: in with the dash when he is too far for them, out with it when
## both are gone. With the souls in him he forgets about that and kicks and kicks.
func habits(f: Fighter, b: Bot) -> void:
	var strong := f.has_buff("flower_power")
	var kick := b.wait_for(1) <= 0.3
	var mouse := b.wait_for(4) <= 0.3
	var slow := b.busy(b.goal) or (b.seen(b.goal)[2] as Vector3).length() < 3.5
	b.from[1] = Vector2(1.0, 14.0 if strong else 11.0)
	b.from[4] = Vector2(1.0, 14.0)
	b.from[2] = Vector2(0.0, 99.0)
	b.want = {1: 12.0 if strong else 4.0, 4: 14.0 if slow else (6.0 if strong else 0.35), # The mouse needs a moment, and so do the roots: for people who aren't going anywhere.
		2: 0.0, 5: (3.0 if slow else 0.3) if b.far > 3.0 else 0.0}
	if (b.doing(1) or b.doing(4)) and b.far > 5.5: # Wound up further, he flies further.
		b.hold = Intent.SPECIAL if b.doing(1) else Intent.POWER
	b.want[3] = 4.0 if Bot.life(f) < 0.5 else 0.35 # It heals him up to half.
	if strong:
		b.keep = Vector2(1.0, 4.5)
		b.want[2] = 8.0 if b.far > 8.0 else 0.0
		b.anywhere = [2]
	elif kick or mouse:
		b.keep = Vector2(4.5, 8.0)
		b.want[2] = 3.0 if b.far > 11.0 and b.far < 24.0 else 0.0
	else:
		b.keep = Vector2(5.5, 9.0)
		b.want[2] = 6.0 if b.near < 4.0 else 0.0
		if b.near < 5.0:
			b.go = b.away()


## His dash is a dodge that goes twelve metres.
func answer(f: Fighter, b: Bot, v: Fighter, slot: int) -> int:
	if slot > 0 and b.can(2) and f.dodge_wait > 0.0 and v.global_position.distance_to(f.global_position) < 6.0 and b.away() != Vector3.ZERO:
		b.go = b.away()
		return Intent.TRICK
	return 0
