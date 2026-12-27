extends "res://src/roster/parts/guest.gd"
## The developer of a game that is always nearly finished, and his chalice of milk. The cup is his fuel: it fills by itself and with every
## hit he lands, spills when he is hit, and he throws it, drinks it, and finally breaks it. Kit of the first game, made again.

const Chalice := preload("res://src/roster/parts/chalice.gd")
const Milk := preload("res://src/roster/parts/milk.gd")
const Dev := preload("res://src/roster/parts/dev_props.gd")
const PINK := Color("ff86b8")
const GOLD := Color("ffcf3a")
const CREAM := Color("fff8ea")

const START := 50.0
const FILLS := 4.0 ## A second.
const TOSS := 15.0 ## What a toss takes...
const SIP := 40.0 ## ...and a second of drinking.
const CUP := 20.0 ## One stack of Milk Power for each of these.
const POWERED := 8.0
const FREE := 8.0 ## Seconds with both hands.
const BACK_THEN := 3.0

const SPAGHETTI := ["spaghetti", 1.2, {"speed": 0.88}]

const RAISED := {"spine": [-14, 0], "chest": [-16, 0], "head": [-16, 0], "arm_l": [184, 6], "arm_r": [180, 8], "fore_l": 18, "fore_r": 26, "leg_l": [34, 8], "leg_r": [16, 8], "shin_l": 70, "shin_r": 56}
const SMASHED := {"hips": [16, 0], "spine": [34, 0], "chest": [24, 0], "head": [-34, 0], "hips_at": [0, -0.34, 0], "arm_l": [58, 4], "arm_r": [58, 4], "fore_l": 4, "fore_r": 4, "leg_l": [62, 14], "leg_r": [18, 14], "shin_l": 86, "shin_r": 92}

var both: Array[Move] = [] ## The chain while both his hands are free.


func setup() -> void:
	guest("YANDERE DEV", "The next build is nearly ready.", "Trickster", Weight.MEDIUM, PINK, 1.8, 0.42)
	stance = {"arm_l": Vector3(26, 20, 0), "fore_l": Vector3(74, 0, 0), "chest": Vector3(3, -6, 0), "head": Vector3(-6, 6, 0), "arm_r": Vector3(14, 16, 0), "fore_r": Vector3(64, 0, 0), "fist_r": Vector3(0.35, 0, 0)}
	attack = []
	both = []
	for i in Dev.LINES.size():
		attack.append(_line(i, false))
		both.append(_line(i, true))
	special = _toss()
	trick = _revert()
	power = _brush()
	gadget = _drink()
	ult = _slam()


func dress(f: Fighter, body: Body) -> void:
	f.set_meta("chalice", Chalice.give(f, body))
	Dev.get_ready(body)


# --- The chalice -----------------------------------------------------------------------------------------------------

static func milk(f: Fighter) -> float:
	return f.mem.get("milk", START)


static func pour(f: Fighter, much: float) -> void:
	f.mem.milk = clampf(milk(f) + much, 0.0, 100.0)


func pool(f: Fighter) -> Array:
	return ["MILK", milk(f) / 100.0, CREAM]


## Without milk, or without the chalice, there is nothing to throw or to drink.
func ready(f: Fighter, slot: int) -> bool:
	match slot:
		1: return not f.has_buff("free") and milk(f) >= TOSS
		5: return not f.has_buff("free") and milk(f) >= (45.0 if f.bot else 5.0)
	return true


func pick(f: Fighter, slot: int, step: int) -> Move:
	if slot == 0 and f.has_buff("free"):
		return both[step % both.size()]
	return super.pick(f, slot, step)


func bot_holds(f: Fighter) -> int:
	return Intent.GADGET if f.cast and f.cast.slot == 5 else 0


