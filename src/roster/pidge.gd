extends FighterDef
## Postmaster Pidge: struts, pecks and never misses a delivery.
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const MAIL := Color("8fc2ff")
const WAX := Color("ff5a48")


func setup() -> void:
	name = "Postmaster Pidge"
	tagline = "Signed for. Sealed. Clobbered."
	role = "Shooter"
	color = MAIL
	height = 1.82
	speed = 8.4
	stance = {
		"spine": Vector3(-8, 10, 0), "chest": Vector3(-10, 8, 0), "neck": Vector3(10, 0, 0), "head": Vector3(6, -16, 0), "arm_r": Vector3(42, 14, 0), "fore_r": Vector3(36, 0, 0), "arm_l": Vector3(-34, 24, 0), "fore_l": Vector3(64, 0, 0),
		"leg_l": Vector3(10, 4, 18), "leg_r": Vector3(-4, 4, 18), "shin_l": Vector3(8, 0, 0), "shin_r": Vector3(8, 0, 0), "hips_at": Vector3.ZERO,
	}
	gait = {"stride": 1.75, "leg": 38.0, "knee": 92.0, "lift": 0.07, "lean": -4.0, "twist": 6.0, "sway": 2.0, "arm": 0.0}
	var level := {"arm_r": [76, 4], "fore_r": 2, "chest": [-2, 26], "head": [2, -34], "arm_l": [-46, 34]}
	var keys := [[0.0, {}], [0.05, level]]
	for i in 3:
		keys.append([0.075 + i * 0.075, {"arm_r": [82, 6], "fore_r": 12, "chest": [-6, 24], "head": [-6 + (i % 2) * 14, -34], "arm_l": [-46, 34]}])
		keys.append([0.115 + i * 0.075, level, "line"])
	keys.append([0.4, level, "line"])
	keys.append([0.55, {}, "in"])
	attack = [Move.new("Franking Gun", "Stamps out quick bursts of flying letters.").time(0.44, 0.4).with({"reach": 16.0, "walk": 0.9, "icon": "MAIL", "anim": Clip.make(0.55, keys)}) \
		.every(0.06, 0.075, 3, func(c: Cast, i: int) -> void:
			c.shoot({"look": "letter", "scale": 2.0, "trail": false, "color": MAIL, "dmg": 1.25, "knock": 1.0, "speed": 44.0, "radius": 0.27, "life": 0.8, "spread": 1.6, "from": c.f.muzzle(1.0, 0.2)})
			c.fx().burst(c.f.muzzle(1.05, 0.2), {"count": 3, "dir": c.aim(), "spread": 25.0, "speed": 4.0, "color": Color(1, 0.97, 0.88, 0.8), "add": false, "size": 0.12, "life": 0.25, "gravity": 4.0})
			c.sound("paper", -5.0, 1.0 + i * 0.05))]
	special = Move.new("Special Delivery", "Whistles, and a very heavy parcel drops on the spot he points at.").time(0.7, 0.46).with(
		{"cooldown": 6.0, "reach": 16.0, "walk": 0.3, "icon": "PARCEL", "anim": Clip.make(0.7, [[0.0, {}], [0.12, {"arm_l": [120, 20], "fore_l": 126, "chest": -14, "head": -22}], [0.28, {"arm_l": [122, 20], "fore_l": 128, "chest": -18, "head": -28}, "line"],
			[0.38, {"arm_l": [84, -4], "fore_l": 0, "chest": [14, -24], "head": [6, 20]}], [0.56, {"arm_l": [84, -4], "fore_l": 0, "chest": [12, -22], "head": [6, 20]}, "line"], [0.7, {}, "in"]])}) \
		.at(0.1, func(c: Cast) -> void: c.sound("drink_appears")) \
		.at(0.2, func(c: Cast) -> void:
			var at := Kit.aim_floor(c, 17.0)
			Kit.warn(c, at, 2.8, 0.78, WAX)
			c.thing({"at": at + Vector3.UP * 15.0, "life": 1.15, "look": "parcel", "tick": func(t: Thing, _dt: float) -> void:
				var x := clampf(t.age / 0.78, 0.0, 1.0)
				t.global_position.y = lerpf(at.y + 15.0, at.y + 0.4, x * x)
				t.look.rotation = Vector3((1.0 - x) * 2.2, 0.4, (1.0 - x) * 1.5)
				if x >= 1.0 and not t.mem.has("hit"):
					t.mem.hit = true
					c.blast({"at": at + Vector3.UP * 0.6, "radius": 2.8, "dmg": 15.0, "knock": 16.0, "lift": 0.65, "melee": false, "word": "DELIVERED"})
					c.fx().ring(at + Vector3.UP * 0.1, 3.0, WAX, 0.35)
					c.fx().dust(at, 20)
					Sfx.at("slam", at, 2.0),
				"end": func(t: Thing) -> void: _paper(c, t.global_position, 40)}))
	trick = Move.new("Packing Tape", "Tape snaps out: catch somebody and they come to you, catch a wall and you go to it.").time(0.5, 0.36).with(
		{"cooldown": 6.5, "reach": 13.0, "reach_min": 3.0, "icon": "TAPE", "anim": Clip.make(0.5, [[0.0, {}], [0.08, {"chest": [-8, 40], "arm_l": [-60, 40], "fore_l": 90}], [0.14, {"chest": [10, -42], "arm_l": [94, -4], "fore_l": 0, "arm_r": [-20, 40], "fore_r": 60, "head": [0, 32]}], [0.24, {"chest": [10, -40], "arm_l": [94, -4], "fore_l": 0, "arm_r": [-20, 40], "fore_r": 60, "head": [0, 32]}],
			[0.34, {"chest": [-20, 34], "spine": -10, "arm_l": [20, 50], "fore_l": 110}], [0.5, {}, "in"]])}) \
		.at(0.12, func(c: Cast) -> void:
			var from := c.f.muzzle(0.7, -0.3)
			var to := c.arena.aim_point(c.f) - from
			var got := c.line({"from": from, "dir_line": to, "length": 14.0, "width": 0.5, "dmg": 6.0, "knock": 9.6, "lift": 0.35, "stun": 0.45, "dir": -c.flat()})
			var end: Vector3 = c.data.line_end
			Kit.strand(c, from, end, Vector2(0.03, 0.2), Kit.matte(Color("c99a5b"), 0.35), 0, 0.36)
			c.sound("zap")
			if c.mine() and got.is_empty() and from.distance_to(end) < 13.5:
				var d := end - c.f.center()
				c.dash(d.normalized() * 24.0, clampf(d.length() / 26.0, 0.1, 0.5), true)
				c.hop(maxf(d.y * 1.4, 4.0)))
	ult = Move.new("Return to Sender", "A mail storm lifts everyone near him off their feet, then sends them back very fast.").time(4.0, 3.8).with(
		{"reach": 9.0, "icon": "STORM", "walk": 0.6, "tough": true, "anim": Clip.make(4.0, _storm_keys(), {"aims": false})}) \
		.at(0.24, func(c: Cast) -> void:
			c.sound("paper", 2.0)
			var ring := Node3D.new()
			for i in 34:
				var l := Kit.model("letter")
				ring.add_child(l)
				l.scale = Vector3.ONE * 1.5
			c.thing({"look": ring, "life": 3.3, "tick": func(t: Thing, dt: float) -> void:
				t.global_position = c.f.global_position
				t.look.rotate_y(dt * 3.4)
				for i in t.look.get_child_count():
					var a := i * 2.4
					var r := 1.8 + fmod(i * 1.37, 7.0) * minf(t.age * 1.6, 1.0)
					var n: Node3D = t.look.get_child(i)
					n.position = Vector3(cos(a) * r, 0.4 + fmod(i * 0.61 + t.age * 1.8, 4.6), sin(a) * r)
					n.rotation = Vector3(t.age * 3.0 + i, i, t.age * 2.0),
				"end": func(t: Thing) -> void: _paper(c, t.global_position + Vector3.UP * 2.0, 50)})) \
		.every(0.5, 0.42, 7, func(c: Cast, i: int) -> void:
			c.blast({"radius": 8.5, "dmg": 3.0, "knock": 7.5, "lift": 1.0, "stun": 0.5, "key": i, "flurry": true, "melee": false, "buff": ["weightless", 0.7, {"gravity": 0.22, "color": MAIL}]})
			c.fx().ring(c.f.global_position + Vector3.UP * (0.3 + i * 0.3), 8.0, MAIL, 0.4)) \
		.at(3.5, func(c: Cast) -> void:
			c.blast({"radius": 9.5, "dmg": 15.0, "knock": 22.0, "lift": 0.12, "key": "end", "word": "RETURNED"})
			c.fx().explosion(c.f.center(), 3.4, MAIL)
			c.fx().ring(c.f.center(), 10.0, WAX, 0.5)
			c.sound("smash", 3.0))


