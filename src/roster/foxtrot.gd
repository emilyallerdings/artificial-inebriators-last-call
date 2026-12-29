extends "res://src/roster/parts/guest.gd"
## Cruelty Squad: a contractor full of implants, working for the market. His sounds are filed under "cruelty".

const FLESH := Color("d6456b")
const S := "sfx/cruelty/"
## How long the bore flies, and how long it drills: exactly as long as sfx/cruelty/bore_fly and bore_drill can be heard.
const FLIES := 1.71
const BORES := 2.51
const BLOOD := Color(0.5, 0.0, 0.015)
const Pistol := preload("res://src/roster/parts/pistol.gd")
const Rope := preload("res://src/roster/parts/rope.gd")
const Gut := preload("res://src/roster/parts/foxtrot_gut.gd")
## The Grappendix: how far it reaches (m), how hard it pulls (m/s2), top speed (m/s), how long it lasts (s).
const FAR := 250.0 ## From one end of any map to the other.
const REEL := 48.0
const FAST := 26.0
const FASTEST := 62.0 ## The farther away it holds, the faster he goes: he is there in about two seconds.
const LONGEST := 6.0
const OUT := 0.06 ## How long the Grappendix takes to be out (s), and to go back in.
const BACK := 0.24

# The pistol stays in the right hand, so most of these are told by the left arm and the back.
static var _UP := Clip.make(0.6, [[0.0, {}], [0.07, {"hips_at": [0, -0.24, 0], "spine": 20, "chest": 10, "head": -18, "arm_l": [-24, 34], "fore_l": 40, "leg_l": [62, 10], "leg_r": [48, 12], "shin_l": 96, "shin_r": 92}],
	[0.15, {"spine": -6, "chest": -8, "head": 16, "arm_l": [16, 66], "fore_l": 18, "fist_l": 0.1, "leg_l": [8, 9], "leg_r": [-6, 9], "shin_l": 6, "shin_r": 12, "foot_l": 44, "foot_r": 44}],
	[0.44, {"spine": -4, "chest": -6, "head": 20, "arm_l": [10, 74], "fore_l": 24, "fist_l": 0.1, "leg_l": [12, 12], "leg_r": [-10, 12], "shin_l": 12, "shin_r": 24, "foot_l": 40, "foot_r": 40}, "line"], [0.6, {}]], {"aims": false})
## Points at the top of the chart, and follows the line down to where it lands (0.93).
static var _CRASH := Clip.make(1.3, [[0.0, {}], [0.16, {"spine": -8, "chest": [-10, -16], "head": [-22, 8], "arm_l": [166, 14], "fore_l": 6, "two_l": 1}],
	[0.74, {"spine": -9, "chest": [-11, -18], "head": [-24, 8], "arm_l": [170, 12], "fore_l": 4, "two_l": 1}, "line"],
	[0.93, {"spine": 12, "chest": [12, -22], "head": [2, 18], "arm_l": [52, 4], "fore_l": 2, "two_l": 1}, "in"], [1.1, {"spine": 11, "chest": [10, -20], "head": [0, 18], "arm_l": [48, 4], "fore_l": 6, "two_l": 1}], [1.3, {}]], {"aims": false})
## Both palms up: he lifts the whole room.
static var _LIFT := Clip.make(0.72, [[0.0, {}], [0.13, {"spine": 14, "chest": 12, "head": 10, "arm_l": [26, 18], "arm_r": [26, 18], "fore_l": 48, "fore_r": 48, "fist_l": 0.1, "fist_r": 0.1}],
	[0.22, {"spine": -10, "chest": -14, "head": -14, "arm_l": [58, 62], "arm_r": [58, 62], "fore_l": 62, "fore_r": 62, "fist_l": 0, "fist_r": 0}, "in"],
	[0.52, {"spine": -12, "chest": -15, "head": -18, "arm_l": [64, 66], "arm_r": [64, 66], "fore_l": 66, "fore_r": 66, "fist_l": 0, "fist_r": 0}, "line"], [0.72, {}]], {"aims": false})