func tick(f: Fighter, dt: float) -> void:
	Milk.rehearse(f.arena)
	var free := f.has_buff("free")
	var cup: Node3D = f.get_meta("chalice")
	if not free and f.arena.running():
		pour(f, FILLS * dt)
	cup.visible = f.alive() and not free and not f.mem.get("broken", false)
	cup.tip = move_toward(cup.tip, 1.0 if f.cast and f.cast.slot == 5 and not f.cast.released else 0.0, dt * 7.0)
	if f.mem.get("broken", false) and not free and (f.cast == null or f.cast.slot != 3): # There is always another one.
		f.mem.erase("broken")
		f.arena.fx.burst(f.center() + Vector3.UP * 0.2, {"count": 14, "speed": 2.5, "color": Color(1.6, 1.2, 0.4), "size": 0.07, "life": 0.5, "gravity": 0.0})
	Dev.aura(f, 0.55 if free else (float(f.mem.get("stacks", 0)) / 5.0 if f.has_buff("milk") else 0.0))
	if f.arena.fighters.is_empty() or f == _first(f.arena):
		for v in f.arena.fighters:
			Milk.show_on(v)
	f.mem.past_wait = f.mem.get("past_wait", 0.0) - dt
	if f.mem.past_wait <= 0.0 and f.grounded():
		f.mem.past_wait = 0.1
		var past: Array = f.mem.get_or_add("past", [])
		past.append([f.global_position, milk(f), f.arena.clock])
		while past.size() > 2 and f.arena.clock - float(past[1][2]) > BACK_THEN:
			past.pop_front()


## However many of him there are, one looks after the blobs on people.
func _first(a: Arena) -> Fighter:
	for v in a.fighters:
		if v.def == self:
			return v
	return null


func on_hit(f: Fighter, _victim: Fighter, tag: String) -> void:
	if tag == "code" and not f.has_buff("free"):
		pour(f, 1.5)


func took(f: Fighter, h: Dictionary) -> void:
	if h.d <= 0.5 or f.has_buff("free") or f.mem.get("broken", false):
		return
	var lost := minf(float(h.d) * 0.8, milk(f))
	pour(f, -lost)
	var cup: Node3D = f.get_meta("chalice")
	cup.jolt(4.0 + lost)
	if lost > 1.5:
		Milk.burst(f.arena.fx, cup.rim(), clampf(lost / 14.0, 0.25, 1.0))


func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	match what:
		"drank": _powered(f, clampi(int(a.x), 1, 5))
		"reverted": _reverted(f, a, b)
		"slam": _broken(f, a, clampf(b.x, 1.0, 14.0))


# --- If-Else Chain ---------------------------------------------------------------------------------------------------

## Five lines; the last one closes the chain. With both hands free there is one from each, bigger.
func _line(i: int, two: bool) -> Move:
	const SECS := 0.17
	var last := i == Dev.LINES.size() - 1
	var up := {"chest": [-2, -20], "arm_r": [96, 34], "fore_r": 96, "head": [0, 14], "fist_r": 0}
	var out := {"chest": [8, 20], "arm_r": [92, -2], "fore_r": 6, "head": [-4, -14], "fist_r": 0}
	if two:
		up = {"spine": -6, "chest": [-6, 0], "arm_r": [110, 40], "fore_r": 90, "arm_l": [110, 40], "fore_l": 90, "head": 2, "fist_l": 0, "fist_r": 0}
		out = {"spine": 8, "chest": [10, 0], "arm_r": [94, 2], "fore_r": 6, "arm_l": [94, 2], "fore_l": 6, "head": -14, "fist_l": 0, "fist_r": 0}
	var clip := Clip.make(0.42, [[0.0, up], [0.05, up], [0.09, out, "in"], [0.24, out], [0.42, {}]])
	var secs := SECS * (1.6 if last else 1.0)
	var toss := func(c: Cast, side: float) -> void:
		var from := c.f.muzzle(0.7, side) + Vector3.DOWN * (0.0 if side > 0.0 else 0.25)
		c.shoot({"from": from, "dir": c.arena.aim_point(c.f) + Vector3.DOWN * (0.0 if side > 0.0 else 0.45) - from, "made": Dev.code.bind(i + (2 if side < 0.0 else 0), (1.6 if two else 1.2) * (1.3 if last else 1.0), two), "color": GOLD if two else Dev.NAME, "speed": 40.0, "life": 0.75,
			"spread": 1.0, "radius": 0.5 if two else 0.36, "dmg": (3.0 if last else 1.4) * (0.85 if two else 1.0), "knock": 9.0 if last else 1.2, "stun": 0.18, "lift": 0.3, "buff": SPAGHETTI, "tag": "code", "flurry": not last, "trail": two})
	var m := Move.new("If-Else Chain" if not two else "Both Hands", "Lines of his code, thrown one after another. They tangle people up; the last one closes the chain and hits hardest.").time(secs, secs) \
		.with({"reach": 17.0, "walk": 0.8, "icon": "IF" if not last else "ELSE", "anim": clip}) \
		.at(0.07, func(c: Cast) -> void:
			toss.call(c, 0.34)
			if i == 0:
				c.sound("typing", -6.0)
			c.sound("whoosh", -9.0, 1.5 if not last else 1.0))
	if two: # The left hand comes after the right, a little lower, so that both can be read.
		m.at(0.14, func(c: Cast) -> void: toss.call(c, -0.34))
	return m


