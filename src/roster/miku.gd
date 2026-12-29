extends "res://src/roster/parts/guest.gd"
## Vocaloid: every move is one of her songs, and the leek is from the oldest one.

const Hands := preload("res://src/roster/parts/miku_hands.gd")
const Beam := preload("res://src/roster/parts/miku_beam.gd")
const Hair := preload("res://src/roster/parts/hair.gd")
const WIDE := 0.85 ## Of the beam, from its middle.
const PINK := Color("ff4fa0")

const LEEK := Color("7ed957")


func setup() -> void:
	guest("HATSUNE MIKU", "The number one princess in the world.", "Shooter", Weight.LIGHT, Color("39d5cf"), 1.62, 0.38)
	tough = 130.0
	gait = {"kind": "flow", "stride": 3.3, "leg": 46.0, "knee": 76.0, "lift": 0.05, "lean": 9.0, "twist": 10.0, "sway": 4.5, "arm": 40.0, "elbow": 74.0, "spread": 20.0}
	sounds = {"punch": "sfx/miku/leek", "punch_heavy": "sfx/miku/smack", "launch": "sfx/miku/perfect", "whoosh": "sfx/miku/swing", "dash": "sfx/miku/dash", "star": "sfx/miku/sparkle", "ult_start": ""} # Her song opens the ultimate.
	attack = [_beat(0), _beat(1), _beat(2), _beat(3)]
	special = _war()
	trick = Arts.shout(Arts.hear(Arts.hear(Arts.rush("Rolling Girl", "One more time: rolls through everybody.", "ROLL", 5.5, 19.0, 0.5, {"dmg": 8.0, "knock": 13.0, "sound": "sfx/miku/bump"}, {"anim": Clip.make(0.7, _roll(), {"aims": false})}), "once_more"), "roll", 0.06), "ONE MORE TIME!", 0.05, 0.9)
	power = Arts.hear(Arts.spin("Ievan Polkka", "Twirls the leek to the oldest song she knows.", "SPIN", 7.0, 6, 3.0, 1.7, {"icon": "POLKKA", "turn": true, "anim": _twirling()}), "polka") \
		.every(0.14, 0.16, 6, func(c: Cast, i: int) -> void:
			c.shoot({"look": "none", "scale": 0.8, "color": color, "from": c.f.center(), "dir": Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0), "speed": 13.0, "life": 0.8, "dmg": 2.0, "knock": 3.0, "on_tick": _note}))
	power.spans.clear() # The leek goes round, not she.
	gadget = Arts.shout(Arts.hear(Arts.hear(Arts.boost("Po Pi Po", "Vegetable juice: faster feet and faster songs for five seconds.", "JUICE", 12.0, 5.0, {"speed": 1.4, "haste": 1.8}).with({"anim": _drinking()}), "note", 0.0, -2.0), "gulp", 0.12), "PO PI PO", 0.1, 1.0)
	ult = _miku_beam()
	for m: Move in attack + [special, power]: # Whoever these kill falls down on the spot.
		m.drops = true


