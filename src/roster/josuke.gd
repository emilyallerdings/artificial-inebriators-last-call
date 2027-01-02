extends "res://src/roster/parts/guest.gd"
## Josuke Higashikata, and Crazy Diamond beside him. Whatever it breaks it can put together again, often in the wrong place. It can't mend him.
## Both models are the owner's (2027-01-01, tools/import/fit_josuke.py).

const Fists := preload("res://src/roster/parts/star_fists.gd")
const Hose := preload("res://src/roster/parts/hose.gd")
const Seismic := preload("res://src/roster/parts/seismic.gd")

const PINK := Color("ff7eb0")
const AURA := Color(0.85, 0.2, 0.42)
const STONE := Color("8d8377")
const HOSE := 13 ## Pieces of the tube...
const HOSE_GAP := 0.075 ## ...and how long each is.
const PLUGGED := 4.0
const SFX := "sfx/josuke/"
const STAND := "res://assets/fighters/josuke_crazy_diamond.glb"

const MEND := 0.4 ## When a basic blow puts right what it has broken.
const BARRAGE := 1.5
const LIES := 0.45 ## Seconds the pieces lie there before they remember where they belong.
const CHUNK := 26.0 ## Metres a second, out and back.
const SEALED := 1.2
const HEALS := 25.0
const FRIEND := 1000 ## Step of F when it is for somebody of his own team: this and their seat.
const FOE := 500
const NEAR := 14.0 ## How far away a friend can be.
const RAGE := 6.0


func setup() -> void:
	guest("JOSUKE HIGASHIKATA", "What did you say about my hair?", "Brawler", Weight.MEDIUM, PINK, 1.9, 0.42)
	ult_ring = false
	ult_voice = false
	sounds = {"punch": SFX + "punch", "punch_heavy": SFX + "impact", "launch": "", "whoosh": SFX + "swing", "dash": SFX + "dash", "jump": SFX + "jump", "ult_start": SFX + "stand"}
	# Weight on one leg, a hand at the lapel: he knows how he looks.
	stance = {"hips": Vector3(0, -8, 3), "spine": Vector3(-2, -4, -3), "chest": Vector3(-4, -8, -2), "head": Vector3(2, 18, 4), "arm_l": Vector3(-8, 24, 0), "fore_l": Vector3(34, 0, 0), "arm_r": Vector3(26, 16, 0), "fore_r": Vector3(112, 0, 0),
		"leg_l": Vector3(14, 9, 16), "leg_r": Vector3(-8, 9, 10), "shin_l": Vector3(20, 0, 0), "shin_r": Vector3(8, 0, 0), "fist_l": Vector3(0.5, 0, 0), "fist_r": Vector3(0.6, 0, 0)}
	gait = {"stride": 2.7, "leg": 46.0, "knee": 72.0, "lean": 7.0, "twist": 12.0, "sway": 5.0, "arm": 34.0, "elbow": 62.0, "spread": 15.0}
	attack = [_dora(1.0), _dora(-1.0)]
	special = _dorarara()
	trick = _put_it_back()
	gadget = _angelo()
	power = _hose()
	_mends = _mend_friend()
	ult = _hair()


var _mends: Move


func dress(f: Fighter, body: Body) -> void:
	var d := FighterDef.new()
	d.id = "josuke_crazy_diamond"
	d.height = 2.1
	var s := Body.new()
	body.add_child(s)
	s.setup(d)
	s.set_meta("fists", STAND)
	s.set_meta("aura", AURA)
	s.visible = false
	for m in s.materials:
		m.emission_enabled = true
		m.emission = AURA
		m.emission_energy_multiplier = 0.03
	f.set_meta("stand", s)
	if is_instance_valid(f) and f.arena: # Not in the menus.
		Seismic.rehearse(f.arena)


# --- Crazy Diamond ---------------------------------------------------------------------------------------------------

const BESIDE := Vector3(-0.7, 0.2, 0.1) ## It stands at his left shoulder...
const AHEAD := Vector3(-0.35, 0.2, -0.6) ## ...and strikes from in front of him.