## Leans into the big gun, and it throws him back.
static var _BORE := Clip.make(0.8, [[0.0, {}], [0.2, {"spine": 14, "chest": [6, 10], "head": [-8, -20]}], [0.27, {"spine": 14, "chest": [6, 10], "head": [-8, -20]}, "line"],
	[0.33, {"spine": -12, "chest": [-8, 4], "head": [10, -14]}], [0.5, {"spine": -5, "chest": [-2, 8], "head": [2, -18]}], [0.8, {}]], {"aims": false})
## The gut comes out of the belly, so the belly goes first and the left hand guides it.
static var _SPIT := Clip.make(0.5, [[0.0, {}], [0.04, {"spine": 10, "chest": 8, "arm_l": [18, -6], "fore_l": 96, "fist_l": 0.4}], [0.09, {"spine": -14, "chest": -10, "head": 8, "arm_l": [50, -10], "fore_l": 40, "fist_l": 0.5}],
	[0.3, {"spine": -12, "chest": -8, "head": 6, "arm_l": [48, -10], "fore_l": 44, "fist_l": 0.6}], [0.5, {}]])
static var _YANK := Clip.make(0.62, [[0.0, {"spine": -14, "chest": -10, "head": 8, "arm_l": [50, -10], "fore_l": 40, "fist_l": 0.7}], [0.09, {"spine": -4, "chest": [0, -14], "arm_l": [70, -8], "fore_l": 14, "fist_l": 1}],
	[0.22, {"spine": -12, "chest": [-8, 34], "head": [4, -30], "arm_l": [-30, 20], "fore_l": 104, "fist_l": 1}, "in"], [0.42, {"spine": -10, "chest": [-6, 32], "head": [4, -28], "arm_l": [-26, 20], "fore_l": 104, "fist_l": 1}], [0.62, {}]])
static var _REEL := Clip.make(0.9, [[0.0, _reeled(0.0)], [0.45, _reeled(1.0), "line"], [0.9, _reeled(0.0), "line"]], {"loop": true})
static var _FLING := Clip.make(0.55, [[0.0, _reeled(0.0)], [0.14, {"spine": 18, "chest": 10, "head": -20, "arm_l": [-20, 50], "fore_l": 30, "leg_l": [58, 8], "leg_r": [40, 10], "shin_l": 88, "shin_r": 84}], [0.55, {}]], {"aims": false})


## Pulled along by the belly, arm and legs trailing; k sways him from one side to the other.
static func _reeled(k: float) -> Dictionary:
	return {"spine": -12, "chest": [-8, 6.0 * k - 3.0], "head": 10, "arm_l": [50, -8.0 - 4.0 * k], "fore_l": 42.0 + 8.0 * k, "fist_l": 0.8,
		"leg_l": [-14.0 - 12.0 * k, 7], "leg_r": [-28.0 + 12.0 * k, 9], "shin_l": 34.0 + 12.0 * k, "shin_r": 52.0 - 12.0 * k, "foot_l": 34, "foot_r": 34}


