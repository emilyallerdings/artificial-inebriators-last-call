extends RefCounted
## What can be in the 360 noscoper's care package. The crate is drawn with the dice of the move, which fall the same on every machine; from then on
## the move is the streak itself. His own machine steers, aims and decides what is hit, and tells the others where something went off.

const Arsenal := preload("res://src/roster/parts/arsenal.gd")
const Arts := preload("res://src/roster/parts/guest_arts.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const Aftermath := preload("res://src/fx/aftermath.gd")
const S := "sfx/trickshot/"

enum { SENTRY, MISSILE, CHOPPER, CAR, WONDER, NUKE }
const NAMES := ["SENTRY GUN", "PREDATOR MISSILE", "CHOPPER GUNNER", "RC BOMB BUGGY", "WUNDERWAFFLE", "TACTICAL NUKE"]
const OUTDOORS := {SENTRY: 0.196, MISSILE: 0.196, CHOPPER: 0.196, CAR: 0.196, WONDER: 0.196, NUKE: 0.02} ## How likely each is.
const INDOORS := {SENTRY: 0.327, CAR: 0.327, WONDER: 0.326, NUKE: 0.02} ## Nothing that has to come through the roof.

const GUARD_IN := 15.0 ## How far the sentry gun sees, in metres.
const GUARD_OUT := 30.0
const GUARD_ARC := 100.0 ## Degrees, all of it.
const GUARD_FOR := 30.0 ## Also when he is knocked out meanwhile.
const GUARD_LIFE := 150.0
const GUARD_DMG := 3.0
const GUARD_EVERY := 0.1

const MISSILE_NEAR := 2.8 ## Metres round the spot where it does 65.
const MISSILE_FAR := 7.0 ## ...and 20.
const MISSILE_UP := 85.0

const HIGH := 35.0 ## The helicopter, over the middle of the map.
const HIGHER := {"valhalla": 10.0} ## So much more where it would fly through a mountain.
const COMES := 3.0 ## Seconds until it is there. He can shoot on the way...
const STAYS := 12.0 ## ...so he has it for fifteen in all.
const GOES := 6.0
const CHOPPER_LIFE := 15.0
const SHELL_EVERY := 0.25
const SHELL_DMG := 8.5
const SHELL_WIDE := 2.9

const CAR_FOR := 20.0
const CAR_DMG := 80.0
const CAR_WIDE := 5.0
const CAR_SPEED := 15.0

const NUKE_AFTER := 5.0
const NUKE_WAITS := 120.0 ## Seconds he can keep it before it goes off by itself.

const TICK := -2.0 ## How loud a hit ticks that only he hears, in dB.

static var _moves := {}


## The move on the button. Its first tick turns it into whatever is in the crate.
static func package(call: Clip) -> Move:
	_moves = {SENTRY: _sentry(call), MISSILE: _missile(), CHOPPER: _chopper(), CAR: _car(), WONDER: _wonder(call), NUKE: _nuke(call)}
	return Move.new("Care Package", "A killstreak out of a crate, and nobody knows which: a sentry gun, a Predator missile, a chopper gunner, an RC bomb buggy, a Wunderwaffle or a tactical nuke. One crate in fifty is the nuke. Indoors there is no missile and no chopper.") \
		.time(1.0, 1.0).with({"walk": 0.5, "tough": true, "reach": 45.0, "icon": "CARE", "anim": call}) \
		.at(0.0, func(c: Cast) -> void:
			var pool := INDOORS if c.arena.map.indoors else OUTDOORS
			var all := 0.0
			for k: int in pool:
				all += pool[k]
			var x := c.rng.randf() * all
			var what: int = NUKE
			for k: int in pool:
				x -= pool[k]
				if x < 0.0:
					what = k
					break
			what = c.f.mem.get("in_the_crate", what) # For checks.
			c.data.streak = what
			c.move = _moves[what]
			if c.move.anim:
				c.f.body.play(c.move.anim)
			c.f.mem.got = [what, c.arena.clock]
			c.sound("care_package", 1.0)
			c.sound("streak", -4.0)
			c.sound("killstreak", 0.0)
			load("res://src/roster/parts/streak_name.gd").show_(c.f, what) # Not preloaded: it needs the names in here.
			_crate(c))


## It drops beside him, bursts open and is gone.
static func _crate(c: Cast) -> void:
	var n := Arsenal.crate()
	c.fx().add_child(n)
	var at := Kit.floor_at(c.arena, c.f.global_position + Basis(Vector3.UP, c.f.intent.yaw) * Vector3(1.3, 0.3, -0.3))
	n.global_position = at + Vector3.UP * 5.0
	n.rotation.y = c.rng.randf() * TAU
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", at, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		c.arena.fx.dust(at, 12)
		Sfx.at(S + "crate", at, 0.0))
	tw.tween_interval(0.35)
	tw.tween_property(n, "scale", Vector3(1.25, 0.02, 1.25), 0.12)
	tw.tween_callback(func() -> void:
		c.arena.fx.burst(at + Vector3.UP * 0.4, {"count": 16, "speed": 5.0, "color": Color("55603a"), "add": false, "size": 0.12, "life": 0.6, "gravity": 14.0})
		n.queue_free())


# --- Shared ----------------------------------------------------------------------------------------------------------

static func _fires(f: Fighter) -> bool:
	return f.intent.held & Intent.ATTACK != 0


