extends "res://src/roster/parts/guest.gd"
## The Epic Gamer: a big man with chips in his beard. Everything he does, he does with his belly: it parries, it lands on people, and
## when his heart gives out he parries that too, for five seconds.

const Seismic := preload("res://src/roster/parts/seismic.gd")
const Limp := preload("res://src/roster/parts/epic_gamer_limp.gd")
const ChipBag := preload("res://src/roster/parts/chip_bag.gd")
const HeartAttack := preload("res://src/roster/parts/heart_attack.gd")
const CHIP := Color("ffb02e")
const DUSTY := Color("cdbb9c") ## The air of a slap.

## Seconds between the parry and the end.
const LAST := 5.0
## Dead Weight: how long he lies about if nobody hits him, and how long at most, however often they do.
const LIMP := 6.0
const LIMP_MOST := 8.0
## How long the belly blocks.
const BLOCKS := 0.65
## Falling this fast or slower makes the smallest boom, that fast the biggest (m/s). About 4 m and 24 m of falling.
const SLOW := 28.0
const FAST := 72.0
## What a bag does to people.
const FED := ["fed", 5.0, {"wide": 1.75, "speed": 0.38, "nimble": 0.4, "jump": 0.45, "gravity": 2.3, "color": CHIP}]

## In the air and on the floor, belly first, and as low as his feet were: it is the belly that lands.
const FLOP := {"hips": [72, 0], "spine": [-8, 0], "chest": [-12, 0], "head": [-44, 0], "hips_at": [0, -0.5, 0], "arm_l": [96, 74], "arm_r": [96, 74], "fore_l": 10, "fore_r": 10, "fist_l": 0, "fist_r": 0, "leg_l": [-14, 20], "leg_r": [-14, 20], "shin_l": 24, "shin_r": 24}
const FLOPPED := {"hips": [80, 0], "spine": [-4, 0], "chest": [-6, 0], "head": [-50, 0], "hips_at": [0, -0.56, 0], "arm_l": [100, 84], "arm_r": [100, 84], "fore_l": 6, "fore_r": 6, "fist_l": 0, "fist_r": 0, "leg_l": [-6, 24], "leg_r": [-6, 24], "shin_l": 10, "shin_r": 10}
## Both hands under it, and up with it.
const HOIST := {"hips": [-10, 0], "spine": [-14, 0], "chest": [-10, 0], "head": [18, 0], "hips_at": [0, -0.08, 0.06], "arm_l": [12, 16], "arm_r": [12, 16], "fore_l": 48, "fore_r": 48, "fist_l": 0, "fist_r": 0, "leg_l": [18, 20], "leg_r": [18, 20], "shin_l": 34, "shin_r": 34}
## How the belly swings on once it is up: over the top, back under it, and still.
static var _SWUNG := HOIST.merged({"hips": [-16, 0], "spine": [-20, 0], "chest": [-8, 0], "head": [22, 0], "hips_at": [0, -0.03, 0.14], "arm_l": [24, 18], "arm_r": [24, 18], "fore_l": 40, "fore_r": 40}, true)
static var _SAGGED := HOIST.merged({"hips": [-5, 0], "spine": [-9, 0], "hips_at": [0, -0.13, 0.02], "arm_l": [6, 14], "arm_r": [6, 14], "fore_l": 54, "fore_r": 54}, true)
## A bag held against the belly; the belly pushes, the arms follow.
const HUG := {"hips": [6, 0], "spine": [12, 0], "chest": [10, 0], "head": [-12, 0], "arm_l": [34, 10], "arm_r": [34, 10], "fore_l": 92, "fore_r": 92, "fist_l": 0.3, "fist_r": 0.3}
const PASS := {"hips": [-8, 0], "spine": [-14, 0], "chest": [2, 0], "head": [6, 0], "arm_l": [92, 4], "arm_r": [92, 4], "fore_l": 6, "fore_r": 6, "fist_l": 0, "fist_r": 0}
const BOUNCE := {"hips": [-20, 0], "spine": [-20, 0], "chest": [-16, 0], "head": [26, 0], "hips_at": [0, 0.04, 0.42], "arm_l": [-44, 66], "arm_r": [-44, 66], "fore_l": 16, "fore_r": 16, "fist_l": 0, "fist_r": 0, "leg_l": [-8, 14], "leg_r": [-24, 14], "shin_l": 8, "shin_r": 24}