func setup() -> void:
	guest("MT FOXTROT", "The gig economy has a body count.", "Shooter", Weight.MEDIUM, Color("ff3fd0"), 1.8, 0.42)
	stance = GUN
	# The game's own: what a round, a jet or a line does to a body, his feet, and his boosters when he dodges. "launch" and "slam" would only lie on top.
	sounds = {"punch": S + "bullet_hit", "punch_heavy": S + "gib", "launch": "", "slam": "", "dash": S + "dash", "whoosh": "", "jump": S + "jump", "land": S + "kick", "step": S + "step", "ult_start": S + "implant"}
	attack = [_pistol()]
	special = _grappendix()
	trick = Arts.hear(Arts.rise("Gunkboosters", "Jumps on a jet of biological waste. Don't stand under it.", "GUNK", 5.5, 16.0, {"dmg": 8.0}), S + "boost") \
		.every(0.1, 0.06, 6, func(c: Cast, _i: int) -> void: c.fx().burst(c.f.global_position, {"count": 7, "dir": Vector3.DOWN, "spread": 24.0, "speed": 9.0, "color": Color(0.5, 0.85, 0.2, 0.9), "add": false, "size": 0.26, "life": 0.6, "gravity": 14.0, "grow": 0.6}))
	trick.anim = _UP
	power = Arts.hear(Arts.fall("Stock Market Crash", "The line goes down, onto somebody.", "CRASH", 8.0, {"made": _graph, "color": Color("ff2f3f"), "radius": 3.4, "lead": 0.75, "far": 16.0, "noise": S + "crash",
		"after": func(_c: Cast, place: Vector3) -> void: Sfx.at(S + "sad_trombone", place, -3.0)},
		{"dmg": 12.0, "knock": 15.0, "word": "BANKRUPT", "sound": "", "buff": ["broke", 3.0, {"damage": 0.75}]}), S + "elevator_bell", 0.1)
	power.anim = _CRASH
	gadget = Arts.wield(_cerebral_bore(), "bore_gun", "pistol_gun")
	ult = Arts.shout(Arts.tune(Arts.ult(Arts.pulse("CEO Mindset", "Gravity is for employees: everybody floats, and he hits harder.", "CEO", 0.0, 18.0, {"through": true, "dmg": 16.0, "knock": 13.0, "lift": 0.95, "sound": S + "kick",
		"buff": ["weightless", 5.0, {"gravity": 0.2, "speed": 0.7, "color": Color("ff3fd0")}]})), "ult_cruelty", 6.0), "CEO MINDSET", 0.0, 1.4) \
		.at(0.2, func(c: Cast) -> void:
			c.f.buff("mindset", 6.0, {"damage": 1.5, "haste": 2.0, "speed": 1.3, "color": Color("ffe04a")})
			c.sound(S + "jackpot")) \
		.at(0.0, func(c: Cast) -> void: (c.f.get_meta("pistol_gun") as Node3D).visible = false) \
		.after(func(c: Cast) -> void: (c.f.get_meta("pistol_gun") as Node3D).visible = true)
	ult.anim = _LIFT
	for m: Move in attack + [power, gadget]: # Whoever these kill falls down on the spot.
		m.drops = true


## One pull of the trigger, one round, out of the end of the silencer.
func _pistol() -> Move:
	return Move.new("Parasonic D2 Silenced Pistol", "Semi-automatic: one round for every click, quiet and straight.").time(0.2, 0.16) \
		.with({"reach": 22.0, "walk": 0.8, "icon": "D2", "semi": true}) \
		.at(0.04, func(c: Cast) -> void:
			var from: Vector3 = c.f.get_meta("pistol").muzzle()
			c.shoot({"from": from, "dmg": 2.0, "knock": 1.5, "speed": 90.0, "life": 0.45, "spread": 0.4, "scale": 0.6, "color": Color("ffe04a")})
			c.fx().burst(from, {"count": 5, "dir": c.aim(), "spread": 16.0, "speed": 4.0, "color": Color(0.75, 0.73, 0.7, 0.5), "add": false, "size": 0.09, "life": 0.3, "gravity": -1.0, "grow": 1.6})
			c.fx().light(from, Color("ffd27a"), 1.6, 2.0, 0.05)
			var side := c.aim().cross(Vector3.UP).normalized()
			c.fx().burst(from - c.aim() * 0.42, {"count": 1, "dir": side + Vector3.UP, "spread": 14.0, "speed": 3.2, "color": Color("d9a441"), "add": false, "size": 0.035, "life": 0.6, "gravity": 14.0})
			c.f.body.squash(-0.02)
			c.sound(S + "pistol", -3.0))


const BORE_OUT := 0.26


