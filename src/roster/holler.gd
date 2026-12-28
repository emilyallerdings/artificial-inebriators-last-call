extends FighterDef
## Works the axe stall at a travelling fair. Everything she lets go of comes back: her axe, her voice, and the big wheel.

const Kit := preload("res://src/roster/parts/roster2_kit.gd")
const COPPER := Color("ff8a4a")
const CREAM := Color("ffe9c4")


func setup() -> void:
	name = "HOLLER"
	tagline = "Three throws for a dollar! Duck!"
	role = "Brawler"
	color = COPPER
	height = 1.92
	speed = 8.6
	stance = {
		"hips_at": Vector3(0, -0.05, 0), "hips": Vector3(4, 14, 0), "spine": Vector3(2, 0, 4), "chest": Vector3(-6, -22, 0), "head": Vector3(4, 10, -6),
		"arm_r": Vector3(26, 46, 0), "fore_r": Vector3(96, 0, 0), "arm_l": Vector3(44, 20, 50), "fore_l": Vector3(70, 0, 0),
		"leg_l": Vector3(26, 8, 6), "leg_r": Vector3(-14, 14, 34), "shin_l": Vector3(22, 0, 0), "shin_r": Vector3(16, 0, 0),
	}
	# Long loping strides with loose elbows.
	gait = {"stride": 2.9, "leg": 50.0, "knee": 70.0, "lift": 0.11, "lean": 8.0, "twist": 12.0, "sway": 7.0, "arm": 38.0, "elbow": 58.0, "spread": 34.0}
	attack = [
		_chop("Step Right Up", 5.0, 3.0, -1.0, 40.0, Clip.make(0.38, [
			[0.0, {}],
			[0.08, {"chest": [-12, -36], "spine": -6, "arm_r": [146, 50], "fore_r": 80, "arm_l": [80, 10], "fore_l": 20, "head": [4, 26]}],
			[0.13, {"chest": [20, 30], "spine": 14, "arm_r": [58, -22], "fore_r": 10, "hand_r": 30, "arm_l": [-10, 50], "fore_l": 70, "head": [-14, -20]}, "in"],
			[0.25, {"chest": [20, 34], "spine": 14, "arm_r": [46, -26], "fore_r": 14, "hand_r": 30, "arm_l": [-10, 50], "fore_l": 70, "head": [-14, -20]}], [0.38, {}]])),
		_chop("Everyone's a Winner", 5.0, 3.0, 1.0, -8.0, Clip.make(0.4, [
			[0.0, {}],
			[0.09, {"chest": [10, 46], "spine": [6, 12], "arm_r": [70, -44, 40], "fore_r": 80, "arm_l": [-20, 50], "fore_l": 50, "head": [-8, -34]}],
			[0.14, {"chest": [0, -38], "spine": [2, -12], "arm_r": [82, 64, 60], "fore_r": 2, "arm_l": [50, 40], "fore_l": 70, "head": [-2, 34]}, "in"],
			[0.27, {"chest": [-2, -46], "spine": [2, -14], "arm_r": [80, 80, 60], "fore_r": 6, "arm_l": [50, 40], "fore_l": 70, "head": [-2, 38]}], [0.4, {}]])),
		Move.new("Ring the Bell", "Chop, backhand, and one like hitting the strength tester: that one launches.").time(0.64, 0.47).with({"reach": 2.5, "lunge": 3.4, "icon": "AXE", "walk": 0.06, "anim": Clip.make(0.64, [
			[0.0, {}],
			[0.17, {"hips_at": [0, 0.06, -0.06], "spine": -18, "chest": [-18, -10], "head": 0, "arm_r": [186, 10], "arm_l": [180, 6], "fore_r": 60, "fore_l": 66, "leg_l": [46, 8], "shin_l": 70, "leg_r": [-12, 12], "shin_r": 10, "foot_r": 24}],
			[0.24, {"hips_at": [0, -0.3, 0.2], "spine": 34, "chest": [28, 6], "head": -34, "arm_r": [64, -8], "arm_l": [66, -6], "fore_r": 6, "fore_l": 12, "hand_r": 20, "leg_l": [74, 8], "shin_l": 76, "leg_r": [-38, 12], "shin_r": 34, "foot_r": 30}, "in"],
			[0.46, {"hips_at": [0, -0.3, 0.2], "spine": 34, "chest": [28, 6], "head": -34, "arm_r": [54, -8], "arm_l": [56, -6], "fore_r": 8, "fore_l": 14, "hand_r": 20, "leg_l": [74, 8], "shin_l": 76, "leg_r": [-38, 12], "shin_r": 34, "foot_r": 30}], [0.64, {}]])}) \
			.at(0.22, func(c: Cast) -> void:
				c.melee({"dmg": 9.0, "knock": 14.0, "reach": 2.7, "arc": 90.0, "lift": 0.8, "word": "DING!"})
				c.fx().slash(c.f, COPPER, 2.7, 60.0, -50.0, 88.0, 0.22)
				var at := c.f.global_position + c.flat() * 1.6
				c.fx().beam(at, at + Vector3.UP * 5.0, CREAM, 0.1, 0.3)
				c.fx().dust(at, 6)
				Kit.toll(c, 1.5, -2.0)),
	]
	special = Move.new("Comes Back Around", "Throws an axe that flies out and back; the way back hits harder.").time(0.6, 0.44).with(
		{"cooldown": 6.0, "reach": 11.0, "walk": 0.45, "icon": "THROW", "anim": Clip.make(0.6, [
			[0.0, {}],
			[0.15, {"chest": [-14, -44], "spine": [-10, -10], "arm_r": [176, 40], "fore_r": 84, "arm_l": [88, 6], "fore_l": 6, "head": [2, 40], "fist_l": 0}],
			[0.22, {"chest": [24, 40], "spine": [20, 8], "arm_r": [74, -16], "fore_r": 0, "arm_l": [-30, 40], "fore_l": 60, "head": [-20, -34], "fist_r": 0}, "in"],
			[0.42, {"chest": [22, 44], "spine": [20, 8], "arm_r": [62, -22], "fore_r": 4, "arm_l": [-34, 40], "fore_l": 60, "head": [-20, -36], "fist_r": 0}], [0.6, {}]])}) \
		.at(0.2, func(c: Cast) -> void:
			(c.f.get_meta("axe") as Node3D).visible = false
			_throw(c))
	trick = Move.new("Megaphone", "A shout you can see: it shoves people, and comes back louder off a wall.").time(0.66, 0.5).with(
		{"cooldown": 7.0, "reach": 8.0, "walk": 0.35, "icon": "HEY!", "anim": Clip.make(0.66, [
			[0.0, {}],
			[0.15, {"chest": [-20, 6], "spine": -14, "head": [-10, -4], "arm_l": [58, 20, 40], "fore_l": 118, "arm_r": [-20, 60], "fore_r": 50}],
			[0.21, {"chest": [16, 10], "spine": 16, "head": [-20, -10], "arm_l": [82, 4, 40], "fore_l": 100, "arm_r": [-40, 70], "fore_r": 30}, "in"],
			[0.46, {"chest": [16, 10], "spine": 18, "head": [-22, -10], "arm_l": [82, 4, 40], "fore_l": 100, "arm_r": [-46, 74], "fore_r": 30}], [0.66, {}]])}) \
		.at(0.0, func(c: Cast) -> void: (c.f.get_meta("horn") as Node3D).visible = true) \
		.at(0.2, func(c: Cast) -> void:
			c.sound("launcher", 0.0, 1.5)
			_shout(c, c.f.muzzle(0.9, 0.0), c.flat(), false)) \
		.after(func(c: Cast) -> void: (c.f.get_meta("horn") as Node3D).visible = false)
	ult = Move.new("The Big Wheel", "Kicks the fair's prize wheel loose: it rolls the way she points, and then it rolls back.").time(1.15, 0.9).with(
		{"reach": 13.0, "walk": 0.0, "tough": true, "icon": "SPIN", "anim": Clip.make(1.15, [
			[0.0, {}],
			[0.28, {"chest": [-16, 0], "spine": -12, "head": -20, "arm_l": [150, 50], "arm_r": [150, 50], "fore_l": 20, "fore_r": 20, "leg_l": [10, 10], "leg_r": [0, 12], "fist_l": 0}],
			[0.5, {"hips_at": [0, -0.06, -0.1], "hips": -24, "spine": -8, "chest": [10, -10], "head": 10, "arm_l": [30, 80], "arm_r": [-20, 80], "fore_l": 30, "fore_r": 40, "leg_l": [96, 6], "shin_l": 110, "leg_r": [4, 8], "shin_r": 24}],
			[0.58, {"hips_at": [0, -0.02, 0.1], "hips": -34, "spine": -8, "chest": [16, 10], "head": 14, "arm_l": [-30, 60], "arm_r": [40, 70], "fore_l": 40, "fore_r": 40, "leg_l": [108, 4], "shin_l": 4, "foot_l": -20, "leg_r": [14, 8], "shin_r": 20}, "in"],
			[0.85, {"hips_at": [0, -0.02, 0.1], "hips": -30, "spine": -8, "chest": [16, 10], "head": 14, "arm_l": [-30, 60], "arm_r": [40, 70], "fore_l": 40, "fore_r": 40, "leg_l": [98, 4], "shin_l": 10, "foot_l": -20, "leg_r": [12, 8], "shin_r": 20}], [1.15, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			Kit.toll(c, 1.2)
			Kit.jam(c, "music/ult_test_gunner", 3.6)
			_wheel(c))


func dress(f: Fighter, body: Body) -> void:
	var axe := body.attach("throwing_axe")
	if axe.get_parent() == null:
		axe = body.attach(_axe())
	f.set_meta("axe", axe)
	var tin := ArenaMap.paint(Color("d8452e"), 0.4)
	var horn := Kit.group([Kit.part(Kit.tube(0.05, 0.19, 0.34, 28), tin, Vector3(0, 0.02, 0.2), Vector3(90, 0, 0)), Kit.part(Kit.hoop(0.18, 0.2), ArenaMap.paint(CREAM, 0.5), Vector3(0, 0.02, 0.37), Vector3(90, 0, 0)),
		Kit.part(Kit.tube(0.03, 0.05, 0.08), ArenaMap.paint(CREAM, 0.5), Vector3(0, 0.02, 0.0), Vector3(90, 0, 0))])
	# Held in front of her mouth, whatever the hand does.
	body.attach(horn, "DEF-head", "blade", Vector3(0, 0.09, 0.2))
	horn.visible = false
	f.set_meta("horn", horn)


static func _axe() -> Node3D:
	var steel := ArenaMap.paint(Color("a9b0b8"), 0.35, 0.9)
	return Kit.group([Kit.part(Kit.tube(0.02, 0.026, 0.62, 12), Kit.stuff("Wood095", Color("a06a3c"), 0.4), Vector3(0, 0, 0.2), Vector3(90, 0, 0)), Kit.part(ArenaMap.bevel_box(Vector3(0.05, 0.1, 0.11), 0.012), steel, Vector3(0, 0, 0.44)),
		Kit.part(ArenaMap.bevel_box(Vector3(0.026, 0.17, 0.19), 0.01), steel, Vector3(0, 0.1, 0.44)), Kit.part(ArenaMap.bevel_box(Vector3(0.012, 0.05, 0.26), 0.005), steel, Vector3(0, 0.19, 0.44)), Kit.part(Kit.tube(0.03, 0.03, 0.05, 12), ArenaMap.paint(Color("d8452e"), 0.5), Vector3(0, 0, 0.36), Vector3(90, 0, 0))])


func _chop(label: String, dmg: float, knock: float, way: float, tilt: float, clip: Clip) -> Move:
	return Move.new(label, "Chop, backhand, and one like hitting the strength tester: that one launches.").time(clip.length, 0.28).with(
		{"reach": 2.4, "lunge": 3.4, "icon": "AXE", "anim": clip}) \
		.at(0.11, func(c: Cast) -> void:
			c.melee({"dmg": dmg, "knock": knock, "reach": 2.6, "arc": 105.0})
			c.fx().slash(c.f, COPPER, 2.5, -65.0 * way, 65.0 * way, tilt)
			c.sound("whoosh", -3.0, 1.05))


## Out in a bend, then home to wherever she is by then.
static func _throw(c: Cast) -> void:
	var from := c.f.muzzle(0.8, 0.2)
	var to := c.arena.aim_point(c.f)
	var dir := (to - from).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var axe: Node3D = _axe()
	if ResourceLoader.exists("res://assets/weapons/throwing_axe.glb"):
		axe = (Keep.file("res://assets/weapons/throwing_axe.glb") as PackedScene).instantiate()
	axe.position = Vector3(0, 0, -0.3)
	var spin := Kit.group([axe])
	spin.scale = Vector3.ONE * 1.5
	spin.add_child(Fx.trail(COPPER, 0.16))
	c.sound("whoosh", 1.0, 0.8)
	c.thing({"at": from, "look": Kit.group([spin]), "life": 2.2, "tick": func(t: Thing, dt: float) -> void:
		var home := c.f.center()
		var was := t.global_position
		spin.rotate_object_local(Vector3.RIGHT, -dt * 24.0)
		if not t.mem.has("back"):
			var x := t.age / 0.5
			t.global_position = from + dir * 13.0 * (1.0 - pow(1.0 - minf(x, 1.0), 2.0)) + side * sin(minf(x, 1.0) * PI) * 1.2
			t.look.look_at(t.global_position + dir, Vector3.UP)
			var wall := c.arena.ray(was, t.global_position + dir * 0.3)
			if not wall.is_empty() or x >= 1.0:
				t.mem.back = true
				if not wall.is_empty():
					t.global_position = was
					c.arena.fx.sparks(was, wall.normal, COPPER, 12)
					Sfx.at("metal_hit", was)
		else:
			t.mem.v = minf(t.mem.get("v", 4.0) + dt * 60.0, 32.0)
			var to_home := (home - was).normalized()
			t.global_position = was.move_toward(home, t.mem.v * dt)
			if to_home.length() > 0.1 and absf(to_home.y) < 0.98:
				t.look.look_at(t.global_position - to_home, Vector3.UP)
			if t.global_position.distance_to(home) < 0.8:
				t.finish()
				return
		if c.mine():
			for v in c.arena.enemies(c.f):
				var near := Geometry3D.get_closest_point_to_segment(v.center(), was, t.global_position)
				if near.distance_to(v.center()) < 0.65 + v.radius():
					var back: bool = t.mem.has("back")
					c.hit(v, {"dmg": 10.0 if back else 6.0, "knock": 15.0 if back else 4.0, "lift": 0.45, "stun": 0.35, "melee": false, "key": "back" if back else "out", "dir": t.global_position - was, "word": "AND BACK!" if back else ""})
			c.arena.whack(c.f, t.global_position, 0.4, {"dmg": 6.0, "dir": t.global_position - was, "from_shot": true}),
	"end": func(_t: Thing) -> void:
		if is_instance_valid(c.f):
			(c.f.get_meta("axe") as Node3D).visible = true
			Sfx.at("grab", c.f.center(), -4.0, 1.4),
	"gone": func(_t: Thing) -> void:
		if is_instance_valid(c.f):
			(c.f.get_meta("axe") as Node3D).visible = true})


## Rings of air that travel along the floor. A wall sends a second, louder one back.
static func _shout(c: Cast, from: Vector3, dir: Vector3, back: bool) -> void:
	var d := dir.normalized()
	var key := "back" if back else "out"
	var tint := Color("ff5a3a") if back else CREAM
	var bands := []
	for i in 3:
		bands.append(Kit.part(Kit.hoop(0.93, 1.0), Kit.light_mat(tint, 1.0, 0.5), Vector3(0, 0, i * 0.7), Vector3(90, 0, 0), false))
	c.thing({"at": from, "look": Kit.group(bands), "life": 0.5, "tick": func(t: Thing, dt: float) -> void:
		var next := t.global_position + d * 20.0 * dt
		var wall := c.arena.ray(t.global_position, next + d * 0.3)
		if not wall.is_empty():
			t.finish()
			if not back:
				c.arena.fx.splat(wall.position, wall.normal, 13.0)
				_shout(c, wall.position + wall.normal * 0.5, d.bounce(Vector3(wall.normal.x, 0, wall.normal.z).normalized()), true)
			return
		t.global_position = next
		t.look.look_at(next + d, Vector3.UP)
		var wide := 0.7 + t.age * 2.6
		for i in 3:
			var b: MeshInstance3D = t.look.get_child(i)
			var r := wide * (1.0 - i * 0.2)
			b.scale = Vector3(r, 0.5, r)
			(b.material_override as StandardMaterial3D).albedo_color.a = 0.55 * clampf(t.life * 4.0, 0.0, 1.0)
		c.blast({"at": next, "radius": wide, "dmg": 9.0 if back else 5.0, "knock": 19.0 if back else 12.0, "lift": 0.3, "dir": d, "melee": false, "key": key, "word": "LOUDER!" if back else ""})})


## The wheel comes from behind her, rolls out, stops, and rolls back.
static func _wheel(c: Cast) -> void:
	var d := c.flat()
	var r := 2.3
	var start := c.f.global_position + d * 1.2
	var w := Node3D.new()
	var paints := [Color("d8452e"), Color("ffe9c4"), Color("2f7f86"), Color("f0b23c")]
	for i in 12:
		var a := TAU * i / 12.0
		w.add_child(Kit.part(Kit.slice(r * 0.93, a - TAU / 24.0, a + TAU / 24.0, 0.2), ArenaMap.paint(paints[i % 4], 0.65)))
		var peg := Kit.part(ArenaMap.bevel_box(Vector3(0.25, r * 0.62, 0.04), 0.01), Kit.stuff("Wood095", Color("7a3a24"), 0.7), Vector3(0, cos(a + TAU / 24.0), sin(a + TAU / 24.0)) * r * 0.6)
		peg.rotation.x = a + TAU / 24.0
		w.add_child(peg)
		w.add_child(Kit.part(Kit.ball(0.1), ArenaMap.glow(Color("ffd98a"), 3.0), Vector3(0.0, cos(a + 0.26), sin(a + 0.26)) * r * 0.99))
	w.add_child(Kit.part(Kit.hoop(r * 0.9, r), Kit.stuff("Wood095", Color("7a3a24"), 0.7), Vector3.ZERO, Vector3(0, 0, 90)))
	w.add_child(Kit.part(Kit.tube(0.42, 0.42, 0.5), ArenaMap.paint(Color("e0a83c"), 0.35, 0.8), Vector3.ZERO, Vector3(0, 0, 90)))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffc070")
	lamp.light_energy = 3.0
	lamp.omni_range = 9.0
	w.add_child(lamp)
	c.thing({"at": start + Vector3.UP * r, "look": Kit.group([w]), "life": 4.1, "tick": func(t: Thing, dt: float) -> void:
		t.look.rotation.y = atan2(-d.x, -d.z)
		var floor_y := Kit.floor_at(c.arena, t.global_position, 9.0).y + r
		if t.age < 0.56:
			t.look.scale = Vector3.ONE * minf(t.age * 3.0, 1.0)
			t.global_position = c.f.global_position + d * 1.9
			t.global_position.y = floor_y - r * (1.0 - minf(t.age * 3.0, 1.0))
			return
		if not t.mem.has("kicked"):
			t.mem.kicked = true
			t.mem.v = 17.0
			c.arena.fx.sparks(t.global_position, d, COPPER, 26, 14.0)
			Sfx.at("punch_heavy", t.global_position, 3.0)
		var v: float = t.mem.v
		v = v - 15.5 * dt if t.age < 1.75 else maxf(v - 24.0 * dt, -20.0)
		if v > 0.0 and not c.arena.ray(t.global_position, t.global_position + d * (r + 0.3)).is_empty():
			v = -3.0
			t.life = minf(t.life, 2.2)
			c.arena.fx.splat(t.global_position + d * r, -d, 18.0)
		if v < -4.0 and not c.arena.ray(t.global_position, t.global_position - d * (r + 0.3)).is_empty():
			t.finish()
			return
		t.mem.v = v
		t.global_position += d * v * dt
		t.global_position.y = move_toward(t.global_position.y, floor_y, 16.0 * dt)
		w.rotation.x -= v * dt / r
		t.look.scale = Vector3.ONE * clampf(t.life * 5.0, 0.01, 1.0)
		if int(t.age * 60.0) % 7 == 0:
			c.arena.fx.dust(t.global_position - Vector3.UP * r, 2, -d * signf(v))
			c.arena.fx.sparks(t.global_position - Vector3.UP * r, -d * signf(v) + Vector3.UP * 0.3, COPPER, 4, 9.0)
		if absf(v) > 2.0:
			var back := v < 0.0
			c.blast({"at": t.global_position - Vector3.UP * 0.6, "radius": r * 0.8, "dmg": 20.0 if back else 17.0, "knock": 23.0 if back else 16.0, "lift": 0.55, "dir": d * signf(v), "melee": false, "through": true, "key": "back" if back else "out", "word": "JACKPOT" if back else ""}),
	"end": func(t: Thing) -> void:
		c.arena.fx.debris(t.global_position)
		c.arena.fx.debris(t.global_position - Vector3.UP)
		Sfx.at("smash", t.global_position, 2.0)})