static var _BOUNCE := Clip.make(0.5, [[0.0, BOUNCE, "in"], [0.3, BOUNCE], [0.5, {}]], {"aims": false})
static var _REBOUND := FLOPPED.merged({"spine": [-14, 0], "chest": [-14, 0], "hips_at": [0, -0.42, 0], "leg_l": [-22, 24], "leg_r": [-22, 24], "arm_l": [84, 80], "arm_r": [84, 80]}, true) ## The belly throws him up again a little.
static var _SPLAT := Clip.make(0.62, [[0.0, FLOPPED], [0.1, _REBOUND], [0.2, FLOPPED, "in"], [0.42, FLOPPED], [0.62, {}]], {"aims": false})
static var _FEED := Clip.make(0.5, [[0.0, {}], [0.11, HUG], [0.18, PASS, "in"], [0.32, PASS], [0.5, {}]])
static var _PARRIED := Clip.make(0.9, [[0.0, {"spine": [24, 0], "chest": [20, 0], "head": [10, 0], "arm_l": [50, -20], "arm_r": [50, -20], "fore_l": 120, "fore_r": 120}],
	[0.22, {"spine": [-18, 0], "chest": [-20, 0], "head": [-24, 0], "arm_l": [70, 92], "arm_r": [70, 92], "fore_l": 24, "fore_r": 24}, "in"], [0.7, {"spine": [-18, 0], "chest": [-20, 0], "head": [-24, 0], "arm_l": [70, 92], "arm_r": [70, 92], "fore_l": 24, "fore_r": 24}], [0.9, {}]], {"aims": false})


func setup() -> void:
	ult_time = 60.0 # A quarter slower than everybody.
	guest("EPIC GAMER", "What did the gamer say to you?", "Heavy", Weight.HEAVY, CHIP, 1.8, 0.5)
	stance = {"spine": Vector3(-5, 0, 0), "chest": Vector3(-3, 0, 0), "head": Vector3(4, 0, 0), "arm_l": Vector3(26, 26, 0), "arm_r": Vector3(26, 26, 0), "fore_l": Vector3(78, 0, 0), "fore_r": Vector3(78, 0, 0),
		"leg_l": Vector3(8, 12, 8), "leg_r": Vector3(-6, 12, 14)}
	gait = {"stride": 2.3, "lean": 5.0, "twist": 12.0, "sway": 8.0, "lift": 0.05, "arm": 34.0, "spread": 24.0}
	sounds = {"punch": "sfx/epic_gamer/slap", "punch_heavy": "sfx/epic_gamer/smack", "launch": "", "dash": "sfx/epic_gamer/fling", "whoosh": "sfx/epic_gamer/swing", "jump": "sfx/epic_gamer/swing", "land": "sfx/epic_gamer/tumble", "ult_start": ""}
	attack = [_windmill()]
	special = _chips()
	trick = _shield()
	power = _dead_weight()
	gadget = _slam()
	ult = Move.new("Parry a Heart Attack", "By itself, when it is full and he would be knocked out: nothing can stop him for five seconds. Then his heart does.").with({"passive": true, "reach": 0.0, "icon": "HEART"})
	for m: Move in attack: # Whoever these kill falls down on the spot.
		m.drops = true


const SLAPS := 6
const SLAP := 0.15 ## Seconds between two slaps.

## A fight behind the school: eyes shut, head turned away, both arms going round like a windmill. Then he needs a moment.
func _windmill() -> Move:
	var keys := [[0.0, {}]]
	for i in SLAPS * 2 + 1: # Two keys for each slap. Arms go up behind, over the top and down in front, half a turn apart.
		var a := 260.0 - i * 90.0
		var sway := 1.0 if i % 4 < 2 else -1.0
		keys.append([0.12 + i * SLAP * 0.5, {"spine": [10, 6 * sway], "chest": [8, 18 * sway, 4 * sway], "head": [16, -34, 12], "hips": [0, 0, 3 * sway],
			"arm_r": [a, 12], "arm_l": [a - 180.0, 12], "fore_r": 16, "fore_l": 16, "fist_r": 0, "fist_l": 0}, "line"])
	var puffed := {"spine": [34, 0], "chest": [20, 0], "head": [-14, 0], "arm_l": [58, 8], "arm_r": [58, 8], "fore_l": 26, "fore_r": 26, "fist_l": 0.3, "fist_r": 0.3}
	var breath := puffed.merged({"spine": [28, 0], "chest": [10, 0], "head": [-24, 0]}, true)
	var round_ := {"arm_l": [58.0 - 1080.0, 8], "arm_r": [58.0 - 1080.0, 8]}
	var rest := {"arm_l": [26.0 - 1080.0, 26], "arm_r": [26.0 - 1080.0, 26]} # The stance, three turns on. _unwind() takes them off.
	keys.append_array([[1.16, puffed.merged(round_, true)], [1.32, breath.merged(round_, true)], [1.48, puffed.merged(round_, true)], [1.62, rest], [1.8, rest]])
	return blow("Windmill Slaps", "Shuts his eyes and windmills both arms. Then he has to catch his breath.", "SLAPS", 1.62, 1.02, 2.4, Clip.make(1.8, keys, {"aims": false}), {"lunge": 2.4}) \
		.every(0.12, SLAP, SLAPS, func(c: Cast, i: int) -> void:
			var last := i == SLAPS - 1
			c.melee({"dmg": 3.3, "knock": 11.0 if last else 1.5, "lift": 0.35, "reach": 2.6, "arc": 100.0, "key": "s%d" % i, "flurry": not last, "sound": "sfx/epic_gamer/smack" if last else "sfx/epic_gamer/slap"})
			var way := 1.0 if i % 2 else -1.0
			c.fx().slash(c.f, DUSTY, 1.7, -62.0, 40.0, (74.0 + 8.0 * (i % 3)) * way, 0.14, 0.66)
			c.sound("swing", -9.0, 1.0 + 0.05 * i)
			c.f.body.squash(-0.07 if i % 2 else 0.05)) \
		.at(1.1, func(c: Cast) -> void:
			c.sound("wheeze", -3.0)
			c.fx().burst(c.f.top() + Vector3.UP * 0.05, {"count": 6, "dir": Vector3.UP, "spread": 60.0, "speed": 2.4, "color": Color(0.7, 0.86, 1.0, 0.85), "add": false, "size": 0.07, "life": 0.6, "gravity": 7.0, "grow": 0.6})) \
		.after(_unwind)


