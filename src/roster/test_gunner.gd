extends FighterDef
## THE REGULAR. Has sat on the same stool since the bar opened. Six shots, then he has to reload, and he counts them.

const Kit := preload("res://src/roster/parts/roster2_kit.gd")
const BRASS := Color("ffb45a")
const SUN := Color("ff7a2a")


func setup() -> void:
	name = "THE REGULAR"
	tagline = "Same as always, barkeep."
	role = "Shooter"
	color = BRASS
	height = 1.84
	speed = 8.2
	stance = {
		"hips_at": Vector3(0.03, -0.03, 0), "hips": Vector3(-4, -10, 4), "spine": Vector3(-4, 0, -4), "chest": Vector3(2, 6, 0), "head": Vector3(8, 4, -4),
		"arm_r": Vector3(-6, 20, 0), "fore_r": Vector3(64, 0, 0), "hand_r": Vector3(0, 80, 0), "arm_l": Vector3(-22, 26, 50), "fore_l": Vector3(84, 0, 0),
		"leg_l": Vector3(10, 12, 26), "leg_r": Vector3(-2, 12, 20), "shin_l": Vector3(12, 0, 0), "shin_r": Vector3(4, 0, 0),
		"fist_r": Vector3(0.9, 0, 0), "fist_l": Vector3(0.8, 0, 0),
	}
	gait = {"stride": 2.2, "leg": 38.0, "knee": 60.0, "lift": 0.03, "lean": 4.0, "twist": 7.0, "sway": 6.0, "arm": 0.0, "head": 4.0}
	for i in 6:
		attack.append(_shot(i))
	special = Move.new("Bottle Rocket", "A corkscrewing firework in a bottle. Stand close to the bang and it throws him too.").time(0.62, 0.45).with(
		{"cooldown": 6.0, "reach": 18.0, "reach_min": 2.5, "walk": 0.4, "icon": "ROCKET", "anim": Clip.make(0.62, [
			[0.0, {}],
			[0.14, {"chest": [-10, 36], "spine": -6, "arm_l": [-50, 40], "fore_l": 60, "arm_r": [50, 30], "fore_r": 50, "hand_r": [0, 80], "head": [0, -28], "fist_l": 1}],
			[0.24, {"chest": [16, -34], "spine": 12, "arm_l": [100, 6], "fore_l": 4, "arm_r": [-20, 40], "fore_r": 60, "hand_r": [0, 80], "head": [-10, 28], "fist_l": 0}, "in"],
			[0.44, {"chest": [14, -36], "spine": 10, "arm_l": [92, 8], "fore_l": 8, "arm_r": [-20, 40], "fore_r": 60, "hand_r": [0, 80], "head": [-10, 28], "fist_l": 0}], [0.62, {}]])}) \
		.at(0.0, func(c: Cast) -> void:
			c.sound("bottle")) \
		.at(0.22, func(c: Cast) -> void:
			var s := c.shoot({"look": "bottle_rocket" if ResourceLoader.exists("res://assets/weapons/bottle_rocket.glb") else "sticky_flask", "scale": 1.5, "color": SUN, "speed": 21.0, "life": 1.7, "radius": 0.55, "homing": 40.0,
				"from": c.f.muzzle(0.8, -0.3), "bat": true, "on_tick": _wiggle, "blast": {"radius": 3.6, "dmg": 14.0, "knock": 16.0, "lift": 0.55}, "on_end": _ride})
			s.add_child(Fx.trail(SUN, 0.16))
			c.fx().smoke(c.f.muzzle(0.7, -0.3), 0.5, Color(0.4, 0.37, 0.34, 0.35), 5, 0.6)
			c.sound("rocket"))
	trick = Move.new("Bar Slide", "Slides under everything, kicks a shin, and comes up with a full cylinder.").time(0.62, 0.5).with(
		{"cooldown": 6.0, "reach": 7.0, "walk": 0.0, "turn": false, "icon": "SLIDE", "anim": Clip.make(0.62, [
			[0.0, {}],
			[0.08, {"hips_at": [0, -0.62, -0.05], "hips": -44, "spine": 10, "chest": [16, 0], "head": 20, "leg_l": [100, 6], "shin_l": 6, "leg_r": [94, 20], "shin_r": 96, "arm_l": [-40, 40], "fore_l": 20, "arm_r": [70, 10], "fore_r": 50, "hand_r": [0, 80], "foot_l": -20}],
			[0.42, {"hips_at": [0, -0.64, -0.05], "hips": -46, "spine": 12, "chest": [16, 10], "head": 20, "leg_l": [102, 6], "shin_l": 4, "leg_r": [94, 20], "shin_r": 98, "arm_l": [-44, 40], "fore_l": 20, "arm_r": [80, 10], "fore_r": 30, "hand_r": [0, 80], "foot_l": -20}],
			[0.62, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			var d := c.f.intent.move if c.f.intent.move.length() > 0.3 and c.f.pad else c.flat()
			c.data.dir = d.normalized()
			c.f.facing = atan2(-d.x, -d.z)
			c.dash(c.data.dir * 19.0, 0.44)
			c.f.safe = 0.38
			c.f.mem.spent = 0
			c.sound("dash", -3.0, 0.8)
			c.sound("metal_hit", -8.0, 1.7)) \
		.during(0.04, 0.46, func(c: Cast, _dt: float) -> void:
			c.f.facing = atan2(-c.data.dir.x, -c.data.dir.z)
			c.melee({"dmg": 7.0, "knock": 11.0, "lift": 0.75, "reach": 1.8, "arc": 200.0, "word": "TRIP"})
			if int(c.t * 60.0) % 6 == 0:
				c.fx().dust(c.f.global_position, 1, -c.data.dir)
				c.fx().sparks(c.f.global_position + Vector3.UP * 0.05, -c.data.dir + Vector3.UP * 0.4, BRASS, 3, 6.0))
	ult = Move.new("This Round's on Me", "Throws six bottles over people's heads and shoots them out of the air: burning drink rains down.").time(2.6, 2.4).with(
		{"reach": 13.0, "reach_min": 3.0, "walk": 0.3, "tough": true, "icon": "ROUND", "anim": Clip.make(2.6, [
			[0.0, {}],
			[0.2, {"hips_at": [0, -0.22, 0], "spine": 20, "chest": 14, "head": -14, "arm_l": [-20, 24], "arm_r": [-20, 24], "fore_l": 30, "fore_r": 30, "hand_r": [0, 80], "leg_l": [48, 12], "leg_r": [30, 14], "shin_l": 60, "shin_r": 56, "fist_l": 1}],
			[0.32, {"hips_at": [0, 0.03, 0.05], "spine": -12, "chest": -16, "head": 0, "arm_l": [160, 16], "arm_r": [140, 26], "fore_l": 6, "fore_r": 10, "hand_r": [0, 80], "leg_l": [12, 12], "leg_r": [-14, 14], "shin_l": 6, "shin_r": 10, "fist_l": 0}, "in"],
			[0.7, {"spine": -10, "chest": -14, "head": 2, "arm_l": [150, 24], "arm_r": [120, 26], "fore_l": 10, "fore_r": 20, "hand_r": [0, 80], "leg_l": [12, 12], "leg_r": [-14, 14], "shin_l": 6, "shin_r": 10, "fist_l": 0}],
			[0.95, {"leg_l": [20, 20], "leg_r": [-8, 20], "shin_l": 24, "shin_r": 12, "spine": -6, "chest": [-6, 30], "head": [6, -28], "arm_r": [104, 0], "fore_r": 2, "hand_r": [0, 88], "arm_l": [-30, 40], "fore_l": 70}, "in"],
			[2.2, {"leg_l": [20, 20], "leg_r": [-8, 20], "shin_l": 24, "shin_r": 12, "spine": -6, "chest": [-6, 30], "head": [6, -28], "arm_r": [104, 0], "fore_r": 6, "hand_r": [0, 88], "arm_l": [-30, 40], "fore_l": 70}], [2.6, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void: Kit.jam(c, "music/ult_test_gunner", 2.4)) \
		.at(0.28, _toss) \
		.every(1.05, 0.2, 6, _pop) \
		.after(func(c: Cast) -> void: c.f.mem.spent = 0)


func dress(f: Fighter, body: Body) -> void:
	var gun := body.attach("revolver", "DEF-hand.R", "gun")
	if gun.get_parent() == null:
		var steel := ArenaMap.paint(Color("8d929c"), 0.3, 0.9)
		gun = body.attach(Kit.group([Kit.part(Kit.tube(0.016, 0.016, 0.2, 12), steel, Vector3(0, 0.05, 0.18), Vector3(90, 0, 0)), Kit.part(Kit.tube(0.03, 0.03, 0.07, 12), steel, Vector3(0, 0.035, 0.06), Vector3(90, 0, 0)),
			Kit.part(ArenaMap.bevel_box(Vector3(0.03, 0.12, 0.05), 0.01), Kit.stuff("Wood095", Color("7a4a2c"), 0.3), Vector3(0, -0.03, 0.0), Vector3(15, 0, 0))]), "DEF-hand.R", "gun")
	f.set_meta("gun", gun)


## The six rounds are counted across fights, not per string: letting go doesn't reload.
func pick(f: Fighter, slot: int, step: int) -> Move:
	if slot == 0:
		return attack[f.mem.get("spent", 0) % 6]
	return super(f, slot, step)


func _shot(i: int) -> Move:
	var last := i == 5
	var fan := Clip.make(0.27, [[0.0, {"chest": [2, 26], "spine": 0, "head": [0, -24], "arm_r": [76, 2], "fore_r": 4, "hand_r": [0, 86], "arm_l": [-24, 34], "fore_l": 80}, "line"],
		[0.03, {"chest": [0, 26], "head": [0, -24], "arm_r": [76, 2], "fore_r": 4, "hand_r": [0, 86], "arm_l": [-24, 34], "fore_l": 80}],
		[0.08, {"chest": [-5, 30], "head": [-2, -26], "arm_r": [88, 2], "fore_r": 18, "hand_r": [0, 86], "arm_l": [-24, 34], "fore_l": 80}],
		[0.27, {"chest": [2, 26], "head": [0, -24], "arm_r": [76, 2], "fore_r": 6, "hand_r": [0, 86], "arm_l": [-24, 34], "fore_l": 80}]])
	var reload := Clip.make(1.2, [[0.0, {"chest": [2, 26], "head": [0, -24], "arm_r": [76, 2], "fore_r": 4, "hand_r": [0, 86]}, "line"],
		[0.1, {"chest": [-14, 36], "spine": -8, "head": [-4, -30], "arm_r": [128, 6], "fore_r": 40, "hand_r": [0, 86], "arm_l": [-30, 40], "fore_l": 70}],
		[0.24, {"chest": [-12, 34], "spine": -6, "head": [-4, -30], "arm_r": [122, 6], "fore_r": 40, "hand_r": [0, 86], "arm_l": [-30, 40], "fore_l": 70}],
		[0.42, {"chest": [10, 0], "head": [18, 0], "arm_r": [40, 10, 40], "fore_r": 84, "hand_r": [0, 40], "arm_l": [48, 4, 60], "fore_l": 90}],
		[0.62, {"chest": [10, 0], "head": [18, 0], "arm_r": [44, 10, 40], "fore_r": 88, "hand_r": [0, 40], "arm_l": [60, 0, 60], "fore_l": 100}],
		[0.8, {"chest": [10, 0], "head": [18, 0], "arm_r": [40, 10, 40], "fore_r": 84, "hand_r": [0, 40], "arm_l": [40, 10, 60], "fore_l": 80}],
		[0.94, {"chest": [-4, 12], "head": [2, -8], "arm_r": [20, 30], "fore_r": 100, "hand_r": [0, 80]}], [1.2, {}]])
	var m := Move.new("Revolver" if not last else "Last Round", "Six heavy shots, and the sixth knocks people back. Then he has to reload.").time(1.2 if last else 0.27, 1.12 if last else 0.26).with(
		{"reach": 24.0, "walk": 0.75 if not last else 0.6, "icon": str(6 - i), "anim": reload if last else fan}) \
		.at(0.05, func(c: Cast) -> void:
			c.f.mem.spent = i + 1
			var from := _tip(c)
			c.shoot({"dmg": 5.5 if last else 3.1, "knock": 9.0 if last else 1.2, "stun": 0.3 if last else 0.1, "speed": 75.0, "life": 0.9, "spread": 0.8 + 0.25 * i, "from": from, "radius": 0.32, "color": BRASS, "scale": 1.5 if last else 0.85})
			c.fx().sparks(from, c.aim(), Color("ffd9a0"), 9 if last else 5, 14.0)
			c.fx().light(from, BRASS, 5.0, 5.0, 0.08)
			c.fx().smoke(from, 0.18, Color(0.5, 0.48, 0.45, 0.25), 2, 0.6)
			_bang(c, last))
	if last:
		m.at(0.36, func(c: Cast) -> void:
			c.sound("metal_hit", -8.0, 1.6)
			c.fx().burst(c.f.muzzle(0.3, 0.2) - Vector3.UP * 0.15, {"count": 6, "speed": 2.2, "color": Color(0.9, 0.65, 0.25), "add": false, "size": 0.05, "life": 0.7, "gravity": 14.0, "grow": 1.0})) \
		.during(0.8, 1.08, func(c: Cast, dt: float) -> void: (c.f.get_meta("gun") as Node3D).rotate_object_local(Vector3.RIGHT, -dt * TAU / 0.14)) \
		.after(func(c: Cast) -> void:
			(c.f.get_meta("gun") as Node3D).rotation = Vector3.ZERO
			c.f.mem.spent = 0)
	return m


## The end of the barrel.
static func _tip(c: Cast) -> Vector3:
	var hand := c.f.body.socket("DEF-hand.R", "gun").global_position
	return hand + c.aim() * 0.35 if hand.distance_to(c.f.muzzle()) < 1.2 * c.f.size() else c.f.muzzle(0.85, 0.22)


## The firework spirals round its own path.
static func _wiggle(s: Shot, dt: float) -> void:
	var t: float = s.get_meta("t", 0.0) + dt
	s.set_meta("t", t)
	var side := s.velocity.cross(Vector3.UP).normalized()
	var up := side.cross(s.velocity).normalized()
	(s.get_child(0) as Node3D).position = s.global_basis.inverse() * ((side * cos(t * 17.0) + up * sin(t * 17.0)) * minf(t * 2.0, 0.45))
	if int(t * 60.0) % 3 == 0:
		s.cast.arena.fx.sparks((s.get_child(0) as Node3D).global_position, -s.velocity, SUN, 2, 5.0)


## Rocket jump.
static func _ride(c: Cast, at: Vector3) -> void:
	c.arena.fx.burst(at, {"count": 40, "speed": 15.0, "color": Color(1.4, 2.2, 3.0), "size": 0.09, "life": 0.9, "gravity": 7.0, "drag": 4.0})
	c.arena.fx.burst(at, {"count": 40, "speed": 11.0, "color": Color(3.0, 1.2, 1.0), "size": 0.09, "life": 1.0, "gravity": 7.0, "drag": 4.0})
	var to := c.f.center() - at
	if c.f.is_local and c.f.state == Fighter.S.FREE and to.length() < 3.6:
		c.f.velocity.y = 15.0
		c.f.dash((to * Vector3(1, 0, 1)).normalized() * 13.0, 0.3)


## A gunshot made of shared sounds.
static func _bang(c: Cast, big: bool) -> void:
	c.sound("explosion", -3.0 if big else -9.0, 1.7 if big else 2.3)
	c.sound("punch_heavy", -2.0 if big else -7.0, 1.5)


## Six bottles go up; under each one a patch of floor starts to glow.
static func _toss(c: Cast) -> void:
	c.sound("bottle", 2.0)
	c.sound("whoosh", 0.0, 0.8)
	var to := c.arena.aim_point(c.f) - c.f.global_position
	if is_instance_valid(c.target) and c.target.alive():
		to = c.target.global_position - c.f.global_position
	to.y = 0.0
	var d := to.normalized() if to.length() > 0.5 else c.flat()
	var side := d.cross(Vector3.UP)
	var far := clampf(to.length(), 5.0, 13.0)
	var from := c.f.muzzle(0.5, 0.0) + Vector3.UP * 0.4
	c.data.at = []
	for i in 6:
		var spot: Vector3 = c.f.global_position + d * (far + [-2.6, -1.4, 0.2, 1.4, 2.6, 0.0][i]) + side * [-1.5, 1.6, -2.3, 2.2, -0.8, 0.0][i]
		var wall := c.arena.ray(c.f.center(), spot + Vector3.UP * 1.0)
		if not wall.is_empty():
			spot = wall.position + wall.normal * 0.7
		var ground := Kit.floor_at(c.arena, spot)
		var up := ground + Vector3.UP * (3.0 + 0.3 * (i % 3))
		c.data.at.append(up)
		var glass := Kit.group([Kit.part(Kit.tube(0.09, 0.09, 0.3, 14), ArenaMap.glow(SUN, 1.3)), Kit.part(Kit.tube(0.09, 0.035, 0.1, 14), ArenaMap.glow(SUN, 1.0), Vector3(0, 0.2, 0)), Kit.part(Kit.tube(0.035, 0.035, 0.16, 12), ArenaMap.glow(SUN, 0.8), Vector3(0, 0.32, 0))])
		glass.scale = Vector3.ONE * 1.5
		var secs := 1.05 + 0.2 * i - 0.28
		c.thing({"at": from, "look": Kit.group([glass]), "life": secs, "tick": func(t: Thing, dt: float) -> void:
			var x := clampf(t.age / secs, 0.0, 1.0)
			t.global_position = from.lerp(up, 1.0 - pow(1.0 - x, 2.0)) + Vector3.UP * sin(x * PI) * 2.6
			glass.rotate_x(dt * 11.0)
			glass.rotate_z(dt * 4.0)})
		var glow := Kit.light_mat(SUN, 0.6, 0.0)
		c.thing({"at": ground + Vector3.UP * 0.04, "look": Kit.part(Kit.tube(2.3, 2.3, 0.01, 32), glow, Vector3.ZERO, Vector3.ZERO, false), "life": secs, "tick": func(t: Thing, _d: float) -> void:
			glow.albedo_color.a = 0.28 * t.age / secs})


static func _pop(c: Cast, i: int) -> void:
	var up: Vector3 = c.data.at[i]
	var last := i == 5
	var from := _tip(c)
	c.fx().beam(from, up, BRASS, 0.06, 0.2)
	c.fx().sparks(from, up - from, Color("ffd9a0"), 12, 16.0)
	c.fx().light(from, BRASS, 7.0, 7.0, 0.1)
	c.f.body.squash(-0.1)
	_bang(c, last)
	c.fx().explosion(up, 1.7 if last else 1.2, SUN)
	Sfx.at("sfx/test_gunner/bottle", up, 2.0)
	c.fx().burst(up, {"count": 26, "dir": Vector3.DOWN, "spread": 38.0, "speed": 9.0, "color": Color(2.6, 1.0, 0.25, 0.8), "size": 0.2, "life": 0.6, "gravity": 14.0, "grow": 0.5})
	c.blast({"at": up - Vector3.UP * 2.2, "radius": 3.3 if last else 2.4, "dmg": 15.0 if last else 8.0, "knock": 23.0 if last else 5.0, "lift": 0.6, "stun": 0.35, "melee": false, "flurry": not last, "key": "b%d" % i, "word": "CHEERS" if last else ""})