## Over what the big ones come: the middle of the map, or of the people he is after where a map is so large that they can be anywhere.
static func _middle(f: Fighter) -> Vector3:
	var map := f.arena.map
	var sum := Vector3.ZERO
	if map.fixed:
		for p in map.spawns:
			sum += p
		return sum / maxf(map.spawns.size(), 1.0)
	var foes := f.arena.enemies(f)
	if not map.roams or foes.is_empty():
		return map.middle
	# Not the middle between two fights, where nobody is: the one with the most people close by.
	var best := foes[0]
	var most := -1
	for v in foes:
		var n := foes.filter(func(o: Fighter) -> bool: return o.global_position.distance_to(v.global_position) < 30.0).size()
		if n > most:
			most = n
			best = v
	var near := foes.filter(func(o: Fighter) -> bool: return o.global_position.distance_to(best.global_position) < 30.0)
	for v: Fighter in near:
		sum += v.global_position
	return sum / near.size()


## Where he was looking before something else took over his eyes.
static func _borrow_eyes(c: Cast, pitch: float) -> void:
	c.data.eyes = [c.f.intent.yaw, c.f.intent.pitch]
	if c.f.pad:
		c.f.pad.intent.pitch = pitch
	if c.f.is_local:
		c.f.intent.pitch = pitch


static func _give_back_eyes(c: Cast) -> void:
	c.f.cooldowns[0] = 0.35 # The trigger he pulled for this isn't meant for the pistols.
	if c.data.has("eyes") and c.f.is_local and c.f.alive():
		for i: Intent in [c.f.intent, c.f.pad.intent if c.f.pad else c.f.intent]:
			i.yaw = c.data.eyes[0]
			i.pitch = c.data.eyes[1]


## Owner's machine: everybody round a point once, hard or not so hard. rings: [[metres, damage, knock], ...], the inner ones first.
static func _bang(f: Fighter, at: Vector3, rings: Array, o: Dictionary, slot := 3) -> void:
	if not f.is_local:
		return
	for v in f.arena.enemies(f):
		if v.untouchable():
			continue
		var far := v.center().distance_to(at) - v.radius()
		for r: Array in rings:
			if far > float(r[0]):
				continue
			if far < 1.2 or not f.arena.wall_between(at + Vector3.UP * 0.4, v.center()):
				var h := o.duplicate()
				h.merge({"dmg": r[1], "knock": r[2], "melee": false}, true)
				f.arena.report_hit(f, v, h, v.center() - at, slot, int(o.get("id", 0)))
			break
	f.arena.whack(f, at, float(rings[-1][0]) * 0.8, {"dmg": rings[0][1], "dir": Vector3.UP, "from_shot": true})


## The hitmarker, once for everybody hit at the same moment. With `afar` what hits is a long way from his body: then only he hears it.
static func tick(f: Fighter, afar: bool) -> void:
	if f.arena.clock - f.mem.get("ticked", -1.0) < 0.05:
		return
	f.mem.ticked = f.arena.clock
	if not afar and eye(f) == "":
		Sfx.at(S + "hitmarker_new", f.center(), 0.0)
	elif f.is_local and f.bot == null:
		Sfx.ui(S + "hitmarker_new", TICK, &"Sfx")


## The nuke knocks people out without hitting them: one tick for each, after the first bang.
static func _count_them(f: Fighter) -> void:
	if not f.is_local or f.bot != null:
		return
	var tw := f.arena.create_tween().set_ignore_time_scale(true)
	tw.tween_interval(0.35)
	for v: Fighter in f.arena.fighters:
		if v == f or f.team >= 0 and v.team == f.team:
			continue
		tw.tween_callback(func() -> void:
			if is_instance_valid(v) and not v.alive():
				Sfx.ui(S + "hitmarker_new", TICK + 3.0, &"Sfx"))
		tw.tween_interval(0.12)