## Three times round is back where they were: without this the arms would whirl all the way back in a blink.
static func _unwind(c: Cast) -> void:
	var b := c.f.body
	if b.clip == c.move.anim:
		b.stop()
	for j: String in ["arm_l", "arm_r"]:
		if b.now.has(j):
			b.now[j].x = wrapf(b.now[j].x, -100.0, 260.0)


## He keeps a bag ready.
func dress(f: Fighter, body: Body) -> void:
	tuck_away(f, "bag", body.attach(ChipBag.bag(), "DEF-spine.003", "blade", Vector3(0, -0.14, 0.42), Vector3.ZERO, 0.72))


# --- What goes on by itself ------------------------------------------------------------------------------------------

func tick(f: Fighter, dt: float) -> void:
	Seismic.rehearse(f.arena)
	if f.mem.has("limp") and f.flag("limp"):
		(f.mem.limp as Limp).tick(f, dt)
	var belly := 0.0 # 1: gone. Below 0: more of it than ever.
	if f.mem.has("heart"):
		f.mem.heart -= dt
		belly = clampf(1.0 - f.mem.heart / LAST, 0.0, 1.0) * 1.1
		if f.mem.heart <= 0.0 and f.arena.host() and f.arena.running() and not f.mem.has("over"):
			f.mem.over = true
			f.arena.tell.rpc(f.seat, "heart_over", f.global_position, Vector3.ZERO)
			f.arena.expire(f)
			return
	elif f.flag("parry"):
		belly = -0.4
	elif f.cast and f.cast.slot == 5:
		belly = -0.25
	# It hangs on a spring: whatever stops or starts him, the belly comes after.
	var now: float = f.get_meta("belly", 0.0)
	var going: float = f.get_meta("belly_v", 0.0)
	var jolt: Vector3 = f.velocity - f.get_meta("belly_at", f.velocity)
	f.set_meta("belly_at", f.velocity)
	if jolt.length() > 3.0:
		going -= minf(jolt.length(), 24.0) * 0.2
	going += ((belly - now) * 340.0 - going * 9.0) * minf(dt, 0.033)
	now = clampf(now + going * minf(dt, 0.033), -0.6, 1.15)
	f.set_meta("belly", now)
	f.set_meta("belly_v", going)
	if absf(now - float(f.get_meta("belly_shown", 0.0))) > 0.004:
		f.set_meta("belly_shown", now)
		for m: MeshInstance3D in Body._meshes(f.body.model):
			var i := m.find_blend_shape_by_name("Thin")
			if i >= 0:
				m.set_blend_shape_value(i, now)


func last_stand(f: Fighter) -> bool:
	return f.ult >= 99.0 and not f.mem.has("heart")


func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	match what:
		"last_stand": _parry_heart(f)
		"heart_over": _burst(f, a)
		"back_up":
			f.mem.erase("fell")
			f.velocity = Vector3.ZERO
			if f.is_local:
				f.global_position = a + Vector3.UP * 3.5
				f.reset_physics_interpolation()
		"bounced": _boing(f, b)
		"slam": _landed(f, a, clampf(b.x, 0.0, 1.0))
		"crash":
			Sfx.at("sfx/epic_gamer/tumble", a, 3.0, 0.9)
			_quake(f.arena, a, b, 3.4 + 3.2 * clampf(b.length() - 1.0, 0.0, 1.0), 0.12 + 0.6 * clampf(b.length() - 1.0, 0.0, 1.0))
		"up":
			if f.cast and f.cast.slot == 4:
				f.cast.finish()


