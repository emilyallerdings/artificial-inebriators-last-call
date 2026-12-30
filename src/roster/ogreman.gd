extends "res://src/roster/parts/guest.gd"
## Shrek (called Ogreman at first; his id, files and sounds still are): a big green ogre who only wants everybody off his swamp. Belly, mud, an onion, and a very loud voice.
## The model is the owner's (2026-12-29, tools/import/fit_ogreman.py). His hands are fists for good: it has no fingers to move.

const Mud := preload("res://src/roster/parts/mud.gd")
const Seismic := preload("res://src/roster/parts/seismic.gd")

const SKIN := Color("8fb53a")
const ONION := Color("e6cf8e")
const SFX := "sfx/ogreman/"
const BATH := 4.0 ## Metres: the mud bath.
const SWAMP := 8.0 ## And the swamp of the ultimate.

const ROARS := {"hips_at": [0, -0.1, 0.06], "hips": 4, "spine": 14, "chest": 12, "head": -30, "arm_l": [-28, 52], "arm_r": [-28, 52], "fore_l": 34, "fore_r": 34,
	"leg_l": [40, 18, 10], "leg_r": [-14, 18, 14], "shin_l": 42, "shin_r": 26, "foot_r": 16}
const INHALES := {"hips_at": [0, -0.04, -0.06], "spine": -12, "chest": -16, "head": -10, "arm_l": [36, 58], "arm_r": [36, 58], "fore_l": 84, "fore_r": 84,
	"leg_l": [24, 16, 10], "leg_r": [4, 18, 14], "shin_l": 26, "shin_r": 28}
const SPLAT := {"hips_at": [0, -0.68, 0], "hips": 84, "spine": -6, "chest": -6, "head": -34, "arm_l": [100, 66], "arm_r": [100, 66], "fore_l": 14, "fore_r": 14,
	"leg_l": [-4, 26, 10], "leg_r": [-4, 26, 10], "shin_l": 6, "shin_r": 6, "foot_l": 56, "foot_r": 56}


func setup() -> void:
	guest("SHREK", "What are you doing in his swamp?", "Heavy", Weight.HEAVY, SKIN, 2.15, 0.62)
	tough = 150.0
	speed = 7.6
	ult_voice = false # The move says it by itself.
	keeps_talking = true
	ult_ring = false
	stance = {"hips_at": Vector3(0, -0.05, 0), "hips": Vector3(-3, 0, 0), "spine": Vector3(4, 0, 0), "chest": Vector3(2, 0, 0), "head": Vector3(-4, 0, 0), "arm_l": Vector3(14, 34, 0), "arm_r": Vector3(8, 36, 0),
		"fore_l": Vector3(42, 0, 0), "fore_r": Vector3(48, 0, 0), "leg_l": Vector3(14, 12, 14), "leg_r": Vector3(-6, 13, 18), "shin_l": Vector3(18, 0, 0), "shin_r": Vector3(18, 0, 0)}
	gait = {"kind": "waddle", "stride": 1.9, "leg": 38.0, "knee": 60.0, "lean": 5.0, "twist": 11.0, "sway": 7.0, "lift": 0.06, "arm": 30.0, "elbow": 46.0, "spread": 30.0}
	sounds = {"punch": SFX + "fist", "punch_heavy": SFX + "belly", "launch": "", "dash": SFX + "dash", "whoosh": "", "jump": SFX + "leap", "land": SFX + "land", "step": SFX + "step", "ult_start": SFX + "start"}
	attack = [_there_and_back(), _belly()]
	special = _onion()
	trick = _stampede()
	power = _roar()
	gadget = _bath()
	ult = Arts.ult(_swamp())
	for m: Move in [attack[0], special, gadget]: # Whoever these kill falls down on the spot. The belly still sends them flying.
		m.drops = true


func dress(f: Fighter, _body: Body) -> void:
	if is_instance_valid(f) and f.arena: # Not in the menus.
		Seismic.rehearse(f.arena)


# --- Mouse 1: one arm there and back, then the belly ---------------------------------------------------------------

