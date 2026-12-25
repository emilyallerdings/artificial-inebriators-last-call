extends FighterDef
## Professor Parallax: long coat, longer telescope. Best a long way off.
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const STAR := Color("8fd0ff")
const SUN := Color("ffe08a")


func setup() -> void:
	name = "Professor Parallax"
	tagline = "Looked too long. Saw too much."
	role = "Shooter"
	weight = Weight.LIGHT
	color = STAR
	height = 1.95
	radius = 0.38
	speed = 8.6
	stance = {
		"spine": Vector3(-2, -20, 0), "chest": Vector3(-4, -16, 0), "head": Vector3(-6, 32, 0), "arm_r": Vector3(-30, 24, 0), "fore_r": Vector3(100, 0, 0), "arm_l": Vector3(70, 26, 0), "fore_l": Vector3(76, 0, 0), "hand_l": Vector3(-40, 0, 0), "fist_l": Vector3(0.0, 0, 0),
		"leg_l": Vector3(12, 4, 6), "leg_r": Vector3(-8, 6, 30), "shin_l": Vector3(4, 0, 0), "shin_r": Vector3(6, 0, 0), "hips_at": Vector3.ZERO,
	}
	gait = {"stride": 2.9, "leg": 48.0, "knee": 50.0, "lift": 0.03, "lean": 4.0, "twist": 5.0, "sway": 1.0, "arm": 12.0, "elbow": 40.0, "spread": 16.0}
	attack = [_flick(0), _flick(1), _flick(2)]
	var scope := {"arm_r": [80, -4], "fore_r": 8, "arm_l": [86, -16], "fore_l": 30, "chest": [-2, 20], "spine": [0, 8], "head": [2, -26], "leg_l": [30, 8], "shin_l": 34, "leg_r": [-24, 10], "shin_r": 16, "hips_at": [0, -0.1, 0]}
	special = Move.new("Focus", "Gathers starlight in the telescope: hold it longer for a thinner, much harder beam.").time(0.62, 0.5).with(
		{"cooldown": 6.0, "reach": 26.0, "walk": 0.35, "hold": 0.2, "hold_max": 1.1, "icon": "FOCUS", "anim": Clip.make(3.0, [[0.0, {}], [0.16, scope], [3.0, scope, "line"]])}) \
		.at(0.0, func(c: Cast) -> void: c.sound("zap")) \
		.during(0.14, 0.24, func(c: Cast, _dt: float) -> void:
			if c.released:
				return
			c.data.n = int(c.data.get("n", 0)) + 1
			if c.data.n % 5 == 0:
				var at := c.f.muzzle(1.2, 0.15)
				c.fx().beam(at, at + (c.arena.aim_point(c.f) - at).limit_length(30.0), Color(0.25, 0.42, 0.6), lerpf(0.09, 0.02, c.charge), 0.1)
				c.fx().burst(at, {"count": 3, "speed": 1.0, "color": STAR.lerp(SUN, c.charge) * 2.0, "size": 0.12 + 0.2 * c.charge, "life": 0.15, "gravity": 0.0})) \
		.at(0.25, func(c: Cast) -> void:
			var k := c.charge
			var from := c.f.muzzle(1.1, 0.15)
			var hot := STAR.lerp(SUN, k)
			c.line({"from": from, "dir_line": c.arena.aim_point(c.f) - from, "length": 34.0, "width": lerpf(0.75, 0.25, k), "dmg": lerpf(8.0, 18.0, k), "knock": lerpf(9.0, 17.0, k), "lift": 0.35, "stun": 0.35, "melee": false})
			c.fx().beam(from, c.data.line_end, hot, lerpf(0.34, 0.16, k), 0.3 + 0.15 * k)
			c.fx().ring(from, 1.2, hot, 0.25, c.aim())
			c.fx().ring(from + c.aim() * 1.2, 0.8, hot, 0.3, c.aim())
			c.fx().sparks(c.data.line_end, -c.aim(), hot, 20, 12.0)
			c.fx().light(c.data.line_end, hot, 9.0, 8.0, 0.3)
			c.dash(-c.flat() * lerpf(3.0, 8.0, k), 0.16)
			c.sound("beam", 2.0 * k, 1.2 - 0.4 * k)) \
		.at(0.3, func(c: Cast) -> void: c.f.body.play(_RECOIL))
	trick = Move.new("Comet Ride", "Grabs a passing comet by the tail and goes where it goes, through people if need be.").time(0.62, 0.48).with(
		{"cooldown": 6.5, "reach": 9.0, "turn": false, "icon": "COMET", "anim": Clip.make(0.62, [[0.0, {}], [0.08, {"hips": 20, "spine": 10, "arm_l": [150, 6], "fore_l": 0, "fist_l": 1.0, "arm_r": [-30, 40], "leg_l": [-20, 6], "leg_r": [-34, 8], "shin_l": 30, "shin_r": 14}], [0.46, {"hips": 52, "spine": 14, "head": -40, "arm_l": [168, 6], "fore_l": 0, "fist_l": 1.0, "arm_r": [-40, 30], "leg_l": [-16, 6], "leg_r": [-30, 8], "shin_l": 40, "shin_r": 20}, "line"], [0.62, {}, "in"]], {"aims": false})}) \
		.at(0.06, func(c: Cast) -> void:
			var d := c.aim()
			d.y = clampf(d.y + 0.35, 0.15, 0.8)
			c.dash(d.normalized() * 21.0, 0.42)
			c.data.dir = d.normalized()
			c.sound("dash")) \
		.during(0.06, 0.48, func(c: Cast, _dt: float) -> void: c.melee({"dmg": 8.0, "knock": 11.0, "reach": 1.6, "arc": 360.0, "lift": 0.6})) \
		.every(0.06, 0.04, 10, func(c: Cast, _i: int) -> void:
			var dir: Vector3 = c.data.get("dir", Vector3.UP)
			var at := c.f.top() + dir * 0.7
			c.fx().burst(at, {"count": 8, "dir": -dir, "spread": 24.0, "speed": 6.0, "color": STAR * 2.5, "size": 0.34, "life": 0.45, "gravity": 0.0, "drag": 5.0})
			c.fx().burst(at, {"count": 1, "speed": 0.0, "color": SUN * 2.0, "size": 1.0, "life": 0.09, "gravity": 0.0}))
	ult = Move.new("Constellation", "Hangs six stars round somebody and joins the dots; the middle is no place to be.").time(1.1, 0.8).with(
		{"reach": 18.0, "icon": "✦", "walk": 0.1, "tough": true, "hover": true, "anim": Clip.make(1.1, [[0.0, {}], [0.16, {"chest": [-10, -40], "arm_l": [150, 50], "fore_l": 0, "head": [-10, 30]}], [0.34, {"chest": [-6, 0], "arm_l": [160, -20], "fore_l": 10}, "line"], [0.52, {"chest": [-4, 30], "arm_l": [80, 80], "fore_l": 0}, "line"], [0.7, {"chest": [-14, 0], "arm_l": [178, 14], "arm_r": [178, 14], "fore_l": 0, "fore_r": 0, "head": -20, "hips_at": [0, 0.12, 0]}], [0.95, {"chest": [-14, 0], "arm_l": [178, 14], "arm_r": [178, 14], "fore_l": 0, "fore_r": 0, "head": -20, "hips_at": [0, 0.12, 0]}], [1.1, {}]], {"aims": false})}) \
		.at(0.3, func(c: Cast) -> void:
			var mid := Kit.aim_floor(c, 20.0)
			var n := Node3D.new()
			var pts: Array[Vector3] = []
			var turn := c.rng.randf() * TAU
			for i in 6:
				var a := turn + i * TAU / 6.0
				var p := Vector3(cos(a), 0, sin(a)) * c.rng.randf_range(4.2, 5.6) + Vector3.UP * c.rng.randf_range(0.9, 1.5)
				pts.append(p)
				var o := Kit.orb(0.2, Kit.glow(SUN, 2.5))
				n.add_child(o)
				o.position = p
				o.scale = Vector3.ONE * 0.01
				o.create_tween().tween_property(o, "scale", Vector3.ONE, 0.25).set_delay(i * 0.09).set_trans(Tween.TRANS_BACK)
			var t := c.thing({"at": mid, "life": 4.7, "look": n, "tick": _join})
			t.mem.pts = pts
			Kit.warn(c, mid, 3.6, 4.0, STAR)
			c.sound("perfect", 2.0))