## A bar of four beats: flick, flick, a turn on her heel, and the leek comes down like a conductor's baton. Each beat is the next note.
func _beat(i: int) -> Move:
	var right := {"hips": [0, -8, 5], "chest": [-4, -32, 6], "spine": [0, -6, 4], "head": [0, 32, -12], "arm_r": [58, 84], "fore_r": 72, "arm_l": [20, 52], "fore_l": 96, "fist_l": 0.4}
	var left := {"hips": [0, 8, -5], "chest": [4, 34, -6], "spine": [2, 8, -4], "head": [-2, -30, 12], "arm_r": [86, -36], "fore_r": 12, "arm_l": [-22, 46], "fore_l": 62, "fist_l": 0.4}
	var info := "One, two, turn, and: hits people with a leek, in time and in tune."
	var clip: Clip
	match i:
		0: clip = Clip.make(0.4, [[0.0, {}], [0.08, right], [0.14, left, "in"], [0.28, left], [0.4, {}]])
		1: clip = Clip.make(0.4, [[0.0, left], [0.07, left.merged({"fore_r": 60}, true)], [0.14, right.merged({"fore_r": 6}, true), "in"], [0.28, right.merged({"fore_r": 6}, true)], [0.4, {}]])
		2:
			var out := {"spine": -4, "chest": [-8, 0, 0], "head": [-10, 0, 10], "arm_r": [20, 92], "fore_r": 4, "arm_l": [150, 26], "fore_l": 50, "fist_l": 0.1}
			clip = Clip.make(0.44, [[0.0, right], [0.07, out], [0.3, out, "line"], [0.44, {}]], {"aims": false})
		_:
			var up := {"hips_at": [0, 0.06, 0], "spine": -8, "chest": [-14, -14], "head": [-6, 10], "arm_r": [190, 10], "fore_r": 30, "arm_l": [-10, 44], "fore_l": 100, "fist_l": 0.6, "leg_l": [8, 6], "leg_r": [-4, 8], "foot_l": 34, "foot_r": 34}
			var down := {"hips_at": [0, -0.12, 0.1], "spine": [10, 6], "chest": [10, 16], "head": [-18, -16, 8], "arm_r": [92, -6], "fore_r": 0, "arm_l": [-10, 44], "fore_l": 100, "fist_l": 0.6, "leg_l": [48, 8, 6], "shin_l": 50, "leg_r": [-24, 8, 12], "shin_r": 10, "foot_r": 24}
			clip = Clip.make(0.64, [[0.0, {}], [0.13, up], [0.19, down, "in"], [0.44, down], [0.64, {}]])
	var last := i == 3
	var m := blow("Leek", info, "LEEK", [0.4, 0.4, 0.44, 0.64][i], [0.29, 0.29, 0.3, 0.46][i], 2.3, clip)
	m.at(0.18 if last else 0.12, func(c: Cast) -> void:
		c.melee({"dmg": [3.6, 3.6, 4.2, 6.6][i], "knock": 13.0 if last else 3.0, "lift": 0.45, "reach": 2.6 if last else 2.5, "arc": 360.0 if i == 2 else 110.0})
		var way := -1.0 if i == 1 else 1.0
		if i == 2:
			c.fx().slash(c.f, LEEK, 2.4, -170.0, 10.0, 4.0)
			c.fx().slash(c.f, LEEK, 2.4, 10.0, 190.0, 4.0)
		else:
			c.fx().slash(c.f, LEEK, 2.5, -60.0 * way, 60.0 * way, 84.0 if last else 8.0 * way)
		_sings(c, ["do", "re", "mi", "sol"][i], -3.0)
		if last: # All of the chord.
			_sings(c, "do", -8.0)
			_sings(c, "mi", -8.0)
		c.sound("whoosh", -9.0, 1.2)
		c.f.body.squash(0.12 if last else -0.05)
		for k in 3 if last else 0: # The end of the bar: the chord flies off.
			c.shoot({"look": "none", "scale": 0.8, "color": [LEEK, color, PINK][k], "from": c.f.muzzle(1.0, 0.0), "dir": c.aim().rotated(Vector3.UP, deg_to_rad(16.0 * (k - 1))), "speed": 17.0, "life": 0.45, "dmg": 0.8, "knock": 1.0, "trail": false, "on_tick": _note}))
	return pirouette(m, 0.03, 0.28) if i == 2 else m