## The same arm twice: the open side of the swing on the way over, the back of the fist on the way home.
func _there_and_back() -> Move:
	var out := {"hips": [0, -14], "spine": [2, -12], "chest": [0, -34], "head": [0, 40], "arm_r": [70, 88], "fore_r": 34, "arm_l": [24, 30], "fore_l": 70}
	var over := {"hips": [4, 14], "spine": [8, 14], "chest": [8, 40], "head": [-8, -44], "arm_r": [84, -46], "fore_r": 40, "arm_l": [-14, 40], "fore_l": 60}
	var home := {"hips": [0, -12], "spine": [0, -12], "chest": [-4, -40], "head": [0, 40], "arm_r": [82, 84], "fore_r": 4, "arm_l": [30, 34], "fore_l": 60}
	return Move.new("There and Back", "One big arm across, and the back of it on the way home.").time(0.68, 0.54).with({"reach": 2.7, "lunge": 3.4, "icon": "FIST", "walk": 0.4,
			"anim": Clip.make(0.68, [[0.0, {}], [0.14, out], [0.21, over, "in"], [0.33, over], [0.42, home, "in"], [0.55, home], [0.68, {}]])}) \
		.at(0.1, func(c: Cast) -> void: c.sound(SFX + "swing", -2.0)) \
		.at(0.19, func(c: Cast) -> void:
			c.melee({"dmg": 4.5, "knock": 2.0, "lift": 0.1, "reach": 2.8, "arc": 130.0, "key": "there", "flurry": true, "sound": SFX + "fist"})
			c.fx().slash(c.f, SKIN, 2.6, -75.0, 75.0, 8.0)) \
		.at(0.34, func(c: Cast) -> void: c.sound(SFX + "swing", -1.0, 1.12)) \
		.at(0.4, func(c: Cast) -> void:
			c.melee({"dmg": 5.0, "knock": 4.0, "lift": 0.15, "reach": 2.8, "arc": 130.0, "key": "back", "sound": SFX + "fist"})
			c.fx().slash(c.f, SKIN, 2.8, 75.0, -75.0, -6.0)
			c.f.body.squash(-0.06))


## Leans back, and the belly gets there first.
func _belly() -> Move:
	var back := {"hips_at": [0, -0.08, -0.16], "hips": 12, "spine": 14, "chest": 8, "head": -20, "arm_l": [-34, 34], "arm_r": [-34, 34], "fore_l": 60, "fore_r": 60, "leg_l": [40, 14, 10], "leg_r": [16, 16, 14], "shin_l": 52, "shin_r": 50}
	var out := {"hips_at": [0, -0.02, 0.28], "hips": -22, "spine": -18, "chest": -12, "head": 22, "arm_l": [-20, 70], "arm_r": [-20, 70], "fore_l": 30, "fore_r": 30, "leg_l": [34, 16, 10], "leg_r": [-22, 16, 14], "shin_l": 30, "shin_r": 14, "foot_r": 26}
	return Move.new("Belly Bump", "Leans back, and lets the belly do the talking.").time(0.7, 0.54).with({"reach": 2.3, "lunge": 3.0, "icon": "BELLY", "walk": 0.15,
			"anim": Clip.make(0.7, [[0.0, {}], [0.2, back], [0.29, out, "in"], [0.48, out], [0.7, {}]])}) \
		.at(0.18, func(c: Cast) -> void: c.sound(SFX + "grunt", -5.0)) \
		.at(0.28, func(c: Cast) -> void:
			c.melee({"dmg": 9.5, "knock": 14.0, "lift": 0.35, "reach": 2.6, "arc": 110.0, "tag": "quake", "sound": SFX + "belly"})
			c.f.body.squash(0.24)
			c.fx().dust(c.f.global_position + c.flat() * 0.9, 9, c.flat()))


# --- RMB: the onion ----------------------------------------------------------------------------------------------------

static func onion() -> Node3D:
	var skin := Kit.matte(Color("b8772e"), 0.45)
	var n := Kit2.group([Kit2.part(Kit2.ball(0.26), skin), Kit2.part(Kit2.tube(0.13, 0.02, 0.22, 10), skin, Vector3(0, 0.3, 0)), Kit2.part(Kit2.tube(0.02, 0.06, 0.08, 8), Kit.matte(Color("e9dcb4")), Vector3(0, -0.27, 0))])
	(n.get_child(0) as Node3D).scale = Vector3(1.08, 0.92, 1.08)
	return n


