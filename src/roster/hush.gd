extends FighterDef
## Hush: drifts about like a curtain in a draught. Twice as sharp from behind.
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const LIMELIGHT := Color("7dffc8")
const ROSE := Color("ff5c86")


func setup() -> void:
	name = "Hush"
	tagline = "You were never in the programme."
	role = "Trickster"
	weight = Weight.LIGHT
	color = LIMELIGHT
	height = 1.76
	radius = 0.38
	speed = 8.8
	stance = {
		"spine": Vector3(-2, 0, 4), "chest": Vector3(2, 0, 0), "head": Vector3(6, 0, 16), "arm_l": Vector3(16, 30, 0), "arm_r": Vector3(-10, 18, 0), "fore_l": Vector3(20, 0, 0), "fore_r": Vector3(30, 0, 0), "hand_l": Vector3(-30, 0, 0),
		"fist_l": Vector3(0.15, 0, 0),
	}
	gait = {"kind": "float", "lean": 14.0}
	attack = [_stab(0), _stab(1), _stab(2)]
	special = Move.new("Thrown Bouquet", "Tosses a rose with a bow; where it lands it bursts into thorns.").time(0.55, 0.4).with(
		{"cooldown": 5.5, "reach": 13.0, "reach_min": 2.0, "icon": "ROSE", "anim": Clip.make(0.55, [[0.0, {}], [0.14, {"chest": [-8, -30], "arm_l": [60, 0], "fore_l": 130, "head": [0, 20, 20], "arm_r": [-20, 40]}], [0.22, {"chest": [10, 24], "arm_l": [96, 26], "fore_l": 0, "head": [4, -18, -10], "arm_r": [-40, 60]}],
			[0.42, {"spine": 28, "chest": [22, 18], "arm_l": [70, 60], "fore_l": 0, "head": [20, -10, 0], "arm_r": [60, -30], "fore_r": 90}], [0.55, {}, "in"]], {"aims": false})}) \
		.at(0.2, func(c: Cast) -> void:
			c.sound("paper")
			c.shoot({"look": "rose", "scale": 2.0, "color": ROSE.darkened(0.6), "speed": 24.0, "up": 2.5, "gravity": 12.0, "radius": 0.45, "life": 1.6, "spin": 700.0, "dmg": 2.0, "knock": 1.0,
				"blast": {"radius": 3.1, "dmg": 12.0, "knock": 15.0, "lift": 0.75, "sound": "glass"}, "on_end": func(k: Cast, at: Vector3) -> void: _thorns(k, at)}))
	trick = Move.new("Exit, Unseen", "Gone for two and a half seconds; the first cut out of nowhere counts as from behind.").time(0.34, 0.2).with(
		{"cooldown": 9.0, "reach": 14.0, "icon": "EXIT", "anim": Clip.make(0.34, [[0.0, {}], [0.1, {"chest": [8, -30], "arm_r": [80, -40], "fore_r": 80, "arm_l": [80, -40], "fore_l": 90, "head": [10, 0, 0]}], [0.24, {"hips": [0, 200, 0], "chest": 20, "arm_r": [80, -50], "fore_r": 100, "arm_l": [80, -50], "fore_l": 100, "head": 24}, "line"], [0.34, {"hips": [0, 360, 0]}, "line"]], {"aims": false})}) \
		.at(0.12, func(c: Cast) -> void:
			c.f.buff("exit", 2.5, {"unseen": true, "speed": 1.25})
			c.fx().smoke(c.f.center(), 1.1, Color(0.12, 0.28, 0.22, 0.7), 16, 0.9)
			c.fx().burst(c.f.center(), {"count": 14, "speed": 3.0, "color": Color(ROSE, 0.9), "add": false, "size": 0.16, "life": 1.1, "gravity": 2.0, "drag": 3.0, "box": 0.5})
			c.sound("power_down"))
	ult = Move.new("Final Curtain", "A spotlight finds somebody. When it goes out, Hush is standing behind them.").time(2.05, 1.95).with(
		{"reach": 18.0, "icon": "CURTAIN", "walk": 0.0, "tough": true, "turn": false, "hover": true, "anim": Clip.make(2.05, [[0.0, {}], [0.3, {"spine": 30, "chest": 24, "head": 24, "arm_l": [50, 70], "arm_r": [60, -30], "fore_l": 0, "fore_r": 90}], [1.1, {"spine": 34, "chest": 26, "head": 28, "arm_l": [50, 74], "arm_r": [60, -30], "fore_l": 0, "fore_r": 90}, "line"],
			[1.34, {"spine": -8, "chest": [-14, -50], "arm_r": [120, 90], "fore_r": 60, "arm_l": [80, 0], "fore_l": 40, "head": [0, 40, 24]}], [1.5, {"spine": 14, "chest": [14, 60], "arm_r": [86, -50], "fore_r": 0, "arm_l": [-30, 60], "head": [0, -44, -10]}], [1.9, {"spine": 12, "chest": [12, 54], "arm_r": [80, -60], "fore_r": 10, "arm_l": [-30, 60], "head": [0, -40, -10]}, "line"], [2.05, {}]], {"aims": false})}) \
		.at(0.1, func(c: Cast) -> void:
			c.sound("bell", 2.0)
			var v := c.target if is_instance_valid(c.target) else null
			if v == null:
				var near := 24.0
				for e in c.arena.enemies(c.f):
					if e.global_position.distance_to(c.f.global_position) < near:
						near = e.global_position.distance_to(c.f.global_position)
						v = e
			c.data.who = v
			if v == null:
				return
			var n := Node3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.15
			cone.bottom_radius = 1.5
			cone.height = 9.0
			var m := Kit.glow(LIMELIGHT, 0.25, 0.10)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			var s := Kit.shape(cone, m)
			n.add_child(s)
			s.position.y = 4.5
			var l := SpotLight3D.new()
			l.light_color = LIMELIGHT
			l.light_energy = 9.0
			l.spot_range = 12.0
			l.spot_angle = 14.0
			n.add_child(l)
			l.position.y = 9.0
			l.rotation.x = -PI * 0.5
			c.data.spot = n
			c.thing({"look": n, "life": 1.2, "tick": func(t: Thing, _dt: float) -> void:
				if is_instance_valid(v):
					t.global_position = v.global_position})) \
		.at(1.05, func(c: Cast) -> void:
			c.f.body.fade(1.0)
			c.f.buff("exit", 0.25, {"unseen": true})
			c.fx().smoke(c.f.center(), 1.3, Color(0.12, 0.28, 0.22, 0.8), 18, 0.9)) \
		.at(1.3, func(c: Cast) -> void:
			var v: Fighter = c.data.get("who")
			c.f.unbuff("exit")
			if not is_instance_valid(v) or not v.alive():
				return
			var back := Basis(Vector3.UP, v.facing) * Vector3(0, 0, 1)
			var at := v.global_position + back * (v.radius() + 0.95)
			if c.arena.wall_between(v.center(), at + Vector3.UP):
				at = v.global_position - back * (v.radius() + 0.95)
			if c.mine():
				c.f.global_position = at + Vector3.UP * 0.05
				c.f.velocity = Vector3.ZERO
			var to := v.global_position - at
			c.f.facing = atan2(-to.x, -to.z)
			c.data.dir = to.normalized()
			c.fx().smoke(at + Vector3.UP, 1.0, Color(0.12, 0.28, 0.22, 0.7), 12, 0.7)
			c.sound("whoosh", 1.0)) \
		.at(1.48, func(c: Cast) -> void:
			var v: Fighter = c.data.get("who")
			c.sound("whoosh", 3.0, 0.7)
			var dir: Vector3 = c.data.get("dir", Vector3.FORWARD)
			c.fx().beam(c.f.center() + Vector3(0, 0.8, 0) + dir * 0.8, c.f.center() + Vector3(0, -0.9, 0) + dir * 1.6, LIMELIGHT, 0.1, 0.3)
			if is_instance_valid(v) and v.alive() and v.global_position.distance_to(c.f.global_position) < 3.2:
				c.hit(v, {"dmg": 34.0, "knock": 25.0, "lift": 0.5, "dir": dir, "word": "FIN"})
				c.fx().burst(v.center(), {"count": 50, "speed": 7.0, "color": Color(ROSE, 0.95), "add": false, "size": 0.18, "life": 1.4, "gravity": 3.0, "drag": 3.0, "box": 0.5})) \
		.after(func(c: Cast) -> void: c.f.unbuff("exit"))