const _DRAWN := {"hips": [6, 18], "spine": [6, 10], "chest": [4, 44], "head": [-2, -46], "arm_l": [-30, 64], "fore_l": 128, "arm_r": [66, 30], "fore_r": 84, "leg_l": [-22, 12, 14], "shin_l": 34, "leg_r": [44, 10], "shin_r": 56, "hips_at": [0, -0.18, -0.06], "fist_l": 1, "fist_r": 1}
const _STRUCK := {"hips": [6, -20], "spine": [12, -14], "chest": [10, -48], "head": [-10, 48], "arm_l": [98, -16], "fore_l": 2, "arm_r": [-24, 56], "fore_r": 116, "leg_l": [56, 8], "shin_l": 62, "leg_r": [-38, 10], "shin_r": 12, "hips_at": [0, -0.16, 0.16], "fist_l": 1, "fist_r": 1}
const _MENDING := {"spine": -4, "chest": [-6, -14], "head": [-2, 14], "arm_l": [84, 30], "fore_l": 34, "hand_l": [-30, 0], "arm_r": [10, 50], "fore_r": 90, "leg_l": [30, 10], "shin_l": 36, "leg_r": [-20, 12], "shin_r": 20, "fist_l": 0, "fist_r": 0.8}
const _DOWN := {"hips": [26, 0], "spine": [24, 10], "chest": [22, 16], "head": [-36, -14], "arm_l": [66, 4], "fore_l": 2, "arm_r": [-50, 44], "fore_r": 90, "leg_l": [72, 16], "shin_l": 96, "leg_r": [-20, 14], "shin_r": 70, "foot_r": 30, "hips_at": [0, -0.48, 0.1], "fist_l": 1, "fist_r": 1}
const _UP := {"hips": [-4, 0], "spine": [-14, 0], "chest": [-16, 20], "head": [6, -16], "arm_l": [176, 14], "fore_l": 30, "arm_r": [160, 30], "fore_r": 50, "leg_l": [34, 14], "shin_l": 60, "leg_r": [-14, 12], "shin_r": 30, "hips_at": [0, 0.06, -0.06], "fist_l": 1, "fist_r": 1}
const _ROARS := {"spine": -12, "chest": [-22, 0], "head": [-22, 0], "arm_l": [10, 78], "fore_l": 92, "arm_r": [10, 78], "fore_r": 92, "leg_l": [20, 26, 16], "shin_l": 34, "leg_r": [-6, 26, 20], "shin_r": 28, "hips_at": [0, -0.12, 0], "fist_l": 1, "fist_r": 1}
const _THROWS := {"hips": [8, 16], "spine": [14, 12], "chest": [12, 40], "head": [-14, -46], "arm_r": [88, -20], "fore_r": 4, "hand_r": [-20, 0], "fist_r": 0, "arm_l": [-30, 50], "fore_l": 80, "leg_l": [44, 8], "shin_l": 48, "leg_r": [-30, 10], "shin_r": 14}

static var _POSES := {
	"left": _dora_clip(),
	"right": _dora_clip().mirrored(),
	"rush": _rush_clip(),
	"down": Clip.make(0.7, [[0.0, {}], [0.15, _UP], [0.22, _DOWN, "in"], [0.5, _DOWN], [0.7, {}]], {"aims": false}),
	"rage": Clip.make(1.1, [[0.0, {}], [0.22, {"spine": 22, "chest": 18, "head": 16, "arm_l": [50, 0], "fore_l": 120, "arm_r": [50, 0], "fore_r": 120, "hips_at": [0, -0.14, 0]}], [0.34, _ROARS, "in"], [1.1, _ROARS]], {"aims": false}),
	"throw": Clip.make(0.5, [[0.0, {}], [0.12, {"chest": [-4, -44], "head": [0, 44], "arm_r": [70, 84], "fore_r": 90, "fist_r": 0.3, "arm_l": [70, 10], "fore_l": 40}], [0.19, _THROWS, "in"], [0.5, _THROWS]]),
	"mend": Clip.make(0.7, [[0.0, {}], [0.15, _MENDING], [0.7, _MENDING]]),
}


static func _dora_clip() -> Clip:
	return Clip.make(0.62, [[0.0, {}], [0.1, _DRAWN], [0.16, _STRUCK, "in"], [0.3, _STRUCK], [MEND, _MENDING], [0.62, _MENDING]])