## A fighter his computer player goes for with whatever it has in the air, near a point.
static func _prey(f: Fighter, at: Vector3) -> Fighter:
	var best: Fighter = null
	for v in f.arena.enemies(f):
		if not v.flag("unseen") and (best == null or v.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = v
	return best


static func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	var c := f.cast
	if c == null or c.slot != 3:
		return
	match what:
		"placed": _place(c, a, b.x)
		"missile": _missile_lands(c, a)
		"shell": _shell(c, a, b)
		"nuke": _nuke_comes(c)
		"car":
			var t: Thing = c.data.get("car")
			if is_instance_valid(t):
				t.global_position = a
				t.finish()


# --- 1: the sentry gun -----------------------------------------------------------------------------------------------

## He carries it in front of him, and a yellow picture of it shows where it would stand, until he presses the trigger.
static func _sentry(call: Clip) -> Move:
	return Move.new("Sentry Gun", "").time(16.0, 16.0).with({"walk": 0.8, "tough": true, "reach": 20.0, "icon": "SENTRY", "anim": call}) \
		.at(0.55, func(c: Cast) -> void:
			c.data.hands = "sentry"
			var n := Node3D.new()
			c.data.ghost = n
			c.data.paint = Kit2.light_mat(Color("ffd21a"), 0.9, 0.5)
			n.add_child(Arsenal.sentry(c.data.paint))
			n.add_child(_fan(GUARD_IN if c.arena.map.indoors else GUARD_OUT))
			c.fx().add_child(n)) \
		.during(0.55, 15.9, func(c: Cast, _dt: float) -> void:
			var f := c.f
			var ghost: Node3D = c.data.get("ghost")
			if ghost == null:
				return
			var at := f.global_position + c.flat() * 2.0 + c.flat().cross(Vector3.UP) * 1.0 # To the right, where his own back does not hide it.
			var hit := c.arena.ray(at + Vector3.UP * 1.4, at + Vector3.DOWN * 1.6)
			var good: bool = not hit.is_empty() and hit.normal.y > 0.7 and not c.arena.wall_between(f.center(), at + Vector3.UP * 0.9)
			at = hit.position if not hit.is_empty() else at
			ghost.global_position = at + Vector3.UP * 0.02
			ghost.rotation.y = f.intent.yaw
			(c.data.paint as StandardMaterial3D).albedo_color = Color(0.9, 0.74, 0.1, 0.5) if good else Color(0.95, 0.1, 0.05, 0.5)
			c.data.good = good
			if c.mine() and not c.data.has("sent"):
				var now := _fires(f)
				var pressed: bool = now and not c.data.get("was", true)
				c.data.was = now
				if good and (pressed or f.bot != null and c.t > 0.9 or c.t > 15.7):
					c.data.sent = true
					c.arena.tell.rpc(f.seat, "placed", at, Vector3(f.intent.yaw, 0, 0))) \
		.after(func(c: Cast) -> void:
			c.f.cooldowns[0] = 0.35
			if is_instance_valid(c.data.get("ghost")):
				(c.data.ghost as Node3D).queue_free())


## What it will watch over: a slice of yellow light on the floor. Its edges say which way, not how far.
static func _fan(far: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := deg_to_rad(GUARD_ARC * 0.5)
	var r := minf(far, 7.0)
	var p := func(a: float, d: float) -> Vector3: return Vector3(sin(a) * d, 0.04, -cos(a) * d)
	for i in 20:
		var a := lerpf(-half, half, i / 20.0)
		var b := lerpf(-half, half, (i + 1) / 20.0)
		for x: Array in [[a, 0.5, 0.5], [b, 0.5, 0.5], [b, r, 0.0], [a, 0.5, 0.5], [b, r, 0.0], [a, r, 0.0]]:
			st.set_color(Color(1.0, 0.82, 0.1, x[2]))
			st.add_vertex(p.call(x[0], x[1]))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	return Kit.shape(st.commit(), m)


static func _place(c: Cast, at: Vector3, yaw: float) -> void:
	var gun := Arsenal.sentry()
	var far := GUARD_IN if c.arena.map.indoors else GUARD_OUT
	var th := c.thing({"at": at, "look": gun, "life": GUARD_FOR, "health": GUARD_LIFE, "stays": true, "wide": 0.9, "tick": _guard.bind(yaw, far), "end": func(t: Thing) -> void:
		t.cast.arena.fx.explosion(t.global_position + Vector3.UP * 0.7, 1.6, Color("ffb04a"))
		Sfx.at("explosion", t.global_position, -4.0, 1.2)})
	th.rotation.y = yaw
	th.reset_physics_interpolation()
	c.arena.fx.dust(at, 10)
	c.arena.fx.ring(at + Vector3.UP * 0.05, 1.4, Color("ffd21a"), 0.4)
	Sfx.at(S + "crate", at, 0.0, 1.2)
	Sfx.at(S + "sentry_up", at, 1.0)
	c.finish()


## Looks about, beeps when it sees somebody, spins up, and doesn't stop until they are gone.
static func _guard(th: Thing, dt: float, yaw: float, far: float) -> void:
	if th.age < 0.9:
		return
	var f := th.cast.f
	var head: Node3D = th.look.get_node("Head")
	var eye := head.global_position
	var prey: Fighter = null
	for v in f.arena.enemies(f):
		var to := v.center() - eye
		if v.flag("unseen") or v.untouchable() or to.length() > far or absf(angle_difference(yaw, atan2(-to.x, -to.z))) > deg_to_rad(GUARD_ARC * 0.5) or f.arena.wall_between(eye, v.center()):
			continue
		if prey == null or to.length() < prey.center().distance_to(eye):
			prey = v
	var spin: float = th.mem.get("spin", 0.0)
	if prey:
		if not th.mem.get("sees", false):
			Sfx.at(S + "sentry_sees", eye, 1.0)
		var to := prey.center() - eye
		var want := Vector2(angle_difference(yaw, atan2(-to.x, -to.z)), atan2(to.y, Vector2(to.x, to.z).length()))
		head.rotation.y = rotate_toward(head.rotation.y, want.x, dt * 6.0)
		head.rotation.x = rotate_toward(head.rotation.x, clampf(want.y, -0.9, 0.9), dt * 4.0)
		spin = move_toward(spin, 1.0, dt * 3.0)
		th.mem.wait = th.mem.get("wait", 0.0) - dt
		if spin >= 1.0 and th.mem.wait <= 0.0 and absf(angle_difference(head.rotation.y, want.x)) < 0.14:
			th.mem.wait = GUARD_EVERY
			var tip := head.to_global(Vector3(0, 0.02, -0.85))
			f.arena.fx.beam(tip, prey.center() + Vector3(randf_range(-0.25, 0.25), randf_range(-0.4, 0.4), randf_range(-0.25, 0.25)), Color("ffd98a"), 0.035, 0.05)
			f.arena.fx.burst(tip, {"count": 2, "dir": tip - eye, "spread": 12.0, "speed": 5.0, "color": Color(3.0, 2.0, 0.8), "size": 0.22, "life": 0.06, "gravity": 0.0})
			Sfx.at(S + "sentry_shot", tip, -2.0)
			if f.is_local:
				f.arena.report_hit(f, prey, {"dmg": GUARD_DMG, "knock": 1.5, "melee": false, "tag": "sentry", "flurry": true, "drops": true}, to, -1, hash(th.key))
	else: # To and fro.
		head.rotation.y = rotate_toward(head.rotation.y, sin(th.age * 0.9) * deg_to_rad(GUARD_ARC * 0.42), dt * 1.4)
		head.rotation.x = rotate_toward(head.rotation.x, -0.06, dt)
		spin = move_toward(spin, 0.0, dt * 1.2)
	th.mem.sees = prey != null
	th.mem.spin = spin
	(head.get_node("Barrels") as Node3D).rotation.z += spin * dt * 34.0


# --- 2: the missile --------------------------------------------------------------------------------------------------

static func _missile() -> Move:
	return Move.new("Predator Missile", "").time(16.0, 16.0).with({"walk": 0.0, "turn": false, "tough": true, "reach": 45.0, "icon": "PRED"}) \
		.at(0.02, func(c: Cast) -> void: c.data.hands = "remote") \
		.at(0.7, func(c: Cast) -> void:
			var away := c.flat()
			_borrow_eyes(c, -1.12)
			var mid := _middle(c.f)
			var from := mid.lerp(c.f.global_position, 0.4) - away * 34.0
			from.y = mid.y + MISSILE_UP
			c.data.missile = c.thing({"at": from, "look": Arsenal.missile(1.3), "life": 14.0, "sync": true, "tick": _missile_flies})
			var hum := _loop(c.data.missile, "missile", 60.0, 160.0)
			hum.volume_db = 4.0
			Sfx.at("sfx/cyborg/ult_launch", from, 2.0)) \
		.after(_give_back_eyes)


static func _missile_flies(th: Thing, dt: float) -> void:
	var c := th.cast
	var f := c.f
	if f.cast != c: # He isn't there any more to steer it.
		th.call_off()
		return
	if c.mine():
		var way := f.aim()
		if f.bot:
			var prey := _prey(f, th.global_position + Vector3.DOWN * MISSILE_UP)
			var want := ((prey.global_position + prey.velocity * 0.4 if prey else _middle(c.f)) - th.global_position).normalized()
			var have: Vector3 = th.velocity.normalized() if th.velocity.length() > 1.0 else Vector3(0.0, -1.0, 0.01).normalized()
			way = have.slerp(want, 1.0 - exp(-dt * (0.6 + 0.35 * f.bot.level)))
			th.mem.fast = th.age > 1.6
		elif _fires(f) and th.age > 0.3:
			th.mem.fast = true
		way.y = minf(way.y, -0.12) # It never goes up again.
		th.velocity = way.normalized() * (62.0 if th.mem.get("fast", false) else 27.0)
	var from := th.global_position
	var to := from + th.velocity * dt
	th.global_position = to
	if th.velocity.length() > 1.0:
		th.look.look_at(to + th.velocity, Vector3.UP if absf(th.velocity.normalized().y) < 0.98 else Vector3.FORWARD)
	c.arena.fx.smoke(from, 0.35, Color(0.85, 0.85, 0.85, 0.4), 1, 0.9)
	if not c.mine() or c.data.has("hit"):
		return
	var wall := c.arena.ray_from_above(from, to)
	var at := to
	var lands := not wall.is_empty() or th.life < 0.1 or to.y < c.arena.map.kill_y
	if not wall.is_empty():
		at = wall.position + wall.normal * 0.2
	for v in c.arena.enemies(f):
		var near := Geometry3D.get_closest_point_to_segment(v.center(), from, to)
		if near.distance_to(v.center()) < v.radius() + 0.7:
			at = near
			lands = true
	if lands:
		c.data.hit = true
		c.arena.tell.rpc(f.seat, "missile", at, Vector3.ZERO)


static func _missile_lands(c: Cast, at: Vector3) -> void:
	var t: Variant = c.data.get("missile")
	if is_instance_valid(t):
		t.finish()
	_boom(c.arena, at, MISSILE_FAR)
	_bang(c.f, at, [[MISSILE_NEAR, 65.0, 28.0], [MISSILE_FAR, 20.0, 18.0]], {"lift": 0.55, "sound": "", "tag": "missile", "id": c.id})
	c.finish()


static func _boom(arena: Arena, at: Vector3, wide: float) -> void:
	arena.fx.explosion(at + Vector3.UP * 0.4, wide * 0.8, Color("ffae4a"))
	arena.fx.ring(at + Vector3.UP * 0.15, wide, Color("ffd9a0"), 0.5)
	arena.fx.smoke(at + Vector3.UP, wide * 0.6, Color(0.16, 0.15, 0.14, 0.6), 20, 1.8)
	Sfx.at("sfx/cyborg/boom", at, 4.0)


# --- 3: the helicopter -----------------------------------------------------------------------------------------------

## He is in it for as long as it flies: nobody sees him or gets at him, only at the helicopter.
static func _chopper() -> Move:
	return Move.new("Chopper Gunner", "").time(COMES + STAYS, COMES + STAYS).with({"walk": 0.0, "turn": false, "tough": true, "reach": 45.0, "icon": "CHOPPER"}) \
		.at(0.02, func(c: Cast) -> void:
			c.data.hands = "remote"
			var a := c.rng.randf() * TAU
			var mid := _middle(c.f)
			c.data.chopper = c.thing({"at": _flight(c.arena.map, mid, a, 0.0), "look": Arsenal.gunship(), "life": COMES + STAYS + GOES, "health": CHOPPER_LIFE, "wide": 4.6, "sky": true, "tick": _chopper_flies.bind(mid, a), "end": _chopper_ends})
			_loop(c.data.chopper, "chopper", 45.0, 320.0).volume_db = 5.0
			c.arena.announced.emit("ENEMY CHOPPER INBOUND", Color("ff6b4a"))) \
		.at(0.8, func(c: Cast) -> void:
			c.fx().smoke(c.f.center(), 0.9, Color(0.8, 0.8, 0.85, 0.5), 12, 0.6)
			c.f.buff("In the chopper", COMES + STAYS + 1.0, {"only": c.f.seat, "unseen": true, "vanish": true, "frozen": true})
			_borrow_eyes(c, -0.75)) \
		.during(0.8, COMES + STAYS, _chopper_guns) \
		.after(func(c: Cast) -> void:
			c.f.unbuff("In the chopper")
			_give_back_eyes(c)
			if c.f.alive() and c.t > 0.8:
				c.f.safe = maxf(c.f.safe, 0.6)
				c.fx().smoke(c.f.center(), 0.9, Color(0.8, 0.8, 0.85, 0.5), 12, 0.6))


static func _round(map: ArenaMap) -> float:
	return clampf(map.size * 0.8, 20.0, 36.0)


## Where it is at a time: in from far away, round and round, and off again.
static func _flight(map: ArenaMap, over: Vector3, a: float, t: float) -> Vector3:
	var turn := func(x: float) -> Vector3: return Vector3(cos(a + x), 0, sin(a + x)) * _round(map)
	var ahead := func(x: float) -> Vector3: return Vector3(-sin(a + x), 0, cos(a + x))
	var mid := over + Vector3.UP * (HIGH + float(HIGHER.get(Game.rules.map, 0.0)))
	const RATE := 0.5 # Half round the map in six seconds.
	if t < COMES: # Along the tangent, onto the circle.
		var left := COMES - t
		return mid + turn.call(0.0) - ahead.call(0.0) * (left * _round(map) * RATE + 6.0 * left * left) + Vector3.UP * left * 1.5
	if t < COMES + STAYS:
		return mid + turn.call((t - COMES) * RATE)
	var x := t - COMES - STAYS
	return mid + turn.call(STAYS * RATE) + ahead.call(STAYS * RATE) * (x * _round(map) * RATE + 7.0 * x * x) + Vector3.UP * x * 3.0


static func _chopper_flies(th: Thing, dt: float, over: Vector3, a: float) -> void:
	var map := th.cast.arena.map
	var at := _flight(map, over, a, th.age)
	var next := _flight(map, over, a, th.age + 0.1)
	th.global_position = at
	th.velocity = (next - at) / 0.1
	var level := th.velocity * Vector3(1, 0, 1)
	var speed := level.length()
	th.look.basis = Basis.looking_at(level.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, -clampf(speed * 0.006, 0.0, 0.3)) * Basis(Vector3.BACK, -0.1)
	(th.look.get_node("Rotor") as Node3D).rotation.y += dt * 31.0
	(th.look.get_node("TailRotor") as Node3D).rotation.x += dt * 43.0
	(th.look.get_node("Chin") as Node3D).global_basis = Basis.from_euler(Vector3(th.cast.f.intent.pitch, th.cast.f.intent.yaw, 0))
	if th.health < CHOPPER_LIFE * 0.5 and randf() < 0.3:
		th.cast.arena.fx.smoke(at, 0.9, Color(0.1, 0.1, 0.1, 0.6), 2, 1.6)


static func gun_at(th: Thing) -> Vector3:
	return th.global_position + Vector3.DOWN * 1.9


static func _chopper_guns(c: Cast, dt: float) -> void:
	var th: Variant = c.data.get("chopper")
	if not is_instance_valid(th) or not c.mine():
		return
	c.data.wait = c.data.get("wait", 0.0) - dt
	var f := c.f
	var from := gun_at(th)
	var fires := _fires(f)
	if f.bot:
		var prey := _prey(f, c.data.get("spot", _middle(c.f)))
		fires = prey != null and c.t > COMES * 0.7 and fmod(c.t, 3.0) < 1.9
		if prey:
			var secs := from.distance_to(prey.global_position) / 130.0
			var want := prey.global_position + prey.velocity * secs
			var spot: Vector3 = c.data.get("spot", want + Vector3(6, 0, 4))
			c.data.spot = spot.lerp(want, 1.0 - exp(-dt * (0.8 + 0.5 * f.bot.level)))
			f.intent.look_toward(c.data.spot - from, 1.0)
	if not fires or c.data.wait > 0.0:
		return
	c.data.wait = SHELL_EVERY
	var way := f.aim() + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.007
	if way.y > -0.05:
		return
	var hit := c.arena.ray_from_above(from, from + way.normalized() * 240.0)
	c.arena.tell.rpc(f.seat, "shell", from, hit.position if not hit.is_empty() else from + way.normalized() * 240.0)


## A streak of light on its way down, and a small explosion where it ends.
static func _shell(c: Cast, from: Vector3, at: Vector3) -> void:
	var streak := Kit.bar(Vector3(0.16, 0.16, 3.2), Kit.glow(Color("ffc46a"), 5.0))
	var secs := maxf(from.distance_to(at) / 130.0, 0.05)
	Sfx.at(S + "chopper_gun", from, 6.0)
	var th := c.thing({"at": from, "look": Kit2.group([streak]), "life": secs, "tick": func(t: Thing, _dt: float) -> void: t.global_position = from.lerp(at, clampf(t.age / secs, 0.0, 1.0)),
		"end": func(t: Thing) -> void:
			t.cast.arena.fx.explosion(at + Vector3.UP * 0.2, 1.5, Color("ffb35a"))
			t.cast.arena.fx.dust(at, 6)
			Sfx.at("explosion", at, -5.0, 1.3)
			_bang(t.cast.f, at, [[SHELL_WIDE, SHELL_DMG, 5.0]], {"tag": "chopper", "sound": "", "flurry": true, "drops": true, "id": t.cast.id}, -1)})
	th.look.look_at(at, Vector3.UP if absf((at - from).normalized().y) < 0.98 else Vector3.FORWARD)


## Shot down: it burns, turns and falls behind the map. Otherwise it has simply flown away.
static func _chopper_ends(th: Thing) -> void:
	var arena := th.cast.arena
	if th.health > 0.0:
		return
	var wreck := Arsenal.gunship()
	arena.fx.add_child(wreck)
	wreck.global_transform = th.look.global_transform
	var from := th.global_position
	var go := th.velocity.limit_length(16.0)
	arena.fx.explosion(from, 6.0, Color("ffae4a"))
	Sfx.at("sfx/cyborg/boom", from, 8.0)
	arena.announced.emit("CHOPPER DOWN", Color("ffd23a"))
	var turn := wreck.global_basis
	var tw := wreck.create_tween()
	tw.tween_method(func(t: float) -> void:
		wreck.global_position = from + go * t + Vector3.DOWN * 9.0 * t * t
		wreck.global_basis = Basis(Vector3.UP, t * t * 2.2) * turn * Basis(Vector3.BACK, t * 0.5)
		if randf() < 0.5:
			arena.fx.smoke(wreck.global_position, 1.6, Color(0.08, 0.08, 0.08, 0.7), 2, 2.0), 0.0, 2.3, 2.3)
	tw.tween_callback(func() -> void:
		arena.fx.explosion(wreck.global_position, 6.0, Color("ffae4a"))
		Sfx.at("sfx/cyborg/boom", wreck.global_position, 4.0)
		wreck.queue_free())
	if th.cast.f.cast == th.cast:
		th.cast.finish()


# --- 4: the little car -----------------------------------------------------------------------------------------------

static func _car() -> Move:
	return Move.new("RC Bomb Buggy", "").time(CAR_FOR + 1.5, CAR_FOR + 1.5).with({"walk": 0.0, "turn": false, "tough": true, "reach": 30.0, "icon": "RC Bomb Buggy"}) \
		.at(0.02, func(c: Cast) -> void:
			c.data.hands = "remote"
			c.f.buff("Driving", CAR_FOR + 2.0, {"only": c.f.seat})) \
		.at(0.5, func(c: Cast) -> void:
			var at := c.f.global_position + c.flat() * 1.2
			if c.arena.wall_between(c.f.center(), at + Vector3.UP * 0.4):
				at = c.f.global_position
			var th := c.thing({"at": Kit.floor_at(c.arena, at) + Vector3.UP * 0.05, "look": Arsenal.rc_car(), "scale": 1.35, "life": CAR_FOR, "health": 6.0, "wide": 0.7, "sync": true, "tick": _car_drives, "end": _car_ends})
			c.data.car = th
			th.mem.yaw = c.f.intent.yaw
			th.look.rotation.y = c.f.intent.yaw
			_borrow_eyes(c, -0.2)
			var hum := _loop(th, "rc", 9.0, 60.0)
			hum.volume_db = -4.0
			th.mem.hum = hum
			if c.mine():
				var b := CharacterBody3D.new()
				var s := CollisionShape3D.new()
				var ball := SphereShape3D.new()
				ball.radius = 0.22
				s.shape = ball
				s.position.y = 0.22
				b.add_child(s)
				b.collision_layer = 0
				b.collision_mask = 1 | 4
				b.floor_max_angle = deg_to_rad(55.0)
				b.floor_snap_length = 0.3
				b.top_level = true
				th.add_child(b)
				b.global_position = th.global_position
				th.mem.body = b) \
		.after(func(c: Cast) -> void:
			var t: Variant = c.data.get("car")
			if is_instance_valid(t) and not t._over:
				t.call_off()
			c.f.unbuff("Driving")
			_give_back_eyes(c))


static func _car_drives(th: Thing, dt: float) -> void:
	var c := th.cast
	var f := c.f
	if c.mine():
		var b: CharacterBody3D = th.mem.body
		var go := f.intent.move
		var fires := _fires(f)
		if f.bot:
			var prey := _prey(f, th.global_position)
			go = Vector3.ZERO
			if prey:
				th.mem.think = th.mem.get("think", 0.0) - dt
				if th.mem.think <= 0.0:
					th.mem.think = 0.25
					var path := c.arena.path(th.global_position, prey.global_position)
					th.mem.next = path[1] if path.size() > 1 else prey.global_position
				go = ((th.mem.next - th.global_position) * Vector3(1, 0, 1)).normalized()
				fires = prey.center().distance_to(th.global_position) < CAR_WIDE * 0.55
				f.intent.look_toward(go * 4.0 + Vector3.DOWN * 0.6, 1.0 - exp(-dt * 6.0))
		var yaw: float = th.mem.yaw
		var fast := Vector2(b.velocity.x, b.velocity.z).length()
		if go.length() > 0.1:
			yaw = rotate_toward(yaw, atan2(-go.x, -go.z), dt * (4.0 + 5.0 * (1.0 - clampf(fast / CAR_SPEED, 0.0, 1.0))))
			th.mem.yaw = yaw
		var nose := Vector3(-sin(yaw), 0, -cos(yaw))
		var level := (b.velocity * Vector3(1, 0, 1)).move_toward(nose * CAR_SPEED * go.length() * maxf(nose.dot(go.normalized()) if go.length() > 0.1 else 0.0, 0.25), dt * 34.0)
		b.velocity = Vector3(level.x, b.velocity.y - 24.0 * dt, level.z)
		if b.is_on_floor():
			b.velocity.y = 7.5 if f.intent.pressed & Intent.JUMP else -1.0
		if b.is_on_floor():
			Fighter.climb(b, level * dt, Fighter.STEP)
		b.move_and_slide()
		th.global_position = b.global_position
		th.velocity = b.velocity
		var pressed: bool = fires and not th.mem.get("was", true)
		th.mem.was = fires
		if not c.data.has("sent") and (pressed and th.age > 0.35 or th.life < 0.1 or th.global_position.y < c.arena.map.kill_y):
			c.data.sent = true
			c.arena.tell.rpc(f.seat, "car", th.global_position, Vector3.ZERO)
			return
	else:
		th.global_position += th.velocity * dt
	var level := th.velocity * Vector3(1, 0, 1)
	if level.length() > 0.6:
		var way := Basis.looking_at((level + Vector3.UP * clampf(th.velocity.y, -5.0, 5.0) * 0.6).normalized(), Vector3.UP)
		th.look.basis = Basis(th.look.basis.get_rotation_quaternion().slerp(way.get_rotation_quaternion(), 1.0 - exp(-dt * 14.0))).scaled(Vector3.ONE * 1.35)
	for i in 4:
		(th.look.get_node("Wheel%d" % i) as Node3D).rotation.x -= level.length() * dt / 0.12
	var hum: AudioStreamPlayer3D = th.mem.get("hum")
	if hum:
		hum.pitch_scale = 0.7 + level.length() / CAR_SPEED * 0.9


## Set off, or broken: it goes up either way.
static func _car_ends(th: Thing) -> void:
	var c := th.cast
	var at := th.global_position + Vector3.UP * 0.3
	Sfx.at(S + "rc_beep", at, 0.0, 1.2)
	_boom(c.arena, at, CAR_WIDE)
	_bang(c.f, at, [[CAR_WIDE, CAR_DMG, 26.0]], {"lift": 0.55, "sound": "", "tag": "car", "drops": true, "id": c.id})
	if c.f.cast == c:
		c.finish()


# --- 5: the lightning gun --------------------------------------------------------------------------------------------

static func _wonder(call: Clip) -> Move:
	return Move.new("Wunderwaffle", "").time(0.75, 0.7).with({"walk": 0.6, "tough": true, "reach": 30.0, "icon": "WAFFLE", "anim": call}) \
		.at(0.45, func(c: Cast) -> void:
			c.f.mem.wonder = 9 # Three in the gun and two reloads.
			c.f.mem.wonder_wait = 0.6
			c.sound("wonder_up"))


## From one point to another by way of a few others, with side arms, and gone at once.
static func lightning(arena: Arena, from: Vector3, to: Vector3) -> void:
	var way := to - from
	var long := way.length()
	if long < 0.2:
		return
	var side := way.cross(Vector3.UP).normalized() if absf(way.normalized().y) < 0.98 else Vector3.RIGHT
	var up := side.cross(way).normalized()
	for strand in 3:
		var at := from
		var steps := clampi(int(long / 1.3), 3, 26)
		for i in steps:
			var x := (i + 1.0) / steps
			var wild := (0.1 + 0.28 * strand) * sin(x * PI) + 0.05
			var next := from + way * x + (side * randf_range(-1, 1) + up * randf_range(-1, 1)) * wild if i < steps - 1 else to
			arena.fx.beam(at, next, Color("9fdcff") if strand == 0 else Color("4aa0ff"), 0.09 if strand == 0 else 0.035, 0.2)
			if strand == 1 and i % 5 == 2:
				arena.fx.beam(next, next + (way.normalized() * 0.6 + side * randf_range(-1, 1) + up * randf_range(-1, 1)) * 0.9, Color("4aa0ff"), 0.03, 0.14)
			at = next
	arena.fx.light(from, Color("8fd6ff"), 8.0, 9.0, 0.16)
	arena.fx.light(to, Color("8fd6ff"), 8.0, 9.0, 0.2)
	arena.fx.sparks(to, -way.normalized(), Color("9fdcff"), 16)


# --- 6: the end ------------------------------------------------------------------------------------------------------

## He has it in his hand until he presses the trigger. Then everybody hears it, has five seconds, and there is nothing they could do with them.
static func _nuke(call: Clip) -> Move:
	return Move.new("Tactical Nuke", "").time(NUKE_WAITS + 0.3, NUKE_WAITS + 0.3).with({"walk": 0.8, "tough": true, "reach": 60.0, "icon": "NUKE", "anim": call}) \
		.at(0.3, func(c: Cast) -> void: c.data.armed = true) \
		.during(0.3, NUKE_WAITS + 0.2, func(c: Cast, _dt: float) -> void:
			if not c.mine() or c.data.has("sent"):
				return
			var now := _fires(c.f)
			var pressed: bool = now and not c.data.get("was", true)
			c.data.was = now
			if pressed or c.f.bot != null and c.t > 0.9 or c.t > NUKE_WAITS:
				c.data.sent = true
				c.arena.tell.rpc(c.f.seat, "nuke", Vector3.ZERO, Vector3.ZERO)) \
		.after(func(c: Cast) -> void: c.f.cooldowns[0] = 0.35)


static func _nuke_comes(c: Cast) -> void:
	var f := c.f
	var at := Kit.floor_at(c.arena, _middle(c.f) + Vector3.UP * 0.5)
	c.arena.announced.emit("TACTICAL NUKE INCOMING", Color("ffd23a"))
	_steady(c.arena, "voice/trickshot/ult", 0.0, &"Voice")
	Kit2.jam(c, "music/ult_trickshot", NUKE_AFTER)
	c.thing({"at": at, "life": NUKE_AFTER, "stays": true, "tick": func(t: Thing, _dt: float) -> void:
			for beat: float in [0.2, 2.1]:
				if t.age >= beat and not t.mem.has(beat):
					t.mem[beat] = true
					Sfx.at(S + "nuke_siren", at + Vector3.UP * 6.0, 3.0)
			if t.age >= NUKE_AFTER - 3.0 and not t.mem.has("inbound"):
				t.mem.inbound = true
				_steady(t.cast.arena, S + "inbound", 3.0),
		"end": func(t: Thing) -> void:
			var arena := t.cast.arena
			_steady(arena, S + "nuke", 5.0)
			Aftermath.begin(arena, at)
			for i in 6: # The mushroom.
				arena.fx.smoke(at + Vector3.UP * (1.0 + i * 2.6), 2.4 if i < 5 else 8.0, Color(0.9, 0.62, 0.35, 0.55), 18, 2.6)
			arena.fx.explosion(at + Vector3.UP, 12.0, Color("ffd9a0"))
			arena.wipe_out(f, at)
			_count_them(f)})
	c.finish()


## Heard everywhere at the same strength: it is that big.
static func _steady(arena: Arena, event: String, db: float, bus := &"Sfx") -> void:
	var p := AudioStreamPlayer.new()
	p.stream = Sfx.clip(event)
	p.bus = bus
	p.volume_db = db
	arena.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


# --- Eyes ------------------------------------------------------------------------------------------------------------

## A sound that goes round for as long as its thing is there.
static func _loop(on: Node3D, event: String, unit: float, far: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	var s := Sfx.clip(S + event)
	if s is AudioStreamOggVorbis:
		s = s.duplicate()
		s.loop = true
	p.stream = s
	p.bus = &"Sfx"
	p.unit_size = unit
	p.max_distance = far
	p.attenuation_filter_cutoff_hz = 20500.0
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	on.add_child(p)
	p.play()
	return p


## What he looks through right now: "missile", "chopper", "car" or nothing.
static func eye(f: Fighter) -> String:
	if f.cast == null or f.cast.slot != 3:
		return ""
	var d := f.cast.data
	if is_instance_valid(d.get("missile")):
		return "missile"
	if is_instance_valid(d.get("chopper")) and f.has_buff("In the chopper"):
		return "chopper"
	if is_instance_valid(d.get("car")):
		return "car"
	return ""


static func camera(f: Fighter, v: View, _dt: float) -> void:
	var what := eye(f)
	if what == "":
		return
	var th: Thing = f.cast.data[what]
	var at := th.get_global_transform_interpolated().origin
	var look := f.pad.intent if f.pad else f.intent
	var b := Basis.from_euler(Vector3(look.pitch, look.yaw, 0))
	match what:
		"missile":
			if f.pad == null and th.velocity.length() > 1.0:
				b = Basis.looking_at(th.velocity.normalized(), Vector3.UP)
			v.cam.global_transform = Transform3D(b, at - b.z * 1.9)
			v.cam.fov = 66.0
			if f.pad:
				f.pad.fine = 0.5
				f.pad.low = -1.56 # Straight down.
		"chopper":
			var shake := Vector3(sin(v._t * 31.0), sin(v._t * 37.0 + 1.0), 0.0) * 0.0016
			v.cam.global_transform = Transform3D(b * Basis.from_euler(shake), at + Vector3.DOWN * 2.6)
			v.cam.fov = 40.0
			v.cam.far = 420.0
			if f.pad:
				f.pad.fine = 0.55
		"car":
			var from := at + Vector3.UP * 0.55
			var back := v._free(from, b.z * 2.7 + Vector3.UP * 0.25)
			v.cam.global_transform = Transform3D(b, from + back)
			v.cam.fov = 74.0


static func put_away(f: Fighter) -> void:
	if f.is_local and f.pad:
		f.pad.fine = 1.0
		f.pad.low = Pad.LOW


# --- As a computer player --------------------------------------------------------------------------------------------

## Whoever steers something stands still and sees to that; a sentry gun goes where the others are.
static func habits(f: Fighter, b: Bot) -> void:
	if f.cast == null or f.cast.slot != 3 or not f.cast.data.has("streak"):
		return
	if f.cast.data.streak == SENTRY and b.goal:
		b.look = b.goal.center()