## It has layers: each bounce sheds one, with a small burst, and what is left goes off for good.
func _onion() -> Move:
	var tears := ["crying", 3.0, {"speed": 0.65, "color": ONION}]
	var wind := {"hips": [-4, -10], "spine": [-10, -8], "chest": [-14, -28], "head": [2, 34], "arm_r": [168, 26], "fore_r": 74, "arm_l": [70, 10], "fore_l": 20}
	var throw := {"hips": [8, 10], "spine": [16, 8], "chest": [18, 26], "head": [-24, -30], "arm_r": [72, -6], "fore_r": 6, "arm_l": [-30, 40], "fore_l": 50}
	return Move.new("Layers", "Throws an onion. Every bounce sheds a layer that bursts, and the heart of it makes people cry: they can hardly see where they are walking.").time(0.56, 0.42) \
		.with({"cooldown": 6.0, "reach": 14.0, "reach_min": 2.5, "icon": "ONION", "walk": 0.6, "anim": Clip.make(0.56, [[0.0, {}], [0.16, wind], [0.23, throw, "in"], [0.4, throw], [0.56, {}]])}) \
		.at(0.16, func(c: Cast) -> void: c.sound(SFX + "swing", 0.0, 0.9)) \
		.at(0.2, func(c: Cast) -> void: c.voice("onion")) \
		.at(0.22, func(c: Cast) -> void:
			c.shoot({"made": onion, "color": ONION, "trail": false, "speed": 23.0, "up": 3.2, "gravity": 20.0, "spin": 540.0, "radius": 0.45, "life": 2.4, "bounces": 2, "bounce": 0.72, "scale": 0.85,
				"on_tick": _shed,
				"on_end": func(c2: Cast, at: Vector3) -> void:
					c2.blast({"at": at + Vector3.UP * 0.2, "radius": 2.8, "dmg": 14.0, "knock": 12.0, "lift": 0.45, "melee": false, "buff": tears, "key": "heart%d" % c2.id, "tag": "quake", "sound": SFX + "squelch"})
					Sfx.at(SFX + "onion", at, 2.0)
					_burst(c2.arena.fx, at, 2.0)}))


## Bits of layers, juice, and what gets into people's eyes. Nothing glows.
static func _burst(fx: Fx, at: Vector3, size: float) -> void:
	fx.burst(at, {"count": int(9 * size), "speed": 4.5 * size, "spread": 90.0, "color": Color("c98a3c"), "add": false, "size": 0.24, "life": 0.7, "gravity": 9.0, "drag": 2.5, "grow": 0.6})
	fx.burst(at, {"count": int(8 * size), "speed": 5.0 * size, "spread": 100.0, "color": Color(0.96, 0.95, 0.8, 0.9), "add": false, "size": 0.14, "life": 0.55, "gravity": 12.0, "drag": 1.5, "grow": 0.5})
	fx.smoke(at + Vector3.UP * 0.2, 1.05 * size, Color(0.85, 0.9, 0.6, 0.28), int(6 * size), 0.5 + 0.3 * size)


## Notices that it has bounced since the last tick. Runs on every machine; the blast only counts on the owner's.
static func _shed(s: Shot, _dt: float) -> void:
	var left: int = s.get_meta("layers", 2)
	if s._bounces >= left:
		return
	s.set_meta("layers", s._bounces)
	s._look.scale *= 0.82
	var at := s.global_position
	s.cast.blast({"at": at + Vector3.UP * 0.2, "radius": 2.0, "dmg": 4.0, "knock": 5.0, "lift": 0.2, "melee": false, "flurry": true, "key": "layer%s/%d" % [s.key, left], "sound": SFX + "layer"})
	Sfx.at(SFX + "layer", at, -1.0)
	_burst(s.cast.arena.fx, at, 1.0)


# --- E: the stampede ---------------------------------------------------------------------------------------------------