func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	match tag:
		"parried": _boing(f, victim.global_position - f.global_position)
		"doritos":
			ChipBag.feed(victim)
			f.arena.fx.word("NOM NOM", victim.top() + Vector3.UP * 0.35, CHIP, 1.0, 0.9)


# --- Doritos ---------------------------------------------------------------------------------------------------------

## It does them good, and that is the problem.
func _chips() -> Move:
	var m := Arts.shots("Family Size", "A bag of Doritos, right into somebody's mouth. It heals them, but it makes them fat: slow and far too heavy to jump.", "CHIPS", 8.0, {"made": ChipBag.bag, "color": CHIP, "dmg": 0.0, "heal": 18.0,
		"knock": 0.0, "stun": 0.95, "speed": 46.0, "radius": 1.1, "life": 1.3, "spin": 620.0, "trail": false, "scale": 2.4, "buff": FED, "tag": "doritos", "flurry": true, "sound": "sfx/epic_gamer/bag", "shot_sound": "fling"}) \
		.at(0.0, func(c: Cast) -> void:
			c.voice("crumbs")
			_hold_bag(c, true)) \
		.at(0.17, _hold_bag.bind(false)) \
		.after(_hold_bag.bind(false))
	m.anim = _FEED
	return m


static func _hold_bag(c: Cast, on: bool) -> void:
	var bag: Variant = c.f.get_meta("bag", null)
	if is_instance_valid(bag):
		bag.visible = on


# --- The belly parries -----------------------------------------------------------------------------------------------

## The buff does the work: see Arena._parry for blows and Shot._touch for things that fly.
func _shield() -> Move:
	return Move.new("Belly Shield", "Holds his belly up for a moment. Whoever hits it is sent flying at least as hard as they hit, and shots go back.").time(0.95, 0.8) \
		.with({"cooldown": 5.5, "reach": 3.0, "walk": 0.2, "tough": true, "icon": "PARRY", "anim": Clip.make(0.95, [[0.0, {}], [0.07, HOIST, "in"], [0.17, _SWUNG], [0.31, _SAGGED], [0.45, HOIST], [0.76, HOIST], [0.95, {}]], {"aims": false})}) \
		.at(0.04, func(c: Cast) -> void:
			c.f.buff("belly", BLOCKS, {"parry": true, "tough": true, "size": 1.08})
			c.f.body.squash(0.2)
			c.fx().dust(c.f.global_position, 6)
			c.sound("brace")) \
		.after(func(c: Cast) -> void: c.f.unbuff("belly"))


func _boing(f: Fighter, way: Vector3) -> void:
	way = (way * Vector3(1, 0, 1)).normalized() if (way * Vector3(1, 0, 1)).length() > 0.05 else Basis(Vector3.UP, f.facing) * Vector3.FORWARD
	f.facing = atan2(-way.x, -way.z)
	f.body.play(_BOUNCE)
	f.body.squash(0.35)
	f.cooldowns[2] = minf(f.cooldowns[2], 2.0)
	var at := f.center() + way * 0.7
	f.arena.fx.burst(at, {"count": 20, "dir": way, "spread": 50.0, "speed": 12.0, "color": Color(0.8, 0.74, 0.66, 0.5), "add": false, "size": 0.5, "life": 0.5, "gravity": 0.0, "grow": 1.8, "drag": 6.0})
	f.arena.fx.burst(at, {"count": 16, "dir": way + Vector3.UP * 0.4, "spread": 60.0, "speed": 9.0, "color": CHIP, "add": false, "size": 0.08, "life": 0.7, "gravity": 14.0})
	f.arena.fx.word("BOING!", f.top() + Vector3.UP * 0.4, CHIP, 1.5, 0.8)
	for w: Variant in f.arena.views:
		w.shake_at(at, 0.4)
	Sfx.at("sfx/epic_gamer/boing", at, 5.0)
	Sfx.voice(f, id, "joke")


# --- The belly lands -------------------------------------------------------------------------------------------------