func _storm_keys() -> Array:
	var keys := [[0.0, {}], [0.22, {"spine": 24, "chest": 20, "arm_l": [40, 10], "arm_r": [40, 10], "hips_at": [0, -0.2, 0], "leg_l": [44, 8], "shin_l": 70, "leg_r": [10, 8], "shin_r": 60}]]
	for i in 8:
		var up := i % 2 == 0
		keys.append([0.5 + i * 0.36, {"spine": -10, "chest": [-16, 12 if up else -12], "head": -16, "arm_l": [20, 128 if up else 70], "arm_r": [20, 128 if up else 70], "fore_l": 10, "fore_r": 10, "hips_at": [0, 0.22 if up else 0.12, 0], "leg_l": [20, 6], "leg_r": [-10, 6], "shin_l": 40, "shin_r": 30, "foot_l": 30, "foot_r": 30}])
	keys.append([3.36, {"chest": [-20, -40], "arm_r": [178, 10], "fore_r": 40, "hips_at": [0, 0.3, 0], "leg_l": [50, 8], "shin_l": 80}])
	keys.append([3.48, {"spine": 26, "chest": [24, 20], "arm_r": [50, 0], "fore_r": 0, "arm_l": [-40, 50], "hips_at": [0, -0.3, 0], "leg_l": [60, 10], "shin_l": 84, "leg_r": [-10, 14], "shin_r": 60}, "in"])
	keys.append([3.8, {"spine": 24, "chest": [22, 18], "arm_r": [50, 0], "fore_r": 0, "arm_l": [-40, 50], "hips_at": [0, -0.28, 0], "leg_l": [60, 10], "shin_l": 84, "leg_r": [-10, 14], "shin_r": 60}])
	keys.append([4.0, {}])
	return keys


func _paper(c: Cast, at: Vector3, n: int) -> void:
	c.fx().burst(at, {"count": n, "speed": 7.0, "color": Color(0.96, 0.92, 0.8, 0.95), "add": false, "size": 0.2, "life": 1.3, "gravity": 4.0, "drag": 5.0, "box": 0.6, "grow": 0.7})


func tick(f: Fighter, _dt: float) -> void:
	# A pigeon's head: stays put, then catches up.
	if f.cast == null and f.grounded() and f.velocity.length() > 1.5 and f.body.now.has("neck"):
		f.body.now.neck = Vector3(10.0 + 20.0 * absf(sin(f.body.phase)), 0, 0)


func dress(_f: Fighter, body: Body) -> void:
	body.attach("stamp_gun", "DEF-hand.R", "gun", Vector3(0, 0.02, 0), Vector3.ZERO, 1.1)