static var _RECOIL := Clip.make(0.32, [[0.0, {"arm_r": [96, -4], "fore_r": 16, "arm_l": [100, -16], "fore_l": 30, "chest": [-2, 20]}], [0.06, {"arm_r": [104, 6], "fore_r": 34, "arm_l": [108, -10], "fore_l": 46, "chest": [-20, 10], "spine": -14, "head": -16}], [0.2, {"arm_r": [98, 4], "fore_r": 28, "arm_l": [104, -10], "fore_l": 40, "chest": [-14, 12], "spine": -10}], [0.32, {}, "in"]])
const ORDER: Array[int] = [0, 2, 4, 0, 3, 1, 5]


func _join(t: Thing, _dt: float) -> void:
	var c := t.cast
	var k: int = t.mem.get("k", 0)
	var pts: Array = t.mem.pts
	if k < 6 and t.age > 0.95 + k * 0.45:
		t.mem.k = k + 1
		var a: Vector3 = t.global_position + pts[ORDER[k]]
		var b: Vector3 = t.global_position + pts[ORDER[k + 1]]
		c.line({"from": a, "dir_line": b - a, "length": a.distance_to(b), "width": 0.6, "dmg": 6.0, "knock": 6.5, "lift": 0.5, "key": "l%d" % k, "flurry": true, "melee": false, "dir": t.global_position + Vector3.UP - (a + b) * 0.5})
		c.fx().beam(a, b, STAR, 0.16, 0.5)
		c.fx().sparks(b, Vector3.UP, SUN, 10, 7.0)
		Sfx.at("star", b, 0.0, 0.8 + k * 0.12)
	elif k == 6 and t.age > 4.1:
		t.mem.k = 7
		c.blast({"at": t.global_position + Vector3.UP, "radius": 3.9, "dmg": 16.0, "knock": 23.0, "lift": 0.7, "key": "nova", "melee": false, "word": "NOVA"})
		c.fx().beam(t.global_position + Vector3.UP * 22.0, t.global_position, SUN, 0.9, 0.45)
		c.fx().explosion(t.global_position + Vector3.UP * 0.5, 3.8, STAR)
		Sfx.at("explosion", t.global_position, 3.0)


