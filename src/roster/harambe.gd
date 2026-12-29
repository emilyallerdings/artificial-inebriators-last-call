extends FighterDef
## Walks on his knuckles, hits with his whole back, and uses people as ammunition.

const Kit := preload("res://src/roster/parts/roster2_kit.gd")
const Props := preload("res://src/roster/parts/props.gd")
const Kid := preload("res://src/roster/parts/kid.gd")
const GOLD := Color("ffc24a")
const VINE := Color("5b8f3a")


func setup() -> void:
	name = "Harambe"
	tagline = "Cincinnati Zoo. Never forgotten."
	role = "Heavy"
	weight = Weight.HEAVY
	tough = 180.0
	color = GOLD
	height = 1.9
	radius = 0.6
	speed = 8.0
	stance = {
		"hips_at": Vector3(0, -0.2, -0.05), "hips": Vector3(30, 0, 0), "spine": Vector3(16, 0, 0), "chest": Vector3(6, 0, 0), "neck": Vector3(-14, 0, 0), "head": Vector3(-26, 0, 0),
		"arm_l": Vector3(66, 20, 0), "arm_r": Vector3(8, 34, 0), "fore_l": Vector3(12, 0, 0), "fore_r": Vector3(18, 0, 0),
		"leg_l": Vector3(66, 18, 20), "leg_r": Vector3(54, 20, 22), "shin_l": Vector3(66, 0, 0), "shin_r": Vector3(64, 0, 0),
		"foot_l": Vector3(-14, 0, 0), "foot_r": Vector3(-12, 0, 0), "fist_l": Vector3(1, 0, 0), "fist_r": Vector3(1, 0, 0),
	}
	gait = {"kind": "knuckle", "stride": 2.7, "leg": 34.0, "knee": 58.0, "lift": 0.12, "lean": 16.0, "twist": 8.0, "sway": 6.0, "arm": 40.0, "drag": true}
	sounds = {"punch": "sfx/harambe/thud", "punch_heavy": "sfx/harambe/thud", "launch": "", "dash": "sfx/harambe/swing", "whoosh": "", "land": "sfx/harambe/land", "ult_start": ""}
	attack = [
		_lasso(),
		_swing("Home Run", Clip.make(0.84, [
			[0.0, {}],
			[0.22, {"hips_at": [0, -0.1, -0.1], "hips": [10, -20], "spine": [0, -16], "chest": [-6, -46], "head": [-8, 60], "arm_r": [-30, 80], "fore_r": 30, "arm_l": [70, -30], "fore_l": 40, "leg_l": [70, 18], "shin_l": 50, "leg_r": [20, 24], "shin_r": 50}],
			[0.35, {"hips_at": [0, -0.12, 0.1], "hips": [20, 10], "spine": [10, 6], "chest": [6, 10], "head": [-20, -10], "arm_r": [84, 10], "fore_r": 0, "arm_l": [84, -20], "fore_l": 10, "leg_l": [66, 20], "shin_l": 60, "leg_r": [10, 24], "shin_r": 40}, "in"],
			[0.48, {"hips_at": [0, -0.05, 0.15], "hips": [10, 30], "spine": [-4, 18], "chest": [-10, 50], "head": [-6, -50], "arm_r": [130, -36], "fore_r": 10, "arm_l": [110, 60], "fore_l": 20, "leg_l": [54, 20], "shin_l": 50, "leg_r": [0, 24], "shin_r": 30}, "line"],
			[0.62, {"hips_at": [0, -0.05, 0.15], "hips": [10, 32], "spine": [-4, 18], "chest": [-10, 54], "head": [-6, -52], "arm_r": [136, -40], "fore_r": 16, "arm_l": [110, 60], "fore_l": 20, "leg_l": [54, 20], "shin_l": 50, "leg_r": [0, 24], "shin_r": 30}], [0.84, {}]]),
			0.84, {"t0": 0.22, "t1": 0.48, "from": -150.0, "to": 110.0, "low": 0.35, "high": 0.75, "base": -1.0, "gain": 0.18, "most": 17.0, "knock": 11.0, "push": 0.09, "lift": 0.55}),
	]
	special = Move.new("People Are Ammo", "Picks somebody up; hold to carry them, let go to throw them at somebody else.").time(0.86, 0.72).with(
		{"cooldown": 6.5, "reach": 2.4, "lunge": 2.8, "walk": 0.85, "tough": true, "hold": 0.4, "hold_max": 0.65, "icon": "THROW", "anim": _SCOOP_UP}) \
		.at(0.2, func(c: Cast) -> void:
			c.melee({"dmg": 3.0, "knock": 0.0, "reach": 2.6, "arc": 110.0, "hold": 1.35, "flurry": true, "key": "grab", "sound": "sfx/harambe/grab"})
			c.sound("swing", -5.0, 0.9)) \
		.during(0.2, 0.52, func(c: Cast, _dt: float) -> void:
			var who := Kit.held(c)
			if not who.is_empty() and not c.data.has("got"):
				c.data.got = true
				c.f.body.play(_CARRY)
			if c.t > 0.36 and not c.data.has("got") and c.landed == 0: # Landed, but not back from the host yet: wait for it.
				c.finish()
				return
			c.data.up = move_toward(c.data.get("up", 0.0), 1.0, _dt * 6.0)
			var back := Basis(Vector3.UP, c.f.facing) * Vector3(0, 0, c.f.radius() + 0.45)
			for v in who:
				Kit.carry(c, v, (back + Vector3.UP * (c.f.def.height * c.f.size() - 0.75)) * c.data.up, Vector3(0, 0, 88.0 * c.data.up))) \
		.at(0.42, func(c: Cast) -> void: c.f.body.play(_THROW)) \
		.at(0.52, func(c: Cast) -> void:
			for v in Kit.held(c):
				c.hit(v, {"dmg": 10.0, "knock": 23.0, "lift": 0.3, "key": "throw", "dir": c.flat(), "tag": "ammo", "sound": "sfx/harambe/swing"}) # The bang comes when they meet somebody.
			Kit.let_go(c)
			c.fx().slash(c.f, GOLD, 2.6, 20.0, -20.0, 90.0, 0.25, 0.9)
			c.sound("grunt", 0.0, 0.9)) \
		.after(func(c: Cast) -> void: Kit.let_go(c))
	trick = Move.new("Vine Swing", "Swings through the air on a vine and kicks whoever is in the way.").time(0.78, 0.6).with(
		{"cooldown": 7.0, "reach": 8.0, "walk": 0.3, "icon": "VINE", "anim": Clip.make(0.78, [ # Turned round below: his right hand is taken.
			[0.0, {}],
			[0.1, {"arm_r": [176, 10], "fore_r": 10, "arm_l": [60, 40], "fore_l": 60, "hips": 0, "spine": -8, "chest": -6, "head": -10, "leg_l": [-24, 8], "leg_r": [-34, 8], "shin_l": 40, "shin_r": 50}],
			[0.18, {"arm_r": [170, 8], "fore_r": 20, "arm_l": [140, 14], "fore_l": 50, "hips": -30, "spine": 6, "chest": 4, "head": 18, "leg_l": [92, 8], "leg_r": [84, 8], "shin_l": 40, "shin_r": 52, "foot_l": -20, "foot_r": -20}],
			[0.34, {"arm_r": [168, 6], "fore_r": 24, "arm_l": [150, 6], "fore_l": 50, "hips": -34, "spine": -4, "chest": 0, "head": 24, "leg_l": [94, 8], "leg_r": [90, 8], "shin_l": 14, "shin_r": 18, "foot_l": -20, "foot_r": -20}],
			[0.6, {"arm_r": [150, 40], "fore_r": 10, "arm_l": [120, 60], "fore_l": 20, "hips": -36, "spine": -6, "chest": 0, "head": 26, "leg_l": [96, 10], "leg_r": [92, 10], "shin_l": 6, "shin_r": 8, "foot_l": -20, "foot_r": -20}],
			[0.78, {}]], {"aims": false}).mirrored()}) \
		.at(0.05, func(c: Cast) -> void:
			var from := c.f.global_position
			var hook := from + c.flat() * 5.0 + Vector3.UP * 11.0
			var rope := Kit.group([Kit.part(Kit.tube(0.05, 0.05, 1.0, 8), Kit.stuff("Grass005", VINE, 0.5))])
			for i in 9:
				var leaf := Kit.part(Kit.ball(0.5), Kit.stuff("Grass005", VINE.lightened(0.1 * (i % 3)), 0.5), Vector3.ZERO, Vector3(24, i * 137.0, 32))
				leaf.scale = Vector3(0.5, 0.05, 0.26)
				rope.add_child(leaf)
			c.thing({"look": rope, "life": 0.62, "tick": func(t: Thing, _d: float) -> void:
				var hand := c.f.body.socket("DEF-hand.L").global_position
				Kit.span(rope.get_child(0), hand, hook)
				for i in 9:
					(rope.get_child(i + 1) as Node3D).global_position = hand.lerp(hook, 0.06 + i * 0.08) + Basis(Vector3.UP, deg_to_rad(i * 137.0)) * Vector3(0.2, 0, 0)})
			c.dash(c.flat() * 17.0, 0.56, false)
			c.sound("vine")) \
		.during(0.05, 0.6, func(c: Cast, _dt: float) -> void:
			var x := (c.t - 0.05) / 0.55
			if c.mine():
				c.f.velocity.y = lerpf(-1.0, 13.0, x * x) if not c.f.is_on_floor() or x > 0.12 else 5.0
			if c.t > 0.16:
				c.melee({"dmg": 9.0, "knock": 15.0, "reach": 2.0, "arc": 170.0, "lift": 0.45, "height": 1.9, "word": "KICK"}))
	ult = Move.new("Silverback Rage", "Beats his chest: for six seconds he is bigger, faster and shakes the floor with every hit.").time(1.05, 0.9).with(
		{"reach": 7.0, "walk": 0.0, "tough": true, "icon": "RAGE", "anim": Clip.make(1.3, _chest_beat(), {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			Kit.jam(c, "music/ult_harambe", 6.6)
			c.f.buff("rage", 7.0, {"size": 1.3, "speed": 1.35, "damage": 1.2, "taken": 0.8, "tough": true, "color": GOLD})) \
		.at(0.18, func(c: Cast) -> void: c.sound("chest_beat", 3.0)) \
		.every(0.2, 0.1, 6, func(c: Cast, i: int) -> void:
			c.f.body.squash(0.07)
			c.fx().burst(c.f.muzzle(0.35, 0.12 if i % 2 else -0.12), {"count": 5, "speed": 3.0, "color": Color(1.7, 1.2, 0.5, 0.5), "size": 0.3, "life": 0.25, "gravity": -1.0, "grow": 1.6})) \
		.at(0.88, func(c: Cast) -> void:
			c.blast({"radius": 5.5, "dmg": 9.0, "knock": 15.0, "lift": 0.45, "melee": true})
			_quake(c, c.f.global_position, 6.0)
			c.fx().light(c.f.center(), GOLD, 8.0, 12.0, 0.5))
	power = Move.new("The Enclosure", "Slams a piece of his cage into the floor. Nobody gets through.").time(0.4, 0.32).with(
		{"cooldown": 10.0, "reach": 7.0, "reach_min": 3.0, "walk": 0.45, "icon": "CAGE", "anim": _PLANT}) \
		.at(0.14, func(c: Cast) -> void:
			var size := Vector3(4.0, 2.6, 0.3)
			var th := c.thing({"at": Kit.floor_at(c.arena, c.f.global_position + c.flat() * 2.2), "look": Kit.group([Props.cage_wall(size)]), "life": 6.0, "health": 36.0, "solid": size,
				"end": func(t: Thing) -> void:
					c.arena.fx.debris(t.global_position + Vector3.UP, "keg")
					Sfx.at("sfx/harambe/cage_break", t.global_position)})
			th.rotation.y = c.f.intent.yaw
			c.fx().dust(th.global_position, 12)
			c.sound("cage", 2.0))
	gadget = Move.new("Into the Moat", "Leaps like he's back at the zoo and lands with a splash.").time(1.7, 1.36).with(
		{"cooldown": 7.5, "reach": 5.4, "walk": 0.3, "icon": "MOAT", "anim": _CANNONBALL}) \
		.at(0.0, func(c: Cast) -> void: c.sound("monkeys")) \
		.at(0.08, func(c: Cast) -> void:
			c.dash(c.flat() * 9.0, 0.55, false)
			c.hop(14.0)
			c.f.body.squash(0.25)
			c.sound("swing", -6.0, 0.8)) \
		.during(0.35, 1.7, func(c: Cast, dt: float) -> void:
			if c.data.has("down"):
				return
			if c.mine() and c.t > 0.5:
				c.f.velocity.y -= 34.0 * dt
			if not c.f.grounded():
				return
			c.data.down = true
			var at := c.f.global_position
			c.f.body.play(_BELLY_FLOP)
			c.f.body.squash(-0.35)
			c.blast({"radius": 4.0, "dmg": 12.0, "knock": 17.0, "lift": 0.65, "key": "land"})
			c.fx().ring(at + Vector3.UP * 0.1, 4.0, Color(0.6, 0.85, 1.0), 0.4)
			c.fx().burst(at, {"count": 60, "dir": Vector3.UP, "spread": 40.0, "speed": 13.0, "color": Color(0.6, 0.85, 1.0, 0.75), "add": false, "size": 0.28, "life": 0.9, "gravity": 20.0})
			c.sound("splash", 2.0)
			c.t = maxf(c.t, 1.45))
	for m: Move in attack: # Whoever these kill falls down on the spot.
		m.drops = true


## Tears it out from behind him and rams it down with both arms.
static var _PLANT := Clip.make(0.62, [
	[0.0, {}],
	[0.07, {"hips_at": [0, -0.02, -0.08], "hips": -4, "spine": -10, "chest": -14, "head": 4, "arm_l": [172, 16], "arm_r": [172, 16], "fore_l": 34, "fore_r": 34, "leg_l": [40, 20], "shin_l": 40, "leg_r": [4, 22], "shin_r": 34}],
	[0.14, {"hips_at": [0, -0.24, 0.12], "hips": 32, "spine": 24, "chest": 16, "head": -44, "arm_l": [96, 12], "arm_r": [96, 12], "fore_l": 6, "fore_r": 6, "leg_l": [80, 20], "shin_l": 62, "leg_r": [6, 22], "shin_r": 50}, "in"],
	[0.34, {"hips_at": [0, -0.26, 0.12], "hips": 34, "spine": 26, "chest": 16, "head": -48, "arm_l": [92, 12], "arm_r": [92, 12], "fore_l": 12, "fore_r": 12, "leg_l": [80, 20], "shin_l": 64, "leg_r": [6, 22], "shin_r": 52}],
	[0.62, {}]], {"aims": false})
## Off the floor with all fours, then curled up small until he is down.
static var _CANNONBALL := Clip.make(1.8, [
	[0.0, {}],
	[0.07, {"hips_at": [0, -0.34, -0.05], "hips": 44, "spine": 20, "chest": 8, "head": -44, "arm_l": [10, 26], "arm_r": [0, 30], "leg_l": [96, 22], "leg_r": [90, 22], "shin_l": 96, "shin_r": 94}],
	[0.2, {"hips_at": [0, 0, 0], "hips": 30, "spine": -10, "chest": -12, "head": -24, "arm_l": [160, 26], "arm_r": [150, 34], "fore_l": 10, "fore_r": 10, "leg_l": [-14, 14], "leg_r": [-26, 16], "shin_l": 14, "shin_r": 20, "foot_l": 40, "foot_r": 40}],
	[0.46, {"hips_at": [0, 0, 0], "hips": -8, "spine": 34, "chest": 26, "head": -14, "arm_l": [58, 34], "fore_l": 74, "arm_r": [140, 50], "fore_r": 10, "leg_l": [116, 20], "leg_r": [112, 20], "shin_l": 112, "shin_r": 110, "foot_l": 10, "foot_r": 10}],
	[1.8, {"hips_at": [0, 0, 0], "hips": -14, "spine": 34, "chest": 26, "head": -10, "arm_l": [58, 34], "fore_l": 74, "arm_r": [150, 50], "fore_r": 10, "leg_l": [116, 20], "leg_r": [112, 20], "shin_l": 112, "shin_r": 110, "foot_l": 10, "foot_r": 10}]], {"aims": false})
static var _BELLY_FLOP := Clip.make(0.5, [
	[0.0, {"hips_at": [0, -0.3, 0], "hips": 40, "spine": 22, "chest": 12, "head": -50, "arm_l": [70, 50], "arm_r": [60, 54], "fore_l": 10, "fore_r": 10, "fist_l": 0, "leg_l": [96, 34], "leg_r": [92, 34], "shin_l": 100, "shin_r": 98}],
	[0.06, {"hips_at": [0, -0.42, 0], "hips": 46, "spine": 24, "chest": 12, "head": -56, "arm_l": [84, 46], "arm_r": [76, 50], "fore_l": 24, "fore_r": 24, "fist_l": 0, "leg_l": [100, 38], "leg_r": [96, 38], "shin_l": 114, "shin_r": 112}],
	[0.22, {"hips_at": [0, -0.42, 0], "hips": 46, "spine": 24, "chest": 12, "head": -56, "arm_l": [84, 46], "arm_r": [76, 50], "fore_l": 24, "fore_r": 24, "fist_l": 0, "leg_l": [100, 38], "leg_r": [96, 38], "shin_l": 114, "shin_r": 112}],
	[0.5, {}]], {"aims": false})
static var _SCOOP_UP := Clip.make(0.5, [
	[0.0, {}],
	[0.15, {"hips_at": [0, -0.3, 0], "hips": 40, "spine": 22, "chest": 14, "arm_l": [40, 60], "arm_r": [40, 60], "fore_l": 10, "fore_r": 10, "fist_l": 0, "fist_r": 0, "leg_l": [84, 22], "leg_r": [70, 22], "shin_l": 84, "shin_r": 80}],
	[0.22, {"hips_at": [0, -0.2, 0.1], "hips": 30, "spine": 20, "chest": 10, "arm_l": [80, 0], "arm_r": [80, 0], "fore_l": 30, "fore_r": 30, "fist_l": 0.7, "fist_r": 0.7, "leg_l": [70, 20], "leg_r": [54, 20], "shin_l": 70, "shin_r": 66}, "in"],
	[0.5, {}]], {"aims": false})
static var _CARRY := Clip.make(2.0, [
	[0.0, {"arm_l": [84, 0], "arm_r": [84, 0], "fore_l": 30, "fore_r": 30}],
	[0.16, {"spine": -4, "chest": -8, "head": -4, "neck": 0, "arm_l": [174, 18], "arm_r": [174, 18], "fore_l": 26, "fore_r": 26, "fist_l": 0.5, "fist_r": 0.5}],
	[2.0, {"spine": -4, "chest": -8, "head": -4, "neck": 0, "arm_l": [174, 18], "arm_r": [174, 18], "fore_l": 26, "fore_r": 26, "fist_l": 0.5, "fist_r": 0.5}]], {"aims": false})
static var _THROW := Clip.make(0.44, [
	[0.0, {"spine": -4, "chest": -8, "arm_l": [174, 18], "arm_r": [174, 18], "fore_l": 26, "fore_r": 26}],
	[0.06, {"hips_at": [0, -0.05, -0.1], "hips": -6, "spine": -18, "chest": -22, "head": 10, "arm_l": [205, 16], "arm_r": [205, 16], "fore_l": 50, "fore_r": 50, "leg_l": [40, 14], "shin_l": 30, "leg_r": [-20, 16], "shin_r": 20}],
	[0.12, {"hips_at": [0, -0.22, 0.15], "hips": 26, "spine": 26, "chest": 24, "head": -34, "arm_l": [84, 6], "arm_r": [84, 6], "fore_l": 0, "fore_r": 0, "leg_l": [66, 14], "shin_l": 50, "leg_r": [-26, 16], "shin_r": 30, "fist_l": 0, "fist_r": 0}, "in"],
	[0.3, {"hips_at": [0, -0.22, 0.15], "hips": 26, "spine": 26, "chest": 24, "head": -34, "arm_l": [70, 6], "arm_r": [70, 6], "fore_l": 4, "fore_r": 4, "leg_l": [66, 14], "shin_l": 50, "leg_r": [-26, 16], "shin_r": 30, "fist_l": 0, "fist_r": 0}],
	[0.44, {}]], {"aims": false})


## Up on his hind legs, one hand after the other on his breast; then up with both fists, and down on the floor.
static func _chest_beat() -> Array:
	var up := {"hips_at": Vector3(0, -0.1, 0), "hips": 6, "spine": 0, "chest": -8, "neck": 0, "head": -14, "leg_l": [30, 26, 16], "leg_r": [26, 26, 16], "shin_l": 44, "shin_r": 42}
	var keys := [[0.0, {}], [0.14, up.merged({"arm_l": [35, 72, 47], "fore_l": 90, "arm_r": [35, 72, 47], "fore_r": 90, "head": -22})]]
	for i in 6:
		var left := i % 2 == 0
		var on := [59, 45, 82]
		var off := [35, 64, 47]
		keys.append([0.2 + i * 0.1, up.merged({"arm_l": on if left else off, "fore_l": 129 if left else 104, "fist_l": 0.3, "arm_r": off if left else on, "fore_r": 104 if left else 129,
			"chest": [-8, -9 if left else 9], "head": [-16, 5 if left else -5]}, true), "in"])
	keys.append([0.8, up.merged({"hips_at": Vector3(0, 0, -0.08), "hips": -6, "spine": -12, "chest": -18, "head": -20, "arm_l": [165, 30], "arm_r": [165, 30], "fore_l": 30, "fore_r": 30}, true)])
	var down := {"hips_at": Vector3(0, -0.28, 0.12), "hips": 38, "spine": 26, "chest": 16, "head": -56, "arm_l": [88, 22], "arm_r": [88, 22], "fore_l": 4, "fore_r": 4, "leg_l": [84, 28], "leg_r": [70, 28], "shin_l": 80, "shin_r": 76}
	keys.append([0.88, down, "in"])
	keys.append([1.08, down])
	keys.append([1.3, {}])
	return keys


## Swings the kid. What he hits, and how hard, is up to kid.gd: the faster the part of him, the more it hurts.
## Round and round over his head like a cowboy, with the kid for a rope.
func _lasso() -> Move:
	var keys := [[0.0, {}], [0.16, {"chest": [-4, -46], "spine": [4, -10], "hips": 14, "arm_r": [-10, 84], "fore_r": 20, "arm_l": [60, 20], "fore_l": 50, "head": [-14, 40]}]]
	for i in 9: # His fist draws a small circle up there; the rest of him leans against it.
		var a := deg_to_rad(i * 90.0)
		keys.append([0.26 + i * 0.075, {"hips": [10, 0, 5 * sin(a)], "spine": [2 + 5 * cos(a), 0, 5 * sin(a)], "chest": [-6, 8 * cos(a), 4 * sin(a)], "head": [-10, 0, -8 * sin(a)],
			"arm_r": [168 + 18 * cos(a), 14 + 16 * sin(a)], "fore_r": 22, "arm_l": [50, 44], "fore_l": 40}, "line"])
	keys.append([1.06, {}])
	var m := _swing("Tag-Along", Clip.make(1.06, keys, {"aims": false}), 1.06, {"t0": 0.18, "t1": 0.84, "from": -115.0, "to": 605.0, "laps": 2, "low": 0.55, "high": 0.55, "base": -1.0, "gain": 0.14, "most": 9.0, "knock": 3.0, "push": 0.02, "lift": 0.3})
	m.cancel = 0.84
	m.walk = 0.7
	return m


func _swing(label: String, clip: Clip, secs: float, kid: Dictionary) -> Move:
	var round_ := kid.has("laps")
	var last := not round_
	var m := Move.new(label, "Swings the kid like a rubber band. The faster the part that hits, the harder: feet beat hands.").time(secs, secs - 0.16).with(
		{"reach": 3.0, "walk": 0.35 if last else 0.6, "icon": "KID", "anim": clip}) \
		.at(kid.t0, func(c: Cast) -> void:
			if round_:
				c.sound("lasso", 0.0)
			else:
				c.sound("swing", 1.0, 0.95)
			if last:
				c.sound("wilhelm", -5.0, 1.35)) \
		.at((kid.t0 + kid.t1) * 0.5, func(c: Cast) -> void:
			if c.f.has_buff("rage"):
				_quake(c, c.f.global_position + c.flat() * 1.8, 2.4))
	m.set_meta("kid", kid)
	return m


static func _quake(c: Cast, at: Vector3, r: float) -> void:
	c.fx().ring(at + Vector3.UP * 0.08, r, GOLD, 0.35)
	c.fx().dust(at, 9)
	c.fx().burst(at, {"count": 12, "dir": Vector3.UP, "spread": 50.0, "speed": 8.0, "color": Color(0.42, 0.36, 0.32), "add": false, "size": 0.16, "life": 0.7, "gravity": 22.0, "grow": 0.7})
	for w: Variant in c.arena.views:
		w.shake_at(at, 0.12 + r * 0.05)
	c.sound("slam", 0.0 if r < 4.0 else 4.0, 1.0 if r < 4.0 else 0.8)


## Whoever he threw knocks over whoever they meet.
func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	if tag == "ammo":
		f.mem.ammo = victim
		f.mem.ammo_t = 0.9
		f.mem.ammo_hit = []
		f.mem.ammo_id = f.cast.id if f.cast else 0


func tick(f: Fighter, dt: float) -> void:
	if f.mem.get("ammo_t", 0.0) <= 0.0:
		return
	f.mem.ammo_t -= dt
	var v: Variant = f.mem.ammo # May have left the match by now.
	if not is_instance_valid(v) or (v.state != Fighter.S.LAUNCHED and v.state != Fighter.S.DEAD):
		return
	if Engine.get_physics_frames() % 3 == 0:
		f.arena.fx.burst(v.center(), {"count": 2, "speed": 0.5, "color": Color(1.6, 1.1, 0.4, 0.5), "size": 0.7, "life": 0.25, "gravity": 0.0})
	if not f.is_local:
		return
	for o in f.arena.targets(f):
		if o != v and o.seat not in f.mem.ammo_hit and not o.untouchable() and o.center().distance_to(v.center()) < o.radius() + v.radius() + 0.7:
			f.mem.ammo_hit.append(o.seat)
			f.arena.report_hit(f, o, {"dmg": 10.0, "knock": 16.0, "lift": 0.45, "melee": false, "word": "BOTH OF YOU", "sound": "sfx/harambe/thud"}, v.velocity, -1, f.mem.get("ammo_id", 0))


## Black fur swallows the light of the darker maps: lift it so his face and muscles can be read.
func dress(f: Fighter, body: Body) -> void:
	for m in body.materials:
		m.albedo_color = Color(2.1, 2.0, 1.95)
	f.set_meta("kid", Kid.give(f, body))


# --- As a computer player --------------------------------------------------------------------------------------------

## Swings in on the vine, throws people at people, and puts his cage between himself and those who shoot.
func habits(f: Fighter, b: Bot) -> void:
	var rage := f.has_buff("rage")
	b.want = {1: 1.8, 2: 1.8, 4: 1.0 if not rage and not b.goal.def.melee() and b.far > 5.0 and Bot.life(f) < 0.5 else 0.0, 5: 1.6 if b.around(5.4) > 1 or b.far > 3.0 else 0.6}
	b.from[4] = Vector2(4.0, 20.0)
	b.from[2] = Vector2(3.5, 8.5)
	b.want[3] = 1.0 if b.near < 7.0 else 0.0
	if b.doing(1) and f.cast.landed > 0: # Somebody is up there. Now for somebody to throw them at.
		var at: Fighter = null
		for v in f.arena.enemies(f):
			var gap := v.global_position.distance_to(f.global_position)
			if v.held_by != f and gap < 14.0 and (at == null or gap < at.global_position.distance_to(f.global_position)) and not f.arena.wall_between(f.center(), v.center()):
				at = v
		if at:
			b.look = at.center()
			b.hold = Intent.SPECIAL