static func _rush_clip() -> Clip:
	var keys := [[0.0, {}]]
	for i in 21:
		var a := "l" if i % 2 == 0 else "r"
		var b := "r" if i % 2 == 0 else "l"
		var turn := -26.0 if i % 2 == 0 else 26.0
		keys.append([0.1 + i * 0.05, {"arm_" + a: [84 + (i * 41 % 36), -4 + (i * 29 % 22)], "fore_" + a: 0, "arm_" + b: [4, 58], "fore_" + b: 130, "fist_l": 1, "fist_r": 1, "spine": 14, "chest": [10, turn], "head": [-20, -turn * 0.8],
			"leg_l": [-28, 12], "shin_l": 16, "leg_r": [48, 12], "shin_r": 54, "hips_at": [0, -0.14, 0.05]}, "line"])
	keys.append([1.19, _DRAWN])
	keys.append([1.27, _STRUCK, "in"])
	keys.append([BARRAGE, _STRUCK])
	return Clip.make(BARRAGE, keys)


## Shows it, sliding from one place beside him to another.
static func _stand(c: Cast, pose: String, secs: float, at := BESIDE, to := AHEAD, slide := 0.1) -> void:
	var s: Body = c.f.get_meta("stand")
	s.position = at
	s.visible = true
	s.fade(0.12)
	s.play(_POSES[pose])
	c.f.mem.slide = [at, to, 0.0, slide]
	c.f.mem.stand = secs + 0.12


## Broken off before its time: it goes at once.
static func _put_away(c: Cast, whole: float) -> void:
	if c.t < whole:
		c.f.mem.stand = minf(c.f.mem.get("stand", 0.0), 0.15)


static func _shake(c: Cast, much: float) -> void:
	for w: Variant in c.arena.views:
		w.shake_at(c.f.global_position, much)


func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	var s: Body = f.get_meta("stand")
	var left: float = f.mem.get("stand", 0.0)
	if left <= 0.0:
		s.visible = false
		return
	f.mem.stand = left - dt
	s.fade(clampf(1.0 - f.mem.stand * 7.0, 0.12, 1.0))
	var way: Array = f.mem.slide
	way[2] += dt
	s.position = (way[0] as Vector3).lerp(way[1], 1.0 - pow(1.0 - clampf(way[2] / way[3], 0.0, 1.0), 2.0))
	s.animate(dt, Vector3.ZERO, "ground", f.intent.pitch)


func wiped(f: Fighter) -> void:
	super(f)
	(f.get_meta("stand") as Body).visible = false


## Pieces that fly together at a place. This is what mending looks like.
static func _gather(fx: Fx, at: Vector3, size := 1.0, color := PINK) -> void:
	for i in 7:
		var out := Vector3(randf_range(-1, 1), randf_range(-0.7, 1), randf_range(-1, 1)).normalized() * 1.5 * size
		fx.burst(at + out, {"count": 2, "dir": -out, "spread": 5.0, "speed": 8.0 * size, "color": Color(color * 1.7, 1.0), "size": 0.09, "stretch": 3.0, "life": 0.18, "gravity": 0.0, "drag": 0.0})
	fx.ring(at, 0.9 * size, color, 0.2)
	fx.light(at, color, 3.0, 4.0, 0.15)


static func _rubble(fx: Fx, at: Vector3, size := 1.0) -> void:
	fx.burst(at, {"count": int(18 * size), "speed": 7.0 * size, "color": STONE, "add": false, "size": 0.2, "life": 0.8, "gravity": 18.0, "grow": 0.5})
	fx.dust(at, int(14 * size))


# --- Left mouse: breaks, and mends ------------------------------------------------------------------------------------