## One sung note. Sfx.at() bends every sound a little up or down, which puts a tune out of tune.
static func _sings(c: Cast, note: String, db: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.clip("sfx/miku/note_" + note)
	p.bus = &"Sfx"
	p.volume_db = db
	p.unit_size = 14.0
	p.max_distance = 90.0
	p.attenuation_filter_cutoff_hz = 20500.0
	c.arena.add_child(p)
	p.global_position = c.f.center()
	p.play()
	p.finished.connect(p.queue_free)


## One long note through the microphone: rings of it roll out in front of her, the last throws whoever is there.
func _war() -> Move:
	return Move.new("Love Is War", "Shouts it through a microphone: a wall of sound in front of her.").time(0.95, 0.76) \
		.with({"cooldown": 5.0, "reach": 7.0, "icon": "WAR", "anim": _shouting(), "walk": 0.5}) \
		.at(0.13, func(c: Cast) -> void: c.sound("shout")) \
		.every(0.16, 0.1, 6, func(c: Cast, i: int) -> void:
			var last := i == 5
			c.melee({"dmg": 1.7, "knock": 14.0 if last else 0.8, "reach": 7.0, "arc": 60.0, "stun": 0.2, "melee": false, "key": "c%d" % i, "flurry": not last,
				"sound": "sfx/miku/drop" if last else ("sfx/miku/pulse" if i % 2 == 0 else "")})
			c.fx().ring(c.f.get_meta("hands").voice_from() + c.aim() * i * 0.95, 0.35 + i * 0.42, PINK if i % 2 else color, 0.3, c.aim()))


## A breath, then all of it into the microphone, one arm flung out.
static func _shouting() -> Clip:
	var breath := {"spine": [-6, 0], "chest": [-12, -8], "head": [-6, 4], "arm_l": [10, 24], "fore_l": 70, "fist_r": 0.8}
	var loud := {"spine": [10, 6], "chest": [10, 10], "head": [-20, -12], "arm_l": [24, 78], "fore_l": 14, "fist_l": 0.1, "fist_r": 0.8}
	var louder := loud.merged({"spine": [14, 6], "chest": [12, 12], "head": [-32, -14], "arm_l": [40, 92]}, true)
	return Clip.make(0.95, [[0.0, {}], [0.11, breath], [0.17, loud, "in"], [0.3, louder], [0.42, loud], [0.54, louder], [0.66, louder], [0.78, louder], [0.95, {}]])


## Sways and bobs on the beat with a hand on her hip.
static func _twirling() -> Clip:
	var keys := [[0.0, {}]]
	for i in 6:
		var way := 1.0 if i % 2 else -1.0
		var step := {"spine": [2, 0, 5 * way], "chest": [0, 0, 5 * way], "head": [-2, 0, -14 * way], "arm_l": [-14, 42], "fore_l": 96, "fist_l": 0.6, "fist_r": 0.6, "hips": [0, 0, -6 * way]}
		keys.append([0.12 + i * 0.19, step.merged({"hips_at": [0.03 * way, -0.07, 0], "leg_l": [22, 9, 8], "leg_r": [18, 9, 10], "shin_l": 40, "shin_r": 40, "foot_l": -14, "foot_r": -14})])
		keys.append([0.215 + i * 0.19, step.merged({"hips_at": [0.05 * way, 0.0, 0], "leg_l": [4, 8, 8], "leg_r": [2, 8, 10], "shin_l": 8, "shin_r": 8}), "line"])
	keys.append([1.31, {}])
	return Clip.make(1.31, keys, {"aims": false})


## Head back, the carton at her mouth and a fist on her hip, all of it in one go; then a hop, because it is so good.
static func _drinking() -> Clip:
	var sip := {"hips": [0, 0, 5], "hips_at": [0.03, -0.03, 0], "spine": [-4, 0, -4], "chest": [-8, 6, -3], "head": [-16, 6, 4], "arm_l": [-14, 46], "fore_l": 100, "fist_l": 0.9, "leg_l": [8, 8, 8], "leg_r": [4, 8, 10], "shin_l": 14, "shin_r": 8}
	var deep := sip.merged({"hips_at": [0.03, 0.0, 0], "spine": [-7, 0, -4], "chest": [-12, 6, -3], "head": [-24, 6, 4], "foot_l": 14, "foot_r": 14}, true)
	var ah := {"hips_at": [0, 0.05, 0], "spine": [2, 0, 4], "chest": [-4, -6, 4], "head": [4, -4, -12], "arm_l": [30, 30], "fore_l": 118, "fist_l": 1.0, "leg_l": [30, 6, 6], "leg_r": [-4, 6, 8], "shin_l": 66, "shin_r": 4, "foot_r": 24}
	return Clip.make(0.8, [[0.0, {}], [0.12, sip], [0.28, deep, "line"], [0.44, deep, "line"], [0.6, ah], [0.8, {}]], {"aims": false})


static func _roll() -> Array:
	var ball := {"hips_at": [0, -0.35, 0], "spine": 44, "chest": 30, "head": 30, "arm_l": [80, 0], "arm_r": [80, 0], "fore_l": 120, "fore_r": 120, "leg_l": [110, 4], "leg_r": [104, 4], "shin_l": 124, "shin_r": 124}
	var keys := [[0.0, {}]]
	for i in 6:
		var k := ball.duplicate()
		k.hips = [i * 144.0, 0, 0]
		keys.append([0.06 + i * 0.1, k, "line"])
	return keys + [[0.7, {"hips": [720, 0, 0]}]]


static func _note(s: Shot, _dt: float) -> void:
	Kit.note(s, s.o.color)


## Gathers light between her hands for as long as the song leads up to it, then lets it go for as long as she sings "beam".
func _miku_beam() -> Move:
	var gather := {"spine": [6, -4], "chest": [4, -6], "head": [4, 6], "hips_at": [0, -0.06, 0], "leg_l": [30, 10, 6], "leg_r": [-14, 12, 12], "shin_l": 34, "shin_r": 26, "foot_l": -4, "foot_r": -10, "fist_l": 0.25, "fist_r": 0.25}
	var full := gather.merged({"spine": [-4, -8], "chest": [-8, -10], "head": [-2, 12], "hips_at": [0, -0.12, -0.04], "shin_l": 50, "shin_r": 40, "leg_l": [40, 10, 6]}, true)
	var fire := {"spine": [10, 0], "chest": [6, 0], "head": [-8, 0], "hips_at": [0, -0.12, 0.05], "leg_l": [42, 10, 6], "leg_r": [-26, 12, 12], "shin_l": 46, "shin_r": 20, "foot_l": -4, "foot_r": -4, "fist_l": 0.0, "fist_r": 0.0}
	var kick := fire.merged({"spine": [2, 0], "chest": [-2, 0], "hips_at": [0, -0.1, -0.02]}, true)
	var secs := Hands.FIRES + Hands.BEAM + 0.3
	var keys := [[0.0, {}], [0.25, gather]]
	for i in 13: # Nods along with the song until it is time.
		var way := 1.0 if i % 2 else -1.0
		var beat := (i + 1) * 0.3125
		keys.append([beat + 0.1, gather.merged({"head": [12, 6, 5 * way], "chest": [7, -6, 2 * way], "hips_at": [0.015 * way, -0.085, 0], "leg_l": [33, 10, 6], "leg_r": [-11, 12, 12], "shin_l": 42, "shin_r": 32, "foot_l": -7, "foot_r": -13}, true)])
		keys.append([beat + 0.3, gather, "line"])
	var clip := Clip.make(secs, keys + [[Hands.FIRES - 0.6, gather, "line"], [Hands.FIRES - 0.1, full], [Hands.FIRES + 0.03, fire, "in"], [Hands.FIRES + 0.12, kick], [Hands.FIRES + 0.4, fire], [secs - 0.3, fire, "line"], [secs, {}]])
	var from := Hands.FIRES
	var till := Hands.FIRES + Hands.BEAM
	return Move.new("Miku Miku Beam", "Sings herself full of light, then: BEEEEAAAM. Keep them in it.").time(secs, secs) \
		.with({"reach": 26.0, "reach_min": 3.0, "walk": 0.4, "tough": true, "hover": true, "icon": "BEAM", "anim": clip}) \
		.at(0.0, func(c: Cast) -> void: c.data.noise = _song(c.f)) \
		.during(0.0, till, func(c: Cast, dt: float) -> void: # Song and beam are one: hold it when time stands still, catch up when a hit held her.
			var p: Variant = c.data.get("noise")
			if is_instance_valid(p) and p.playing and absf(p.get_playback_position() - c.t) > 0.12:
				p.seek(c.t)
			if c.t < from:
				_gathers(c, dt)) \
		.at(from - 0.48, func(c: Cast) -> void: c.fx().word("MIKU", c.f.top() + Vector3.UP * 0.3, color, 1.0, 0.3)) \
		.at(from - 0.17, func(c: Cast) -> void: c.fx().word("MIKU", c.f.top() + Vector3.UP * 0.5, PINK, 1.2, 0.3)) \
		.at(from, func(c: Cast) -> void:
			c.fx().word("BEEEEAAAM!", c.f.top() + Vector3.UP * 0.6, color, 1.7, 1.2)
			c.data.beam = Beam.make(c.arena.fx)
			c.f.body.squash(-0.25)
			c.fx().ring(c.f.get_meta("hands").light(), 3.0, Color.WHITE, 0.35, c.aim())
			for w: Variant in c.fx()._views():
				w.shake_at(c.f.center(), 0.7)) \
		.during(from, till, func(c: Cast, dt: float) -> void: _shines(c, dt, from)) \
		.at(till - 0.02, func(c: Cast) -> void: # The end of the note throws whoever is still in it.
			_burn(c, {"dmg": 5.0, "knock": 19.0, "lift": 0.45, "key": "last", "last": true, "word": "MIKU'D", "sound": "sfx/miku/drop"})
			c.sound("beam_end")) \
		.after(func(c: Cast) -> void:
			if is_instance_valid(c.data.get("beam")):
				c.data.beam.go()
			if c.t < till and is_instance_valid(c.data.get("noise")):
				c.data.noise.queue_free())


static func _song(f: Fighter) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.clip("sfx/miku/beam")
	p.bus = &"Sfx"
	p.unit_size = 22.0
	p.max_distance = 140.0
	p.position.y = 1.4
	f.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


## Light runs together between her hands, on the beat.
func _gathers(c: Cast, dt: float) -> void:
	c.data.wait = c.data.get("wait", 0.0) - dt
	if c.data.wait > 0.0:
		return
	c.data.wait = 0.3125 # The song's.
	var x: float = c.t / Hands.FIRES
	var at: Vector3 = c.f.get_meta("hands").light()
	var n: int = c.data.get("n", 0)
	c.data.n = n + 1
	c.fx().ring(c.f.global_position + Vector3.UP * 0.08, 1.2 + 2.2 * x, PINK if n % 2 else color, 0.3)
	c.fx().burst(at, {"count": 6 + int(12.0 * x), "speed": 1.5 + 2.5 * x, "color": PINK if n % 2 else color, "size": 0.05 + 0.05 * x, "life": 0.3, "gravity": -2.0})
	c.fx().light(at, color, 1.5 + 4.0 * x, 4.0 + 4.0 * x, 0.3)


## Every tick of the beam: where it goes, who is in it.
func _shines(c: Cast, dt: float, from: float) -> void:
	var n := int((c.t - from) / 0.16)
	var hits: bool = n != c.data.get("tick", -1)
	c.data.tick = n
	if hits:
		_burn(c, {"dmg": 2.6, "knock": 0.0, "quiet": true, "key": "b%d" % n, "buff": ["beamed", 0.3, {"speed": 0.55, "color": color}]})
	var hand: Vector3 = c.f.get_meta("hands").light()
	var way := c.arena.aim_point(c.f) - hand
	var stop := c.arena.ray(hand, hand + way.normalized() * Hands.FAR)
	var end: Vector3 = hand + way.normalized() * Hands.FAR if stop.is_empty() else stop.position
	if is_instance_valid(c.data.get("beam")):
		c.data.beam.shine(hand, end, c.t - from, Hands.BEAM)
	if not hits:
		return
	c.fx().light(hand, color, 6.0, 9.0, 0.2)
	if not stop.is_empty():
		c.fx().burst(end, {"count": 14, "speed": 10.0, "color": PINK if n % 2 else color, "size": 0.18, "life": 0.45, "gravity": 6.0})
		c.fx().light(end, color, 6.0, 8.0, 0.2)
	for v in c.arena.enemies(c.f): # Sparks on whoever it touches, on every machine.
		var near := Geometry3D.get_closest_point_to_segment(v.center(), hand, end)
		if v.alive() and near.distance_to(v.center()) <= WIDE + v.radius():
			c.fx().burst(v.center(), {"count": 9, "dir": way.normalized(), "spread": 60.0, "speed": 9.0, "color": Color.WHITE if n % 2 else color, "size": 0.13, "life": 0.3, "gravity": 0.0})
	if n % 4 == 0:
		for w: Variant in c.fx()._views():
			w.shake_at(c.f.center(), 0.14)


func _burn(c: Cast, o: Dictionary) -> void:
	var from := c.f.muzzle(0.3, 0.0)
	var h := {"from": from, "dir_line": c.arena.aim_point(c.f) - from, "length": Hands.FAR, "width": WIDE, "melee": false, "flurry": true, "stun": 0.2}
	h.merge(o, true)
	c.line(h)


func dress(f: Fighter, body: Body) -> void:
	var leek := body.attach(Props.leek(), "DEF-hand.R", "blade", Vector3.ZERO, Vector3.ZERO, 0.75)
	f.set_meta("hands", Hands.give(f, body, special.anim, power.anim, leek, Props.leek(), Props.microphone(), ult.anim, gadget.anim))
	Hair.grow(f, body, ["DEF-hair_La", "DEF-hair_Lb", "DEF-hair_Ra", "DEF-hair_Rb"])


# --- As a computer player --------------------------------------------------------------------------------------------

## Juice first, then in with a roll; the leek dance is for a crowd, and the big beam for people across the room.
func habits(f: Fighter, b: Bot) -> void:
	b.want = {5: 2.0 if b.sight and b.far > 4.0 else 0.3, 2: 1.5, 4: 2.0 if b.around(3.2) > 1 else 0.7, 1: 1.5}
	b.from[5] = Vector2(0.0, 16.0)
	b.from[2] = Vector2(3.5, 9.5)
	b.want[3] = 0.0 if b.near < 5.0 else (3.0 if b.busy(b.goal) or b.far > 9.0 else 0.6)
