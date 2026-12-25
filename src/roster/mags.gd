extends FighterDef
## Mags: two scrapyard magnets on chains. Drags people about until they are where she wants them.
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const PULL := Color("ff6a3a")
const PUSH := Color("5aa8ff")

var repel: Move


func setup() -> void:
	name = "Mags"
	tagline = "Finders keepers."
	role = "Brawler"
	color = PULL
	height = 1.84
	radius = 0.45
	speed = 8.0
	stance = {
		"hips": Vector3(0, 0, 0), "spine": Vector3(12, 0, 0), "chest": Vector3(6, 0, 0), "head": Vector3(-14, 0, 0), "arm_l": Vector3(10, 40, 0), "arm_r": Vector3(10, 40, 0), "fore_l": Vector3(24, 0, 0), "fore_r": Vector3(24, 0, 0),
		"leg_l": Vector3(22, 20, 14), "leg_r": Vector3(10, 22, 14), "shin_l": Vector3(38, 0, 0), "shin_r": Vector3(34, 0, 0), "hips_at": Vector3(0, -0.1, 0),
	}
	gait = {"stride": 2.3, "leg": 42.0, "knee": 66.0, "lift": 0.05, "lean": 13.0, "twist": 14.0, "sway": 6.0, "arm": 38.0, "elbow": 36.0, "spread": 30.0}
	attack = [_swing(0), _swing(1), _swing(2)]
	special = Move.new("Scrap Heap", "Drags the nearest junk into a ball overhead and heaves it.").time(0.95, 0.78).with(
		{"cooldown": 6.5, "reach": 13.0, "walk": 0.4, "tough": true, "icon": "SCRAP", "anim": Clip.make(0.95, [[0.0, {}], [0.16, {"spine": -10, "chest": -14, "arm_l": [170, 30], "arm_r": [170, 30], "fore_l": 10, "fore_r": 10, "head": -20}], [0.46, {"spine": -18, "chest": -20, "arm_l": [176, 20], "arm_r": [176, 20], "fore_l": 30, "fore_r": 30, "head": -24, "hips_at": [0, -0.16, 0], "leg_l": [30, 18], "shin_l": 52, "leg_r": [14, 20], "shin_r": 46}, "line"],
			[0.56, {"spine": 26, "chest": 24, "arm_l": [84, 10], "arm_r": [84, 10], "fore_l": 0, "fore_r": 0, "head": -34, "hips_at": [0, -0.08, 0.14], "leg_l": [44, 14], "shin_l": 40, "leg_r": [-26, 14], "shin_r": 20}, "in"], [0.78, {"spine": 24, "chest": 22, "arm_l": [78, 12], "arm_r": [78, 12], "fore_l": 0, "fore_r": 0, "head": -32, "hips_at": [0, -0.08, 0.12], "leg_l": [44, 14], "shin_l": 40, "leg_r": [-26, 14], "shin_r": 20}], [0.95, {}, "in"]])}) \
		.at(0.1, func(c: Cast) -> void:
			var b := Kit.model("scrap_ball")
			c.f.add_child(b)
			b.position.y = c.f.def.height + 0.85
			b.scale = Vector3.ONE * 0.05
			b.create_tween().tween_property(b, "scale", Vector3.ONE * 1.35, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			c.data.ball = b
			c.sound("zap")) \
		.every(0.12, 0.06, 6, func(c: Cast, i: int) -> void:
			var a := i * 2.1 + c.rng.randf()
			var at := c.f.top() + Vector3(cos(a), 0.2, sin(a)) * 2.4
			c.fx().beam(at, c.f.top() + Vector3.UP * 0.6, PULL, 0.03, 0.12)
			c.fx().sparks(c.f.top() + Vector3.UP * 0.6, Vector3.UP, PULL, 5, 6.0)) \
		.at(0.54, func(c: Cast) -> void:
			_drop_ball(c)
			c.shoot({"look": "scrap_ball", "scale": 1.35, "color": PULL, "speed": 25.0, "up": 1.5, "gravity": 15.0, "radius": 0.8, "life": 2.5, "spin": 420.0, "from": c.f.top() + c.flat() * 0.7 + Vector3.UP * 0.3, "dmg": 6.0, "knock": 4.0,
				"blast": {"radius": 2.8, "dmg": 11.0, "knock": 17.0, "lift": 0.5, "sound": "smash"}, "on_end": func(k: Cast, at: Vector3) -> void: k.fx().debris(at, "crate")})
			c.sound("whoosh")) \
		.after(func(c: Cast) -> void: _drop_ball(c))
	trick = Move.new("Attract", "Yanks everyone near her in; press again within two seconds to blow them all back out.").time(0.5, 0.3).with(
		{"cooldown": 0.45, "reach": 7.5, "reach_min": 2.0, "tough": true, "icon": "PULL", "anim": Clip.make(0.5, [[0.0, {}], [0.12, {"chest": -10, "arm_l": [86, 40], "arm_r": [86, 40], "fore_l": 0, "fore_r": 0}], [0.24, {"chest": 18, "spine": 18, "arm_l": [20, 30], "arm_r": [20, 30], "fore_l": 120, "fore_r": 120, "hips_at": [0, -0.22, 0], "leg_l": [44, 20], "shin_l": 70, "leg_r": [30, 20], "shin_r": 64}], [0.4, {"chest": 16, "spine": 18, "arm_l": [20, 30], "arm_r": [20, 30], "fore_l": 120, "fore_r": 120, "hips_at": [0, -0.2, 0], "leg_l": [44, 20], "shin_l": 70, "leg_r": [30, 20], "shin_r": 64}], [0.5, {}]], {"aims": false})}) \
		.at(0.18, func(c: Cast) -> void:
			c.f.mem.charged = 2.0
			if c.mine():
				for v in c.arena.enemies(c.f):
					var d := c.f.global_position - v.global_position
					if d.length() < 8.0 + v.radius() and not c.arena.wall_between(c.f.center(), v.center()):
						c.hit(v, {"dmg": 3.0, "knock": clampf(d.length() * 1.6, 2.0, 9.8), "lift": 0.2, "stun": 0.55, "dir": d, "key": "pull"})
			for i in 3:
				var r := c.fx()
				r.ring(c.f.global_position + Vector3.UP * (0.4 + i * 0.6), 7.5 - i * 2.0, PULL, 0.3)
			c.fx().light(c.f.center(), PULL, 7.0, 9.0, 0.3)
			c.sound("zap"))
	repel = Move.new("Repel", "Yanks everyone near her in; press again within two seconds to blow them all back out.").time(0.5, 0.36).with(
		{"cooldown": 8.0, "reach": 3.4, "tough": true, "icon": "PUSH", "anim": Clip.make(0.5, [[0.0, {}], [0.08, {"spine": 26, "chest": 18, "arm_l": [70, -10], "arm_r": [70, -10], "fore_l": 120, "fore_r": 120}], [0.14, {"spine": -14, "chest": -22, "arm_l": [60, 100], "arm_r": [60, 100], "fore_l": 0, "fore_r": 0, "head": -10, "hips_at": [0, 0.04, 0], "leg_l": [14, 30], "leg_r": [14, 30], "shin_l": 20, "shin_r": 20}], [0.36, {"spine": -12, "chest": -20, "arm_l": [60, 100], "arm_r": [60, 100], "fore_l": 0, "fore_r": 0, "head": -10, "leg_l": [14, 30], "leg_r": [14, 30], "shin_l": 20, "shin_r": 20}], [0.5, {}, "in"]], {"aims": false})}) \
		.at(0.12, func(c: Cast) -> void:
			c.f.mem.charged = 0.0
			c.blast({"radius": 3.8, "dmg": 7.0, "knock": 15.0, "lift": 0.4})
			c.fx().ring(c.f.center(), 5.0, PUSH, 0.35)
			c.fx().burst(c.f.center(), {"count": 40, "speed": 16.0, "color": PUSH * 2.5, "size": 0.06, "stretch": 6.0, "life": 0.35, "gravity": 0.0})
			c.fx().light(c.f.center(), PUSH, 9.0, 9.0, 0.3)
			c.sound("launcher", 2.0))
	ult = Move.new("Scrap Colossus", "Pulls the whole yard onto herself: six seconds of being enormous and made of metal.").time(1.0, 0.85).with(
		{"reach": 5.0, "icon": "COLOSSUS", "walk": 0.0, "tough": true, "anim": Clip.make(1.0, [[0.0, {}], [0.3, {"spine": 40, "chest": 26, "arm_l": [60, 10], "arm_r": [60, 10], "fore_l": 110, "fore_r": 110, "hips_at": [0, -0.36, 0], "leg_l": [66, 18], "shin_l": 100, "leg_r": [50, 20], "shin_r": 98, "head": 10}, "line"], [0.5, {"spine": -20, "chest": -26, "arm_l": [20, 120], "arm_r": [20, 120], "fore_l": 60, "fore_r": 60, "head": -30, "hips_at": [0, 0, 0], "leg_l": [10, 28], "leg_r": [10, 28], "shin_l": 16, "shin_r": 16}, "over"], [0.8, {"spine": -20, "chest": -26, "arm_l": [20, 124], "arm_r": [20, 124], "fore_l": 70, "fore_r": 70, "head": -30, "leg_l": [10, 28], "leg_r": [10, 28], "shin_l": 16, "shin_r": 16}, "line"], [1.0, {}]], {"aims": false})}) \
		.every(0.05, 0.06, 7, func(c: Cast, i: int) -> void:
			var a := i * 0.9
			var from := c.f.center() + Vector3(cos(a) * 5.0, 1.0, sin(a) * 5.0)
			c.fx().beam(from, c.f.center(), PULL, 0.05, 0.16)
			c.fx().sparks(c.f.center(), Vector3.UP, PULL, 8, 9.0)) \
		.at(0.46, func(c: Cast) -> void:
			c.f.buff("colossus", 6.0, {"size": 1.75, "damage": 1.35, "taken": 0.75, "knock": 1.25, "speed": 0.95, "tough": true, "color": PULL})
			c.blast({"radius": 4.4, "dmg": 12.0, "knock": 18.0, "lift": 0.6, "word": "CLANK!"})
			c.fx().explosion(c.f.center(), 3.2, PULL)
			c.fx().debris(c.f.center(), "crate")
			c.sound("slam", 3.0))


func pick(f: Fighter, slot: int, step: int) -> Move:
	if slot == 2 and float(f.mem.get("charged", 0.0)) > 0.0:
		return repel
	return super.pick(f, slot, step)


func _drop_ball(c: Cast) -> void:
	if is_instance_valid(c.data.get("ball")):
		c.data.ball.queue_free()


func _swing(i: int) -> Move:
	var secs: float = [0.42, 0.42, 0.66][i]
	var clip: Clip = [
		Clip.make(0.42, [[0.0, {}], [0.12, {"chest": [0, -50], "spine": [8, -14], "arm_r": [30, 100], "fore_r": 20, "head": [-10, 44]}], [0.19, {"chest": [12, 46], "spine": [12, 14], "arm_r": [84, -20], "fore_r": 0, "arm_l": [-20, 50], "head": [-12, -40]}], [0.33, {"chest": [10, 42], "spine": [12, 12], "arm_r": [80, -34], "fore_r": 14, "arm_l": [-20, 50], "head": [-12, -36]}], [0.42, {}, "in"]]),
		Clip.make(0.42, [[0.0, {}], [0.12, {"chest": [-4, 48], "spine": [4, 14], "arm_l": [-30, 70], "fore_l": 30, "head": [-10, -40]}], [0.19, {"chest": [14, -44], "spine": [14, -14], "arm_l": [100, -10], "fore_l": 0, "arm_r": [-20, 50], "head": [-12, 38]}], [0.33, {"chest": [12, -40], "spine": [14, -12], "arm_l": [110, -22], "fore_l": 10, "arm_r": [-20, 50], "head": [-12, 34]}], [0.42, {}, "in"]]),
		Clip.make(0.66, [[0.0, {}], [0.2, {"spine": -12, "chest": -20, "arm_l": [184, 40], "arm_r": [184, 40], "fore_l": 30, "fore_r": 30, "head": 0, "hips_at": [0, 0.06, 0], "leg_l": [50, 14], "shin_l": 60}], [0.28, {"spine": 28, "chest": 26, "arm_l": [70, 8], "arm_r": [70, 8], "fore_l": 0, "fore_r": 0, "head": -36, "hips_at": [0, -0.22, 0.1], "leg_l": [54, 16], "shin_l": 60, "leg_r": [-16, 18], "shin_r": 48}, "in"], [0.5, {"spine": 27, "chest": 24, "arm_l": [66, 10], "arm_r": [66, 10], "fore_l": 0, "fore_r": 0, "head": -34, "hips_at": [0, -0.2, 0.1], "leg_l": [54, 16], "shin_l": 60, "leg_r": [-16, 18], "shin_r": 48}], [0.66, {}, "in"]])][i]
	return Move.new("Chain Magnets", "Long, slow swings on chains: left, right, and both at once from above.").time(secs, secs * 0.82).with({"reach": 3.5, "lunge": 2.4, "icon": "CHAIN", "anim": clip}) \
		.at(0.1, func(c: Cast) -> void: _throw(c, i)) \
		.at([0.18, 0.18, 0.27][i], func(c: Cast) -> void:
			c.melee({"dmg": [5.0, 5.0, 9.0][i], "knock": [2.5, 2.5, 14.5][i], "reach": 3.7, "arc": [120.0, 120.0, 80.0][i], "lift": 0.4, "stun": 0.3, "sound": "metal_hit"})
			if i < 2:
				c.fx().slash(c.f, PULL, 3.6, 75.0 - 150.0 * i, -75.0 + 150.0 * i, 8.0 - 20.0 * i, 0.22)
			else:
				var at := Kit.floor_at(c.arena, c.f.global_position + c.flat() * 2.6)
				c.fx().ring(at + Vector3.UP * 0.1, 2.2, PULL, 0.3)
				c.fx().sparks(at + Vector3.UP * 0.2, Vector3.UP, PULL, 22, 10.0)
				c.fx().dust(at, 12)
			c.sound("whoosh", -1.0, 1.05 - i * 0.12))


## Lets the magnet out along its chain and reels it back in.
func _throw(c: Cast, i: int) -> void:
	for k: String in ([["r"], ["l"], ["r", "l"]][i]):
		var m: Node3D = c.f.get_meta("magnet_" + k)
		var t := m.create_tween()
		t.tween_property(m, "position:z", 1.7, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_interval(0.12)
		t.tween_property(m, "position:z", 0.12, 0.16).set_ease(Tween.EASE_IN)


func tick(f: Fighter, dt: float) -> void:
	f.mem.charged = maxf(float(f.mem.get("charged", 0.0)) - dt, 0.0)
	for k: String in ["r", "l"]:
		var m: Node3D = f.get_meta("magnet_" + k)
		var chain: Node3D = f.get_meta("chain_" + k)
		chain.scale.z = maxf(m.position.z, 0.02)
	if f.mem.charged > 0.0 and int(f.mem.charged * 12.0) % 3 == 0:
		f.arena.fx.sparks(f.center(), Vector3.UP, PUSH, 1, 4.0)
	if f.has_buff("colossus"):
		f.mem.stomp = float(f.mem.get("stomp", 0.0)) + f.velocity.length() * dt
		if f.mem.stomp > 3.2 and f.grounded():
			f.mem.stomp = 0.0
			f.arena.fx.ring(f.global_position + Vector3.UP * 0.1, 2.0, PULL, 0.3)
			f.arena.fx.dust(f.global_position, 12)
			Sfx.at("slam", f.global_position)
	for j in 6:
		var s: Node3D = f.get_meta("shell").get_child(j)
		s.visible = f.has_buff("colossus")


func dress(f: Fighter, body: Body) -> void:
	for k: String in ["r", "l"]:
		var hand := "DEF-hand." + k.to_upper()
		f.set_meta("magnet_" + k, body.attach("magnet", hand, "gun", Vector3(0, 0, 0.12), Vector3(0, 0, 90), 0.85))
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("55585e")
		m.metallic = 0.8
		m.roughness = 0.4
		var chain := Node3D.new()
		var links := Kit.bar(Vector3(0.045, 0.045, 1.0), m)
		chain.add_child(links)
		links.position.z = 0.5
		body.socket(hand, "gun").add_child(chain)
		f.set_meta("chain_" + k, chain)
	# Junk that clings to her as the colossus.
	var shell := Node3D.new()
	body.add_child(shell)
	f.set_meta("shell", shell)
	for spot: Array in [["DEF-shoulder.L", Vector3(0.12, 0.08, 0), 0.62], ["DEF-shoulder.R", Vector3(-0.12, 0.08, 0), 0.62], ["DEF-spine.003", Vector3(0, 0.05, -0.12), 0.72], ["DEF-forearm.L", Vector3(0.12, 0, 0), 0.42], ["DEF-forearm.R", Vector3(-0.12, 0, 0), 0.42], ["DEF-hips", Vector3(0, 0.02, -0.08), 0.5]]:
		var tag := Node3D.new()
		shell.add_child(tag)
		var piece := body.attach("scrap_ball", spot[0], "blade", spot[1], Vector3(40, 70, 20), spot[2])
		piece.visible = false
		tag.visibility_changed.connect(func() -> void:
			if is_instance_valid(piece):
				piece.visible = tag.visible)