## The blow sends them off, and half a beat later what it broke puts itself together again, with them: back in front of him.
func _dora(side: float) -> Move:
	var back := {"chest": [-4, -16 * side], "head": [2, 16 * side, 3]}
	var out := {"spine": 6, "chest": [8, 18 * side], "head": [-6, -16 * side, 3]}
	return Move.new("DORA!", "Crazy Diamond knocks them away, then mends what it has broken, and that pulls them right back in front of the next fist.").time(0.66, 0.56).with({"reach": 3.2, "lunge": 2.6, "icon": "DORA", "walk": 0.65,
			"anim": Clip.make(0.66, [[0.0, {}], [0.1, back], [0.16, out, "in"], [0.32, out], [0.66, {}]])}) \
		.at(0.0, func(c: Cast) -> void: _stand(c, "left" if side > 0.0 else "right", 0.52, BESIDE if side > 0.0 else BESIDE * Vector3(-1, 1, 1), AHEAD if side > 0.0 else AHEAD * Vector3(-1, 1, 1), 0.13)) \
		.at(0.1, func(c: Cast) -> void: c.sound(SFX + "swing", -2.0)) \
		.at(0.16, func(c: Cast) -> void:
			c.data.broke = c.melee({"dmg": 7.0, "knock": 6.0, "lift": 0.1, "reach": 3.4, "arc": 100.0, "stun": 0.3, "more": true, "tag": "break", "sound": SFX + "punch"})
			Fists.blow(c.arena, c.f.muzzle(1.9, 0.0), c.flat(), -0.8, PINK)
			c.f.body.squash(0.05)) \
		.at(MEND, func(c: Cast) -> void:
			for v: Fighter in c.data.get("broke", []):
				if is_instance_valid(v) and v.alive() and v.center().distance_to(c.f.center()) < 8.0:
					c.hit(v, {"dmg": 2.5, "knock": 7.0, "lift": 0.05, "stun": 0.16, "dir": c.f.center() - v.center(), "melee": false, "last": true, "key": "mend", "tag": "mend", "sound": SFX + "mend"})) \
		.after(func(c: Cast) -> void: _put_away(c, 0.5))


func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	match tag:
		"break": f.arena.fx.burst(victim.center(), {"count": 9, "speed": 7.0, "color": Color(PINK * 1.5, 1.0), "size": 0.11, "life": 0.35, "gravity": 6.0})
		"mend": _gather(f.arena.fx, victim.center())
		"seal": _seal(f, victim)


# --- Right mouse: Dorarara -------------------------------------------------------------------------------------------

## Unlike Jotaro's it holds nobody: he walks into them with it.
func _dorarara() -> Move:
	var lean := {"spine": 8, "chest": [6, -12], "head": [-10, 12, 4], "arm_r": [70, 6], "fore_r": 16, "fist_r": 0.6, "two_r": 1}
	return Move.new("DORARARA!", "A storm of fists that he walks forward with. The last one sends them flying.").time(BARRAGE + 0.15, BARRAGE).with({"cooldown": 6.5, "reach": 3.4, "lunge": 3.0, "walk": 0.8, "tough": true, "icon": "RARA",
			"anim": Clip.make(BARRAGE + 0.15, [[0.0, {}], [0.12, lean], [1.15, lean], [1.19, {"spine": -6, "chest": [-8, -24], "head": [4, 22]}], [1.27, {"spine": 12, "chest": [12, 26], "head": [-12, -22]}, "in"], [BARRAGE, {"spine": 10, "chest": [10, 22], "head": [-10, -20]}], [BARRAGE + 0.15, {}]])}) \
		.at(0.0, func(c: Cast) -> void:
			_stand(c, "rush", BARRAGE, BESIDE, AHEAD, 0.1)
			c.sound(SFX + "stand", -3.0)) \
		.at(0.1, func(c: Cast) -> void: c.data.wall = Fists.start(c.f, c.f.get_meta("stand"), 1.9)) \
		.every(0.14, 0.055, 18, func(c: Cast, i: int) -> void:
			c.melee({"dmg": 0.5, "knock": 0.8, "lift": 0.0, "reach": 3.5, "arc": 85.0, "stun": 0.2, "flurry": true, "key": i, "sound": ""})
			if i % 9 == 0:
				c.sound(SFX + "barrage", -1.0)
			if i % 6 == 0:
				_shake(c, 0.06)) \
		.at(1.13, _stop_wall) \
		.at(1.18, func(c: Cast) -> void: c.sound(SFX + "swing", 0.0, 0.85)) \
		.at(1.27, func(c: Cast) -> void:
			c.melee({"dmg": 7.0, "knock": 19.0, "lift": 0.4, "reach": 3.8, "arc": 95.0, "key": "end", "sound": SFX + "impact"})
			Fists.giant(c.arena, c.f.get_meta("stand"), c.f.muzzle(1.2, 0.0), c.aim(), 2.4, 2.8)
			Fists.blow(c.arena, c.f.muzzle(2.4, 0.0), c.aim(), -0.5, PINK)
			_shake(c, 0.3)) \
		.after(func(c: Cast) -> void:
			_stop_wall(c)
			_put_away(c, BARRAGE - 0.05))


