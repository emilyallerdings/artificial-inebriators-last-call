extends FighterDef
## Forty years on the lanes, two hundred trophies, one bad hip. She thinks of people as pins.

const Kit := preload("res://src/roster/parts/roster2_kit.gd")
const ROSE := Color("ff6f9c")
const BALL := Color("6a1733")


func setup() -> void:
	name = "PEARL TENPIN"
	tagline = "Shoes are two dollars, dear."
	role = "Brawler"
	color = ROSE
	height = 1.74
	radius = 0.5
	speed = 8.4
	stance = {
		"hips": Vector3(0, -8, 5), "spine": Vector3(-2, 0, -6), "chest": Vector3(-2, 10, 0), "head": Vector3(-4, -4, 4), "hips_at": Vector3(0.05, -0.03, 0),
		"arm_r": Vector3(16, 24, 20), "fore_r": Vector3(122, 0, 0), "arm_l": Vector3(-24, 38, 50), "fore_l": Vector3(98, 0, 0),
		"leg_l": Vector3(16, 6, 26), "leg_r": Vector3(-4, 10, 18), "shin_l": Vector3(16, 0, 0), "shin_r": Vector3(2, 0, 0),
		"fist_r": Vector3(1, 0, 0), "fist_l": Vector3(0.6, 0, 0),
	}
	gait = {"stride": 1.6, "leg": 40.0, "knee": 66.0, "lift": 0.05, "lean": 2.0, "twist": 15.0, "sway": 11.0, "arm": 30.0, "elbow": 92.0, "spread": 22.0, "head": -3.0}
	attack = [
		_club("Spare Me", 5.0, 3.0, -1.0, 62.0, Clip.make(0.46, [
			[0.0, {}],
			[0.12, {"chest": [-14, -24], "spine": -10, "arm_r": [168, 24], "fore_r": 76, "hand_r": -20, "arm_l": [70, 30], "fore_l": 30, "head": [6, 16]}],
			[0.17, {"chest": [22, 26], "spine": 18, "arm_r": [66, 0], "fore_r": 6, "hand_r": 26, "arm_l": [-20, 50], "fore_l": 60, "head": [-16, -18]}, "in"],
			[0.3, {"chest": [20, 24], "spine": 18, "arm_r": [58, 0], "fore_r": 10, "hand_r": 26, "arm_l": [-20, 50], "fore_l": 60, "head": [-16, -18]}], [0.46, {}]])),
		_club("Backswing", 5.0, 3.0, 1.0, 0.0, Clip.make(0.46, [
			[0.0, {}],
			[0.12, {"chest": [8, 52], "spine": [4, 14], "arm_r": [84, -40], "fore_r": 60, "arm_l": [-20, 60], "fore_l": 40, "head": [-6, -40]}],
			[0.17, {"chest": [2, -44], "spine": [4, -14], "arm_r": [82, 70, 60], "fore_r": 4, "hand_r": 20, "arm_l": [50, 50], "fore_l": 60, "head": [-4, 40]}, "in"],
			[0.3, {"chest": [0, -52], "spine": [4, -16], "arm_r": [78, 86, 60], "fore_r": 8, "hand_r": 20, "arm_l": [50, 50], "fore_l": 60, "head": [-4, 44]}], [0.46, {}]])),
		Move.new("Follow Through", "Two swings of the pin, then a follow-through that sends them up.").time(0.72, 0.52).with({"reach": 2.6, "lunge": 3.2, "icon": "PIN", "walk": 0.05, "anim": Clip.make(0.72, [
			[0.0, {}],
			[0.2, {"hips": [10, -30], "hips_at": [0, -0.12, 0], "spine": [16, -20], "chest": [10, -34], "head": [-14, 60], "arm_r": [-30, 74], "fore_r": 40, "hand_r": -30, "arm_l": [30, -20, 60], "fore_l": 30, "leg_l": [30, 22], "leg_r": [20, 24], "shin_l": 40, "shin_r": 40}],
			[0.27, {"hips": [4, 24], "hips_at": [0, -0.05, 0.1], "spine": [6, 14], "chest": [-4, 34], "head": [-10, -40], "arm_r": [110, -20], "fore_r": 4, "hand_r": 10, "arm_l": [100, 10, 60], "fore_l": 40, "leg_l": [26, 16], "leg_r": [-10, 22], "shin_l": 20, "shin_r": 30}, "in"],
			[0.34, {"hips": [-6, 44], "hips_at": [0, 0.03, 0.1], "spine": [-10, 24], "chest": [-18, 44], "head": [6, -60], "arm_r": [168, -30], "fore_r": 50, "hand_r": 20, "arm_l": [150, 0, 60], "fore_l": 60, "leg_l": [8, 12], "leg_r": [-26, 22], "shin_l": 6, "shin_r": 44, "foot_r": 40}],
			[0.54, {"hips": [-6, 48], "hips_at": [0, 0.03, 0.1], "spine": [-10, 26], "chest": [-18, 48], "head": [6, -70], "arm_r": [172, -34], "fore_r": 60, "hand_r": 20, "arm_l": [154, 0, 60], "fore_l": 66, "leg_l": [8, 12], "leg_r": [-26, 22], "shin_l": 6, "shin_r": 44, "foot_r": 40}],
			[0.72, {}]])}) \
			.at(0.245, func(c: Cast) -> void:
				c.melee({"dmg": 9.0, "knock": 15.0, "reach": 2.9, "arc": 110.0, "lift": 0.85, "word": "SPLIT!"})
				c.fx().slash(c.f, ROSE, 3.0, 30.0, -80.0, 74.0, 0.26)
				c.fx().dust(c.f.global_position + c.flat() * 1.2, 10, Vector3.UP + c.flat())
				c.sound("whoosh", 1.0, 0.7)),
	]
	special = Move.new("Down the Lane", "Rolls a heavy ball that goes through everybody; each pin it knocks over makes it hit harder.").time(0.8, 0.62).with(
		{"cooldown": 6.5, "reach": 13.0, "walk": 0.35, "icon": "BOWL", "anim": Clip.make(0.8, [
			[0.0, {}],
			[0.14, {"spine": 6, "chest": [4, -20], "arm_l": [84, 10, 60], "fore_l": 60, "arm_r": [80, 6, 60], "fore_r": 70, "leg_l": [20, 8], "leg_r": [10, 8]}],
			[0.28, {"hips_at": [0, -0.2, 0], "hips": 14, "spine": 20, "chest": [12, -34], "head": -34, "arm_r": [-84, 14], "fore_r": 4, "arm_l": [40, 80], "fore_l": 20, "leg_l": [60, 8], "shin_l": 60, "leg_r": [-24, 10], "shin_r": 40}],
			[0.38, {"hips_at": [0, -0.42, 0.2], "hips": 26, "spine": 26, "chest": [14, 30], "head": -46, "arm_r": [70, -4], "fore_r": 6, "arm_l": [-10, 90], "fore_l": 14, "leg_l": [92, 8], "shin_l": 86, "leg_r": [-44, -14], "shin_r": 40, "foot_r": 40, "fist_r": 0}, "in"],
			[0.62, {"hips_at": [0, -0.42, 0.2], "hips": 24, "spine": 20, "chest": [6, 34], "head": -40, "arm_r": [130, 0], "fore_r": 20, "arm_l": [-10, 96], "fore_l": 14, "leg_l": [92, 8], "shin_l": 86, "leg_r": [-44, -14], "shin_r": 40, "foot_r": 40, "fist_r": 0}],
			[0.8, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			_hands(c.f, true)) \
		.at(0.35, func(c: Cast) -> void:
			(c.f.get_meta("ball") as Node3D).visible = false
			_bowl(c)) \
		.after(func(c: Cast) -> void: _hands(c.f, false))
	trick = Move.new("Waxed Floor", "Slides a long way on one shoe, club out in front; steer her into people.").time(1.15, 0.45).with(
		{"cooldown": 7.5, "reach": 9.0, "walk": 0.4, "icon": "SLIDE", "anim": Clip.make(1.15, [
			[0.0, {}],
			[0.12, {"hips_at": [0, -0.12, 0], "spine": 10, "chest": [-6, -34], "head": [-6, 24], "arm_r": [-40, 40], "fore_r": 50, "arm_l": [70, 30], "fore_l": 40, "leg_l": [50, 8], "leg_r": [-10, 8], "shin_l": 70, "shin_r": 30}],
			[0.2, {"hips_at": [0, -0.4, 0.1], "hips": 20, "spine": 18, "chest": [6, 26], "head": [-34, -20], "arm_r": [88, 6], "fore_r": 0, "hand_r": 40, "arm_l": [-30, 80], "fore_l": 20, "leg_l": [88, 6], "shin_l": 84, "leg_r": [-46, -14], "shin_r": 30, "foot_r": 40}, "in"],
			[0.92, {"hips_at": [0, -0.4, 0.1], "hips": 20, "spine": 18, "chest": [6, 26], "head": [-34, -20], "arm_r": [88, 6], "fore_r": 0, "hand_r": 40, "arm_l": [-30, 80], "fore_l": 20, "leg_l": [88, 6], "shin_l": 84, "leg_r": [-46, -14], "shin_r": 30, "foot_r": 40}],
			[1.15, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			c.sound("dash")) \
		.at(0.14, func(c: Cast) -> void:
			c.sound("whoosh", -4.0, 1.4)) \
		.during(0.14, 0.95, func(c: Cast, _dt: float) -> void:
			c.dash(c.flat() * lerpf(18.0, 12.0, (c.t - 0.14) / 0.81), 0.05, false)
			c.melee({"dmg": 8.0, "knock": 14.0, "reach": 1.9, "arc": 160.0, "lift": 0.7, "height": 1.6, "word": "GUTTER"})
			if c.t > 0.3 and int(c.t * 60.0) % 4 == 0:
				var at := c.f.global_position + Vector3.UP * 0.04
				var streak := Kit.part(ArenaMap.bevel_box(Vector3(0.7, 0.01, 1.3), 0.004), Kit.light_mat(Color("ffdca8"), 0.35, 0.3), Vector3.ZERO, Vector3.ZERO, false)
				streak.rotation.y = c.f.facing
				c.thing({"at": at, "look": Kit.group([streak]), "life": 0.9, "tick": func(t: Thing, _d: float) -> void:
					(streak.material_override as StandardMaterial3D).albedo_color.a = 0.3 * t.life / 0.9})
				c.fx().sparks(at, -c.flat() + Vector3.UP * 0.4, ROSE, 3, 6.0))
	ult = Move.new("Perfect Game", "A gigantic bowling ball falls from the sky where she points. Mind the shadow.").time(1.2, 1.0).with(
		{"reach": 12.0, "walk": 0.15, "tough": true, "icon": "300", "anim": Clip.make(1.2, [
			[0.0, {}],
			[0.2, {"spine": -14, "chest": [-14, -10], "head": -26, "arm_r": [176, 12], "fore_r": 6, "arm_l": [170, 24], "fore_l": 20, "leg_l": [16, 16], "leg_r": [0, 18]}],
			[0.62, {"spine": -16, "chest": [-16, -10], "head": -30, "arm_r": [178, 16], "fore_r": 10, "arm_l": [172, 28], "fore_l": 24, "leg_l": [16, 16], "leg_r": [0, 18]}],
			[0.76, {"hips_at": [0, -0.16, 0.1], "spine": 16, "chest": [16, 24], "head": -16, "arm_r": [76, 0], "fore_r": 0, "arm_l": [-20, 50], "fore_l": 90, "leg_l": [46, 12], "shin_l": 50, "leg_r": [-22, 16], "shin_r": 20}, "in"],
			[1.02, {"hips_at": [0, -0.16, 0.1], "spine": 16, "chest": [16, 24], "head": -16, "arm_r": [74, 0], "fore_r": 0, "arm_l": [-20, 50], "fore_l": 90, "leg_l": [46, 12], "shin_l": 50, "leg_r": [-22, 16], "shin_r": 20}],
			[1.2, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			Kit.jam(c, "music/ult_test_gunner", 2.2)
			_giant_ball(c))


func dress(f: Fighter, body: Body) -> void:
	var club := body.attach("pin_club")
	if club.get_child_count() == 0 and club.get_parent() == null:
		# Until the real club is in: a bowling pin on a grip.
		var white := ArenaMap.paint(Color("f1ead9"), 0.45)
		var red := ArenaMap.paint(Color("c22a3c"), 0.45)
		var pin := Kit.group([Kit.part(Kit.tube(0.028, 0.034, 0.34, 14), red, Vector3(0, 0, 0.04), Vector3(90, 0, 0)), Kit.part(Kit.ball(0.062), white, Vector3(0, 0, 0.24)), Kit.part(Kit.tube(0.05, 0.042, 0.1, 16), white, Vector3(0, 0, 0.31), Vector3(90, 0, 0)),
			Kit.part(Kit.tube(0.052, 0.052, 0.025, 16), red, Vector3(0, 0, 0.32), Vector3(90, 0, 0)), Kit.part(Kit.tube(0.045, 0.098, 0.2, 18), white, Vector3(0, 0, 0.45), Vector3(90, 0, 0)), Kit.part(Kit.ball(0.1), white, Vector3(0, 0, 0.57))])
		club = body.attach(pin)
	f.set_meta("club", club)
	var ball_in_hand := _ball(0.2)
	ball_in_hand.position = Vector3(0, -0.16, 0.08)
	body.socket("DEF-hand.R").add_child(ball_in_hand)
	ball_in_hand.visible = false
	f.set_meta("ball", ball_in_hand)


## Ball in the hand, club put away (and back).
static func _hands(f: Fighter, ball: bool) -> void:
	(f.get_meta("ball") as Node3D).visible = ball
	(f.get_meta("club") as Node3D).visible = not ball


func _club(label: String, dmg: float, knock: float, way: float, tilt: float, clip: Clip) -> Move:
	return Move.new(label, "Two swings of the pin, then a follow-through that sends them up.").time(0.46, 0.33).with(
		{"reach": 2.6, "lunge": 3.2, "icon": "PIN", "anim": clip}) \
		.at(0.145, func(c: Cast) -> void:
			c.melee({"dmg": dmg, "knock": knock, "reach": 2.8, "arc": 110.0, "sound": "punch"})
			if tilt > 20.0:
				c.fx().slash(c.f, ROSE, 2.8, 14.0, -14.0, 90.0, 0.2)
				c.fx().slash(c.f, ROSE, 2.8, 50.0, -50.0, tilt)
			else:
				c.fx().slash(c.f, ROSE, 2.8, -75.0 * way, 75.0 * way, tilt)
			c.sound("whoosh", -3.0, 0.9))


static func _bowl(c: Cast) -> void:
	var dir := c.flat()
	if is_instance_valid(c.target) and c.target.alive():
		dir = ((c.target.global_position - c.f.global_position) * Vector3(1, 0, 1)).normalized()
	var at := c.f.global_position + dir * 0.9 + Vector3.UP * 0.45
	if c.arena.wall_between(c.f.center(), at):
		at = c.f.center()
	var rock := _ball(0.44)
	c.sound("land")
	c.sound("whoosh", 0.0, 0.6)
	c.thing({"look": rock, "at": at, "life": 1.9, "tick": func(t: Thing, dt: float) -> void:
		var v: Vector3 = t.mem.get_or_add("v", dir * 19.0)
		var fall: float = t.mem.get("fall", 0.0) - 26.0 * dt
		var next := t.global_position + v * dt
		var wall := c.arena.ray(t.global_position, next + v.normalized() * 0.4)
		if not wall.is_empty() and absf(wall.normal.y) < 0.6:
			if t.mem.get("bounced", false):
				t.finish()
				return
			t.mem.bounced = true
			v = v.bounce(Vector3(wall.normal.x, 0, wall.normal.z).normalized()) * 0.85
			t.mem.v = v
			next = t.global_position
			c.arena.fx.splat(wall.position, wall.normal, 14.0)
		var under := c.arena.ray(next + Vector3.UP * 0.5, next + Vector3.DOWN * (0.5 + maxf(-fall * dt, 0.0)))
		if not under.is_empty():
			next.y = under.position.y + 0.44
			fall = 0.0
			if int(t.age * 60.0) % 6 == 0:
				c.arena.fx.dust(under.position, 1, -v.normalized())
		else:
			next.y += fall * dt
		t.mem.fall = fall
		t.global_position = next
		t.look.global_rotate(Vector3.UP.cross(v).normalized(), v.length() * dt / 0.44)
		if c.mine():
			for o in c.arena.enemies(c.f):
				var gap := o.global_position + Vector3.UP * minf(0.6, o.def.height * 0.4) - next
				if gap.length() < 0.75 + o.radius():
					var pins: int = t.mem.get("pins", 0)
					if c.hit(o, {"dmg": 12.0 + 3.0 * pins, "knock": 15.0 + 2.0 * pins, "lift": 0.6, "dir": v, "key": "ball", "melee": false, "word": ["PIN!", "SPARE!", "STRIKE!"][mini(pins, 2)]}):
						t.mem.pins = pins + 1
			c.arena.whack(c.f, next, 0.5, {"dmg": 10.0, "dir": v}),
		"end": func(t: Thing) -> void:
			c.arena.fx.debris(t.global_position)
			Sfx.at("smash", t.global_position)})


static func _ball(r: float) -> Node3D:
	if ResourceLoader.exists("res://assets/weapons/bowling_ball.glb"):
		var b: Node3D = (Keep.file("res://assets/weapons/bowling_ball.glb") as PackedScene).instantiate()
		var box := AABB()
		for m: MeshInstance3D in Body._meshes(b):
			box = box.merge(m.get_aabb()) if box.has_volume() else m.get_aabb()
		var k := r * 2.0 / maxf(box.get_longest_axis_size(), 0.02)
		b.scale = Vector3.ONE * k
		b.position = -box.get_center() * k
		return Kit.group([b])
	var g := Kit.group([Kit.part(Kit.ball(r), ArenaMap.paint(BALL, 0.25))])
	for hole: Vector3 in [Vector3(-0.3, 0.9, -0.45), Vector3(0.3, 0.9, -0.45), Vector3(0.0, 0.7, -0.9)]:
		g.add_child(Kit.part(Kit.ball(r * 0.12), ArenaMap.paint(Color("0c0608"), 1.0), hole.normalized() * r * 0.93))
	return g


static func _giant_ball(c: Cast) -> void:
	var to := c.arena.aim_point(c.f) - c.f.global_position
	if is_instance_valid(c.target) and c.target.alive():
		to = c.target.global_position - c.f.global_position
	to.y = 0.0
	to = to.limit_length(15.0)
	if to.length() < 3.0:
		to = c.flat() * 5.0
	var spot := Kit.floor_at(c.arena, c.f.global_position + to + Vector3.UP * 1.5, 14.0)
	c.data.spot = spot
	var holder := Node3D.new()
	var huge := _ball(2.9)
	huge.position.y = 2.9
	holder.add_child(huge)
	holder.rotation.y = c.f.intent.yaw + PI
	var shade := Kit.part(Kit.tube(1.0, 1.0, 0.03, 48), Kit.light_mat(ROSE, 0.22, 0.2), Vector3.ZERO, Vector3.ZERO, false)
	var rim := Kit.part(Kit.hoop(0.93, 1.0), Kit.light_mat(ROSE, 0.9, 0.6), Vector3.ZERO, Vector3.ZERO, false)
	c.thing({"at": spot + Vector3.UP * 0.07, "look": Kit.group([shade, rim]), "life": 1.42, "tick": func(t: Thing, _d: float) -> void:
		var r := 4.8 * minf(t.age / 0.9, 1.0)
		t.look.scale = Vector3(r, 1, r)})
	c.sound("whoosh", 3.0, 0.45)
	c.thing({"at": spot + Vector3.UP * 40.0, "look": holder, "life": 2.3, "tick": func(t: Thing, dt: float) -> void:
		if t.age < 0.75:
			t.visible = false
			return
		t.visible = true
		var x := (t.age - 0.75) / 0.65
		if x < 1.0:
			t.global_position = spot + Vector3.UP * 34.0 * (1.0 - x * x)
			t.reset_physics_interpolation() if x < 0.06 else null
			return
		if not t.mem.has("down"):
			t.mem.down = true
			c.blast({"at": spot + Vector3.UP * 0.8, "radius": 4.6, "dmg": 38.0, "knock": 25.0, "lift": 0.55, "key": "ball", "through": true, "word": "STRIKE!", "melee": false})
			c.blast({"at": spot + Vector3.UP * 0.8, "radius": 8.0, "dmg": 12.0, "knock": 15.0, "lift": 0.6, "key": "ball", "melee": false})
			c.arena.fx.explosion(spot + Vector3.UP * 0.5, 5.0, ROSE)
			c.arena.fx.ring(spot + Vector3.UP * 0.15, 11.0, Color("ffe0a8"), 0.7)
			c.arena.fx.dust(spot, 20)
			Sfx.at("slam", spot, 5.0, 0.6)
		var y := t.age - 1.4
		var bob := exp(-y * 5.0) * sin(y * 24.0)
		t.global_position = spot + Vector3.UP * (-0.35 + absf(bob) * 0.5)
		t.look.scale = Vector3(1.0 + bob * 0.16, 1.0 - bob * 0.2, 1.0 + bob * 0.16) * clampf((t.life) * 5.0, 0.01, 1.0)
		t.look.rotation.z = bob * 0.12})