func _stampede() -> Move:
	var keys := [[0.0, {}], [0.1, {"hips_at": [0, -0.16, -0.05], "hips": 10, "spine": [22, -16], "chest": [16, -26], "head": [-32, 34], "arm_r": [-34, 30], "fore_r": 80, "arm_l": [58, 18], "fore_l": 110}]]
	for i in 6: # Short legs, long steps.
		var left := i % 2 == 0
		keys.append([0.2 + i * 0.11, {"hips_at": [0, -0.12 if left else -0.05, 0.05], "hips": [14, 0, 6.0 if left else -6.0], "spine": [24, 14], "chest": [16, 26], "head": [-36, -32], "arm_l": [70, 20], "fore_l": 116, "arm_r": [-40.0 if left else -10.0, 34], "fore_r": 60,
			"leg_l": [66.0 if left else -28.0, 8, 6], "leg_r": [-28.0 if left else 66.0, 8, 6], "shin_l": 62 if left else 34, "shin_r": 34 if left else 62, "foot_l": -4 if left else 30, "foot_r": 30 if left else -4}, "line"])
	keys.append([1.05, {}])
	return Arts.steer("Swamp Stampede", "Puts his shoulder down and runs. He goes where you look, and nobody stays in the way.", "RUN", 7.0, 16.0, 0.8,
			{"dmg": 12.0, "knock": 17.0, "lift": 0.5, "reach": 2.2, "arc": 150.0, "tag": "quake", "sound": SFX + "belly"}, {"noise": SFX + "dash", "anim": Clip.make(1.05, keys, {"aims": false})}) \
		.every(0.14, 0.11, 6, func(c: Cast, _i: int) -> void:
			c.sound(SFX + "step", 3.0, 0.9)
			Mud.splash(c.fx(), c.f.global_position + Vector3.UP * 0.1, 8, 5.0, -c.flat() + Vector3.UP * 0.8, 30.0))


# --- F: the roar --------------------------------------------------------------------------------------------------------

func _roar() -> Move:
	return Move.new("Shrek Roar", "Breathes in, and roars everybody in front of him off his land.").time(0.95, 0.78) \
		.with({"cooldown": 8.0, "reach": 6.5, "icon": "ROAR", "walk": 0.2, "tough": true, "anim": Clip.make(0.95, [[0.0, {}], [0.26, INHALES], [0.35, ROARS, "in"], [0.74, ROARS], [0.95, {}]])}) \
		.at(0.04, func(c: Cast) -> void: c.sound(SFX + "inhale", -2.0)) \
		.at(0.32, func(c: Cast) -> void:
			c.melee({"dmg": 9.0, "knock": 19.0, "lift": 0.35, "reach": 8.0, "arc": 75.0, "height": 3.0, "melee": false, "sound": SFX + "fist"})
			c.voice("roar")
			c.f.body.squash(0.16)
			for w: Variant in c.arena.views:
				w.shake_at(c.f.global_position, 0.45)) \
		.every(0.32, 0.07, 5, func(c: Cast, i: int) -> void: _shout(c, i))


## What can be seen of a shout: air, and what flies out with it.
static func _shout(c: Cast, i: int) -> void:
	var mouth := c.f.head_point() + c.flat() * 0.5
	c.fx().ring(mouth + c.flat() * (0.8 + 1.5 * i), 0.8 + 0.55 * i, Color(0.85, 0.95, 0.65, 0.5), 0.26, c.flat())
	c.fx().burst(mouth, {"count": 8, "dir": c.flat(), "spread": 24.0, "speed": 19.0, "color": Color(0.9, 1.0, 0.75, 0.6), "size": 0.06, "stretch": 7.0, "life": 0.38, "gravity": 1.0, "drag": 2.0})
	c.fx().dust(c.f.global_position + c.flat() * (1.2 + 1.4 * i), 4, c.flat())


# --- R: the mud bath ----------------------------------------------------------------------------------------------------