static func _stop_wall(c: Cast) -> void:
	if is_instance_valid(c.data.get("wall")):
		c.data.wall.stop()
	c.data.wall = null


# --- E: out of the floor, and back into it ---------------------------------------------------------------------------

func _put_it_back() -> Move:
	return Move.new("Put It Back", "Crazy Diamond knocks a piece out of the floor and at them. Where it breaks it lies for a moment, then it flies back into its hole, through whoever stands in between.").time(0.6, 0.44).with({"cooldown": 7.0, "reach": 15.0, "reach_min": 2.0, "walk": 0.5, "icon": "ROCK",
			"anim": Clip.make(0.6, [[0.0, {}], [0.15, {"spine": -6, "chest": [-8, 10], "head": [4, -10], "arm_r": [130, 30], "fore_r": 60}], [0.22, {"spine": 12, "chest": [12, -10], "head": [-14, 10], "arm_r": [70, 10], "fore_r": 10, "fist_r": 0.1}, "in"], [0.42, {"spine": 8, "chest": [8, -8], "head": [-10, 8], "arm_r": [76, 8], "fore_r": 12, "fist_r": 0.1}], [0.6, {}]])}) \
		.at(0.0, func(c: Cast) -> void: _stand(c, "down", 0.6, BESIDE, Vector3(-0.3, 0.05, -0.7), 0.15)) \
		.at(0.22, func(c: Cast) -> void:
			var hole := Kit.floor_at(c.arena, c.f.global_position + c.flat() * 1.3)
			c.data.hole = hole
			c.sound(SFX + "break", 0.0)
			_rubble(c.fx(), hole + Vector3.UP * 0.2)
			_shake(c, 0.2)
			c.shoot({"made": Props.boulder.bind(0.5), "color": STONE, "trail": false, "dmg": 9.0, "knock": 7.0, "lift": 0.2, "speed": CHUNK, "life": 0.62, "radius": 0.7, "spin": 300.0, "sound": SFX + "impact", "on_end": _lies})) \
		.after(func(c: Cast) -> void: _put_away(c, 0.5))


static func _pieces() -> Node3D:
	var n := Node3D.new()
	for i in 6:
		var b := Props.boulder(0.17 + 0.03 * (i % 3))
		b.position = Vector3(cos(i * 2.4), sin(i * 1.9) * 0.6, sin(i * 2.4)) * (0.16 + 0.05 * i)
		n.add_child(b)
	return n


## Every machine: it has come to pieces here. They shiver, and then they want home.
static func _lies(c: Cast, at: Vector3) -> void:
	_rubble(c.arena.fx, at)
	Sfx.at(SFX + "burst", at, -4.0)
	var hole: Vector3 = c.data.hole + Vector3.UP * 0.6
	c.thing({"at": at, "look": _pieces(), "life": LIES,
		"tick": func(th: Thing, _dt: float) -> void: th.look.position = Vector3(sin(th.age * 90.0), cos(th.age * 71.0), sin(th.age * 83.0)) * 0.06 * th.age / LIES,
		"end": func(th: Thing) -> void:
			var way := hole - th.global_position
			if way.length() < 0.5:
				return
			_gather(c.arena.fx, th.global_position, 1.2)
			Sfx.at(SFX + "mend", th.global_position, 1.0, 0.85)
			c.shoot({"made": _pieces, "color": PINK, "from": th.global_position, "source": th.global_position, "dir": way, "speed": CHUNK, "life": way.length() / CHUNK, "ghost": true, "pierce": true, "steady": true,
				"dmg": 7.0, "knock": 12.0, "lift": 0.25, "radius": 0.8, "spin": -400.0, "sound": SFX + "impact",
				"on_end": func(c2: Cast, home: Vector3) -> void:
					_gather(c2.arena.fx, home, 1.0)
					Sfx.at(SFX + "mend", home, -2.0)})})


# --- R: put together with the wrong thing ------------------------------------------------------------------------------

