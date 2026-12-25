extends FighterDef
## Lucky Lou: a slot machine on legs. Moves in jerks, pays out in pain.
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const GOLD := Color("ffcf4a")
const CHERRY := Color("ff4238")
const BELL := Color("ffe9a0")


func setup() -> void:
	name = "Lucky Lou"
	tagline = "The house always punches."
	role = "Heavy"
	weight = Weight.HEAVY
	color = GOLD
	height = 2.0
	radius = 0.56
	speed = 6.7
	stance = {
		"spine": Vector3(0, 0, 0), "chest": Vector3(0, 0, 0), "head": Vector3(0, 0, 0), "arm_l": Vector3(4, 24, 0), "arm_r": Vector3(4, 24, 0), "fore_l": Vector3(90, 0, 0), "fore_r": Vector3(90, 0, 0),
		"leg_l": Vector3(0, 6, 6), "leg_r": Vector3(0, 6, 6), "shin_l": Vector3.ZERO, "shin_r": Vector3.ZERO, "foot_l": Vector3.ZERO, "foot_r": Vector3.ZERO, "hips_at": Vector3.ZERO, "fist_l": Vector3(1, 0, 0), "fist_r": Vector3(1, 0, 0),
	}
	gait = {"kind": "stiff", "stride": 1.9, "leg": 30.0, "knee": 40.0, "lift": 0.02, "lean": 0.0, "twist": 14.0, "sway": 6.0, "arm": 30.0, "elbow": 90.0, "spread": 22.0}
	attack = [_punch(0), _punch(1), _punch(2)]
	special = Move.new("Pull the Lever", "Three reels: coins sprays, bell stuns, cherry bombs, and now and then the jackpot does it all.").time(1.0, 0.9).with(
		{"cooldown": 6.5, "reach": 7.0, "walk": 0.25, "tough": true, "icon": "777", "anim": Clip.make(1.0, [
			[0.0, {}], [0.12, {"arm_r": [150, 30], "fore_r": 70, "chest": [0, -14]}, "line"], [0.2, {"arm_r": [150, 30], "fore_r": 70, "chest": [0, -14]}], [0.28, {"arm_r": [20, 40], "fore_r": 50, "chest": [10, -26], "hips_at": [0, -0.1, 0]}, "in"],
			[0.5, {"arm_r": [20, 40], "fore_r": 50, "chest": [4, -14]}, "hold"], [0.58, {"chest": -24, "spine": -10, "arm_l": [10, 100], "arm_r": [10, 100], "fore_l": 90, "fore_r": 90, "head": 10, "hips_at": [0, 0.0, 0.16]}, "over"],
			[0.86, {"chest": -22, "spine": -10, "arm_l": [10, 100], "arm_r": [10, 100], "fore_l": 90, "fore_r": 90, "head": 10, "hips_at": [0, 0, 0.12]}, "line"], [1.0, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			var roll := c.rng.randi() % 10
			c.data.face = 3 if roll == 9 else roll / 3
			c.sound("grab")) \
		.every(0.28, 0.08, 3, func(c: Cast, i: int) -> void:
			c.fx().sparks(c.f.muzzle(0.5, (i - 1) * 0.22), c.aim(), [GOLD, BELL, CHERRY, GOLD][c.data.face], 4, 3.0)
			c.sound("ui_move", -4.0, 1.0 + i * 0.12)) \
		.at(0.56, func(c: Cast) -> void:
			var face: int = c.data.face
			c.fx().word(["COINS", "BELL", "CHERRY", "JACKPOT!"][face], c.f.top() + Vector3.UP * 0.2, [GOLD, BELL, CHERRY, GOLD][face], 1.0 if face < 3 else 1.6)
			c.fx().light(c.f.muzzle(0.8, 0.0), GOLD, 8.0, 9.0, 0.3)
			c.sound("perfect" if face == 3 else "payout", 0.0)
			if face == 0 or face == 3:
				for i in 9:
					c.shoot({"look": "coin", "scale": 0.42, "spin": 1100.0, "color": GOLD, "speed": 30.0, "gravity": 5.0, "life": 0.55, "radius": 0.3, "spread": 13.0, "dmg": 2.0 if face == 0 else 1.0, "knock": 11.0 if i == 0 else 3.0, "from": c.f.muzzle(0.8, 0.0) + Vector3.DOWN * 0.35, "trail": false})
			if face == 1 or face == 3:
				c.blast({"radius": 4.6, "dmg": 9.0 if face == 1 else 5.0, "knock": 4.0, "stun": 0.95, "key": "bell", "buff": ["rung", 0.95, {"root": true, "color": BELL}]})
				for i in 3:
					c.fx().ring(c.f.center(), 2.0 + i * 1.4, BELL, 0.3 + i * 0.12)
			if face == 2 or face == 3:
				for s: float in [-0.35, 0.35]:
					c.shoot({"look": "ball", "scale": 1.3, "color": CHERRY, "speed": 15.0, "up": 5.0, "gravity": 18.0, "bounces": 2, "bounce": 0.55, "life": 1.15, "radius": 0.4, "dmg": 1.0, "knock": 1.0, "from": c.f.muzzle(0.8, s), "dir": c.flat() + Basis(Vector3.UP, c.f.intent.yaw) * Vector3(s * 0.5, 0, 0),
						"blast": {"radius": 2.6, "dmg": 9.0 if face == 2 else 5.0, "knock": 14.0, "lift": 0.6}}))
	trick = Move.new("Cash Out", "Drops through the coin slot in the floor and is paid out right under you.").time(1.05, 0.9).with(
		{"cooldown": 8.0, "reach": 10.0, "reach_min": 3.0, "walk": 0.0, "air": false, "icon": "SLOT", "anim": Clip.make(1.05, [
			[0.0, {}], [0.2, {"arm_l": [176, 4], "arm_r": [176, 4], "fore_l": 0, "fore_r": 0, "hips_at": [0, -0.1, 0]}, "line"], [0.66, {"arm_l": [176, 4], "arm_r": [176, 4], "fore_l": 0, "fore_r": 0}, "line"],
			[0.72, {"arm_l": [20, 96], "arm_r": [20, 96], "fore_l": 90, "fore_r": 90, "chest": -14, "leg_l": [30, 24], "leg_r": [30, 24], "shin_l": 60, "shin_r": 60}, "over"], [0.9, {"arm_l": [20, 96], "arm_r": [20, 96], "fore_l": 90, "fore_r": 90, "chest": -10}], [1.05, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			c.data.to = Kit.aim_floor(c, 10.0)
			c.f.safe = 0.0
			_slot(c, c.f.global_position)
			c.sound("door_slam")) \
		.at(0.16, func(c: Cast) -> void: c.f.safe = 0.5) \
		.during(0.12, 0.34, func(c: Cast, dt: float) -> void: c.f.body.position.y -= dt * 10.5) \
		.at(0.34, func(c: Cast) -> void:
			c.f.body.visible = false
			_slot(c, c.data.to)
			Kit.warn(c, c.data.to, 2.4, 0.3, GOLD)) \
		.at(0.64, func(c: Cast) -> void:
			if c.mine():
				c.f.global_position = c.data.to + Vector3.UP * 0.05
				c.f.velocity = Vector3.UP * 7.0
			c.f.body.position = Vector3.ZERO
			c.f.body.visible = true) \
		.at(0.67, func(c: Cast) -> void:
			c.blast({"at": c.data.to + Vector3.UP, "radius": 2.6, "dmg": 9.0, "knock": 13.5, "lift": 0.9})
			_coins(c, c.data.to, 22)
			c.fx().ring(c.data.to + Vector3.UP * 0.1, 2.8, GOLD, 0.3)
			c.sound("pickup", 2.0)) \
		.after(func(c: Cast) -> void:
			c.f.body.position = Vector3.ZERO
			c.f.body.visible = true)
	ult = Move.new("The House Wins", "It rains coins the size of tables; the shadows show where, and the last one is the big one.").time(1.1, 0.8).with(
		{"reach": 16.0, "icon": "HOUSE", "walk": 0.0, "tough": true, "anim": Clip.make(1.1, [[0.0, {}], [0.1, {"arm_r": [150, 30], "fore_r": 70}, "line"], [0.22, {"arm_r": [20, 40], "fore_r": 50, "chest": [10, -20]}, "in"], [0.34, {"arm_l": [168, 24], "arm_r": [168, 24], "fore_l": 20, "fore_r": 20, "chest": -20, "head": -18}, "over"],
			[0.42, {"arm_l": [160, 40], "arm_r": [176, 10], "fore_l": 40, "fore_r": 4, "chest": [-20, 10], "head": -18}, "hold"], [0.54, {"arm_l": [176, 10], "arm_r": [160, 40], "fore_l": 4, "fore_r": 40, "chest": [-20, -10], "head": -18}, "hold"], [0.66, {"arm_l": [160, 40], "arm_r": [176, 10], "fore_l": 40, "fore_r": 4, "chest": [-20, 10], "head": -18}, "hold"], [0.9, {"arm_l": [168, 24], "arm_r": [168, 24], "chest": -20, "head": -18}], [1.1, {}]], {"aims": false})}) \
		.at(0.3, func(c: Cast) -> void:
			c.sound("perfect", 3.0)
			c.thing({"life": 5.4, "tick": _rain}))


## Everything here is worked out from the shared random numbers and where people stand, so all machines show the same coins.
func _rain(t: Thing, _dt: float) -> void:
	var c := t.cast
	var n: int = t.mem.get("n", 0)
	if n < 12 and t.age > 0.1 + n * 0.32:
		t.mem.n = n + 1
		var foes := c.arena.enemies(c.f)
		if foes.is_empty():
			return
		var v: Fighter = foes[n % foes.size()]
		if n == 11 and is_instance_valid(c.f.target):
			v = c.f.target
		var off := Vector3(c.rng.randf_range(-1.6, 1.6), 0, c.rng.randf_range(-1.6, 1.6)) * (0.0 if n % 3 == 0 or n == 11 else 1.0)
		_drop(c, Kit.floor_at(c.arena, v.global_position + v.velocity * Vector3(0.35, 0, 0.35) + off), n == 11)


func _drop(c: Cast, at: Vector3, big: bool) -> void:
	var r := 4.4 if big else 2.1
	var wait := 1.05 if big else 0.62
	Kit.warn(c, at, r, wait, GOLD)
	var coin := Kit.model("coin")
	Kit.brighten(coin, GOLD)
	c.thing({"at": at + Vector3.UP * 13.0, "life": wait + 0.35, "look": coin, "scale": r * 1.7, "tick": func(t: Thing, dt: float) -> void:
		var x := clampf(t.age / wait, 0.0, 1.0)
		t.global_position.y = lerpf(at.y + 13.0, at.y + 0.12 * r, x * x)
		if x < 1.0:
			t.look.rotation = Vector3(PI * 0.5 + (1.0 - x) * 7.0, 0, (1.0 - x) * 3.0)
			return
		t.look.rotation = Vector3(PI * 0.5, 0, 0)
		if not t.mem.has("hit"):
			t.mem.hit = true
			c.blast({"at": at + Vector3.UP * 0.6, "radius": r, "dmg": 16.0 if big else 4.0, "knock": 24.0 if big else 6.0, "lift": 0.6, "key": t.key, "flurry": not big, "melee": false})
			_coins(c, at, 30 if big else 10)
			c.fx().ring(at + Vector3.UP * 0.1, r * 1.1, GOLD, 0.35)
			c.fx().dust(at, 14)
			if big:
				c.fx().explosion(at, 3.6, GOLD)
			Sfx.at("metal_hit", at, 3.0 if big else -2.0, 0.6 if big else 1.0)})


func _coins(c: Cast, at: Vector3, n: int) -> void:
	c.fx().burst(at + Vector3.UP * 0.2, {"count": n, "dir": Vector3.UP, "spread": 38.0, "speed": 11.0, "color": GOLD * 1.6, "size": 0.16, "life": 0.9, "gravity": 22.0, "add": false, "grow": 0.8})


func _slot(c: Cast, at: Vector3) -> void:
	var n := Kit.disc(0.95, 0.04, Kit.glow(Color("120d08"), 0.0))
	c.arena.fx.add_child(n)
	n.global_position = at + Vector3.UP * 0.03
	n.scale = Vector3(0.05, 1, 0.45)
	var t := n.create_tween()
	t.tween_property(n, "scale:x", 1.0, 0.12)
	t.tween_interval(0.35)
	t.tween_property(n, "scale:x", 0.02, 0.12)
	t.tween_callback(n.queue_free)


func _punch(i: int) -> Move:
	var secs: float = [0.44, 0.44, 0.74][i]
	var clip: Clip = [
		Clip.make(0.44, [[0.0, {}], [0.12, {"arm_r": [-40, 14], "fore_r": 100, "chest": [0, -24]}, "line"], [0.17, {"arm_r": [90, 0], "fore_r": 0, "chest": [0, 26]}, "over"], [0.34, {"arm_r": [90, 0], "fore_r": 0, "chest": [0, 26]}, "line"], [0.44, {}, "line"]], {"aims": false}),
		Clip.make(0.44, [[0.0, {}], [0.12, {"arm_l": [0, 90], "fore_l": 90, "chest": [0, 26]}, "line"], [0.17, {"arm_l": [84, 20], "fore_l": 60, "chest": [0, -38]}, "over"], [0.34, {"arm_l": [84, 20], "fore_l": 60, "chest": [0, -38]}, "line"], [0.44, {}, "line"]], {"aims": false}),
		Clip.make(0.74, [[0.0, {}], [0.2, {"arm_l": [150, 14], "arm_r": [150, 14], "fore_l": 90, "fore_r": 90, "chest": -14, "hips_at": [0, 0.04, -0.1]}, "line"], [0.27, {"hips": 26, "chest": 22, "arm_l": [84, 4], "arm_r": [84, 4], "fore_l": 0, "fore_r": 0, "head": -30, "hips_at": [0, -0.08, 0.24], "leg_l": [30, 10], "leg_r": [-30, 10]}, "over"],
			[0.56, {"hips": 26, "chest": 22, "arm_l": [84, 4], "arm_r": [84, 4], "fore_l": 0, "fore_r": 0, "head": -30, "hips_at": [0, -0.08, 0.24], "leg_l": [30, 10], "leg_r": [-30, 10]}, "line"], [0.74, {}, "line"]], {"aims": false})][i]
	return Move.new("Hard Currency", "Piston, hook, and a headbutt with the whole cabinet.").time(secs, secs * 0.8).with({"reach": 2.8, "lunge": 2.4, "icon": "PUNCH", "anim": clip}) \
		.at([0.15, 0.15, 0.25][i], func(c: Cast) -> void:
			c.melee({"dmg": [5.0, 5.0, 9.0][i], "knock": [4.0, 4.0, 14.5][i], "reach": 2.9, "arc": 100.0, "stun": 0.32, "sound": "metal_hit"})
			_coins(c, c.f.muzzle(1.3, 0.0) + Vector3.DOWN * 0.4, 5 if i < 2 else 16)
			c.fx().ring(c.f.muzzle(1.5, 0.0), 0.9 if i < 2 else 1.7, GOLD, 0.18, c.flat())
			c.sound("whoosh", -2.0, 1.0 - i * 0.1))


func tick(f: Fighter, dt: float) -> void:
	if f.cast == null and f.body.position.y < -0.01:
		f.body.position = Vector3.ZERO
	f.mem.blink = float(f.mem.get("blink", 0.0)) - dt
	if f.mem.blink <= 0.0: # A loose coin now and then.
		f.mem.blink = 2.2
		_coins_idle(f)


func _coins_idle(f: Fighter) -> void:
	if f.velocity.length() > 2.0 and f.grounded():
		f.arena.fx.burst(f.center() + Vector3.DOWN * 0.2, {"count": 2, "dir": Vector3.UP, "spread": 50.0, "speed": 3.0, "color": GOLD, "size": 0.1, "life": 0.7, "gravity": 14.0, "add": false, "grow": 1.0})