func _bath() -> Move:
	var up := {"hips_at": [0, 0.0, 0], "spine": -6, "chest": -8, "head": 14, "arm_l": [30, 60], "arm_r": [30, 60], "fore_l": 70, "fore_r": 70, "leg_r": [84, 14, 10], "shin_r": 96, "leg_l": [2, 12, 12], "shin_l": 8}
	var down := {"hips_at": [0, -0.2, 0.04], "hips": 8, "spine": 16, "chest": 10, "head": -10, "arm_l": [-20, 60], "arm_r": [-20, 60], "fore_l": 30, "fore_r": 30, "leg_r": [44, 14, 10], "shin_r": 62, "leg_l": [20, 16, 12], "shin_l": 50}
	return Move.new("Mud Bath", "Stamps, and the ground turns to mud for six seconds. Others can hardly walk in it. He takes a quarter less damage there.").time(0.6, 0.42) \
		.with({"cooldown": 11.0, "reach": 3.2, "icon": "MUD", "walk": 0.3, "tough": true, "anim": Clip.make(0.6, [[0.0, {}], [0.17, up], [0.24, down, "in"], [0.42, down], [0.6, {}]])}) \
		.at(0.23, func(c: Cast) -> void:
			var at := Kit.floor_at(c.arena, c.f.global_position)
			c.sound(SFX + "stomp", 1.0)
			c.f.body.squash(-0.2)
			Mud.splash(c.fx(), at + Vector3.UP * 0.2, 26, 8.0)
			c.thing({"at": at + Vector3.UP * 0.02, "look": Mud.puddle(BATH, c.id % 3), "life": 6.0, "tick": _wallow.bind(BATH, 0.5, 1.2, 0.6, true)}))


## Whoever stands in it is slow and gets hurt a little, now and then; if it is cosy, he likes it. Jumping keeps people out of it.
static func _wallow(th: Thing, dt: float, radius: float, every: float, dmg: float, slow: float, cosy: bool) -> void:
	Mud.breathe(th)
	var c := th.cast
	var me := c.f
	var d := me.global_position - th.global_position
	if cosy and me.alive() and absf(d.y) < 1.5 and Vector2(d.x, d.z).length() < radius:
		Kit2.keep_buff(me, "wallowing", 0.3, {"taken": 0.75, "color": Mud.GREEN})
	th.mem.wait = th.mem.get("wait", 0.15) - dt
	if th.mem.wait > 0.0:
		return
	th.mem.wait = every
	th.mem.n = th.mem.get("n", 0) + 1
	for i in 3:
		Mud.bubble(c.arena.fx, th.global_position, radius)
	if th.mem.n % 2 == 1:
		Sfx.at(SFX + "bubble", th.global_position, -4.0)
	Kit.quake(c, th.global_position, 0.0, radius, {"dmg": dmg, "knock": 0.5, "lift": 0.0, "melee": false, "flurry": true, "key": "%s/%d" % [th.key, th.mem.n], "buff": ["muddy", every + 0.25, {"speed": slow, "color": Mud.BROWN}], "sound": SFX + "squelch"})


# --- Q: his swamp -------------------------------------------------------------------------------------------------------