func _angelo() -> Move:
	return Move.new("Angelo Rock", "Drives them into the floor and mends them together with it: for more than a second they are a rock, and can do nothing.").time(0.72, 0.54).with({"cooldown": 11.0, "reach": 2.9, "lunge": 3.0, "walk": 0.3, "tough": true, "icon": "SEAL",
			"anim": Clip.make(0.72, [[0.0, {}], [0.15, {"spine": -4, "chest": [-10, -16], "head": [6, 14]}], [0.22, {"spine": 14, "chest": [14, 8], "head": [-8, -6]}, "in"], [0.5, {"spine": 10, "chest": [10, 6], "head": [-4, -4]}], [0.72, {}]])}) \
		.at(0.0, func(c: Cast) -> void:
			_stand(c, "down", 0.6, BESIDE, Vector3(-0.2, 0.1, -0.8), 0.15)
			c.sound(SFX + "swing", -1.0, 0.8)) \
		.at(0.22, func(c: Cast) -> void:
			c.melee({"dmg": 9.0, "knock": 0.5, "lift": 0.0, "reach": 3.2, "arc": 90.0, "stun": 0.2, "tag": "seal", "buff": ["sealed", SEALED, {"root": true, "helpless": true, "frozen": true, "color": STONE}], "sound": SFX + "rock"})
			_rubble(c.fx(), Kit.floor_at(c.arena, c.f.global_position + c.flat() * 1.6), 0.7)
			_shake(c, 0.25)) \
		.after(func(c: Cast) -> void: _put_away(c, 0.5))