# --- Chalice Toss ----------------------------------------------------------------------------------------------------

func _toss() -> Move:
	var clip := Clip.make(0.55, [[0.0, {}], [0.13, {"chest": [-6, 34], "spine": [-4, 10], "arm_l": [-6, 60], "fore_l": 60, "head": [0, -28]}],
		[0.21, {"chest": [12, -34], "spine": [8, -10], "arm_l": [96, -10], "fore_l": 8, "head": [-6, 28]}, "in"], [0.36, {"chest": [10, -30], "spine": [6, -8], "arm_l": [92, -14], "fore_l": 12, "head": [-6, 26]}], [0.55, {}]])
	return Move.new("Chalice Toss", "Throws some of his milk. Where it lands it stays: a puddle that slows and soaks whoever stands in it.").time(0.55, 0.36) \
		.with({"cooldown": 2.5, "reach": 16.0, "reach_min": 2.0, "walk": 0.7, "icon": "TOSS", "anim": clip}) \
		.at(0.2, func(c: Cast) -> void:
			pour(c.f, -TOSS)
			var cup: Node3D = c.f.get_meta("chalice")
			cup.jolt(9.0)
			# Thrown so that it comes down exactly there.
			var from := c.f.muzzle(0.8, -0.3)
			var goal := Kit.aim_floor(c, 18.0) + Vector3.UP * 0.1
			var way := goal - from
			var secs := clampf(way.length() / 19.0, 0.28, 0.9)
			var vel := way / secs + Vector3.UP * 0.5 * 20.0 * secs
			c.shoot({"from": from, "dir": vel, "speed": vel.length(), "gravity": 20.0, "life": 2.5, "made": Milk.splash, "color": Milk.MILK, "trail": false, "radius": 0.6, "dmg": 6.0, "knock": 5.0, "stun": 0.3, "buff": Milk.SOAKED, "tag": "toss",
				"on_tick": func(s: Shot, _dt: float) -> void:
					if Engine.get_physics_frames() % 3 == 0:
						c.arena.fx.burst(s.global_position, {"count": 3, "speed": 1.2, "color": Color(Milk.MILK, 0.95), "add": false, "size": 0.1, "life": 0.5, "gravity": 12.0, "grow": 0.4}),
				"on_end": func(by: Cast, at: Vector3) -> void:
					Milk.burst(by.arena.fx, at + Vector3.UP * 0.1, 1.0)
					Sfx.at("sfx/yandere_dev/splash_small", at, 2.0)
					Milk.spill(by, at, 2.7, 10.0)})
			Milk.burst(c.fx(), from, 0.35, c.aim(), 25.0)
			c.sound("whoosh", -2.0, 0.9))


# --- 5,000-Polygon Toothbrush ----------------------------------------------------------------------------------------

func _brush() -> Move:
	var hit := {"made": Dev.toothbrush, "color": Color("4c9dff"), "speed": 36.0, "life": 0.9, "radius": 0.55, "spin": -1150.0, "scale": 1.15, "dmg": 9.0, "knock": 3.0, "stun": 1.0, "buff": ["ghosting", 3.0, {"grip": 0.6, "color": Color("4c9dff")}], "tag": "brush", "shot_sound": "whoosh", "pitch": 0.7,
		"on_end": func(by: Cast, at: Vector3) -> void: Dev.polygons(by.arena.fx, at)}
	var m := Arts.shots("5,000-Polygon Toothbrush", "The most detailed thing in his whole game. It stuns, and then their screen can't keep up.", "BRUSH", 9.0, hit)
	return Arts.hear(m, "toothbrush" if Sfx.has("sfx/yandere_dev/toothbrush") else "zap", 0.05, -4.0)


# --- Revert to Last Build --------------------------------------------------------------------------------------------

