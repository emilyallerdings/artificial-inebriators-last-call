extends FighterDef
## A golem of bread dough. Every hit he lands makes him rise; bigger hits harder and is easier to hit, until he lets the air out.

const Kit := preload("res://src/roster/parts/roster2_kit.gd")
const CRUST := Color("ffb95e")
const FLOUR := Color("f3e6cf")
const MOST := 6

var _flat: Move ## Punch Down before he has risen.


func setup() -> void:
	name = "PROOF"
	tagline = "Best left in a warm place."
	role = "Heavy"
	weight = Weight.HEAVY
	color = CRUST
	height = 1.85
	radius = 0.58
	speed = 7.8
	stance = {
		"hips_at": Vector3(0, -0.1, 0), "hips": Vector3(6, 0, 0), "spine": Vector3(10, 0, 0), "chest": Vector3(-6, 0, 0), "head": Vector3(-10, 0, 0),
		"arm_l": Vector3(10, 34, -40), "arm_r": Vector3(4, 36, -40), "fore_l": Vector3(38, 0, 0), "fore_r": Vector3(42, 0, 0),
		"leg_l": Vector3(26, 20, 26), "leg_r": Vector3(16, 22, 30), "shin_l": Vector3(38, 0, 0), "shin_r": Vector3(38, 0, 0),
		"fist_l": Vector3(0.8, 0, 0), "fist_r": Vector3(0.8, 0, 0),
	}
	gait = {"kind": "waddle", "stride": 2.0, "leg": 38.0, "knee": 70.0, "lift": 0.16, "lean": 4.0, "twist": 20.0, "sway": 13.0, "arm": 64.0, "elbow": 24.0, "spread": 30.0}
	attack = [
		_swing("Knead", Clip.make(0.48, [
			[0.0, {}],
			[0.09, {"chest": [-10, -26], "arm_r": [-70, 30], "fore_r": 16, "arm_l": [50, 30], "fore_l": 40, "head": [-6, 16]}],
			[0.135, {"chest": [-12, -14], "arm_r": [-190, 24], "fore_r": 10, "arm_l": [30, 40], "fore_l": 40, "head": [-6, 8]}, "in"],
			[0.175, {"chest": [22, 26], "spine": 20, "arm_r": [-300, 4], "fore_r": 4, "arm_l": [-20, 50], "fore_l": 40, "head": [-20, -16]}, "line"],
			[0.31, {"chest": [24, 30], "spine": 22, "arm_r": [-322, 0], "fore_r": 6, "arm_l": [-20, 50], "fore_l": 40, "head": [-20, -16]}],
			[0.311, {"chest": [24, 30], "spine": 22, "arm_r": [38, 0], "fore_r": 6, "arm_l": [-20, 50], "fore_l": 40, "head": [-20, -16]}, "line"], [0.48, {}]]), 90.0, 1.0),
		_swing("Fold", Clip.make(0.48, [
			[0.0, {}],
			[0.12, {"chest": [0, 50], "spine": [6, 18], "arm_l": [70, 100], "fore_l": 20, "arm_r": [30, 40], "fore_r": 50, "head": [-6, -40], "fist_l": 0}],
			[0.175, {"chest": [6, -46], "spine": [8, -18], "arm_l": [84, -30], "fore_l": 4, "arm_r": [-20, 60], "fore_r": 40, "head": [-10, 40], "fist_l": 0}, "in"],
			[0.31, {"chest": [6, -56], "spine": [8, -20], "arm_l": [82, -44], "fore_l": 10, "arm_r": [-20, 60], "fore_r": 40, "head": [-10, 46], "fist_l": 0}], [0.48, {}]]), 0.0, -1.0),
		Move.new("Slap Down", "Knead, fold, and a clap full of flour that launches. Every hit makes him rise.").time(0.72, 0.54).with({"reach": 2.6, "lunge": 2.8, "icon": "KNEAD", "walk": 0.08, "anim": Clip.make(0.72, [
			[0.0, {}],
			[0.19, {"hips_at": [0, -0.02, -0.08], "chest": -22, "spine": -10, "head": -6, "arm_l": [84, 104], "arm_r": [84, 104], "fore_l": 8, "fore_r": 8, "fist_l": 0, "fist_r": 0, "leg_l": [40, 16], "shin_l": 54, "leg_r": [-10, 20], "shin_r": 20}],
			[0.255, {"hips_at": [0, -0.22, 0.16], "chest": 18, "spine": 22, "head": -30, "arm_l": [88, -4], "arm_r": [88, -4], "fore_l": 2, "fore_r": 2, "fist_l": 0, "fist_r": 0, "leg_l": [66, 18], "shin_l": 64, "leg_r": [-26, 20], "shin_r": 30}, "in"],
			[0.5, {"hips_at": [0, -0.22, 0.16], "chest": 18, "spine": 22, "head": -30, "arm_l": [86, 0], "arm_r": [86, 0], "fore_l": 4, "fore_r": 4, "fist_l": 0, "fist_r": 0, "leg_l": [66, 18], "shin_l": 64, "leg_r": [-26, 20], "shin_r": 30}], [0.72, {}]])}) \
			.at(0.24, func(c: Cast) -> void:
				c.melee({"dmg": 9.0, "knock": 14.0, "reach": 2.9, "arc": 90.0, "lift": 0.4, "tag": "grow", "word": "FLOURED"})
				var at := c.f.muzzle(1.25, 0.0)
				c.fx().burst(at, {"count": 16, "dir": c.flat(), "spread": 40.0, "speed": 16.0, "color": Color(FLOUR, 0.55), "add": false, "size": 0.45, "life": 0.5, "gravity": 0.0, "drag": 9.0, "grow": 2.0})
				c.fx().light(at, CRUST, 5.0, 6.0, 0.2)
				c.sound("slam", 0.0, 1.3)),
	]
	special = _punch_down(3.4)
	_flat = _punch_down(0.0)
	trick = Move.new("Flour Barrel", "Lobs a barrel of flour: it bursts, launches people and leaves a cloud that slows.").time(0.8, 0.62).with(
		{"cooldown": 7.5, "reach": 14.0, "reach_min": 3.0, "walk": 0.3, "icon": "FLOUR", "anim": Clip.make(0.8, [
			[0.0, {}],
			[0.16, {"hips_at": [0, -0.34, 0], "hips": 16, "spine": 30, "chest": 14, "head": -16, "arm_l": [54, 30, 60], "arm_r": [54, 30, 60], "fore_l": 30, "fore_r": 30, "leg_l": [70, 22], "leg_r": [70, 22], "shin_l": 88, "shin_r": 88, "fist_l": 0.2, "fist_r": 0.2}],
			[0.32, {"hips_at": [0, 0, -0.08], "hips": -4, "spine": -14, "chest": -16, "head": -6, "arm_l": [178, 28], "arm_r": [178, 28], "fore_l": 40, "fore_r": 40, "leg_l": [20, 20], "leg_r": [-4, 22], "shin_l": 20, "shin_r": 14, "fist_l": 0.2, "fist_r": 0.2}],
			[0.42, {"hips_at": [0, -0.2, 0.18], "hips": 14, "spine": 26, "chest": 20, "head": -26, "arm_l": [76, 16], "arm_r": [76, 16], "fore_l": 0, "fore_r": 0, "leg_l": [62, 18], "leg_r": [-28, 20], "shin_l": 60, "shin_r": 30, "fist_l": 0, "fist_r": 0}, "in"],
			[0.6, {"hips_at": [0, -0.2, 0.18], "hips": 14, "spine": 26, "chest": 20, "head": -26, "arm_l": [66, 18], "arm_r": [66, 18], "fore_l": 4, "fore_r": 4, "leg_l": [62, 18], "leg_r": [-28, 20], "shin_l": 60, "shin_r": 30, "fist_l": 0, "fist_r": 0}],
			[0.8, {}]], {"aims": false})}) \
		.at(0.1, func(c: Cast) -> void:
			var tub := _barrel(1.0)
			c.thing({"look": tub, "life": 0.31, "tick": func(t: Thing, _d: float) -> void:
				var a := c.f.body.socket("DEF-hand.L").global_position
				var b := c.f.body.socket("DEF-hand.R").global_position
				t.global_position = (a + b) * 0.5 + (Vector3.UP * 0.3 if t.age > 0.1 else c.flat() * 0.3)
				t.rotation = Vector3(0, c.f.facing, PI * 0.5)
				t.look.scale = Vector3.ONE * c.f.size() * minf(t.age * 12.0, 1.0)})
			c.sound("grab", -4.0, 0.7)) \
		.at(0.4, func(c: Cast) -> void:
			var from := c.f.global_position + Vector3.UP * (c.f.def.height * c.f.size() + 0.2) + c.flat() * 0.7
			var to := c.arena.aim_point(c.f)
			var far := clampf(((to - from) * Vector3(1, 0, 1)).length(), 3.0, 17.0)
			var level := ((to - from) * Vector3(1, 0, 1)).normalized()
			var speed := 19.0
			var fly := far / speed
			var tub := _barrel(1.0)
			var s := c.shoot({"look": "none", "scale": 1.0, "speed": speed, "dir": level, "up": 11.0 * fly + clampf(to.y - from.y, -4.0, 4.0) / fly, "gravity": 22.0, "life": 2.4, "radius": 0.55, "spin": -540.0, "bat": true, "from": from, "color": CRUST, "trail": false,
				"blast": {"radius": 2.8, "dmg": 10.0, "knock": 14.0, "lift": 0.6, "tag": "grow", "sound": "smash"}, "on_end": _flour})
			for n in s.get_child(0).get_children():
				n.queue_free()
			tub.rotation.z = PI * 0.5
			s.get_child(0).add_child(tub)
			c.f.body.squash(0.2)
			c.sound("whoosh", 1.0, 0.6))
	ult = Move.new("Overproofed", "Rises to a giant for six seconds: every step he takes shakes the room.").time(0.9, 0.8).with(
		{"reach": 9.0, "walk": 0.0, "tough": true, "icon": "RISE", "anim": Clip.make(0.9, [
			[0.0, {}],
			[0.2, {"hips_at": [0, -0.3, 0], "spine": 30, "chest": 20, "head": 0, "arm_l": [20, 20], "arm_r": [20, 20], "fore_l": 90, "fore_r": 90, "leg_l": [60, 20], "leg_r": [60, 20], "shin_l": 80, "shin_r": 80, "fist_l": 1, "fist_r": 1}],
			[0.42, {"hips_at": [0, 0, 0], "spine": -10, "chest": -22, "head": -26, "arm_l": [70, 100], "arm_r": [70, 100], "fore_l": 100, "fore_r": 100, "leg_l": [10, 30], "leg_r": [10, 30], "shin_l": 14, "shin_r": 14, "fist_l": 1, "fist_r": 1}, "over"],
			[0.76, {"hips_at": [0, 0, 0], "spine": -10, "chest": -22, "head": -26, "arm_l": [74, 100], "arm_r": [74, 100], "fore_l": 110, "fore_r": 110, "leg_l": [10, 30], "leg_r": [10, 30], "shin_l": 14, "shin_r": 14, "fist_l": 1, "fist_r": 1}], [0.9, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			Kit.jam(c, "music/ult_test_mage_brawler", 6.0)
			c.f.mem.grow = 0
			c.f.unbuff("grow")) \
		.at(0.22, func(c: Cast) -> void:
			c.f.buff("giant", 6.4, {"size": 2.1, "speed": 0.95, "tough": true, "taken": 0.75, "jump": 1.15, "color": CRUST})
			c.f.mem.giant = c
			c.f.mem.steps = 0
			_shell(c, c.f.center(), 5.0)
			c.blast({"radius": 4.5, "dmg": 6.0, "knock": 14.0, "lift": 0.5, "key": "start"})
			c.fx().dust(c.f.global_position, 14)
			c.sound("launch", 3.0, 0.5))


## The same move twice: bots leave the one with no reach alone, so they save it until there is something to let out.
func _punch_down(reach: float) -> Move:
	return Move.new("Punch Down", "Lets out all the air he has gained: the bigger he was, the bigger the bang.").time(0.95, 0.75).with(
		{"cooldown": 6.0, "reach": reach, "walk": 0.3, "tough": true, "icon": "PUFF", "anim": Clip.make(0.95, [
			[0.0, {}],
			[0.26, {"hips_at": [0, -0.42, 0], "hips": 20, "spine": 40, "chest": 30, "head": 20, "arm_l": [70, 0, 80], "arm_r": [70, 0, 80], "fore_l": 120, "fore_r": 120, "leg_l": [80, 14], "leg_r": [80, 14], "shin_l": 100, "shin_r": 100, "fist_l": 1, "fist_r": 1}],
			[0.36, {"hips_at": [0, 0.12, 0], "hips": 0, "spine": -18, "chest": -28, "head": -30, "arm_l": [40, 120], "arm_r": [40, 120], "fore_l": 0, "fore_r": 0, "leg_l": [6, 34], "leg_r": [6, 34], "shin_l": 4, "shin_r": 4, "foot_l": 30, "foot_r": 30, "fist_l": 0, "fist_r": 0}, "in"],
			[0.7, {"hips_at": [0, 0.02, 0], "spine": -16, "chest": -26, "head": -30, "arm_l": [36, 112], "arm_r": [36, 112], "fore_l": 6, "fore_r": 6, "leg_l": [8, 32], "leg_r": [8, 32], "shin_l": 10, "shin_r": 10, "fist_l": 0, "fist_r": 0}], [0.95, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.body.squash(-0.3)
			c.data.n = c.f.mem.get("grow", 0)
			c.sound("whoosh", 0.0, 0.5)) \
		.at(0.33, func(c: Cast) -> void:
			var n: int = c.data.n
			var r := 2.9 + 0.45 * n
			c.blast({"radius": r, "dmg": 9.0 + 1.5 * n, "knock": 14.0 + 1.3 * n, "lift": 0.5, "melee": true, "word": "PFFFT!" if n >= 3 else ""})
			c.f.mem.grow = 0
			c.f.unbuff("grow")
			c.f.body.squash(0.5)
			var at := c.f.center()
			c.fx().light(at, CRUST, 8.0 + n, r * 3.0, 0.4)
			c.fx().ring(c.f.global_position + Vector3.UP * 0.12, r * 1.1, CRUST, 0.4)
			c.fx().burst(at, {"count": 14 + n * 3, "speed": r * 5.0, "color": Color(FLOUR, 0.45), "add": false, "size": 0.7, "life": 0.7, "gravity": 0.0, "drag": 8.0, "grow": 1.8})
			_shell(c, at, r)
			for w: Variant in c.arena.views:
				w.shake_at(at, 0.25 + n * 0.08)
			c.sound("explosion", 0.0, 1.2 - n * 0.07))


func pick(f: Fighter, slot: int, step: int) -> Move:
	if slot == 1 and f.mem.get("grow", 0) < 3:
		return _flat
	return super(f, slot, step)


## A bubble of light that swells and is gone.
static func _shell(c: Cast, at: Vector3, r: float) -> void:
	var m := Kit.bubble(CRUST)
	c.thing({"at": at, "look": Kit.part(Kit.ball(1.0), m, Vector3.ZERO, Vector3.ZERO, false), "life": 0.32, "tick": func(t: Thing, _d: float) -> void:
		var x := t.age / 0.32
		t.look.scale = Vector3.ONE * r * (1.0 - pow(1.0 - x, 3.0))
		m.set_shader_parameter("strength", 1.0 - x)})


static func _barrel(tall: float) -> Node3D:
	if ResourceLoader.exists("res://assets/weapons/barrel.glb"):
		var b: Node3D = (Keep.file("res://assets/weapons/barrel.glb") as PackedScene).instantiate()
		var box := AABB()
		for m: MeshInstance3D in Body._meshes(b):
			box = box.merge(m.get_aabb()) if box.has_volume() else m.get_aabb()
		var k := tall / maxf(box.get_longest_axis_size(), 0.1)
		if box.size.z >= box.get_longest_axis_size() * 0.99:
			b.rotation.x = -PI * 0.5
		b.scale = Vector3.ONE * k
		b.position = -(b.basis * box.get_center())
		return Kit.group([b])
	var wood := Kit.stuff("Planks040", Color("c08a55"), 0.8)
	var iron := ArenaMap.paint(Color("3a3634"), 0.6, 0.6)
	var g := Kit.group([Kit.part(Kit.tube(0.33, 0.42, 0.5), wood, Vector3(0, -0.25, 0)), Kit.part(Kit.tube(0.42, 0.33, 0.5), wood, Vector3(0, 0.25, 0))])
	for y: float in [-0.44, -0.18, 0.18, 0.44]:
		var r := 0.425 - absf(y) * 0.17
		g.add_child(Kit.part(Kit.tube(r, r, 0.05), iron, Vector3(0, y, 0)))
	g.scale = Vector3.ONE * tall
	return Kit.group([g])


## The cloud hangs for a few seconds; everybody but him wades through it.
static func _flour(c: Cast, at: Vector3) -> void:
	var spot := Kit.floor_at(c.arena, at)
	c.arena.fx.debris(at)
	c.arena.fx.burst(at, {"count": 26, "speed": 9.0, "color": Color(FLOUR, 0.4), "add": false, "size": 0.9, "life": 1.0, "gravity": -0.4, "drag": 7.0, "grow": 1.8, "box": 0.6})
	c.thing({"at": spot, "life": 3.2, "tick": func(t: Thing, _d: float) -> void:
		if int(t.age * 60.0) % 14 == 0:
			c.arena.fx.burst(spot + Vector3.UP * 0.5, {"count": 5, "speed": 1.2, "color": Color(FLOUR, 0.2), "add": false, "size": 1.3, "life": 1.3, "gravity": -0.2, "drag": 1.0, "grow": 1.5, "box": 2.0})
		if t.age > 0.35:
			for v in c.arena.enemies(c.f):
				if v.global_position.distance_to(spot) < 2.9:
					Kit.keep_buff(v, "flour", 0.3, {"speed": 0.62})})


func _swing(label: String, clip: Clip, tilt: float, way: float) -> Move:
	return Move.new(label, "Knead, fold, and a clap full of flour that launches. Every hit makes him rise.").time(0.48, 0.34).with(
		{"reach": 2.5, "lunge": 3.0, "icon": "KNEAD", "anim": clip}) \
		.at(0.15, func(c: Cast) -> void:
			c.melee({"dmg": 5.0, "knock": 3.0, "reach": 2.75, "arc": 120.0, "stun": 0.28, "tag": "grow"})
			c.fx().slash(c.f, CRUST, 2.7, 60.0 * way, -60.0 * way, tilt)
			c.sound("whoosh", -2.0, 0.85))


func on_hit(f: Fighter, _victim: Fighter, tag: String) -> void:
	if tag != "grow" or f.has_buff("giant"):
		return
	var n: int = mini(f.mem.get("grow", 0) + 1, MOST)
	f.mem.grow = n
	f.buff("grow", 9.0, {"size": 1.0 + 0.075 * n, "damage": 1.0 + 0.03 * n, "speed": 1.0 - 0.015 * n})
	f.arena.fx.burst(f.center(), {"count": 8, "speed": 4.0, "color": Color(FLOUR, 0.4), "add": false, "size": 0.22, "life": 0.4, "gravity": -4.0, "box": 0.6})
	Sfx.at("jump_pad", f.center(), -9.0, 0.7 + n * 0.09)


func tick(f: Fighter, _dt: float) -> void:
	if f.mem.get("grow", 0) > 0 and not f.has_buff("grow"):
		f.mem.grow = 0
	if not f.has_buff("giant"):
		return
	# Giant: the floor jumps under every step, and under every landing.
	var c: Cast = f.mem.get("giant")
	var side := int(f.body.phase / PI)
	var floor_now := f.grounded()
	var landed: bool = floor_now and f.mem.get("up", false)
	f.mem.up = not floor_now
	var moving := Vector2(f.velocity.x, f.velocity.z).length() > 3.0
	if c == null or not (landed or (floor_now and moving and side != f.mem.get("side", 0) and f.arena.clock - f.mem.get("stomp_t", -9.0) > 0.42)):
		return
	f.mem.side = side
	f.mem.stomp_t = f.arena.clock
	f.mem.steps = f.mem.get("steps", 0) + 1
	var at := f.global_position + Basis(Vector3.UP, f.facing) * Vector3(0.6 if side else -0.6, 0, -0.5)
	var r := 5.2 if landed else 3.9
	c.blast({"at": at + Vector3.UP * 0.6, "radius": r, "dmg": 9.0 if landed else 7.0, "knock": 13.0, "lift": 0.8, "key": f.mem.steps, "melee": false})
	f.arena.fx.ring(at + Vector3.UP * 0.1, r, CRUST, 0.35)
	f.arena.fx.dust(at, 8)
	f.arena.fx.burst(at, {"count": 12, "dir": Vector3.UP, "spread": 55.0, "speed": 9.0, "color": Color(0.4, 0.34, 0.3), "add": false, "size": 0.2, "life": 0.7, "gravity": 22.0, "grow": 0.7})
	for w: Variant in f.arena.views:
		w.shake_at(at, 0.35)
	Sfx.at("slam", at, 0.0, 0.7)
