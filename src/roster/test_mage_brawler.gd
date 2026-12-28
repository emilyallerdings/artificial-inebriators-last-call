extends FighterDef
## THE BARTENDER. Every punch is another drink: red burns, blue is on ice, gold is on the house.

const Kit := preload("res://src/roster/parts/roster2_kit.gd")
const TEAL := Color("35e0c2")
const RED := Color("ff4f3a")
const ICE := Color("5ab8ff")
const GOLD := Color("ffc23a")
const BELL := Color("ffd98a")

var _idle: Move ## Counter Service while nobody is swinging.


func setup() -> void:
	name = "THE BARTENDER"
	tagline = "You've had enough."
	role = "Brawler"
	color = TEAL
	height = 1.85
	speed = 8.7
	stance = {
		"hips_at": Vector3(0, 0, 0), "spine": Vector3(0, 0, 0), "chest": Vector3(-4, -8, 0), "head": Vector3(2, 8, 5),
		"arm_l": Vector3(-20, 14, 80), "fore_l": Vector3(82, 0, 0), "arm_r": Vector3(24, 14, 30), "fore_r": Vector3(92, 0, 0), "hand_r": Vector3(-10, 0, 0),
		"leg_l": Vector3(6, 5, 14), "leg_r": Vector3(-3, 6, 18), "shin_l": Vector3(6, 0, 0), "shin_r": Vector3(4, 0, 0),
		"fist_l": Vector3(0.7, 0, 0), "fist_r": Vector3(0.8, 0, 0),
	}
	# Runs like a waiter with a full tray: legs quick, top half perfectly still.
	gait = {"stride": 1.7, "leg": 42.0, "knee": 66.0, "lift": 0.02, "lean": 3.0, "twist": 5.0, "sway": 1.5, "arm": 0.0, "head": 2.0}
	attack = [
		_jab("Bloody Mary", RED, 5.0, 3.0, Clip.make(0.36, [
			[0.0, {}],
			[0.07, {"chest": [-2, -30], "arm_r": [20, 40], "fore_r": 124, "arm_l": [70, 14], "fore_l": 80, "head": [-2, 24]}],
			[0.12, {"chest": [8, 36], "spine": 6, "arm_r": [92, -4], "fore_r": 0, "arm_l": [30, 30], "fore_l": 120, "head": [-4, -28]}, "in"],
			[0.24, {"chest": [8, 38], "spine": 6, "arm_r": [90, -4], "fore_r": 4, "arm_l": [30, 30], "fore_l": 120, "head": [-4, -28]}], [0.36, {}]]), {"buff": ["burn", 1.2, {"color": RED}], "tag": "burn"}, -1.0),
		_jab("Blue Lagoon", ICE, 5.0, 3.0, Clip.make(0.38, [
			[0.0, {}],
			[0.08, {"chest": [14, 38], "spine": 12, "arm_l": [-20, 40], "fore_l": 100, "arm_r": [60, 20], "fore_r": 110, "head": [-10, -26]}],
			[0.13, {"chest": [-2, -36], "spine": 0, "arm_l": [74, 10, 60], "fore_l": 70, "arm_r": [40, 30], "fore_r": 120, "head": [-2, 24]}, "in"],
			[0.25, {"chest": [-4, -42], "spine": 0, "arm_l": [84, -6, 60], "fore_l": 76, "arm_r": [40, 30], "fore_r": 120, "head": [-2, 28]}], [0.38, {}]]), {"buff": ["chill", 1.6, {"speed": 0.62, "color": ICE}]}, 1.0),
		Move.new("Top Shelf", "Three cocktail fists: red burns, blue slows, gold sends them home.").time(0.62, 0.46).with({"reach": 2.4, "lunge": 3.4, "icon": "PUNCH", "walk": 0.1, "anim": Clip.make(0.62, [
			[0.0, {}],
			[0.14, {"hips_at": [0, -0.26, 0], "hips": [10, -20], "spine": 18, "chest": [14, -36], "arm_r": [-24, 24], "fore_r": 90, "arm_l": [70, 20], "fore_l": 90, "head": [-24, 40], "leg_l": [54, 12], "shin_l": 74, "leg_r": [30, 16], "shin_r": 66}],
			[0.2, {"hips_at": [0, 0.06, 0.08], "hips": [-4, 14], "spine": -10, "chest": [-16, 36], "arm_r": [152, -8], "fore_r": 40, "arm_l": [-10, 30], "fore_l": 90, "head": [-16, -20], "leg_l": [14, 8], "shin_l": 8, "leg_r": [-24, 10], "shin_r": 14, "foot_r": 40}, "in"],
			[0.42, {"hips_at": [0, 0.08, 0.08], "hips": [-4, 18], "spine": -12, "chest": [-18, 42], "arm_r": [166, -8], "fore_r": 30, "arm_l": [-10, 30], "fore_l": 90, "head": [-20, -24], "leg_l": [14, 8], "shin_l": 8, "leg_r": [-24, 10], "shin_r": 14, "foot_r": 40}], [0.62, {}]])}) \
			.at(0.0, func(c: Cast) -> void: _glow(c.f, GOLD)) \
			.at(0.18, func(c: Cast) -> void:
				c.melee({"dmg": 9.0, "knock": 14.0, "reach": 2.6, "arc": 95.0, "lift": 0.75, "word": "NEAT!"})
				c.fx().slash(c.f, GOLD, 2.4, -50.0, 60.0, 74.0, 0.24)
				_splash(c, c.f.muzzle(1.1, 0.1), GOLD, 20, Vector3.UP + c.flat() * 0.5)
				c.sound("whoosh", 0.0, 0.9)),
	]
	special = Move.new("Shaker Bomb", "Shakes a cocktail and throws it: hold to shake longer for a bigger bang.").time(0.56, 0.42).with(
		{"cooldown": 6.0, "reach": 13.0, "reach_min": 2.5, "walk": 0.7, "hold": 0.2, "hold_max": 0.85, "icon": "SHAKE", "anim": Clip.make(1.2, _shake_keys())}) \
		.at(0.0, func(c: Cast) -> void:
			_glow(c.f, TEAL)
			(c.f.get_meta("shaker") as Node3D).visible = true
			c.sound("common/glass", -4.0, 1.5)) \
		.during(0.05, 0.21, func(c: Cast, _dt: float) -> void:
			if Engine.get_physics_frames() % 5 == 0:
				_splash(c, c.f.body.socket("DEF-hand.R").global_position, [RED, ICE, GOLD, TEAL][Engine.get_physics_frames() / 5 % 4], 3, Vector3.UP)) \
		.at(0.22, func(c: Cast) -> void: c.f.body.play(_THROW)) \
		.at(0.3, func(c: Cast) -> void:
			(c.f.get_meta("shaker") as Node3D).visible = false
			var from := c.f.muzzle(0.7, 0.25) + Vector3.UP * 0.35
			var to := c.arena.aim_point(c.f)
			var far := clampf(from.distance_to(to), 3.0, 20.0)
			var speed := 21.0
			var fly := far / speed
			var s := c.shoot({"look": "none", "scale": 1.0, "speed": speed, "up": 0.5 * 18.0 * fly, "gravity": 18.0, "life": 2.2, "radius": 0.45, "spin": -900.0, "bat": true, "from": from, "color": TEAL,
				"blast": {"radius": 2.9 + 1.7 * c.charge, "dmg": 12.0 + 6.0 * c.charge, "knock": 15.0 + 4.0 * c.charge, "lift": 0.55, "word": "WELL MIXED" if c.charge > 0.8 else ""},
				"on_end": func(k: Cast, at: Vector3) -> void:
					for i in 4:
						_splash(k, at, [RED, ICE, GOLD, TEAL][i], 12, Vector3.UP, 10.0)})
			for n in s.get_child(0).get_children():
				if n is MeshInstance3D:
					n.queue_free()
			var tin := _shaker()
			tin.scale = Vector3.ONE * 2.2
			s.get_child(0).add_child(tin)
			c.sound("whoosh", 0.0, 1.1)) \
		.after(func(c: Cast) -> void: (c.f.get_meta("shaker") as Node3D).visible = false)
	trick = _counter_service(3.2)
	_idle = _counter_service(0.0)
	ult = Move.new("Last Orders", "Rings the bell three times; each ring sends out a wave of beer. Jump over it!").time(3.0, 2.8).with(
		{"reach": 8.0, "walk": 0.25, "tough": true, "icon": "BELL", "anim": Clip.make(3.0, _bell_keys(), {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			Kit.jam(c, "music/ult_test_mage_brawler", 3.0)
			c.thing({"look": _bell(), "life": 2.9, "tick": func(t: Thing, _d: float) -> void:
				t.global_position = c.f.global_position + Vector3.UP * (c.f.def.height * c.f.size() + 1.15)
				t.look.scale = Vector3.ONE * clampf(minf(t.age * 5.0, t.life * 6.0), 0.01, 1.0)
				var since := 9.0
				for hit: float in [0.55, 1.35, 2.15]:
					if t.age >= hit:
						since = t.age - hit
				t.look.rotation = Vector3(0, c.f.facing, 0) + Vector3(sin(since * 15.0) * 0.5 * exp(-since * 2.5), 0, 0)})) \
		.every(0.55, 0.8, 3, func(c: Cast, i: int) -> void: _wave(c, i))


## The same move twice: bots leave the one with no reach alone, so they only lean on the bar when somebody is swinging at them.
func _counter_service(reach: float) -> Move:
	return Move.new("Counter Service", "Leans on a bar counter that pops up: whoever hits it is served straight back.").time(0.95, 0.75).with(
		{"cooldown": 7.0, "reach": reach, "walk": 0.0, "icon": "BAR", "anim": Clip.make(0.95, [
			[0.0, {}],
			[0.1, {"hips_at": [0, -0.08, 0.1], "spine": 18, "chest": [12, 0], "head": [-16, 0, 8], "arm_l": [58, 26], "arm_r": [58, 26], "fore_l": 8, "fore_r": 8, "fist_l": 0, "fist_r": 0, "leg_l": [-6, 6], "leg_r": [-16, 8], "shin_l": 6, "shin_r": 20}],
			[0.74, {"hips_at": [0, -0.08, 0.1], "spine": 18, "chest": [12, 0], "head": [-16, 0, -8], "arm_l": [58, 26], "arm_r": [58, 26], "fore_l": 8, "fore_r": 8, "fist_l": 0, "fist_r": 0, "leg_l": [-6, 6], "leg_r": [-16, 8], "shin_l": 6, "shin_r": 20}], [0.95, {}]], {"aims": false})}) \
		.at(0.04, func(c: Cast) -> void:
			c.f.buff("counter", 0.62, {"taken": 0.0, "tough": true, "color": TEAL})
			c.f.mem.serve = c
			c.sound("common/glass")
			_glow(c.f, GOLD)
			var bar := _counter()
			c.thing({"look": bar, "life": 0.86, "tick": func(t: Thing, _d: float) -> void:
				var b := Basis(Vector3.UP, c.f.intent.yaw)
				if t.age < 0.6 and not c.data.has("by"):
					t.global_position = c.f.global_position + b * Vector3(0, 0, -0.85)
					t.rotation.y = c.f.intent.yaw
				t.look.scale = Vector3(1.0, clampf(minf(t.age * 9.0, t.life * 7.0), 0.02, 1.0), 1.0)})) \
		.during(0.04, 0.75, func(c: Cast, _dt: float) -> void:
			if c.data.has("by") and not c.data.has("served"):
				c.data.served = true
				c.t = 0.75) \
		.at(0.76, func(c: Cast) -> void:
			if not c.data.has("served"):
				return
			c.f.unbuff("counter")
			c.f.body.play(_SERVE)
			c.data.dir = c.flat()
			var who: Fighter = c.data.by
			if is_instance_valid(who) and who.alive():
				var to := (who.global_position - c.f.global_position) * Vector3(1, 0, 1)
				if to.length() < 9.0:
					c.data.dir = to.normalized()
					c.dash(to.normalized() * maxf(to.length() - 1.2, 0.0) / 0.1, 0.1, false)
			c.fx().burst(c.f.muzzle(0.7, 0.0) - Vector3.UP * 0.3, {"count": 26, "dir": c.data.dir, "spread": 50.0, "speed": 9.0, "color": Color(0.75, 0.95, 1.0, 0.7), "add": false, "size": 0.08, "life": 0.7, "gravity": 16.0, "grow": 0.7})
			c.sound("smash", -2.0)) \
		.at(0.86, func(c: Cast) -> void:
			if not c.data.has("served"):
				return
			c.blast({"at": c.f.center() + c.data.dir * 1.0, "radius": 2.4, "dmg": 12.0, "knock": 18.0, "lift": 0.45, "dir": c.data.dir, "word": "SERVED", "melee": true})
			c.fx().slash(c.f, GOLD, 2.9, 80.0, -80.0, -8.0)
			_splash(c, c.f.center() + c.data.dir * 1.2, GOLD, 26, c.data.dir, 11.0))


func pick(f: Fighter, slot: int, step: int) -> Move:
	if slot == 2:
		for v in f.arena.enemies(f):
			if v.cast and v.cast.t < 0.3 and v.global_position.distance_to(f.global_position) < v.cast.move.reach + v.cast.move.lunge + 1.0:
				return trick
		return _idle
	return super(f, slot, step)


static var _THROW := Clip.make(0.36, [
	[0.0, {"chest": [-10, -30], "arm_r": [170, 20], "fore_r": 70, "arm_l": [80, 10], "fore_l": 20, "head": [0, 20]}],
	[0.04, {"chest": [-16, -36], "spine": -6, "arm_r": [190, 20], "fore_r": 76, "arm_l": [84, 10], "fore_l": 14, "head": [2, 24]}],
	[0.1, {"chest": [22, 34], "spine": 14, "arm_r": [78, -6], "fore_r": 0, "hand_r": 30, "arm_l": [-20, 40], "fore_l": 60, "head": [-14, -20], "fist_r": 0}, "in"],
	[0.24, {"chest": [20, 34], "spine": 14, "arm_r": [66, -8], "fore_r": 4, "hand_r": 30, "arm_l": [-20, 40], "fore_l": 60, "head": [-14, -20], "fist_r": 0}], [0.36, {}]])
static var _SERVE := Clip.make(0.42, [
	[0.0, {"chest": [10, 50], "spine": 10, "arm_r": [80, -50, 60], "fore_r": 90, "arm_l": [20, 40], "fore_l": 60, "leg_l": [50, 10], "shin_l": 50, "leg_r": [-30, 10], "shin_r": 30, "hips_at": [0, -0.18, 0]}],
	[0.1, {"chest": [6, -40], "spine": 8, "arm_r": [86, 60, 60], "fore_r": 4, "arm_l": [-20, 50], "fore_l": 60, "head": [-6, 34], "leg_l": [56, 10], "shin_l": 56, "leg_r": [-36, 10], "shin_r": 20, "hips_at": [0, -0.2, 0.1]}, "in"],
	[0.28, {"chest": [4, -48], "spine": 8, "arm_r": [84, 76, 60], "fore_r": 8, "arm_l": [-20, 50], "fore_l": 60, "head": [-6, 38], "leg_l": [56, 10], "shin_l": 56, "leg_r": [-36, 10], "shin_r": 20, "hips_at": [0, -0.2, 0.1]}], [0.42, {}]])


static func _shake_keys() -> Array:
	var keys := [[0.0, {}]]
	for i in 14:
		var up := i % 2 == 0
		keys.append([0.08 + i * 0.075, {"chest": [-8, -16], "head": [2, 14, 6], "arm_r": [104 if up else 128, 6, 50], "fore_r": 96 if up else 66, "arm_l": [100 if up else 124, 4, 60], "fore_l": 100 if up else 70, "fist_r": 0.8, "fist_l": 0.6}, "line"])
	return keys


static func _bell_keys() -> Array:
	var keys := [[0.0, {}], [0.3, {"chest": [-14, -14], "spine": -8, "head": [-24, 10], "arm_r": [178, 6], "fore_r": 6, "arm_l": [-10, 40], "fore_l": 70, "fist_r": 1}]]
	for i in 3:
		var t := 0.55 + i * 0.8
		keys.append([t - 0.02, {"chest": [16, -6], "spine": 14, "head": [-20, 4], "arm_r": [150, 6], "fore_r": 84, "arm_l": [-20, 50], "fore_l": 60, "fist_r": 1}, "in"])
		keys.append([t + 0.24, {"chest": [14, -6], "spine": 12, "head": [-20, 4], "arm_r": [150, 6], "fore_r": 80, "arm_l": [-20, 50], "fore_l": 60, "fist_r": 1}])
		if i < 2:
			keys.append([t + 0.55, {"chest": [-14, -14], "spine": -8, "head": [-24, 10], "arm_r": [178, 6], "fore_r": 6, "arm_l": [-10, 40], "fore_l": 70, "fist_r": 1}])
	keys.append([2.6, {"chest": [-10, 0], "spine": -4, "arm_r": [60, 70], "arm_l": [60, 70], "fore_l": 40, "fore_r": 40, "fist_l": 0, "fist_r": 0}])
	keys.append([3.0, {}])
	return keys


func dress(f: Fighter, body: Body) -> void:
	var lamps := []
	for bone: String in ["DEF-hand.L", "DEF-hand.R"]:
		var mat := Kit.bubble(TEAL, 0.9, 0.45)
		var orb := Kit.part(Kit.ball(0.17), mat, Vector3.ZERO, Vector3.ZERO, false)
		var l := OmniLight3D.new()
		l.light_color = TEAL
		l.light_energy = 0.7
		l.omni_range = 2.2
		orb.add_child(l)
		body.socket(bone).add_child(orb)
		lamps.append([mat, l])
	f.set_meta("fists", lamps)
	var shaker := body.attach(_shaker(), "DEF-hand.R", "blade", Vector3.ZERO, Vector3.ZERO, 1.2)
	shaker.visible = false
	f.set_meta("shaker", shaker)


static func _shaker() -> Node3D:
	if ResourceLoader.exists("res://assets/weapons/shaker.glb"):
		var real: Node3D = (Keep.file("res://assets/weapons/shaker.glb") as PackedScene).instantiate()
		real.scale = Vector3.ONE * 1.5
		return Kit.group([real])
	var steel := ArenaMap.paint(Color("c3c8cf"), 0.35, 0.6)
	var band := ArenaMap.paint(Color("c99a4a"), 0.35, 0.6)
	return Kit.group([Kit.part(Kit.tube(0.05, 0.065, 0.2), steel, Vector3(0, 0, 0.02), Vector3(90, 0, 0)), Kit.part(Kit.tube(0.067, 0.067, 0.02), band, Vector3(0, 0, 0.115), Vector3(90, 0, 0)),
		Kit.part(Kit.tube(0.065, 0.03, 0.08), steel, Vector3(0, 0, 0.16), Vector3(90, 0, 0)), Kit.part(Kit.tube(0.03, 0.026, 0.05), steel, Vector3(0, 0, 0.22), Vector3(90, 0, 0))])


static func _glow(f: Fighter, color: Color) -> void:
	for p: Array in f.get_meta("fists"):
		(p[0] as ShaderMaterial).set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
		(p[1] as OmniLight3D).light_color = color


## Drink flying about: drops that fall, not sparks.
static func _splash(c: Cast, at: Vector3, color: Color, count: int, dir: Vector3, speed := 7.0) -> void:
	c.fx().burst(at, {"count": count, "dir": dir, "spread": 42.0, "speed": speed, "color": Color(color.r * 1.5, color.g * 1.5, color.b * 1.5, 0.85), "add": false, "size": 0.11, "life": 0.6, "gravity": 18.0, "drag": 1.0, "grow": 0.5})


func _jab(label: String, tint: Color, dmg: float, knock: float, clip: Clip, extra: Dictionary, way: float) -> Move:
	var o := {"dmg": dmg, "knock": knock, "reach": 2.5, "arc": 100.0}
	o.merge(extra)
	return Move.new(label, "Three cocktail fists: red burns, blue slows, gold sends them home.").time(clip.length, 0.27).with(
		{"reach": 2.3, "lunge": 3.4, "icon": "PUNCH", "anim": clip}) \
		.at(0.0, func(c: Cast) -> void: _glow(c.f, tint)) \
		.at(0.1, func(c: Cast) -> void:
			c.melee(o)
			c.fx().slash(c.f, tint, 2.3, -40.0 * way, 40.0 * way, 8.0 * way, 0.16)
			_splash(c, c.f.muzzle(1.2, 0.1), tint, 9, c.flat())
			c.sound("whoosh", -4.0, 1.1))


static func _counter() -> Node3D:
	var wood := Kit.stuff("Wood097", Color("8a4a2c"), 1.2)
	var dark := Kit.stuff("Wood097", Color("4a2618"), 1.0)
	var brass := ArenaMap.paint(Color("c99a4a"), 0.3, 0.9)
	var g := Kit.group([Kit.part(ArenaMap.bevel_box(Vector3(2.3, 0.95, 0.45), 0.03), dark, Vector3(0, 0.48, 0)),
		Kit.part(ArenaMap.bevel_box(Vector3(2.5, 0.09, 0.66), 0.04), wood, Vector3(0, 0.99, 0)), Kit.part(Kit.tube(0.03, 0.03, 2.4), brass, Vector3(0, 0.22, -0.34), Vector3(0, 0, 90))])
	for i in 4:
		g.add_child(Kit.part(ArenaMap.bevel_box(Vector3(0.44, 0.62, 0.04), 0.03), wood, Vector3(-0.81 + i * 0.54, 0.52, -0.235)))
	for x: Array in [[-0.8, RED], [-0.55, GOLD], [0.75, ICE]]:
		g.add_child(Kit.part(Kit.tube(0.05, 0.065, 0.2, 14), ArenaMap.glow(x[1], 1.2), Vector3(x[0], 1.14, -0.05)))
	return g


static func _bell() -> Node3D:
	var brass := ArenaMap.paint(Color("d9a441"), 0.25, 0.95)
	var g := Kit.group([Kit.part(Kit.tube(0.46, 0.2, 0.55, 28), brass, Vector3(0, -0.4, 0)), Kit.part(Kit.ball(0.2), brass, Vector3(0, -0.13, 0)), Kit.part(Kit.hoop(0.43, 0.52), brass, Vector3(0, -0.67, 0)),
		Kit.part(Kit.ball(0.1), brass, Vector3(0, -0.74, 0)), Kit.part(Kit.tube(0.02, 0.02, 0.4, 8), Kit.stuff("Fabric085", Color("a03028"), 0.3), Vector3(0, -0.95, 0))])
	return g


## A ring of beer that runs outwards along the floor. In the air you are above it.
static func _wave(c: Cast, i: int) -> void:
	var last := i == 2
	var from := Kit.floor_at(c.arena, c.f.global_position)
	Kit.toll(c, 1.0 - 0.06 * i)
	c.sound("common/splash", 0.0, 0.7)
	c.f.body.squash(-0.15)
	c.fx().light(c.f.top() + Vector3.UP * 0.6, BELL, 7.0, 10.0, 0.4)
	c.fx().ring(c.f.top() + Vector3.UP * 0.5, 2.6, BELL, 0.35)
	var tall := 0.9 if last else 0.65
	var beer := StandardMaterial3D.new()
	beer.albedo_color = Color(1.0, 0.66, 0.16, 0.78)
	beer.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beer.roughness = 0.12
	beer.emission_enabled = true
	beer.emission = Color(1.0, 0.55, 0.1)
	beer.emission_energy_multiplier = 0.5
	var foam := ArenaMap.paint(Color("fff4dc"), 0.95)
	var body := Kit.part(Kit.hoop(0.9, 1.0), beer)
	var top := Kit.part(Kit.hoop(0.93, 0.985), foam)
	c.thing({"at": from, "look": Kit.group([body, top]), "life": 0.95, "tick": func(t: Thing, _d: float) -> void:
		var r := 0.8 + 14.5 * t.age
		var fall := clampf(t.life * 5.0, 0.02, 1.0)
		body.scale = Vector3(r, tall * 10.0 * fall, r)
		top.scale = Vector3(r, tall * 8.0 * fall, r)
		top.position.y = tall * 0.42 * fall
		if int(t.age * 60.0) % 4 == 0:
			for k in 3:
				var a := TAU * (k / 3.0) + t.age * 9.0
				c.arena.fx.burst(from + Vector3(cos(a), 0.05, sin(a)) * r + Vector3.UP * tall * 0.6, {"count": 5, "dir": Vector3.UP, "spread": 40.0, "speed": 4.0, "color": Color(1.0, 0.9, 0.65, 0.8), "add": false, "size": 0.12, "life": 0.5, "gravity": 14.0, "grow": 0.5})
		if not c.mine():
			return
		for v in c.arena.enemies(c.f):
			var d := v.global_position - from
			if absf(Vector2(d.x, d.z).length() - r) < 0.6 + v.radius() and d.y < tall and d.y > -1.6 and not c.arena.wall_between(from + Vector3.UP * 0.8, v.center()):
				c.hit(v, {"dmg": 13.0 if last else 11.0, "knock": 21.0 if last else 5.0, "lift": 0.55, "stun": 0.4, "key": "wave%d" % i, "melee": false, "flurry": true, "dir": Vector3(d.x, 0, d.z), "word": "LAST CALL!" if last else ""})})


func on_hurt(f: Fighter, by: Fighter, _dmg: float) -> void:
	var c: Cast = f.mem.get("serve")
	if c and not c.done and f.has_buff("counter") and not c.data.has("by") and by != f:
		c.data.by = by


## The red one burns for a moment.
func on_hit(f: Fighter, victim: Fighter, tag: String) -> void:
	if tag == "burn":
		for i in 3:
			f.arena.fx.burst(victim.center(), {"count": 4, "dir": Vector3.UP, "spread": 40.0, "speed": 3.0, "color": Color(2.4, 0.7, 0.2, 0.6), "size": 0.2, "life": 0.5, "gravity": -4.0, "box": 0.3})