## A ball that smells brains: it flies at somebody's head, goes in and drills. Damage all the while, but they can still move.
func _cerebral_bore() -> Move:
	return Move.new("Security Systems Cerebral Bore", "A ball that hunts for heads, climbs inside and drills.").time(0.8, 0.6) \
		.with({"cooldown": 8.0, "reach": 20.0, "reach_min": 2.0, "walk": 0.55, "icon": "BORE", "anim": _BORE}) \
		.at(0.0, func(c: Cast) -> void: c.sound(S + "draw", -3.0)) \
		.at(BORE_OUT, func(c: Cast) -> void:
			var from: Vector3 = c.f.get_meta("bore").muzzle()
			var s := c.shoot({"from": from, "made": _bore_ball, "color": FLESH, "dmg": 1.0, "knock": 0.0, "stun": 0.5, "speed": 14.0, "life": FLIES, "homing": 200.0, "spin": 900.0, "radius": 0.3,
				"bores": true, "fuse": BORES, "word": "HARVESTED", "sound": S + "flesh", "buff": ["bored", BORES, {"speed": 0.6}], "on_stick": _goes_in, "on_tick": _drills})
			s.sound(S + "bore_fly", -5.0)
			c.fx().burst(from, {"count": 12, "dir": c.aim(), "spread": 28.0, "speed": 6.0, "color": BLOOD, "add": false, "size": 0.08, "life": 0.45, "gravity": 12.0})
			c.fx().light(from, FLESH, 4.0, 4.0, 0.12)
			c.f.body.squash(-0.1))


static func _goes_in(s: Shot, v: Fighter) -> void:
	s.hush()
	if v == null:
		return
	s.sound(S + "bore_drill", -2.0)
	s.set_meta("who", v)


## Ten times a second: a little damage, and a lot of blood out of the hole it made.
static func _drills(s: Shot, dt: float) -> void:
	if not s.stuck or not s.has_meta("who"):
		return
	var v: Variant = s.get_meta("who")
	if not is_instance_valid(v) or not v.alive():
		s.end(s.global_position, Vector3.UP)
		return
	if is_instance_valid(s._look):
		s._look.rotate_object_local(Vector3.RIGHT, dt * 30.0)
	var age: float = s.get_meta("age", 0.0) + dt # By the clock, not by counting ticks: in slow motion there are more of those.
	s.set_meta("age", age)
	for n in range(s.get_meta("n", 0) + 1, int(age * 60.0 + 0.01) + 1):
		s.set_meta("n", n)
		_drill(s, v, n)


static func _drill(s: Shot, v: Fighter, n: int) -> void:
	var fx := s.cast.arena.fx
	var at := s.global_position
	var out: Vector3 = s.get_meta("way_in", Vector3.UP)
	if n % 6 == 0 and s.owner_f.is_local:
		s.cast.arena.report_hit(s.owner_f, v, {"dmg": 0.6, "knock": 0.0, "stun": 0.0, "melee": false, "flurry": true, "quiet": true, "drops": true}, out, -1, s.cast.id)
	if n % 3 == 0: # A jet out of the way in, and a fountain over the head.
		fx.burst(at + out * 0.12, {"count": 26, "dir": out + Vector3.UP * 0.5, "spread": 22.0, "speed": 8.0, "color": BLOOD, "add": false, "size": 0.15, "stretch": 2.2, "life": 0.85, "gravity": 15.0, "drag": 0.0, "grow": 0.5})
		fx.burst(at + Vector3.UP * 0.1, {"count": 22, "dir": Vector3.UP, "spread": 48.0, "speed": 6.5, "color": BLOOD.lightened(0.06), "add": false, "size": 0.2, "life": 0.7, "gravity": 14.0, "grow": 0.4})
	if n % 8 == 0:
		fx.burst(at, {"count": 5, "speed": 1.8, "color": Color(BLOOD, 0.6), "add": false, "size": 0.5, "life": 0.5, "gravity": 2.0, "grow": 1.8})
	if n % 9 == 0: # It has to land somewhere.
		var turn := s.cast.rng.randf() * TAU
		var hole := s.cast.arena.ray(at, at + Vector3(cos(turn), 0, sin(turn)) * s.cast.rng.randf_range(0.1, 1.2) + Vector3.DOWN * 6.0)
		if not hole.is_empty() and hole.normal.y > 0.6:
			var pool := Kit.disc(s.cast.rng.randf_range(0.14, 0.42), 0.012, Kit.matte(BLOOD.darkened(0.25), 0.25))
			fx.add_child(pool)
			pool.global_position = hole.position + Vector3.UP * (0.006 + 0.001 * (n % 10))
			pool.scale = Vector3(0.2, 1.0, 0.2)
			var tw := pool.create_tween()
			tw.tween_property(pool, "scale", Vector3.ONE, 0.35)
			tw.tween_interval(5.0)
			tw.tween_property(pool, "scale", Vector3(0.01, 1.0, 0.01), 0.8)
			tw.tween_callback(pool.queue_free)