## Up, and then down faster and faster. How hard it is depends on nothing but the speed he lands at, so a roof is worth climbing.
func _slam() -> Move:
	const DIVE := 0.44
	var gust := func(c: Cast) -> void: # The air he pushes aside.
		c.fx().burst(c.f.center() + Vector3.DOWN * 0.3, {"count": 3, "dir": Vector3.UP, "spread": 25.0, "speed": 7.0, "color": Color(0.85, 0.82, 0.78, 0.28), "add": false, "size": 0.35, "stretch": 5.0, "life": 0.3, "gravity": 0.0, "box": 0.7})
	return Move.new("Belly Slam", "Leaps far ahead, then drops like a rock, faster and faster. The further he falls, the bigger the quake.").time(5.0, 4.85) \
		.with({"cooldown": 7.0, "reach": 11.0, "walk": 0.6, "tough": true, "icon": "SLAM", "anim": Clip.make(5.0, [[0.0, {}], [0.1, {"spine": 18, "chest": 10, "head": -20, "hips_at": [0, -0.2, 0], "arm_l": [-50, 30], "arm_r": [-50, 30], "leg_l": [44, 12], "leg_r": [36, 12], "shin_l": 80, "shin_r": 74}],
			[0.28, {"spine": -14, "chest": -14, "head": -10, "arm_l": [150, 40], "arm_r": [150, 40], "fore_l": 20, "fore_r": 20, "leg_l": [30, 14], "leg_r": [10, 14], "shin_l": 60, "shin_r": 50}], [DIVE, FLOP], [4.9, FLOP], [5.0, {}]], {"aims": false})}) \
		.at(0.08, func(c: Cast) -> void:
			c.f.buff("slam", 5.0, {"fall": 2.1, "tough": true})
			var fast := 18.0
			if c.f.bot: # Not past them, and not off the map.
				fast = clampf(c.target.global_position.distance_to(c.f.global_position) / 0.8, 3.0, fast) if is_instance_valid(c.target) else 8.0
				if not _ground(c.f, c.flat() * fast * 0.8):
					fast = 3.0
			c.dash(c.flat() * fast, 0.8, false)
			c.hop(17.0)
			c.f.body.squash(0.3)
			c.fx().dust(c.f.global_position, 14)
			c.voice("flop")) \
		.at(DIVE, func(c: Cast) -> void:
			if c.f.bot and c.arena.ray(c.f.global_position, c.f.global_position + Vector3.DOWN * 40.0).is_empty():
				c.finish() # Nothing down there.
				return
			c.f.body.squash(0.25)
			c.sound("fling", 2.0, 0.75)) \
		.during(0.3, 4.4, func(c: Cast, dt: float) -> void:
			if c.data.has("down"):
				return
			if c.t > DIVE:
				if c.mine():
					c.f.velocity.y = minf(c.f.velocity.y, 0.0) - 85.0 * dt
				if c.f.velocity.y < -18.0 and Engine.get_physics_frames() % 2 == 0:
					gust.call(c)
			if c.mine() and c.f.is_on_floor() and c.f.velocity.y <= 0.1:
				c.data.down = true
				c.dash(Vector3.ZERO, 0.02, false)
				var p := clampf(inverse_lerp(SLOW, FAST, -c.f._fall), 0.0, 1.0)
				c.arena.tell.rpc(c.f.seat, "slam", c.f.global_position, Vector3(p, 0, 0))
				var h := {"at": c.f.global_position + Vector3.UP * 0.6, "radius": _wide(p) * 0.5, "dmg": lerpf(12.0, 32.0, p), "knock": lerpf(16.0, 27.0, p), "lift": 0.65, "sound": "punch_heavy", "key": "slam", "tag": "quake"}
				c.blast(h)
				h.merge({"radius": _wide(p), "dmg": h.dmg * 0.55, "knock": h.knock * 0.85}, true) # Further out it only shakes them off their feet.
				c.blast(h)) \
		.after(func(c: Cast) -> void: c.f.unbuff("slam"))


static func _wide(p: float) -> float:
	return lerpf(4.8, 12.0, p)


func _landed(f: Fighter, at: Vector3, p: float) -> void:
	if f.cast and f.cast.slot == 5:
		f.cast.data.down = true
		f.cast.t = f.cast.move.duration - 0.62
	f.unbuff("slam")
	f.body.play(_SPLAT)
	f.body.squash(-0.35)
	f.freeze = maxf(f.freeze, 0.06 + 0.1 * p)
	Sfx.at("sfx/epic_gamer/flop", at, 2.0 + 3.0 * p, 1.05 - 0.2 * p)
	_quake(f.arena, at, Vector3.UP, _wide(p), 0.3 + 0.7 * p)
	if p > 0.5:
		f.arena.fx.word("BOOM", at + Vector3.UP * 2.6, DUSTY, 1.4 + 1.4 * p, 0.9)


## The ground breaks as in Seismic.hit, but it sounds like his weight on concrete.
static func _quake(arena: Arena, at: Vector3, n: Vector3, radius: float, power: float) -> void:
	Seismic.prepare()
	Seismic._lay(arena, at, n, radius, power)
	for w: Variant in arena.views:
		w.shake_at(at, 0.4 + 0.6 * power)
	if power > 0.45: # It goes on rumbling for a moment.
		for i in 3:
			var t := arena.fx.create_tween()
			t.tween_interval(0.22 + 0.16 * i)
			t.tween_callback(func() -> void:
				for w: Variant in arena.views:
					w.shake_at(at, 0.22 * power))
	Sfx.at("sfx/epic_gamer/quake", at, -4.0 + 8.0 * power, 1.1 - 0.35 * power)


# --- Dead weight -----------------------------------------------------------------------------------------------------