func _flick(i: int) -> Move:
	var clip: Clip = [
		Clip.make(0.36, [[0.0, {}], [0.07, {"chest": [-6, -40], "arm_l": [60, -30], "fore_l": 110}], [0.13, {"chest": [4, 0], "arm_l": [92, 30], "fore_l": 0, "head": [0, 6]}], [0.28, {"chest": [4, 4], "arm_l": [90, 40], "fore_l": 4, "head": [0, 4]}], [0.36, {}, "in"]]),
		Clip.make(0.36, [[0.0, {}], [0.07, {"chest": [-4, -10], "arm_l": [70, 90], "fore_l": 60}], [0.13, {"chest": [4, -44], "arm_l": [90, -20], "fore_l": 0, "head": [0, 40]}], [0.28, {"chest": [4, -46], "arm_l": [88, -28], "fore_l": 8, "head": [0, 42]}], [0.36, {}, "in"]]),
		Clip.make(0.48, [[0.0, {}], [0.12, {"chest": [-18, -20], "arm_l": [176, 20], "fore_l": 40, "head": [-14, 20]}], [0.19, {"chest": [14, -22], "arm_l": [82, 4], "fore_l": 0, "head": [4, 20]}], [0.38, {"chest": [12, -22], "arm_l": [78, 4], "fore_l": 0, "head": [4, 20]}], [0.48, {}, "in"]])][i]
	return Move.new("Shooting Stars", "Flicks stars off the fingertips; the third is bigger and goes straight through people.").time(0.36 if i < 2 else 0.48, 0.3 if i < 2 else 0.42).with({"reach": 18.0, "walk": 0.8, "icon": "STAR", "anim": clip}) \
		.at(0.11 if i < 2 else 0.17, func(c: Cast) -> void:
			var big := i == 2
			c.shoot({"look": "orb", "scale": 0.7 if big else 0.4, "on_tick": func(n: Shot, dt: float) -> void: Kit.star(n, SUN if big else STAR, 0.34 if big else 0.2, dt), "color": SUN if big else STAR, "dmg": 4.0 if big else 2.8, "knock": 4.0 if big else 1.5, "speed": 34.0 if big else 42.0, "radius": 0.5 if big else 0.32, "life": 1.1, "pierce": big, "homing": 0.0 if big else 40.0, "from": c.f.muzzle(0.8, -0.3)})
			c.fx().sparks(c.f.muzzle(0.85, -0.3), c.aim(), SUN if big else STAR, 5, 5.0)
			c.sound("star", -4.0, 1.0 + 0.15 * i))


func dress(_f: Fighter, body: Body) -> void:
	body.attach("spyglass", "DEF-hand.R", "gun", Vector3(0, 0.02, 0.1), Vector3.ZERO, 1.15)