## A grappling hook that works on people too. On a surface: flies him there for as long as the button is held, and he keeps
## the speed when he lets go. On a person: they come to him. Barely an attack, mostly a way to get about.
func _grappendix() -> Move:
	return Move.new("Grappendix", "Hooks a surface, however far away, and flies there while held; let go or jump to fling off. Hook a person and they come to you.") \
		.time(0.2, 0.08).with({"cooldown": 9.0, "reach": 16.0, "reach_min": 4.0, "walk": 1.0, "hold": 0.1, "hold_max": LONGEST, "icon": "GRAPPEN",
			"anim": _SPIT}) \
		.at(0.05, _hook) \
		.after(func(c: Cast) -> void:
			c.f.cooldowns[c.slot] = c.move.cooldown if c.data.get("caught", false) else 0.4 # A miss costs next to nothing.
			c.f.cooldown_full[c.slot] = c.f.cooldowns[c.slot]
			if c.data.get("flew", false):
				c.f.body.play(_FLING)
			if is_instance_valid(c.data.get("rope")):
				_swallow(c.data.rope, c.data.out, 0.2 if c.data.get("yanked", false) else 0.0))


func _hook(c: Cast) -> void:
	var f := c.f
	var eye := f.global_position + Vector3.UP * (height * 0.95 * f.size() + 0.25)
	var way := (c.arena.aim_point(f) - eye).normalized()
	var stop := c.arena.ray(eye, eye + way * FAR)
	var end: Vector3 = stop.position if not stop.is_empty() else eye + way * FAR
	var who: Fighter = null
	for v in c.arena.targets(f):
		var near := Geometry3D.get_closest_point_to_segment(v.center(), eye, end)
		if near.distance_to(v.center()) < v.radius() + 0.45 and (who == null or v.global_position.distance_to(eye) < who.global_position.distance_to(eye)):
			who = v
	c.sound(S + "hook")
	c.data.caught = who != null or not stop.is_empty()
	c.data.out = {"x": 1.0, "who": who, "body": f.body, "last": f.center()} # In a dictionary: whoever leaves the match may be gone before the rope is.
	c.data.rope = _spit(c.data.out, end)
	c.arena.fx.add_child(c.data.rope)
	var lumps: MultiMesh = c.data.rope.multimesh # One after the other, from the belly on: the line itself hangs straight from the start.
	c.data.rope.create_tween().tween_property(lumps, "visible_instance_count", lumps.instance_count, OUT).from(1)
	if not c.data.caught:
		_let_go(f)
		return
	if who:
		c.data.yanked = true
		f.body.play(_YANK)
		var back := f.global_position - who.global_position
		c.hit(who, {"dmg": 0.0, "knock": clampf(back.length() * 1.7, 11.0, 30.0), "lift": 0.34, "dir": back, "melee": false, "sound": S + "flesh"})
		c.fx().burst(who.center(), {"count": 12, "speed": 5.0, "color": FLESH, "add": false, "size": 0.12, "life": 0.5, "gravity": 12.0})
		_let_go(f)
		return
	c.data.flew = true
	f.body.play(_REEL)
	c.fx().burst(end, {"count": 14, "speed": 5.0, "color": FLESH, "add": false, "size": 0.14, "life": 0.5, "gravity": 12.0})
	if c.mine():
		f.mem.hook = end
		f.mem.reel = clampf(f.center().distance_to(end) / 2.0, FAST, FASTEST)
		if f.is_on_floor():
			f.velocity.y = 4.0