## He lets go of himself. Anybody who can't resist makes a ball of him, and a stronger one with every blow.
func _dead_weight() -> Move:
	return Move.new("Dead Weight", "Throws himself forward, limp; steer a little in the air. Every hit he takes sends him bouncing and makes him stronger. Jump to get up; after eight seconds he does by himself.").time(LIMP, 99.0) \
		.with({"cooldown": 9.0, "reach": 6.0, "walk": 0.0, "turn": false, "tough": true, "icon": "LIMP"}) \
		.at(0.0, func(c: Cast) -> void:
			var f := c.f
			f.buff("limp", LIMP + 0.1, {"limp": true, "tough": true, "taken": 0.75})
			f.mem.limp_from = f.arena.clock
			f.mem.limp = Limp.new(f)
			if c.mine():
				var way := c.flat()
				f.velocity = way * (FLING if not f.bot or _ground(f, way * 8.0) and _ground(f, way * 16.0) and _ground(f, way * 22.0) else 4.0) + Vector3.UP * 9.5
			f.body.squash(0.25)
			c.sound("fling", 0.0, 0.9)
			c.fx().dust(f.global_position, 12, -c.flat())
			f.mem.rolled = f.velocity
			f.mem.left = 2
			f.mem.crashes = 0
			f.mem.struck = 0
			f.mem.rest = 0.0
			c.voice("hurt")) \
		.after(func(c: Cast) -> void:
			c.f.unbuff("limp")
			c.f.mem.erase("limp")
			c.f._fall = 0.0)


## How fast he throws himself (m/s), and how far he can turn in the air (degrees a second).
const FLING := 20.0
const TURN := 50.0


## A little say in where he goes: bends his way toward the stick, and brakes or helps a bit. Never enough to turn round.
static func _steer(f: Fighter, dt: float) -> void:
	var want := f.intent.move
	if want.length() < 0.1:
		return
	var flat := f.velocity * Vector3(1, 0, 1)
	if flat.length() > 3.0:
		var off := flat.signed_angle_to(want, Vector3.UP)
		if absf(off) < 2.4: # Pulling straight back only brakes.
			var most := deg_to_rad(TURN) * want.length() * dt
			flat = flat.rotated(Vector3.UP, clampf(off, -most, most))
	var fast := maxf(flat.length(), 9.0)
	flat = (flat + want * 12.0 * dt).limit_length(fast)
	f.velocity = Vector3(flat.x, f.velocity.y, flat.z)


## Whether there is something to land on over there.
static func _ground(f: Fighter, off: Vector3) -> bool:
	var at := f.global_position + off + Vector3.UP * 2.0
	return not f.arena.ray(at, at + Vector3.DOWN * 16.0).is_empty()


func took(f: Fighter, h: Dictionary) -> void:
	if not f.flag("limp") or f.cast == null or h.a < 0 or h.get("q", false) or h.hp <= 0.0:
		return
	var way: Vector3 = h.k * Vector3(1, 0, 1)
	var by := f.arena.by_seat(h.a)
	if way.length() < 0.5 and by:
		way = (f.global_position - by.global_position) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.05 else Vector3.FORWARD
	var fast := clampf((h.k as Vector3).length() * 1.6, 28.0, 46.0)
	f.velocity = way * fast * 0.8 + Vector3.UP * fast * 0.56
	f.mem.rolled = Vector3.ZERO # What he touched before doesn't count any more.
	f.mem.rest = 0.0
	if f.arena.clock - float(f.mem.get("grew", -9.0)) < 0.25:
		return
	f.mem.grew = f.arena.clock
	f.mem.struck = int(f.mem.struck) + 1
	f.mem.left = 5 + int(f.mem.struck)
	var most := LIMP_MOST - (f.arena.clock - float(f.mem.limp_from)) # By the clock: hit-stop doesn't make it any longer.
	f.cast.t = maxf(minf(f.cast.t, 1.2) if f.mem.struck <= 5 else f.cast.t, LIMP - most)
	f.buffs.limp.left = maxf(LIMP + 0.1 - f.cast.t, 0.05)
	var n := mini((int(f.mem.get("beef", 0)) if f.has_buff("beef") else 0) + 1, 5)
	f.mem.beef = n
	f.buff("beef", 10.0, {"damage": 1.0 + 0.15 * n, "knock": 1.0 + 0.1 * n, "speed": 1.0 + 0.06 * n, "size": 1.0 + 0.06 * n, "color": CHIP})
	f.arena.fx.word("STRONGER x%d" % n, f.top() + Vector3.UP * 0.4, CHIP, 0.9 + 0.12 * n, 0.8)
	Sfx.at("sfx/epic_gamer/boing", f.center(), 1.0, 1.0 - 0.07 * n)