## Roars, the whole place turns to swamp, and then he comes down on it belly first, where you look.
func _swamp() -> Move:
	var crouch := {"hips_at": [0, -0.34, 0], "hips": 10, "spine": 24, "chest": 12, "head": -28, "arm_l": [-50, 30], "arm_r": [-50, 30], "fore_l": 20, "fore_r": 20, "leg_l": [68, 18, 10], "leg_r": [68, 18, 10], "shin_l": 100, "shin_r": 100, "foot_l": -20, "foot_r": -20}
	var rise := {"hips": 0, "spine": -12, "chest": -12, "head": -8, "arm_l": [168, 34], "arm_r": [168, 34], "fore_l": 14, "fore_r": 14, "leg_l": [-8, 14, 6], "leg_r": [-20, 14, 6], "shin_l": 30, "shin_r": 44, "foot_l": 44, "foot_r": 44}
	var star := SPLAT.duplicate()
	star.merge({"hips_at": [0, 0, 0], "hips": 72}, true)
	return Move.new("My Swamp", "Roars, and everything round him turns to swamp and holds on to people's feet. Then he jumps, and all of him comes down where you look.").time(3.6, 3.2) \
		.with({"reach": 7.0, "icon": "SWAMP", "walk": 0.0,
			"anim": Clip.make(3.6, [[0.0, {}], [0.3, INHALES], [0.42, ROARS, "in"], [1.05, ROARS], [1.22, crouch], [1.34, rise, "in"], [1.75, rise], [1.95, star], [3.1, star], [3.6, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			Kit2.jam(c, "music/ult_ogreman", 3.4)
			c.sound(SFX + "inhale", 0.0)) \
		.at(0.3, func(c: Cast) -> void: c.voice("swamp")) \
		.at(0.4, func(c: Cast) -> void:
			var at := Kit.floor_at(c.arena, c.f.global_position)
			c.sound(SFX + "stomp", 3.0, 0.8)
			Mud.splash(c.fx(), at + Vector3.UP * 0.2, 50, 13.0)
			for w: Variant in c.arena.views:
				w.shake_at(at, 0.7)
			c.thing({"at": at + Vector3.UP * 0.03, "look": Mud.puddle(SWAMP, c.id % 3), "life": 4.0, "tick": _wallow.bind(SWAMP, 0.4, 0.8, 0.4, false)})) \
		.every(0.42, 0.1, 6, func(c: Cast, i: int) -> void: _shout(c, i % 4)) \
		.at(1.3, func(c: Cast) -> void:
			c.hop(17.0)
			c.f.body.squash(0.3)
			c.sound(SFX + "leap", 3.0, 0.8)
			Mud.splash(c.fx(), c.f.global_position + Vector3.UP * 0.2, 20, 8.0)) \
		.during(1.3, 3.2, _come_down)


static func _come_down(c: Cast, dt: float) -> void:
	if c.data.has("down"):
		return
	if c.t < 2.2 and c.mine(): # Until he falls he can still pick his place.
		c.f.dash(c.flat() * 9.0, 0.1, false)
	if c.mine() and c.t > 1.95:
		c.f.velocity.y -= 40.0 * dt
	if c.t < 1.5:
		return
	if not c.f.grounded():
		var fell: float = c.data.get("fell", 0.0) # Off a ledge it takes longer: the move waits for the floor, but not for ever.
		if c.t > 3.0 and fell < 3.0:
			c.data.fell = fell + dt
			c.t = 3.0
		return
	c.data.down = true
	var at := Kit.floor_at(c.arena, c.f.global_position)
	c.blast({"at": at + Vector3.UP * 0.8, "radius": 6.0, "dmg": 34.0, "knock": 26.0, "lift": 0.65, "key": "land", "tag": "quake", "sound": SFX + "belly"})
	c.f.body.play(_LIES)
	c.f.body.squash(-0.3)
	Seismic.prepare()
	Seismic._lay(c.arena, at, Vector3.UP, 5.0, 0.7)
	c.sound(SFX + "crash", 5.0)
	for w: Variant in c.arena.views:
		w.shake_at(at, 1.0)
	Mud.splash(c.fx(), at + Vector3.UP * 0.3, 40, 15.0)
	for i in 10: # It goes up all round him.
		var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 10.0)
		Mud.splash(c.fx(), at + out * 2.6 + Vector3.UP * 0.2, 8, 11.0, Vector3.UP + out * 0.35, 14.0)
	c.t = maxf(c.t, 2.7)


static var _LIES := Clip.make(0.9, [[0.0, SPLAT, "line"], [0.4, SPLAT],
	[0.65, {"hips_at": [0, -0.4, 0], "hips": 42, "spine": 14, "chest": 6, "head": -36, "arm_l": [84, 26], "arm_r": [84, 26], "fore_l": 30, "fore_r": 30, "leg_l": [100, 18, 10], "shin_l": 112, "leg_r": [16, 18, 10], "shin_r": 84, "foot_r": 20}, "line"],
	[0.9, {}]], {"aims": false})


# --- As a computer player --------------------------------------------------------------------------------------------

## Runs in with the stampede, roars at whoever is close or at a crowd, stamps up mud once he has somebody next to him, onions from afar.
func habits(_f: Fighter, b: Bot) -> void:
	b.want = {1: 2.0 if b.far > 4.0 else 0.4, 2: 2.0 if b.far > 4.5 else 0.5, 4: 2.2 if b.around(6.0) > 1 else 0.9, 5: 1.8 if b.near < 3.5 else 0.0}
	b.want[3] = 3.0