## The gut itself, from his belly to `end` or to whoever is on it. out.x: how far out it is, 0-1.
func _spit(out: Dictionary, end: Vector3) -> MultiMeshInstance3D:
	var body: Body = out.body
	var at := body.poser.sk.get_bone_global_rest(body.poser._find("DEF-spine.001")).origin + Vector3(0, 0.02, 0.12)
	var belly := Rope.follow(body, "DEF-spine.001", at)
	var rope := Gut.grow(_gut(), 26, 0.1)
	rope.from = func() -> Vector3:
		if is_instance_valid(out.body) and out.body.is_inside_tree():
			out.last = belly.call()
		return out.last
	rope.to = func() -> Vector3:
		if is_instance_valid(out.who):
			out.end = out.who.center()
		return (out.last as Vector3).lerp(out.get("end", end), out.x)
	return rope


## And back in, after `wait` seconds: somebody hooked is still on their way.
static func _swallow(rope: Node, out: Dictionary, wait: float) -> void:
	var tw := rope.create_tween()
	tw.tween_interval(wait)
	tw.tween_method(func(x: float) -> void: out.x = x, 1.0, 0.0, BACK).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void: Sfx.at(S + "hook", out.last, -9.0, 0.8))
	tw.tween_callback(rope.queue_free)


func _let_go(f: Fighter) -> void:
	if f.is_local and f.cast and f.cast.slot == 1 and not f.cast.released:
		f.arena.release.rpc(f.seat)


## Owner's machine: hanging on the hook, and flying on after letting go.
func drive(f: Fighter, dt: float) -> bool:
	if not (f.mem.has("hook") or f.mem.has("fling")):
		return false
	if f.state != Fighter.S.FREE or f.dodge_t > 0.0 or f._dash_left > 0.0 or f.flag("root") or f._want(Intent.JUMP):
		f.mem.erase("hook")
		f.mem.erase("fling")
		_let_go(f)
		return false
	if f.mem.has("hook"):
		var to: Vector3 = f.mem.hook - f.center()
		if f.cast == null or f.cast.slot != 1 or f.cast.released or to.length() < 2.0:
			f.mem.erase("hook")
			f.mem.fling = true
			_let_go(f)
		else:
			f.velocity += (to.normalized() * REEL * f.mem.reel / FAST + f.intent.move * 12.0 + Vector3.DOWN * Fighter.GRAVITY * 0.35) * dt
			f.velocity = f.velocity.limit_length(f.mem.reel)
	else:
		f.velocity += (f.intent.move * 14.0 + Vector3.DOWN * Fighter.GRAVITY * f.stat("gravity")) * dt
		if f.is_on_floor() or Vector2(f.velocity.x, f.velocity.z).length() < speed:
			f.mem.erase("fling")
	f._fall = f.velocity.y
	return true


static func _gut() -> ArrayMesh:
	var s := SurfaceTool.new()
	var lump := Kit2.ball(0.075)
	lump.radial_segments = 10
	lump.rings = 6
	s.append_from(lump, 0, Transform3D(Basis.from_scale(Vector3(1, 0.85, 1.0)), Vector3.ZERO))
	s.set_material(Kit.matte(FLESH, 0.3))
	return s.commit()