func drive(f: Fighter, dt: float) -> bool:
	if not f.flag("limp") or f.cast == null:
		return false
	var last: Vector3 = f.mem.rolled # How he came into whatever he touched in the last step.
	for i in f.get_slide_collision_count():
		var hit := f.get_slide_collision(i)
		var n := hit.get_normal()
		var into := -last.dot(n)
		if into < 7.0:
			continue
		var left: int = f.mem.left
		f.mem.left = left - 1
		f.velocity = last.bounce(n) * (0.35 if left <= 0 else (0.84 if f.mem.struck > 0 else 0.55)) # By himself he doesn't get far.
		if n.y > 0.5 and left > 0:
			f.velocity.y = maxf(f.velocity.y, 9.0)
		if into > 10.0:
			_crash(f, hit.get_position(), n, clampf((into - 10.0) / 26.0, 0.0, 1.0))
		break
	f.velocity.y = maxf(f.velocity.y - Fighter.GRAVITY * 0.9 * f.stat("gravity") * dt, -45.0)
	var slow := f.is_on_floor() and absf(f.velocity.y) < 3.0
	if slow:
		var flat := (f.velocity * Vector3(1, 0, 1)).move_toward(Vector3.ZERO, 16.0 * dt)
		f.velocity = Vector3(flat.x, f.velocity.y, flat.z)
	else:
		_steer(f, dt)
	var c := f.cast
	if f.velocity.length() > 11.0: # Whoever is in the way.
		c.blast({"radius": 1.1, "dmg": 6.0, "knock": 14.0, "lift": 0.5, "key": "fly%d" % f.mem.crashes})
	f.mem.rest = float(f.mem.rest) + dt if slow and f.velocity.length() < 2.5 else 0.0
	if (f._want(Intent.JUMP) and c.t > 0.35) or (f.mem.struck > 0 and f.mem.rest > 0.45):
		f._buffer.erase(Intent.JUMP)
		f.velocity.y = Fighter.JUMP * 0.8
		f.arena.tell.rpc(f.seat, "up", Vector3.ZERO, Vector3.ZERO)
	f.mem.rolled = f.velocity
	f._fall = 0.0
	return true


## Owner's machine: he comes down on something, or against it.
func _crash(f: Fighter, at: Vector3, n: Vector3, p: float) -> void:
	f.mem.crashes = int(f.mem.crashes) + 1
	f.arena.tell.rpc(f.seat, "crash", at, n * (1.0 + p))
	f.cast.blast({"at": at + n * 0.6, "radius": 3.4 + 3.2 * p, "dmg": 7.0 + 8.0 * p, "knock": 14.0 + 6.0 * p, "lift": 0.6, "sound": "punch_heavy", "tag": "quake", "key": "crash%d" % f.mem.crashes})


# --- The heart -------------------------------------------------------------------------------------------------------

func _parry_heart(f: Fighter) -> void:
	f.stop_cast()
	f.state = Fighter.S.FREE
	f.held_by = null
	f.ult = 0.0
	f.mem.heart = LAST
	f.mem.erase("over")
	f.buff("heart", LAST + 2.0, {"deathless": true, "tough": true, "taken": 0.0, "speed": 1.5, "damage": 1.4, "knock": 1.2, "quick": 1.5, "haste": 2.5, "jump": 1.25, "rage": 0.0, "color": HeartAttack.YELLOW})
	f.body.play(_PARRIED)
	f.body.squash(0.35)
	f.freeze = 0.18
	HeartAttack.on(f, LAST)
	var fx := f.arena.fx
	fx.word("PARRIED", f.top() + Vector3.UP * 0.4, HeartAttack.YELLOW, 1.6, 1.6)
	fx.word("HEART ATTACK", f.top() + Vector3.UP * 0.6, Color("ff3b30"), 1.3, 1.6) # Goes above the other by itself.
	fx.explosion(f.center(), 3.0, HeartAttack.YELLOW)
	Sfx.at("sfx/epic_gamer/parried", f.center(), 5.0)
	if f.is_local:
		for v in f.arena.targets(f): # Out of his way.
			if v.global_position.distance_to(f.global_position) < 4.5 and not v.untouchable():
				f.arena.report_hit(f, v, {"dmg": 6.0, "knock": 16.0, "lift": 0.5, "melee": false, "flurry": true}, v.global_position - f.global_position)


