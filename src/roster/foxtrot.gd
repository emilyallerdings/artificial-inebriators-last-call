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
## The Grappendix: how far it reaches (m), how hard it pulls (m/s2), top speed (m/s), how long it lasts (s).
const FAR := 250.0 ## From one end of any map to the other.
const REEL := 48.0
const FAST := 26.0
const FASTEST := 62.0 ## The farther away it holds, the faster he goes: he is there in about two seconds.
const LONGEST := 6.0


func setup() -> void:
	guest("MT FOXTROT", "The gig economy has a body count.", "Shooter", Weight.MEDIUM, Color("ff3fd0"), 1.8, 0.42)
	stance = GUN
	attack = [_pistol()]
	special = _grappendix()
	trick = Arts.hear(Arts.rise("Gunkboosters", "Jumps on a jet of biological waste. Don't stand under it.", "GUNK", 5.5, 16.0, {"dmg": 8.0}), S + "boost") \
		.every(0.1, 0.06, 6, func(c: Cast, _i: int) -> void: c.fx().burst(c.f.global_position, {"count": 7, "dir": Vector3.DOWN, "spread": 24.0, "speed": 9.0, "color": Color(0.5, 0.85, 0.2, 0.9), "add": false, "size": 0.26, "life": 0.6, "gravity": 14.0, "grow": 0.6}))
	power = Arts.hear(Arts.fall("Stock Market Crash", "The line goes down, onto somebody.", "CRASH", 8.0, {"made": _graph, "color": Color("ff2f3f"), "radius": 3.4, "lead": 0.75, "far": 16.0, "noise": S + "sad_trombone"},
		{"dmg": 12.0, "knock": 15.0, "word": "BANKRUPT", "buff": ["broke", 3.0, {"damage": 0.75}]}), S + "elevator_bell", 0.1)
	gadget = Arts.wield(_cerebral_bore(), "bore_gun", "pistol_gun")
	ult = Arts.shout(Arts.tune(Arts.ult(Arts.pulse("CEO Mindset", "Gravity is for employees: everybody floats, and he hits harder.", "CEO", 0.0, 13.0, {"through": true, "dmg": 16.0, "knock": 13.0, "lift": 0.95,
		"buff": ["weightless", 5.0, {"gravity": 0.2, "speed": 0.7, "color": Color("ff3fd0")}]})), "ult_cruelty", 6.0), "CEO MINDSET", 0.0, 1.4) \
		.at(0.2, func(c: Cast) -> void:
			c.f.buff("mindset", 6.0, {"damage": 1.5, "haste": 2.0, "speed": 1.3, "color": Color("ffe04a")})
			c.sound(S + "jackpot"))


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
		.with({"cooldown": 8.0, "reach": 20.0, "reach_min": 2.0, "walk": 0.55, "icon": "BORE"}) \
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
	var n: int = s.get_meta("n", 0) + 1
	s.set_meta("n", n)
	var fx := s.cast.arena.fx
	var at := s.global_position
	var out: Vector3 = s.get_meta("way_in", Vector3.UP)
	if n % 6 == 0 and s.owner_f.is_local:
		s.cast.arena.report_hit(s.owner_f, v, {"dmg": 0.6, "knock": 0.0, "stun": 0.0, "melee": false, "flurry": true, "quiet": true}, out)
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
			"anim": Clip.make(LONGEST + 0.4, [[0.0, {}], [0.05, {"chest": [4, 24], "arm_l": [92, -4], "fore_l": 6, "fist_l": 0.3}], [LONGEST + 0.3, {"chest": [4, 24], "arm_l": [100, -4], "fore_l": 6, "fist_l": 0.6}, "line"], [LONGEST + 0.4, {}]])}) \
		.at(0.05, _hook) \
		.after(func(c: Cast) -> void:
			c.f.cooldowns[c.slot] = c.move.cooldown if c.data.get("caught", false) else 0.4 # A miss costs next to nothing.
			c.f.cooldown_full[c.slot] = c.f.cooldowns[c.slot]
			if is_instance_valid(c.data.get("rope")):
				c.data.rope.queue_free())


func _hook(c: Cast) -> void:
	var f := c.f
	var eye := f.global_position + Vector3.UP * (height * 0.95 * f.size() + 0.25)
	var way := (c.arena.aim_point(f) - eye).normalized()
	var stop := c.arena.ray(eye, eye + way * FAR)
	var end: Vector3 = stop.position if not stop.is_empty() else eye + way * FAR
	var who: Fighter = null
	for v in c.arena.enemies(f):
		var near := Geometry3D.get_closest_point_to_segment(v.center(), eye, end)
		if near.distance_to(v.center()) < v.radius() + 0.45 and (who == null or v.global_position.distance_to(eye) < who.global_position.distance_to(eye)):
			who = v
	c.sound(S + "hook")
	c.data.caught = who != null or not stop.is_empty()
	var hand := Rope.follow(f.body, "DEF-hand.L", f.body.poser.sk.get_bone_global_rest(f.body.poser._find("DEF-hand.L")).origin)
	var rope := Rope.make(_gut(), 26, 0.1)
	rope.from = hand
	rope.taut = true
	rope.to = func() -> Vector3: return who.center() if is_instance_valid(who) else end
	c.arena.fx.add_child(rope)
	c.data.rope = rope
	if not c.data.caught:
		_let_go(f)
		return
	if who:
		c.sound(S + "flesh")
		var back := f.global_position - who.global_position
		c.hit(who, {"dmg": 0.0, "knock": clampf(back.length() * 1.7, 11.0, 30.0), "lift": 0.34, "dir": back, "melee": false, "sound": S + "flesh"})
		c.fx().burst(who.center(), {"count": 12, "speed": 5.0, "color": FLESH, "add": false, "size": 0.12, "life": 0.5, "gravity": 12.0})
		_let_go(f)
		return
	c.fx().burst(end, {"count": 14, "speed": 5.0, "color": FLESH, "add": false, "size": 0.14, "life": 0.5, "gravity": 12.0})
	if c.mine():
		f.mem.hook = end
		f.mem.reel = clampf(f.center().distance_to(end) / 2.0, FAST, FASTEST)
		if f.is_on_floor():
			f.velocity.y = 4.0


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
	f.set_meta("pistol", Pistol.arm(f, body, "parasonic_d2", Vector3(0, 0.071, 0.514), {"free_left": [1, 2, 3, 4, 5]}))
	f.set_meta("pistol_gun", f.get_meta("pistol").piece)