func _revert() -> Move:
	return Move.new("Revert to Last Build", "Back to where he stood three seconds ago, with the milk he had then. The broken build stays behind and crashes.").time(0.34, 0.2) \
		.with({"cooldown": 8.0, "reach": 3.0, "walk": 0.5, "icon": "UNDO", "anim": Clip.make(0.34, [[0.0, {}], [0.05, {"spine": 12, "chest": [10, 0], "arm_r": [70, -16], "fore_r": 110, "head": 14}, "hold"], [0.2, {"spine": -6, "chest": -8, "head": -8}, "hold"], [0.34, {}]])}) \
		.at(0.06, func(c: Cast) -> void:
			var past: Array = c.f.mem.get("past", [])
			if not c.mine():
				return
			var to: Array = past[0] if not past.is_empty() else [c.f.global_position, milk(c.f), 0.0]
			c.blast({"radius": 2.8, "dmg": 8.0, "knock": 12.0, "key": "crash"})
			c.arena.tell.rpc(c.f.seat, "reverted", to[0], Vector3(to[1], 0, 0)))


func _reverted(f: Fighter, to: Vector3, b: Vector3) -> void:
	var fx := f.arena.fx
	Dev.error(fx, f.center() + Vector3.UP * 0.25)
	Dev.glitch(fx, f.center(), 26)
	# Back along the way he came.
	var past: Array = f.mem.get("past", [])
	var last := f.center()
	var high := f.center() - f.global_position
	for i in range(past.size() - 1, -1, -3):
		var p: Vector3 = past[i][0] + high
		if p.distance_to(last) > 0.4:
			fx.beam(last, p, PINK, 0.05, 0.16 + 0.4 * i / maxf(past.size(), 1.0))
			Dev.glitch(fx, p, 5)
			last = p
	past.clear()
	f.mem.milk = maxf(milk(f), clampf(b.x, 0.0, 100.0))
	if f.is_local:
		f.global_position = to
		f.velocity = Vector3.ZERO
		f.reset_physics_interpolation()
	f.safe = maxf(f.safe, 0.35)
	fx.word("REVERTED", to + Vector3.UP * (f.def.height + 0.4), PINK, 1.0, 0.8)
	Dev.glitch(fx, to + high, 26)
	Sfx.at("sfx/yandere_dev/error", to, 0.0)


# --- Drink -----------------------------------------------------------------------------------------------------------

func _drink() -> Move:
	const UP := {"spine": [-8, 0], "chest": [-12, 6], "head": [-22, 0], "arm_l": [98, -14], "fore_l": 112, "arm_r": [-14, 26], "fore_r": 40}
	return Move.new("Drink", "Hold: drinks from the chalice. Every fifth of a cup is one more Milk Power: bigger, faster, stronger, and very golden.").time(0.4, 0.16) \
		.with({"cooldown": 10.0, "reach": 30.0, "reach_min": 5.0, "walk": 0.55, "hold": 0.15, "hold_max": 2.5, "icon": "GULP", "anim": Clip.make(3.0, [[0.0, {}], [0.16, UP], [2.8, UP], [3.0, {}]], {"aims": false})}) \
		.at(0.1, func(c: Cast) -> void: # Heard for as long as he drinks.
			var p := AudioStreamPlayer3D.new()
			p.stream = Sfx.clip("sfx/yandere_dev/gulp")
			p.bus = &"Sfx"
			p.unit_size = 14.0
			c.f.add_child(p)
			p.play()
			c.data.gulp = p) \
		.during(0.14, 0.17, func(c: Cast, dt: float) -> void:
			if c.t < 0.15 or c.released:
				return
			var sip := minf(SIP * dt, milk(c.f))
			pour(c.f, -sip)
			c.data.drunk = float(c.data.get("drunk", 0.0)) + sip
			if int(c.data.drunk / 16.0) != int((c.data.drunk - sip) / 16.0):
				c.f.body.squash(0.06)
			if milk(c.f) <= 0.01 and c.mine():
				c.arena.release.rpc(c.f.seat)) \
		.after(func(c: Cast) -> void:
			c.f.body.stop()
			if is_instance_valid(c.data.get("gulp")):
				c.data.gulp.queue_free()
			var drunk: float = c.data.get("drunk", 0.0)
			if drunk < 2.0:
				c.f.cooldowns[5] = 1.0
				return
			c.f.cooldowns[5] = 10.0
			if c.mine() and c.f.alive():
				c.arena.tell.rpc(c.f.seat, "drank", Vector3(clampi(ceili(drunk / CUP), 1, 5), 0, 0), Vector3.ZERO))