static func _graph() -> Node3D:
	var red := Kit.glow(Color("ff2f3f"), 2.4)
	var n := Node3D.new()
	var at := Vector3(-1.5, 3.4, 0)
	for p: Vector3 in [Vector3(-0.9, 2.5, 0), Vector3(-0.5, 2.9, 0), Vector3(0.0, 1.3, 0), Vector3(0.35, 1.7, 0), Vector3(0.6, 0, 0)]:
		var b := Kit.bar(Vector3(0.14, at.distance_to(p) + 0.08, 0.14), red)
		b.position = (at + p) * 0.5
		b.quaternion = Quaternion(Vector3.UP, (p - at).normalized())
		n.add_child(b)
		at = p
	var tip := Kit.shape(Kit2.tube(0.36, 0.0, 0.6, 4), red)
	tip.position = Vector3(0.6, -0.2, 0)
	tip.rotation.z = PI
	n.add_child(tip)
	return n


## A lump of flesh and steel with teeth all round.
static func _bore_ball() -> Node3D:
	var steel := Kit.matte(Color("b9bec6"), 0.3)
	var n := Kit2.group([Kit2.part(Kit2.ball(0.13), Kit.matte(FLESH, 0.3)), Kit2.part(Kit2.tube(0.136, 0.136, 0.05, 16), steel)])
	for i in 10:
		var way := Vector3(cos(i * TAU / 10.0), 0.0, sin(i * TAU / 10.0))
		var tooth := Kit.shape(Kit2.tube(0.032, 0.0, 0.09, 5), steel)
		tooth.position = way * 0.165
		tooth.quaternion = Quaternion(Vector3.UP, way)
		n.add_child(tooth)
	return n


func dress(f: Fighter, body: Body) -> void:
	var bore := Pistol.arm(f, body, "cerebral_bore", Vector3(0, 0.106, 0.39), {"fire": [5], "free_left": [], "fires_at": BORE_OUT, "jump": 2.2})
	f.set_meta("bore", bore)
	tuck_away(f, "bore_gun", bore.piece)
	f.set_meta("pistol", Pistol.arm(f, body, "parasonic_d2", Vector3(0, 0.071, 0.514), {"free_left": [1, 2, 3, 4, 5], "loose": [_CRASH, _SPIT, _YANK, _REEL, _FLING]}))
	f.set_meta("pistol_gun", f.get_meta("pistol").piece)


# --- As a computer player --------------------------------------------------------------------------------------------

## Room to shoot. Somebody too close gets the jet in the face, or he leaves by the hook; it only pulls people in when they are nearly done.
func habits(f: Fighter, b: Bot) -> void:
	b.keep = Vector2(10.0, 16.0)
	if b.near < 7.5:
		b.go = b.away()
	b.want = {1: 0.0, 2: 6.0 if b.near < 3.0 else 0.0, 4: 1.5 if b.busy(b.goal) else 0.8, 5: 1.2}
	b.from[2] = Vector2(0.0, 4.0)
	b.from[3] = Vector2(0.0, 12.5)
	if b.memo.has("out"):
		_leave(f, b)
	elif b.near < 4.5 and b.can(1) and b.chance(2.5):
		var way := b.away()
		var end := f.arena.ray(f.center(), f.center() + way * 26.0 + Vector3.UP * 7.0)
		if not end.is_empty() and f.center().distance_to(end.position) > 9.0 and b.floor_at(way * 8.0) and b.floor_at((end.position - f.global_position) * Vector3(0.85, 0, 0.85), 20.0):
			b.memo.out = end.position
			b.memo.out_till = f.arena.clock + 1.6
	elif b.far > 6.0 and Bot.life(b.goal) < 0.3:
		b.want[1] = 1.0


## Looks where the hook should go, throws it, and hangs on.
func _leave(f: Fighter, b: Bot) -> void:
	var there: Vector3 = b.memo.out
	if f.arena.clock > float(b.memo.out_till) or f.center().distance_to(there) < 4.0:
		b.memo.erase("out")
		return
	b.look = there
	b.go = ((there - f.global_position) * Vector3(1, 0, 1)).normalized()
	b.tilt = 1.0
	if b.doing(1):
		b.hold = Intent.SPECIAL
	elif f.aim().angle_to(there - f.center()) < 0.15:
		b.want[1] = 60.0
		b.anywhere = [1]