func _thorns(c: Cast, at: Vector3) -> void:
	var m := Kit.matte(Color("2f7a48"), 0.6)
	for i in 9:
		var a := i * TAU / 9.0
		var out := Vector3(cos(a), 0.9, sin(a)).normalized()
		Kit.thorn(c, at, out, 1.6 + 0.8 * (i % 2), m)
	c.fx().burst(at, {"count": 44, "speed": 8.0, "color": Color(ROSE, 0.95), "add": false, "size": 0.2, "life": 1.3, "gravity": 4.0, "drag": 4.0})


## Behind them, or they never saw it coming.
func _behind(f: Fighter, v: Fighter) -> bool:
	var ahead := Basis(Vector3.UP, v.facing) * Vector3.FORWARD
	return ahead.dot((f.global_position - v.global_position).normalized()) < -0.25


func _stab(i: int) -> Move:
	var secs: float = [0.3, 0.3, 0.5][i]
	var clip: Clip = [
		Clip.make(0.3, [[0.0, {}], [0.06, {"chest": [-4, -34], "arm_r": [40, 70], "fore_r": 100, "head": [0, 20, -14]}], [0.12, {"chest": [6, 40], "arm_r": [88, -26], "fore_r": 0, "arm_l": [-20, 70], "head": [0, -30, 18]}], [0.24, {"chest": [6, 38], "arm_r": [86, -32], "fore_r": 10, "arm_l": [-20, 70], "head": [0, -28, 18]}], [0.3, {}, "in"]]),
		Clip.make(0.3, [[0.0, {}], [0.06, {"chest": [10, 36], "arm_r": [30, -40], "fore_r": 90, "head": [0, -24, 20]}], [0.12, {"chest": [-8, -30], "arm_r": [110, 70], "fore_r": 0, "arm_l": [50, 20], "head": [0, 24, -18]}], [0.24, {"chest": [-8, -28], "arm_r": [112, 76], "fore_r": 6, "arm_l": [50, 20], "head": [0, 22, -18]}], [0.3, {}, "in"]]),
		Clip.make(0.5, [[0.0, {}], [0.14, {"hips": [0, -90, 0], "chest": [0, -30], "arm_r": [20, 40], "fore_r": 120, "arm_l": [90, 40], "head": [0, 80, 0]}], [0.21, {"hips": [14, 10, 0], "chest": [12, 34], "arm_r": [94, -2], "fore_r": 0, "arm_l": [-50, 50], "head": [-14, -30, 0], "hips_at": [0, 0.1, 0.3]}], [0.38, {"hips": [14, 10, 0], "chest": [12, 32], "arm_r": [92, -2], "fore_r": 0, "arm_l": [-50, 50], "head": [-14, -28, 0], "hips_at": [0, 0.1, 0.28]}], [0.5, {}, "in"]])][i]
	return Move.new("Prop Knife", "Three quick cuts that bite nearly twice as deep from behind.").time(secs, secs * 0.8).with({"reach": 2.4, "lunge": 3.6, "icon": "KNIFE", "anim": clip}) \
		.at([0.09, 0.09, 0.18][i], func(c: Cast) -> void:
			var sly := c.f.has_buff("exit")
			c.f.unbuff("exit")
			var sharp := false
			if c.mine():
				for v in c.arena.enemies(c.f):
					var d := v.global_position - c.f.global_position
					if absf(d.y) > 2.0 or d.length() > 2.5 * c.f.size() + v.radius() or c.flat().angle_to(d * Vector3(1, 0, 1)) > 1.0 or c.arena.wall_between(c.f.center(), v.center()):
						continue
					sharp = sly or _behind(c.f, v)
					var k := 1.8 if sharp else 1.0
					c.hit(v, {"dmg": [3.5, 3.5, 7.0][i] * k, "knock": [2.5, 2.5, 12.5][i], "lift": 0.35, "word": "BEHIND YOU" if sharp and i != 1 else ""})
				c.arena.whack(c.f, c.f.global_position + c.flat() * 1.4 + Vector3.UP, 1.6, {"dmg": 4.0})
			c.fx().slash(c.f, LIMELIGHT if not sly else ROSE, 2.4, [70.0, -70.0, 24.0][i], [-70.0, 70.0, -24.0][i], [-8.0, 26.0, 0.0][i], 0.16)
			c.sound("whoosh", -3.0, 1.2))


func dress(_f: Fighter, body: Body) -> void:
	body.attach("knife", "DEF-hand.R", "blade", Vector3.ZERO, Vector3.ZERO, 1.5)