func _powered(f: Fighter, n: int) -> void:
	if not f.alive():
		return
	f.mem.stacks = n
	f.buff("milk", POWERED, {"damage": 1.0 + 0.08 * n, "knock": 1.0 + 0.05 * n, "speed": 1.0 + 0.05 * n, "taken": 1.0 - 0.05 * n, "size": 1.0 + 0.05 * n, "jump": 1.0 + 0.03 * n, "color": GOLD})
	var fx := f.arena.fx
	fx.word("MILK POWER x%d" % n, f.top() + Vector3.UP * 0.4, GOLD, 0.9 + 0.12 * n, 0.9)
	fx.explosion(f.center(), 0.7 + 0.25 * n, GOLD)
	f.body.squash(0.25)
	Sfx.at("sfx/yandere_dev/aura", f.center(), -3.0 + n)


# --- Chalice Slam ----------------------------------------------------------------------------------------------------

func _slam() -> Move:
	const DOWN := 0.64
	return Arts.shout(Arts.tune(Arts.ult(Move.new("Chalice Slam", "Jumps and smashes the chalice. The fuller it was, the bigger the flood, and now both his hands are free to write code.").time(1.2, 0.95) \
		.with({"reach": 9.0, "walk": 0.25, "icon": "SLAM", "anim": Clip.make(1.2, [[0.0, {}], [0.12, {"spine": 20, "chest": 12, "hips_at": [0, -0.24, 0], "arm_l": [30, 10], "arm_r": [20, 10], "leg_l": [50, 8], "leg_r": [30, 8], "shin_l": 88, "shin_r": 74}],
			[0.32, RAISED], [DOWN - 0.12, RAISED], [DOWN, SMASHED, "in"], [0.98, SMASHED], [1.2, {}]], {"aims": false})})), "ult_yandere_dev", 3.6), "IT'S DONE", 0.0, 1.5) \
		.at(0.0, func(c: Cast) -> void:
			c.f.mem.flood = c) \
		.at(0.14, func(c: Cast) -> void:
			c.hop(11.0)
			c.f.body.squash(0.3)
			c.fx().dust(c.f.global_position, 14)
			c.sound("launch", -4.0, 0.9)) \
		.during(0.42, DOWN, func(c: Cast, dt: float) -> void:
			if c.mine():
				c.f.velocity.y = minf(c.f.velocity.y, 0.0) - 90.0 * dt) \
		.at(DOWN, func(c: Cast) -> void:
			if not c.mine():
				return
			var wide := lerpf(5.0, 11.0, milk(c.f) / 100.0)
			var at := Kit.floor_at(c.arena, c.f.global_position + c.flat() * 0.6)
			c.arena.tell.rpc(c.f.seat, "slam", at, Vector3(wide, 0, 0))
			c.blast({"at": at + Vector3.UP * 0.8, "radius": 3.6, "dmg": 18.0, "knock": 18.0, "lift": 0.7, "sound": "punch_heavy", "key": "slam", "buff": Milk.SOAKED}))


func _broken(f: Fighter, at: Vector3, wide: float) -> void:
	var fx := f.arena.fx
	f.mem.milk = 0.0
	f.mem.broken = true
	f.buff("free", FREE, {"quick": 1.3, "color": GOLD})
	f.body.squash(-0.35)
	f.freeze = maxf(f.freeze, 0.1)
	Chalice.shatter(fx, at)
	Milk.burst(fx, at + Vector3.UP * 0.2, 2.6, Vector3.UP, 60.0)
	fx.burst(at + Vector3.UP * 0.2, {"count": 34, "dir": Vector3.UP, "spread": 24.0, "speed": 15.0, "color": Color(Milk.MILK, 0.95), "add": false, "size": 0.3, "life": 0.95, "gravity": 22.0, "grow": 0.35, "drag": 0.4})
	fx.sparks(at + Vector3.UP * 0.2, Vector3.UP, GOLD, 26, 13.0)
	for w: Variant in f.arena.views:
		w.shake_at(at, 0.9)
	Sfx.at("glass", at, 4.0)
	Sfx.at("sfx/yandere_dev/splash", at, 5.0)
	Sfx.at("slam", at, 2.0, 0.8)
	var c: Cast = f.mem.get("flood")
	if c:
		Milk.spill(c, at + Vector3.UP * 0.3, wide, 9.0, {"wave": 7.0, "runs": 0.35 + wide * 0.045})
	fx.word("BOTH HANDS", f.top() + Vector3.UP * 0.5, GOLD, 1.1, 1.0)