## The end of it. The host counts the knockout right after this.
func _burst(f: Fighter, at: Vector3) -> void:
	var mid := at + Vector3.UP
	var fx := f.arena.fx
	fx.explosion(mid, 8.0, Color("ff8a2a"))
	fx.explosion(mid + Vector3.UP, 5.0, HeartAttack.YELLOW)
	_quake(f.arena, at, Vector3.UP, 9.0, 1.0)
	fx.smoke(mid, 5.0, Color(0.1, 0.08, 0.08, 0.7), 26, 2.4)
	fx.burst(mid, {"count": 70, "dir": Vector3.UP, "spread": 95.0, "speed": 21.0, "color": Color("9c1414"), "add": false, "size": 0.24, "life": 1.3, "gravity": 20.0, "grow": 0.6})
	fx.burst(mid, {"count": 60, "dir": Vector3.UP, "spread": 95.0, "speed": 18.0, "color": CHIP, "add": false, "size": 0.15, "life": 1.5, "gravity": 14.0, "grow": 0.8})
	Sfx.at("sfx/epic_gamer/burst", mid, 7.0)
	if f.is_local:
		for v in f.arena.targets(f):
			var far := v.center().distance_to(mid)
			if far < 9.0 and not v.untouchable() and not f.arena.wall_between(mid, v.center()):
				f.arena.report_hit(f, v, {"dmg": lerpf(38.0, 16.0, far / 9.0) / f.stat("damage"), "knock": 26.0 / f.stat("knock"), "lift": 0.6, "melee": false, "sound": "punch_heavy"}, v.center() - mid)


# --- As a computer player --------------------------------------------------------------------------------------------

## His belly is his guard, crisps are for people who run away and don't need the health, and he only goes limp where there is something to bounce
## off, or under a blow too big for the belly. With his heart giving out he runs at people until it does.
func habits(f: Fighter, b: Bot) -> void:
	if f.mem.has("heart"):
		if b.nearest and b.near < b.far - 2.0:
			b.turn_to(b.nearest)
		b.keep = Vector2(0.0, 0.7)
		b.want = {1: 0.0, 2: 0.0, 4: 0.0, 5: 4.0}
		b.from[5] = Vector2(5.0, 13.0)
		return
	if f.flag("limp"):
		_limp_on(f, b)
		return
	var runs := b.shy(b.goal) and b.far > 5.5
	b.want[1] = 2.0 if runs and Bot.life(b.goal) > 0.6 else 0.0
	b.from[5] = Vector2(4.0, 11.5)
	b.want[5] = 1.5
	b.guard = b.can(2) or b.can(4)
	# The belly comes out just before they hit it.
	var now := f.arena.clock
	for v in f.arena.enemies(f):
		var gap := v.global_position.distance_to(f.global_position)
		if gap < 3.8 and v.def.melee() and b.faces(v) and v.state == Fighter.S.FREE and (v.cast == null or v.cast.t < 0.3) and b.chance(4.0):
			b.memo.belly = now + 0.25
	b.want[2] = 12.0 if now < float(b.memo.get("belly", 0.0)) else 0.0
	b.from[2] = Vector2(0.0, 99.0)
	b.want[4] = 2.5 if b.far < 7.0 and f.is_on_floor() and _bouncy(f) else 0.0


## Enough walls close by to be thrown from one to the next, and no way out in between.
static func _bouncy(f: Fighter) -> bool:
	var walls := 0
	for i in 8:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		var from := f.center()
		if not f.arena.ray(from, from + way * 10.0).is_empty():
			walls += 1
		elif not _ground(f, way * 7.0) or not _ground(f, way * 14.0):
			return false
	if not f.arena.ray(f.center(), f.center() + Vector3.UP * 9.0).is_empty():
		walls += 1
	return walls >= 3


## Steers at people, and gets up before he goes over an edge, when nothing happens any more, or when the blow he did it for is over.
func _limp_on(f: Fighter, b: Bot) -> void:
	b.go = (b.to * Vector3(1, 0, 1)).normalized()
	if f.cast == null or f.cast.t < 0.4:
		return
	var flat := f.velocity * Vector3(1, 0, 1)
	var over := false
	for secs: float in [0.0, 0.35, 0.7]:
		var off := flat * secs
		if not f.arena.ray(f.center(), f.center() + off).is_empty():
			break
		if not _ground(f, off):
			over = true
			b.go = -flat.normalized()
	var ducked := f.arena.clock < float(b.memo.get("ducked", 0.0)) + 9.0
	var idle := int(f.mem.get("struck", 0)) == 0 and f.cast.t > 2.2
	if over or idle or float(f.mem.get("rest", 0.0)) > 0.25 or (ducked and f.cast.t > 1.2):
		b.memo.erase("ducked")
		b.hold = Intent.JUMP if Engine.get_physics_frames() % 4 < 2 else 0


func answer(f: Fighter, b: Bot, v: Fighter, slot: int) -> int:
	if f.mem.has("heart"):
		return 0
	var close := v.global_position.distance_to(f.global_position)
	if slot == 3 or (slot > 0 and not b.can(2) and v.cast.move.heavy(slot) and close < 6.0 and randf() < 0.4):
		if b.can(4):
			b.memo.ducked = f.arena.clock
			return Intent.POWER
	return Intent.TRICK if b.can(2) and (slot < 0 or close < 7.0) else 0