## Every machine: a rock grows round them, and comes off when they are free, however that happens.
static func _seal(f: Fighter, v: Fighter) -> void:
	_gather(f.arena.fx, v.center(), 1.4)
	var rock := Node3D.new()
	var tall := v.def.height * v.size()
	for i in 9: # Head and shoulders stay out of it, more or less.
		var up := (i % 3) * 0.27
		var r := (0.34 - 0.05 * (i % 3)) * tall * 0.5
		var b := Props.boulder(r)
		b.position = Vector3(cos(i * 2.2) * v.radius() * 0.8, up * tall, sin(i * 2.2) * v.radius() * 0.8)
		rock.add_child(b)
	v.add_child(rock)
	rock.scale = Vector3.ONE * 0.3
	var tw := rock.create_tween()
	tw.tween_property(rock, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var fx := f.arena.fx
	var watch := Timer.new()
	watch.wait_time = 0.05
	watch.autostart = true
	rock.add_child(watch)
	var age := [0.0]
	watch.timeout.connect(func() -> void:
		age[0] += 0.05
		if age[0] > 0.2 and (not v.has_buff("sealed") or not v.alive()):
			_rubble(fx, v.center(), 1.2)
			Sfx.at(SFX + "burst", v.center(), -2.0)
			rock.queue_free())


# --- F: a tube that knows where it belongs, or a friend as good as new --------------------------------------------------

func version(f: Fighter, slot: int, step: int) -> int:
	if slot == 4:
		var who := _friend(f)
		return FRIEND + who.seat if who else FOE
	return step


func pick(f: Fighter, slot: int, step: int) -> Move:
	if slot == 4:
		if step >= FOE:
			return _mends if step >= FRIEND else power
		return _mends if is_instance_valid(f) and f.arena and f.is_inside_tree() and _friend(f) else power
	return super(f, slot, step)


## Somebody of his own team in the crosshair who needs it. null: nobody, or there are no teams.
static func _friend(f: Fighter) -> Fighter:
	if f.team < 0:
		return null
	var best: Fighter = null
	var off := deg_to_rad(9.0)
	var line := f.arena.sight(f)
	for v in f.arena.fighters:
		if v == f or v.team != f.team or not v.alive() or v.health >= v.whole() - 0.5 or v.global_position.distance_to(f.global_position) > NEAR:
			continue
		var a := (line[1] as Vector3).angle_to(v.center() - line[0])
		if a < off and not f.arena.wall_between(f.center(), v.center()):
			off = a
			best = v
	return best


## A metre of thick, smooth pink hose: one colour all over, hollow, and stiff: it stands off whoever it is plugged into and bobs
## up and down in one piece. It hangs on to whatever node this is on.
static func _tube() -> Node3D:
	var n := Node3D.new()
	var r := Hose.tube(HOSE, HOSE_GAP, 0.08, 0.058, Kit.matte(PINK, 0.45))
	r.name = "Hose"
	r.from = func() -> Vector3: return n.get_global_transform_interpolated().origin if n.is_inside_tree() else Vector3.ZERO
	r.way = func() -> Vector3: return n.global_basis.z.normalized() if n.is_inside_tree() else Vector3.BACK # Straight behind it while it flies.
	n.add_child(r)
	return n


func _hose() -> Move:
	return Move.new("Spare Tube", "Crazy Diamond throws one of the pink tubes from its back. It plugs into whoever it hits and sticks out of them, bobbing, slowing them down. After %d seconds it wants to go home and yanks them toward him. Aimed at a hurt teammate, he heals them by %d instead. He can't heal himself." % [int(PLUGGED), int(HEALS)]).time(0.5, 0.36).with({"cooldown": 8.0, "reach": 18.0, "reach_min": 3.0, "walk": 0.7, "icon": "TUBE",
			"anim": Clip.make(0.5, [[0.0, {}], [0.12, {"chest": [-4, 16], "head": [0, -16]}], [0.19, {"chest": [6, -14], "spine": 4, "head": [-6, 14]}, "in"], [0.36, {"chest": [5, -12], "head": [-5, 12]}], [0.5, {}]])}) \
		.at(0.0, func(c: Cast) -> void: _stand(c, "throw", 0.42, BESIDE, AHEAD, 0.12)) \
		.at(0.18, func(c: Cast) -> void:
			c.sound(SFX + "swing", 0.0, 0.8)
			c.shoot({"made": _tube, "color": PINK, "trail": false, "speed": 30.0, "life": 0.8, "radius": 0.5, "dmg": 6.0, "knock": 2.0, "lift": 0.0, "stun": 0.1, "fuse": PLUGGED, "sound": "sfx/rat_chef/slap",
				"buff": ["plugged", PLUGGED, {"speed": 0.8, "color": PINK}], "on_stick": _plugs_in, "on_end": _unplugs})) \
		.after(func(c: Cast) -> void: _put_away(c, 0.38))


## Every machine. From now on the hose knows whose body it hangs on: it stands off it, and stays off the floor.
static func _plugs_in(s: Shot, v: Fighter) -> void:
	if v == null: # It only holds on to people.
		s.life = 0.05
		return
	s.cast.data.plugged = v
	var r: Node = s._look.find_child("Hose", true, false)
	if r and v.body:
		r.body = v.body
		# Sticks straight out of them, and turns with them.
		var hub := v.body.turner
		var out: Vector3 = (s._look.global_position - hub.global_position) * Vector3(1, 0, 1)
		if out.length() < 0.05:
			out = (s.owner_f.center() - v.center()) * Vector3(1, 0, 1)
		var local := hub.global_basis.inverse() * out.normalized()
		r.way = func() -> Vector3: return (hub.global_basis * local).normalized() if is_instance_valid(hub) else Vector3.BACK
		r.plug()
		r.kick(5.0)
		if v.body.poser and v.body.poser._find("DEF-spine.003") >= 0: # In the chest or the back: where the blow landed can be a hand away from them.
			var chest := v.body.socket("DEF-spine.003")
			s._look.reparent(chest)
			s._look.global_position = chest.global_position + out.normalized() * 0.07 * v.size()


static func _unplugs(c: Cast, at: Vector3) -> void:
	_gather(c.arena.fx, at)
	Sfx.at(SFX + "mend", at, -2.0)
	var v: Variant = c.data.get("plugged")
	if is_instance_valid(v) and v != c.f and v.alive() and c.f.alive():
		c.hit(v, {"dmg": 7.0, "knock": 11.0, "lift": 0.25, "stun": 0.25, "dir": c.f.center() - v.center(), "melee": false, "last": true, "key": "yank", "sound": SFX + "mend"})


func _mend_friend() -> Move:
	return Move.new("As Good As New", "Heals the teammate in his crosshair by %d. He can't heal himself." % int(HEALS)).time(0.6, 0.45).with({"cooldown": 8.0, "reach": NEAR, "walk": 0.7, "icon": "MEND",
			"anim": Clip.make(0.6, [[0.0, {}], [0.15, {"chest": [2, -10], "head": [-4, 10], "arm_r": [86, 6], "fore_r": 10, "fist_r": 0}], [0.45, {"chest": [2, -10], "head": [-4, 10], "arm_r": [86, 6], "fore_r": 10, "fist_r": 0}], [0.6, {}]])}) \
		.at(0.0, func(c: Cast) -> void: _stand(c, "mend", 0.55)) \
		.at(0.2, func(c: Cast) -> void:
			var v := c.arena.by_seat(c.step - FRIEND)
			if v == null or not v.alive():
				return
			_gather(c.fx(), v.center(), 1.6)
			Sfx.at(SFX + "mend", v.center(), 2.0)
			if c.arena.host():
				c.arena.set_health.rpc(v.seat, minf(v.health + HEALS, v.whole()))) \
		.after(func(c: Cast) -> void: _put_away(c, 0.5))


# --- Q: his hair -------------------------------------------------------------------------------------------------------

## Somebody has said something about it.
func _hair() -> Move:
	return Move.new("WHAT ABOUT MY HAIR?!", "Somebody insulted it. A blow all round him, and for %d seconds he sees red: faster, harder, hardly to be stopped, and DORARARA! is ready again." % int(RAGE)).time(1.1, 0.9).with({"reach": 5.0, "icon": "HAIR", "walk": 0.0, "tough": true,
			"anim": Clip.make(1.1, [[0.0, {}], [0.16, {"spine": 10, "chest": [8, 0], "head": [30, 0], "arm_l": [14, 14], "fore_l": 30, "arm_r": [14, 14], "fore_r": 30, "fist_l": 1, "fist_r": 1}], [0.34, {"spine": -8, "chest": [-16, 0], "head": [-18, 0], "arm_l": [6, 54], "fore_l": 70, "arm_r": [6, 54], "fore_r": 70, "fist_l": 1, "fist_r": 1,
				"leg_l": [16, 20, 14], "shin_l": 28, "leg_r": [-4, 20, 18], "shin_r": 20, "hips_at": [0, -0.1, 0]}, "in"], [0.9, {"spine": 6, "chest": [4, 0], "head": [8, 0, 6], "arm_l": [10, 40], "fore_l": 50, "arm_r": [10, 40], "fore_r": 50, "fist_l": 1, "fist_r": 1}], [1.1, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			_stand(c, "rage", 1.0, Vector3(0, 0.2, 0.3), Vector3(0, 0.55, 0.55), 0.3)
			Kit2.jam(c, "music/ult_josuke", RAGE)
			c.sound(SFX + "rage", 2.0)) \
		.at(0.34, func(c: Cast) -> void:
			c.blast({"radius": 5.0, "dmg": 18.0, "knock": 17.0, "lift": 0.45, "melee": false, "sound": SFX + "impact"})
			var at := Kit.floor_at(c.arena, c.f.global_position)
			Seismic.hit(c.arena, at, Vector3.UP, 3.2, 0.5)
			c.fx().ring(at + Vector3.UP * 0.2, 5.0, PINK, 0.35)
			c.fx().ring(c.f.center(), 3.0, PINK, 0.25, c.flat())
			c.f.body.squash(0.15)
			_shake(c, 0.7)
			c.f.cooldowns[1] = 0.0
			c.f.buff("My hair", RAGE, {"damage": 1.25, "speed": 1.25, "quick": 1.15, "taken": 0.75, "tough": true, "color": AURA}))


# --- As a computer player --------------------------------------------------------------------------------------------

## Close by all the time; the rock while somebody is busy, the barrage on whoever has just been sealed.
func habits(f: Fighter, b: Bot) -> void:
	var sealed: bool = b.goal != null and b.goal.has_buff("sealed")
	b.want = {1: 5.0 if sealed or f.has_buff("My hair") else 1.4, 2: 1.8 if b.far > 4.0 else 0.3, 4: 1.8 if b.far > 5.0 else 0.2, 5: 2.2 if b.goal and b.busy(b.goal) and not sealed else (0.0 if sealed else 1.0)}
	b.want[3] = 2.0 if b.around(6.0) > 0 else 0.0
