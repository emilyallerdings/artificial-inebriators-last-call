extends FighterDef
## Jotaro stands with his hands in his pockets. Star Platinum does the work beside him.

const Reach := preload("res://src/roster/parts/star_reach.gd")
const Fists := preload("res://src/roster/parts/star_fists.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const Mark := preload("res://src/roster/parts/star_mark.gd")
const Lane := preload("res://src/roster/parts/star_lane.gd")
const Vine := preload("res://src/roster/parts/star_vine.gd")
const Pockets := preload("res://src/roster/parts/pockets.gd")
const Menace := preload("res://src/roster/parts/menace.gd")

const PURPLE := Color("a66bff")
const WINDUP := 0.5 ## The path of the rush shows for this long before he goes.
const DASH := 11.0
const DASH_SPEED := 36.0
const LOCK := 0.86 ## From here on the timeline only goes on if he has caught somebody.
const RUSH := LOCK + 2.8
const RUSH_STEP := 0.05
const RUSH_HITS := 39
const RUSH_END := LOCK + 2.36 ## The last blow. The shout (voice/jotaro/rush) stops where he pulls back for it.
const STOP := 7.5
const SWELL := 1.1 ## The sound of time going on again starts this long before it does, and is loudest when it does.
const ORA := 0.27 ## When the big punch lands.
const FINGER := 300.0 ## As far as there is anything: only walls stop it.
const FINGER_WIDE := 1.35 ## Metres to either side of it, besides how wide they are themselves.
const ARM := 13.0 ## Metres of vine...
const ARM_SPEED := 55.0 ## ...and how many of them a second.
const THROWN := 0.08 ## When it starts to grow.
const YANK := 0.42 ## When it comes back, with everybody it has touched.
const PULL := 0.16 ## Seconds until they are in front of him.
const GRAB_WIDE := 1.35 ## Metres to either side of the vine, besides how wide they are themselves.
const GRAB_MISS := YANK + 0.3 ## Nobody on it: it is over here.
const GRAB_PUNCH := YANK + 0.45 ## Otherwise this is when the punch lands.
const GRAB_END := YANK + 0.42 ## The vine and its hand are put away by then.
const EXACT := 1000000 ## Steps from here on say which half of Star Finger it is: this one the finger, the next one Time Skip.
const AGAIN := 0.25 ## Seconds from the mark until Time Skip can be used.
const POSE := 1.0 ## So long he has to pose for the shield: this much health, for so many seconds.
const SHIELD := 33.0
const SHIELD_FOR := 6.0
const POSE_AGAIN := 8.0 ## Recharge, from the moment the shield is gone. If he never got it: from the pose.
const POCKETS := {"arm_l": Vector3(-14, 20, 0), "arm_r": Vector3(-14, 20, 0), "fore_l": Vector3(42, 0, 0), "fore_r": Vector3(42, 0, 0)}


func setup() -> void:
	name = "Jotaro Kujo"
	tagline = "Good grief."
	role = "Brawler"
	color = PURPLE
	height = 1.95
	speed = 8.2
	ult_time = 75.0
	ult_ring = false
	stance = {
		"spine": Vector3(-3, 0, 0), "chest": Vector3(-3, 10, 0), "head": Vector3(6, -10, 4),
		"arm_l": POCKETS.arm_l, "arm_r": POCKETS.arm_r, "fore_l": POCKETS.fore_l, "fore_r": POCKETS.fore_r,
		"leg_l": Vector3(8, 7, 10), "leg_r": Vector3(-6, 9, 16), "shin_l": Vector3(8, 0, 0), "shin_r": Vector3(10, 0, 0),
	}
	# His own blows end by themselves: no second bang on top. The gust of a fist (swing) is played where it belongs.
	sounds = {"punch": "sfx/jotaro/punch", "punch_heavy": "sfx/jotaro/impact", "launch": "", "whoosh": "", "dash": "sfx/jotaro/dash", "jump": "sfx/jotaro/jump", "ult_start": "sfx/jotaro/stand"}
	gait = {"kind": "swagger", "stride": 3.5, "leg": 47.0, "knee": 62.0, "lift": 0.036, "lean": -2.0, "puff": 9.0, "twist": 11.0, "sway": 7.5, "arm": 6.0, "spread": 7.0, "tread": 1.9, "heavy": 3.0}
	attack = [_ora(1.0), _ora(-1.0)]
	special = _ora_rush()
	trick = _star_finger()
	ult = Move.new("ZA WARUDO", "Time stops for everyone else for seven and a half seconds. Every hit waits, and all of them land at once when it starts again. Whatever they were doing goes on from where it was.").time(0.5, 0.4).with(
		{"reach": 14.0, "icon": "WORLD", "walk": 0.0, "tough": true, "anim": _calm(0.5, [[0.0, {}], [0.1, {"chest": [9, 6], "spine": 4, "head": [16, -4, 3]}],
			[0.24, {"chest": [-11, 14], "spine": -6, "head": [-4, -14, 5]}, "in"], [0.42, {"chest": [-10, 13], "spine": -5, "head": [-3, -13, 5]}], [0.5, {}]])}) \
		.at(0.0, func(c: Cast) -> void: _stand(c, "world", 1.0, Vector3(0.0, 0.15, 0.3), Vector3(0.1, 0.55, 0.62), 0.06, 0.18)) \
		.at(0.24, func(c: Cast) -> void:
			c.sound("time_stop")
			c.f.mem.stop = c.arena.clock + STOP
			TimeStop.begin(c.f, STOP)
			for v in c.arena.enemies(c.f):
				v.buff("time", STOP, {"stopped": true, "frozen": true, "color": PURPLE}))
	power = _star_grab()
	_skip = _time_skip()
	gadget = _jojo_pose()
	for m: Move in [trick]: # Whoever these kill falls down on the spot.
		m.drops = true


var _skip: Move


## E is two moves: Star Finger, and as long as somebody wears its mark, Time Skip. His own machine says which one it is, so that all have the same.
func version(f: Fighter, slot: int, step: int) -> int:
	return EXACT + (0 if Mark.of(f).is_empty() else 1) if slot == 2 else step


func pick(f: Fighter, slot: int, step: int) -> Move:
	if slot == 2:
		return _skip if (step > EXACT if step >= EXACT else not Mark.of(f).is_empty()) else trick
	return super.pick(f, slot, step)


func stage(f: Fighter, slot: int) -> Vector2i:
	return Vector2i(1 if Mark.of(f).is_empty() else 2, 2) if slot == 2 else Vector2i.ZERO


## What Jotaro himself does while Star Platinum fights: next to nothing, and his hands stay in his pockets.
static func _calm(secs: float, keys: Array) -> Clip:
	return Clip.make(secs, keys, {"aims": false})


## One fist with everything behind it: Star Platinum draws back beside him, and then both of them go forward into it.
func _ora(side: float) -> Move:
	return Move.new("ORA!", "One huge punch that carries him a step or two wherever he aims, up and down too.").time(1.05, 0.95).with({"reach": 4.7, "icon": "✊", "walk": 0.6, "anim": _calm(1.05, [
			[0.0, {}], [0.17, {"chest": [-7, -10 * side], "head": [12, 8 * side, 3]}], [ORA, {"chest": [5, 13 * side], "head": [2, -10 * side, 4], "spine": 6}, "in"], [0.5, {"chest": [4, 11 * side], "head": [3, -9 * side, 4], "spine": 4}], [0.85, {}]])}) \
		.at(0.0, func(c: Cast) -> void:
			_stand(c, "big" if side > 0.0 else "big_left", 0.72, Vector3(0.8, 0.2, 0.12), Vector3(0.5, 0.2, -0.4), 0.15, 0.1)) \
		.at(0.1, func(c: Cast) -> void: c.sound("ora_big", 1.0)) \
		.during(0.0, 0.76, func(c: Cast, _dt: float) -> void:
			c.f.get_meta("reach").swell = side * 1.7 * smoothstep(0.12, 0.25, c.t) * (1.0 - smoothstep(0.42, 0.66, c.t))) \
		.at(0.13, func(c: Cast) -> void: # Into it: a dash that ends in front of whoever is there.
			var way := _where(c, 0.25)
			var level := absf(way.y) < 0.01
			var far := 3.6
			var v := c.target
			if is_instance_valid(v) and v.alive():
				var to := (v.global_position - c.f.global_position) * Vector3(1, 0, 1) if level else v.center() - c.f.center()
				if to.length() < 7.0 and way.angle_to(to) < 0.6:
					way = to.normalized()
					far = clampf(to.length() - c.f.radius() - v.radius() - 0.5, 0.0, far)
			c.data.way = way
			c.data.level = level
			c.dash(way * far / 0.12, 0.14, true)
			c.fx().dust(c.f.global_position, 7, -way)) \
		.at(0.2, func(c: Cast) -> void:
			_after_image(c)
			c.sound("swing", -2.0)) \
		.at(ORA, func(c: Cast) -> void:
			var o := {"dmg": 8.0, "knock": 15.0, "reach": 4.8, "arc": 115.0, "lift": 0.36, "stun": 0.3, "tag": "big", "word": "ORA!", "sound": "sfx/jotaro/impact"}
			var way: Vector3 = c.aim() if c.data.level else c.data.way
			if c.data.level:
				c.melee(o)
			else: # Up or down: along the way he goes instead of round him.
				o.lift = clampf(0.36 + way.y, 0.1, 0.95)
				c.line(o.merged({"dir_line": way, "length": 4.8, "width": 1.5}))
				if c.mine():
					c.arena.whack(c.f, c.f.center() + way * 2.9, 3.6, o)
					c.f.velocity.y *= 0.3 # Or he would fly on.
			_after_image(c)
			Fists.giant(c.arena, c.f.get_meta("stand"), c.f.center() + Vector3.UP * 0.3 + way * 1.3, way, 2.5, 5.6, side, 0.55)
			Fists.blow(c.arena, c.f.center() + Vector3.UP * 0.25 + way * 3.4, way, -0.55, PURPLE)
			c.f.body.squash(0.08)) \
		.after(func(c: Cast) -> void: _put_away(c, 0.7))


## Half a second in which everybody can see where he will go, and in the air he hangs there meanwhile; then he goes that way, up and down as well, and the first one he meets doesn't get away until it is over.
func _ora_rush() -> Move:
	return Move.new("Ora Rush", "He dashes wherever he aims, up and down too. Purple arrows show where, and in the air he doesn't fall meanwhile. Whoever he runs into is stuck there with him and gets every single punch, and the last one sends them flying.").time(RUSH, RUSH - 0.2).with(
		{"cooldown": 9.5, "reach": 9.0, "walk": 0.1, "tough": true, "icon": "ORA", "anim": _calm(LOCK + 0.5, [[0.0, {}], [0.2, {"chest": [10, -12], "spine": 8, "head": [-2, 10, 4]}], [WINDUP, {"chest": [12, -14], "spine": 10, "head": [-4, 12, 4]}], [WINDUP + 0.06, {"chest": [16, 10], "spine": 16, "head": [-16, -8, 4]}], [LOCK, {"chest": [16, 10], "spine": 16, "head": [-16, -8, 4]}], [LOCK + 0.5, {}]])}) \
		.at(0.0, func(c: Cast) -> void:
			c.data.lane = Lane.draw(c.arena)
			_stand(c, "wind", LOCK + 0.1, Vector3(0.6, 0.2, 0.0), Vector3(0.8, 0.2, 0.25), 0.0, 0.2)
			c.sound("stand", 0.0, 0.9)
			c.sound("menacing", -2.0, 1.2)) \
		.during(0.0, WINDUP, func(c: Cast, _dt: float) -> void:
			if not c.f.grounded() and not c.f.has_buff("poised"): # Also if the floor ends under him meanwhile.
				c.f.buff("poised", WINDUP + 0.05 - c.t, {"gravity": 0.0})
				if c.mine():
					c.f.velocity.y = 0.0
			_plan(c)
			if is_instance_valid(c.data.lane):
				c.data.lane.lay(c.arena, c.f.global_position, c.data.way, c.data.far, c.t / WINDUP, c.data.free)
			if Engine.get_physics_frames() % 5 == 0:
				c.fx().burst(c.f.muzzle(0.2, 0.7), {"count": 3, "speed": 2.0, "color": PURPLE, "size": 0.12, "life": 0.3, "gravity": -2.0, "box": 0.6})) \
		.at(WINDUP, func(c: Cast) -> void:
			c.dash(c.data.way * DASH_SPEED, c.data.far / DASH_SPEED, false)
			c.f.unbuff("poised")
			_stand(c, "charge", 0.6, Vector3(0.8, 0.2, 0.25), Vector3(0.45, 0.2, -0.6), 0.0, 0.07)
			_after_image(c)
			c.sound("ora", 1.0, 0.95)
			c.fx().dust(c.f.global_position, 14, -c.data.way)
			if is_instance_valid(c.data.lane):
				c.data.lane.go()) \
		.during(WINDUP, LOCK, _run_in) \
		.at(LOCK + 0.08, func(c: Cast) -> void: c.data.wall = Fists.start(c.f, c.f.get_meta("stand"), 1.9)) \
		.during(LOCK, RUSH, func(c: Cast, _dt: float) -> void: # Being hit holds him up for a moment; he catches up with the shout.
			c.rate = 1.0 + clampf((c.f.lived() - float(c.data.get("began", c.f.lived() - c.t)) - c.t) * 6.0, 0.0, 1.0)
			if c.mine():
				c.f.velocity = Vector3.ZERO
			c.f.get_meta("reach").swell = smoothstep(LOCK + 2.14, RUSH_END, c.t) * (1.0 - smoothstep(RUSH - 0.25, RUSH - 0.05, c.t)) * 1.3) \
		.every(LOCK + 0.14, RUSH_STEP, RUSH_HITS, func(c: Cast, i: int) -> void:
			c.melee({"dmg": 0.45, "knock": 0.6, "reach": 3.4, "arc": 80.0, "stun": 0.22, "flurry": true, "melee": false, "key": i, "sound": ""})
			if i % 10 == 0: # Half a second of them in one recording: a sound for each blow was mush.
				c.sound("barrage", -1.0)
			if i % 6 == 0:
				c.fx().light(c.f.muzzle(2.4), PURPLE, 3.0, 5.0, 0.1)
				_shake(c, 0.07)) \
		.at(LOCK + 2.12, func(c: Cast) -> void: # One long breath in.
			_stop_wall(c)
			_stand(c, "last", 0.65, Vector3(0.55, 0.2, -0.45), Vector3(0.8, 0.2, 0.2), 0.0, 0.12)
			c.fx().ring(c.f.muzzle(0.3, 0.5), 1.6, PURPLE, 0.2, c.aim())) \
		.at(RUSH_END - 0.09, func(c: Cast) -> void:
			c.f.mem.slide = [Vector3(0.8, 0.2, 0.2), Vector3(0.5, 0.2, -0.55), 0.0, 0.09]
			c.sound("rush_end", 1.0)) \
		.at(RUSH_END - 0.03, func(c: Cast) -> void: _after_image(c)) \
		.at(RUSH_END, func(c: Cast) -> void:
			c.melee({"dmg": 12.0, "knock": 32.0, "far": 56.0, "lift": 0.42, "reach": 4.2, "arc": 95.0, "key": "end", "word": "ORAAA!", "tag": "last", "sound": "sfx/jotaro/rush_blow"})
			_after_image(c)
			Fists.giant(c.arena, c.f.get_meta("stand"), c.f.muzzle(1.4, 0.2), c.aim(), 3.4, 3.4)
			Fists.blow(c.arena, c.f.muzzle(2.6, 0.2), c.aim(), -0.4, PURPLE)
			_shake(c, 0.55)) \
		.after(func(c: Cast) -> void: # Broken off: the shout too, and they are free.
			c.f.unbuff("rushing")
			c.f.unbuff("poised")
			_stop_wall(c)
			if is_instance_valid(c.data.get("lane")) and c.t < WINDUP:
				c.data.lane.go(0.1)
			if c.t < LOCK + 2.1 and is_instance_valid(c.data.get("shout")):
				c.data.shout.queue_free()
			if c.t < RUSH_END:
				for v in Kit2.held(c):
					if v.is_local:
						v.state = Fighter.S.FREE
						v.held_by = null
			_put_away(c, RUSH - 0.2))


## Where he aims. On the floor he stays on it, unless he aims up by more than `rise`.
static func _where(c: Cast, rise: float) -> Vector3:
	var way := (c.arena.aim_point(c.f, DASH) - c.f.center()).normalized()
	return c.flat() if c.f.grounded() and way.y < rise else way


## Which way, and how far until a wall.
static func _plan(c: Cast) -> void:
	var way := _where(c, 0.12)
	c.data.way = way
	c.data.free = absf(way.y) > 0.01 or not c.f.grounded()
	var eye := c.f.center()
	var far := DASH
	for up: float in [-0.35, 0.5]:
		var hit := c.arena.ray(eye + Vector3.UP * up, eye + Vector3.UP * up + c.data.way * (DASH + 0.8))
		if not hit.is_empty() and (absf(hit.normal.y) < 0.6 or absf(way.y) > 0.5): # Ramps are no walls, unless he comes from right above or below.
			far = minf(far, eye.distance_to(hit.position) - 0.8)
	c.data.far = maxf(far, 0.6)


## The dash. Nobody caught by the end of it: that was all.
func _run_in(c: Cast, _dt: float) -> void:
	if c.data.has("got"):
		return
	if c.mine() and not c.data.has("slowed") and c.f._dash_left <= 0.0: # Or he would fly on up.
		c.data.slowed = true
		c.f.velocity.y *= 0.2
	if Engine.get_physics_frames() % 3 == 0:
		_after_image(c)
		c.f.body.ghost(c.fx(), PURPLE, 0.2)
	if c.mine() and c.landed == 0 and c.t < WINDUP + c.data.far / DASH_SPEED + 0.04:
		var best: Fighter = null
		var near := 1.5
		for v in c.arena.targets(c.f):
			var d := v.global_position - c.f.global_position
			var far := Vector2(d.x, d.z).length() - v.radius() - c.f.radius()
			if absf(d.y) < 1.9 and far < near and (far < 0.3 or c.data.way.angle_to(v.center() - c.f.center()) < 0.9) and not c.arena.wall_between(c.f.center(), v.center()):
				best = v
				near = far
		if best and c.hit(best, {"dmg": 2.0, "knock": 0.0, "hold": RUSH_END - LOCK + 0.5, "melee": false, "flurry": true, "key": "lock", "tag": "lock", "sound": "sfx/jotaro/punch"}):
			c.dash(Vector3.ZERO, 0.02, false)
			if best.flag("stopped"): # Nothing is told about hits on them until time goes on.
				c.arena.tell.rpc(c.f.seat, "lock", Vector3.ZERO, Vector3.ZERO)
	if c.t > LOCK - 0.04 and not c.data.has("got"):
		c.rate = 0.0 # The host has the last word on whether he has somebody.
		c.data.wait = float(c.data.get("wait", 0.0)) + _dt
		if c.data.wait > (0.35 if c.landed > 0 or not c.mine() else 0.0):
			c.finish()


## Every machine: he has them.
func _locked(f: Fighter) -> void:
	var c := f.cast
	if c == null or c.done or c.move != special or c.data.has("got"):
		return
	c.data.got = true
	c.t = LOCK
	c.rate = 1.0
	c.data.began = f.lived() - LOCK
	f.buff("rushing", RUSH_END - LOCK + 0.5, {"anchored": true, "gravity": 0.0}) # Nobody knocks him out of it, and in the air both of them stay up there.
	c.data.shout = c.voice("rush")
	c.dash(Vector3.ZERO, 0.02, false)
	if is_instance_valid(c.data.get("lane")):
		c.data.lane.go(0.1)
	_stand(c, "rush", RUSH - LOCK - 0.05, Vector3(0.55, 0.2, -0.45), Vector3(0.5, 0.2, -0.35), 0.0, 0.1)
	f.body.play(_calm(2.8, [[0.0, {"spine": 14, "chest": [14, 10]}], [0.16, {"chest": [-4, 8], "head": [10, -8, 4]}], [2.1, {"chest": [-4, 8], "head": [10, -8, 4]}],
		[2.3, {"chest": [-9, -14], "head": [14, 10, 4]}], [2.36, {"chest": [8, 16], "spine": 5, "head": [0, -12, 4]}, "in"], [2.65, {"chest": [6, 13], "spine": 4, "head": [2, -10, 4]}], [2.8, {}]]))
	c.fx().ring(f.hold_point() + Vector3.UP * 0.1, 2.2, PURPLE, 0.25)
	_shake(c, 0.2)


static func _stop_wall(c: Cast) -> void:
	if is_instance_valid(c.data.get("wall")):
		c.data.wall.stop()
	c.data.wall = null


static func _shake(c: Cast, much: float) -> void:
	for w: Variant in c.arena.views:
		w.shake_at(c.f.global_position, much)


## His own finger, out and back in a blink. Whoever it touches is marked, and the same button is Time Skip until that is used or the mark is gone.
func _star_finger() -> Move:
	return Move.new("Star Finger", "A quick poke that reaches as far as he can see. It hardly hurts, but it marks them purple for eight seconds. Press again and it is Time Skip: time stops for less than a blink, and he stands behind whoever is marked, wherever they are, with an uppercut.").time(0.3, 0.2).with(
		{"cooldown": 3.0, "reach": FINGER, "walk": 0.9, "icon": "☛", "anim": _calm(0.3, [[0.0, {}], [0.04, {"chest": [-5, 8], "head": [10, -8, 5]}], [0.17, {"chest": [-5, 8], "head": [10, -8, 5]}], [0.3, {}]])}) \
		.at(0.0, func(c: Cast) -> void:
			c.voice("trick")
			_stand(c, "point", 0.27, Vector3(0.6, 0.2, -0.2), Vector3(0.55, 0.2, -0.65), 0.0, 0.03)) \
		.at(0.03, func(c: Cast) -> void:
			c.sound("finger", -2.0)
			var from := c.f.muzzle(0.9, 0.5)
			var way := (c.arena.aim_point(c.f, FINGER) - from).normalized()
			for v in c.line({"from": from, "dir_line": way, "length": FINGER, "width": FINGER_WIDE, "dmg": 3.0, "knock": 2.0, "stun": 0.1, "sound": "sfx/jotaro/punch"}):
				c.arena.tell.rpc(c.f.seat, "mark", Vector3(v.seat, 0, 0), Vector3.ZERO)
			c.data.end = c.data.line_end
			c.fx().ring(c.f.muzzle(1.7, 0.5), 1.1, PURPLE, 0.16, way)
			c.fx().sparks(c.data.end, -way, PURPLE, 6, 6.0)) \
		.during(0.03, 0.3, func(c: Cast, _dt: float) -> void:
			var far := minf(clampf((c.t - 0.02) / 0.03, 0.0, 1.0), 1.0 - clampf((c.t - 0.14) / 0.08, 0.0, 1.0))
			if far <= 0.02:
				c.f.get_meta("reach").home()
				return
			var root: Vector3 = c.f.get_meta("reach").knuckle() # From there, or it hangs down when it is nearly back.
			c.f.get_meta("reach").to("finger", root.lerp(c.data.end, maxf(far, 0.02)), 1.0)) \
		.after(func(c: Cast) -> void: _put_away(c, 0.26))


## Every machine, when his owner says so.
func told(f: Fighter, what: String, a: Vector3, _b: Vector3) -> void:
	var v := f.arena.by_seat(int(a.x)) if what == "mark" else null
	match what:
		"mark":
			if v and v != f and v.alive():
				Mark.put(f, v)
				f.arena.fx.ring(v.center(), 1.5, PURPLE, 0.25)
				if f.cooldowns[2] > AGAIN: # It comes back as Time Skip.
					f.cooldowns[2] = AGAIN
					f.cooldown_full[2] = AGAIN
		"unmark": # One skip for each finger, however many it has touched.
			for seat: int in f.mem.get("marks", {}):
				Mark.wipe(f, seat)
		"lock": _locked(f)


## His arm goes wherever he looks, and stays where it has been. At the end it comes back with everybody it has touched.
func _star_grab() -> Move:
	return Move.new("Star Grab", "Star Platinum's arm shoots out like a vine, thirteen metres in a blink. Steer it by looking around. Everybody it touches gets tangled up, and at the end it drags all of them right in front of you, into a punch.").time(GRAB_PUNCH + 0.3, GRAB_PUNCH + 0.04).with(
		{"cooldown": 9.0, "reach": 12.0, "reach_min": 2.0, "walk": 0.25, "turn": false, "icon": "GRAB", "anim": _calm(GRAB_END, [[0.0, {}], [0.06, {"chest": [-7, -9], "head": [12, 8, 4]}], [0.11, {"chest": [3, 11], "head": [4, -9, 5]}], [YANK, {"chest": [3, 9], "head": [6, -8, 5]}], [YANK + 0.06, {"chest": [-12, -6], "head": [14, 4, 5]}], [YANK + 0.22, {"chest": [-8, -4], "head": [12, 2, 5]}], [GRAB_END, {}]])}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.facing = c.f.intent.yaw
			c.data.pulled = {}
			_stand(c, "vine", GRAB_END - 0.07, Vector3(0.75, 0.2, 0.1), Vector3(0.6, 0.2, -0.6), 0.03, 0.05)
			c.sound("stand", -8.0, 1.3)) \
		.at(THROWN, func(c: Cast) -> void:
			c.sound("vine", 1.0)
			c.sound("ora", -1.0, 0.95)
			c.data.vine = Vine.start(c.f, c.f.get_meta("stand"), c.f.muzzle(1.5, 0.5), c.arena.steer(c.f, c.f.muzzle(1.5, 0.5)))
			c.data.vine.speed = ARM_SPEED
			c.data.vine.bend = 13.0 # As tight a curve as ever.
			c.f.get_meta("reach").gone = true
			c.fx().ring(c.f.muzzle(1.7, 0.5), 1.2, PURPLE, 0.22, c.aim())) \
		.during(THROWN, YANK, _creep) \
		.at(YANK, func(c: Cast) -> void:
			c.sound("haul", 1.0)
			c.data.vine.closed = true
			for v: Fighter in c.data.get("touched", []): # Only filled where he is played.
				if is_instance_valid(v) and v.alive() and c.data.vine.nearest(v.center())[0] < 4.5:
					c.hit(v, {"dmg": 4.0, "knock": 1.0, "stun": GRAB_PUNCH - YANK + 0.15, "lift": 0.0, "melee": false, "flurry": true, "last": true, "key": "yank", "tag": "yank", "word": "YARE YARE", "sound": ""})) \
		.during(YANK, GRAB_END, _haul) \
		.at(YANK + PULL + 0.03, func(c: Cast) -> void: # They are there: he draws back.
			if not c.data.pulled.is_empty():
				c.data.wound = true
				_stand(c, "big", 0.7, Vector3(0.6, 0.2, -0.6), Vector3(0.5, 0.2, -0.4), 0.12, 0.1)
				c.sound("ora_big", 1.0)) \
		.at(GRAB_MISS, func(c: Cast) -> void:
			if c.data.pulled.is_empty():
				c.finish()) \
		.at(GRAB_PUNCH, func(c: Cast) -> void:
			c.sound("swing", -2.0)
			c.melee({"dmg": 8.0, "knock": 17.0, "reach": 4.2, "arc": 130.0, "lift": 0.36, "stun": 0.3, "last": true, "key": "punch", "tag": "big", "word": "ORA!", "sound": "sfx/jotaro/impact"})
			_after_image(c)
			Fists.giant(c.arena, c.f.get_meta("stand"), c.f.muzzle(1.3, 0.3), c.flat(), 2.5, 3.6, 1.0, 0.45)
			Fists.blow(c.arena, c.f.muzzle(2.6, 0.25), c.flat(), -0.55, PURPLE)
			c.f.body.squash(0.08)
			_shake(c, 0.2)) \
		.after(func(c: Cast) -> void:
			if is_instance_valid(c.data.get("vine")):
				c.data.vine.queue_free()
			_put_away(c, GRAB_PUNCH if c.data.has("wound") else GRAB_MISS))


## It grows, and whoever is in its way can hardly walk any more.
func _creep(c: Cast, dt: float) -> void:
	var vine: Node3D = c.data.vine
	if vine.length() < ARM:
		vine.grow(minf(dt, (ARM - vine.length()) / ARM_SPEED), c.arena.steer(c.f, vine.tip()))
	if not c.mine():
		return
	var touched: Array = c.data.get_or_add("touched", [])
	for v in c.arena.targets(c.f):
		if v not in touched and vine.nearest(v.center())[0] < GRAB_WIDE + v.radius() and c.hit(v, {"dmg": 2.0, "knock": 0.4, "melee": false, "flurry": true, "key": "touch", "tag": "touch", "sound": "sfx/jotaro/snare",
				"buff": ["tangled", YANK - c.t + 0.15, {"speed": 0.35, "jump": 0.5, "color": PURPLE}]}):
			touched.append(v)


## Back along the way it came, everybody at the place where it had them, and side by side in front of him at the end.
func _haul(c: Cast, dt: float) -> void:
	var vine: Node3D = c.data.vine
	c.f.facing = lerp_angle(c.f.facing, c.f.intent.yaw, 1.0 - exp(-dt * 14.0))
	var k := clampf((c.t - YANK) / (PULL + 0.03), 0.0, 1.0)
	vine.shown = maxf(vine.length() * (1.0 - k * k), 0.05)
	if k >= 1.0 and vine.visible:
		vine.visible = false
		c.f.get_meta("reach").gone = false
	var n := 0
	var ahead := Basis(Vector3.UP, c.f.intent.yaw)
	for v: Fighter in c.data.pulled:
		var p: Dictionary = c.data.pulled[v]
		n += 1
		if p.t >= 1.0 or not is_instance_valid(v) or not v.alive() or v.state == Fighter.S.HELD:
			continue
		p.t = minf(p.t + dt / PULL, 1.0)
		var left: float = 1.0 - p.t * p.t
		if v.is_local: # Everybody moves their own.
			var spot := c.f.global_position + ahead * Vector3([0.0, 0.75, -0.75, 0.4, -0.4, 1.2, -1.2][(n - 1) % 7], 0.1, -(1.55 + 0.35 * ((n - 1) / 3)))
			var eye := c.f.center()
			var wall := c.arena.ray(eye, spot + Vector3.UP)
			if not wall.is_empty():
				spot = c.f.global_position + Vector3.UP * 0.1
			var on: Vector3 = vine.at(p.s * left)
			var to: Vector3 = on + p.off * left + (spot - vine.path[0]) * (1.0 - left)
			var under := c.arena.ray(on + Vector3.UP * 0.2, Vector3(on.x, on.y - 1.6, on.z))
			if not under.is_empty(): # Over the floor, not through it.
				to.y = maxf(to.y, lerpf(to.y, under.position.y + 0.05, left))
			v.global_position = to
			v.velocity = Vector3.ZERO
			if p.t >= 1.0:
				v.velocity = c.f.velocity
		if Engine.get_physics_frames() % 4 == 0:
			c.fx().dust(v.global_position, 3, Vector3.UP)
		if p.t >= 1.0:
			c.fx().ring(v.global_position + Vector3.UP * 0.1, 1.3, PURPLE, 0.22)


## Every machine, when one of his hits really landed.
func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	struck(f, v, tag)
	match tag:
		"lock": _locked(f)
		"yank":
			var c := f.cast
			if c and c.move == power and c.data.get("vine") and not v.ulting():
				var near: Array = c.data.vine.nearest(v.center())
				c.data.pulled[v] = {"t": 0.0, "s": near[1], "off": v.global_position - c.data.vine.at(near[1])}


## What his blows look like where they land.
func struck(f: Fighter, v: Fighter, tag: String) -> void:
	var way := f.aim()
	match tag:
		"big": Fists.blow(f.arena, v.center() + Vector3.UP * 0.35 - way * 0.25, way, 0.5, PURPLE)
		"ora": Fists.blow(f.arena, v.center() + Vector3.UP * 0.35 - way * 0.25, way, 0.2, PURPLE)
		"last": Fists.blow(f.arena, v.center() + Vector3.UP * 0.35 - way * 0.25, way, 1.0, PURPLE)


## Time stops for less than a blink. Nobody saw him walk, but he is behind them.
func _time_skip() -> Move:
	return Move.new("Time Skip", "Stops time for less than a blink, and he stands behind whoever Star Finger has marked, wherever they are, with an uppercut.").time(0.72, 0.58).with(
		{"cooldown": 8.0, "reach": 8.0, "reach_min": 2.5, "walk": 0.0, "icon": "SKIP", "anim": Clip.make(0.72, [
			[0.0, {}], [0.08, {"chest": [-4, 0], "head": [14, 0, 0]}], [0.3, {"chest": [-4, -10], "head": [12, 6, 6]}], [0.36, {"chest": [6, 16], "head": [4, -14, 4]}, "in"], [0.55, {"chest": [6, 14], "head": [4, -12, 4]}], [0.72, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			c.sound("time_skip", 1.0)
			c.fx().ring(c.f.center(), 3.0, PURPLE, 0.16)) \
		.at(0.12, func(c: Cast) -> void:
			var from := c.f.global_position
			var to := _behind(c)
			c.fx().burst(c.f.center(), {"count": 16, "speed": 2.0, "color": PURPLE, "size": 0.12, "life": 0.5, "gravity": 0.0, "box": 0.5})
			c.fx().ring(to + Vector3.UP * 0.1, 1.6, PURPLE, 0.3)
			var see: Vector3 = (c.data.who.global_position if c.data.get("found", false) else to + (to - from)) - to
			if Vector2(see.x, see.z).length() > 0.05:
				c.f.facing = atan2(-see.x, -see.z)
			if c.mine():
				if c.data.get("found", false):
					c.arena.tell.rpc(c.f.seat, "unmark", Vector3.ZERO, Vector3.ZERO)
				c.f.global_position = to
				c.f.velocity = Vector3.ZERO
				c.f.intent.yaw = c.f.facing
				c.f.safe = maxf(c.f.safe, 0.15)
				c.f.reset_physics_interpolation()) \
		.at(0.16, func(c: Cast) -> void:
			_stand(c, "smash", 0.5, Vector3(0.5, 0.0, -0.1), Vector3(0.4, 0.3, -0.75), 0.1, 0.08)
			c.sound("ora")) \
		.at(0.29, func(c: Cast) -> void: c.sound("swing", -2.0, 1.1)) \
		.at(0.33, func(c: Cast) -> void:
			c.melee({"dmg": 10.0, "knock": 14.0, "reach": 3.1, "arc": 120.0, "lift": 0.42, "tag": "ora", "word": "ORA!", "sound": "sfx/jotaro/impact"})
			var up := (c.flat() + Vector3.UP * 1.6).normalized()
			_after_image(c)
			Fists.giant(c.arena, c.f.get_meta("stand"), c.f.muzzle(1.3, 0.2) + Vector3.DOWN * 0.3, up, 1.7, 1.6)
			Fists.blow(c.arena, c.f.muzzle(1.5, 0.2), up, -1.0, PURPLE)) \
		.after(func(c: Cast) -> void: _put_away(c, 0.6))


## A place to stand behind the marked one nearest to where he looks, or beside them if there is a wall or no floor. The mark went out just now: a few steps ahead.
func _behind(c: Cast) -> Vector3:
	var from := c.f.global_position
	var v: Fighter = null
	for m in Mark.of(c.f):
		if v == null or c.aim().angle_to(m.center() - c.f.center()) < c.aim().angle_to(v.center() - c.f.center()):
			v = m
	if v:
		var way := (v.global_position - from) * Vector3(1, 0, 1)
		way = way.normalized() if way.length() > 0.1 else c.flat()
		for turn: float in [0.0, 50.0, -50.0, 100.0, -100.0, 180.0]:
			var spot := v.global_position + way.rotated(Vector3.UP, deg_to_rad(turn)) * (v.radius() + c.f.radius() + 0.7)
			var past := v.center() + (spot - v.global_position) * 1.35 # Not half in a wall either.
			if c.arena.ray(v.center(), past).is_empty() and not c.arena.ray(spot + Vector3.UP, spot + Vector3.DOWN * 6.0).is_empty():
				c.data.found = true
				c.data.who = v
				return spot
		return from
	var eye := c.f.center()
	var wall := c.arena.ray(eye, eye + c.flat() * 6.8)
	return from + c.flat() * (6.0 if wall.is_empty() else maxf(eye.distance_to(wall.position) - 0.9, 0.0))


## He strikes a pose, Star Platinum strikes one behind him, and when he gets to hold it for a second he has a shield.
func _jojo_pose() -> Move:
	const POINT := {"hips": [0, -14, -7], "hips_at": [0.07, -0.05, 0], "spine": [-8, -14, 5], "chest": [-8, -26, 6], "head": [12, 34, -12],
		"arm_l": [88, 16], "fore_l": 0, "fist_l": 0.9, "two_l": 1, "arm_r": [96, 26], "fore_r": 138, "fist_r": 0.35,
		"leg_l": [20, 16, 14], "shin_l": 6, "leg_r": [-12, 20, 24], "shin_r": 34}
	return Move.new("JoJo Pose", "He strikes a pose. If he holds it for one second, he gets a shield of %d health for %d seconds. Hits still hurt, but nothing stuns him, grabs him or knocks him out of it, and he can't dodge out of it himself. It only recharges once the shield is gone." % [int(SHIELD), int(SHIELD_FOR)]).time(1.2, POSE + 0.03).with(
		{"cooldown": POSE_AGAIN, "reach": 4.0, "walk": 0.0, "tough": true, "no_dodge": true, "icon": "POSE", "anim": _calm(1.2, [[0.0, {}], [0.07, POINT, "over"], [1.04, POINT, "line"], [1.2, {}]])}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.buff("posing", POSE, {"color": PURPLE, "anchored": true})
			_stand(c, "pose", 1.06, Vector3(-0.2, 0.1, 0.2), Vector3(-0.75, 0.3, 0.6), 0.0, 0.08)
			c.sound("menacing", 1.0)
			c.sound("stand", -5.0, 1.15)
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 2.4, PURPLE, 0.3)
			Menace.rise(c.f, PURPLE, 1.2)) \
		.at(POSE, func(c: Cast) -> void:
			c.f.buff("shield", SHIELD_FOR, {"shield": SHIELD, "color": Color("8fd8ff")})
			c.fx().ring(c.f.center(), 2.0, Color("8fd8ff"), 0.3)
			c.fx().burst(c.f.center(), {"count": 18, "speed": 3.0, "color": Color("8fd8ff"), "size": 0.1, "life": 0.5, "gravity": -3.0, "box": 0.6})
			c.sound("star", -3.0)
			c.f.body.squash(0.12)) \
		.after(func(c: Cast) -> void:
			c.f.unbuff("posing")
			_put_away(c, 1.04))


## Whoever is in the rush hangs where the fists land, and not inside Star Platinum.
func holds(f: Fighter, v: Fighter) -> Variant:
	if not f.alive():
		return null
	var way := Basis(Vector3.UP, f.facing) * Vector3.FORWARD
	var eye := f.center()
	var far := f.radius() + v.radius() + 0.7
	var wall := f.arena.ray(eye, eye + way * (far + v.radius()))
	if not wall.is_empty():
		far = maxf(eye.distance_to(wall.position) - v.radius(), f.radius() + 0.55)
	return f.global_position + way * far + Vector3.UP * 0.35


func dress(f: Fighter, body: Body) -> void:
	var d := FighterDef.new()
	d.id = "jotaro_star_platinum"
	d.height = 2.1
	var s := Body.new()
	body.add_child(s)
	s.setup(d)
	s.position = Vector3(0.55, 0.2, -0.75)
	s.visible = false
	for m in s.materials:
		m.emission_enabled = true
		m.emission = PURPLE
		m.emission_energy_multiplier = 0.25
	f.set_meta("stand", s)
	f.set_meta("reach", Reach.grow(s, PURPLE))
	var shell := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	shell.mesh = ball
	shell.material_override = Kit2.bubble(Color("8fd8ff"), 0.5, 0.05)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.position.y = 1.0
	shell.visible = false
	f.add_child(shell)
	f.set_meta("shell", shell)
	body.hang = POCKETS # Also in the air.
	f.set_meta("pockets", Pockets.fill(body, func() -> bool:
		return f.arena != null and (f.climbing or f.has_buff("posing") or f.state != Fighter.S.FREE and f._death == null)))


const _FLEX := {"hips": [0, 16, 8], "spine": [-10, 12, -6], "chest": [-12, 22, -8], "head": [8, -30, 12], "arm_r": [22, 84], "fore_r": 112, "fist_r": 1, "arm_l": [40, 30], "fore_l": 118, "fist_l": 1,
	"leg_l": [44, 18, 10], "shin_l": 66, "leg_r": [-12, 18, 20], "shin_r": 16}
static var _POSES := {
	"big": _big(),
	"big_left": _big().mirrored(),
	"smash": Clip.make(0.5, [[0.0, {}], # From down low, straight up under the chin.
		[0.11, {"chest": [24, -46], "spine": 14, "head": [-12, 34], "arm_r": [-40, 26], "fore_r": 96, "arm_l": [76, 6], "fore_l": 40, "leg_l": [58, 8], "shin_l": 74, "leg_r": [-14, 10], "shin_r": 58, "hips_at": [0, -0.3, 0]}],
		[0.17, {"chest": [-16, 44], "spine": -12, "head": [-14, -30], "arm_r": [168, 6], "fore_r": 18, "arm_l": [-34, 30], "fore_l": 96, "leg_l": [24, 6], "shin_l": 18, "leg_r": [-30, 8], "shin_r": 10, "hips_at": [0, 0.08, 0.12]}, "in"],
		[0.5, {"chest": [-13, 38], "spine": -9, "head": [-12, -26], "arm_r": [160, 6], "fore_r": 26, "arm_l": [-28, 30], "fore_l": 90, "leg_l": [22, 6], "shin_l": 18, "leg_r": [-26, 8], "shin_r": 12, "hips_at": [0, 0.05, 0.1]}]]),
	"world": Clip.make(1.0, [[0.0, {}], # Rises behind him, arms gathered, and throws them open as time stops.
		[0.12, {"chest": [20, 0], "spine": 10, "head": [14, 0], "arm_r": [64, -14], "fore_r": 118, "arm_l": [64, -14], "fore_l": 118, "leg_l": [30, 10], "shin_l": 44, "leg_r": [6, 10], "shin_r": 48, "hips_at": [0, -0.12, 0]}],
		[0.24, {"chest": [-20, 0], "spine": -10, "head": [-10, 0], "arm_r": [24, 66], "fore_r": 74, "arm_l": [24, 66], "fore_l": 74, "leg_l": [16, 20], "shin_l": 20, "leg_r": [-16, 20], "shin_r": 26}, "in"],
		[1.0, {"chest": [-17, 0], "spine": -8, "head": [-8, 0], "arm_r": [22, 62], "fore_r": 80, "arm_l": [22, 62], "fore_l": 80, "leg_l": [14, 19], "shin_l": 22, "leg_r": [-14, 19], "shin_r": 28}]]),
	"pose": Clip.make(1.2, [[0.0, {}], [0.08, _FLEX, "over"], [1.2, _FLEX, "line"]]),
	"rush": Clip.make(RUSH - LOCK - 0.05, _rush_keys()),
	"wind": Clip.make(LOCK + 0.1, [_blow_keys(0.0, 0.2, 0.3, 0.4)[0], _blow_keys(0.0, 0.2, 0.3, 0.4)[1], [LOCK + 0.1, _blow_keys(0.0, 0.2, 0.3, 0.4)[1][1]]]),
	"charge": Clip.make(0.6, [_blow_keys(0.0, 0.0, 0.07, 0.6)[1], _blow_keys(0.0, 0.0, 0.07, 0.6)[2], _blow_keys(0.0, 0.0, 0.07, 0.6)[3]]),
	"last": Clip.make(0.65, _blow_keys(0.0, 0.14, 0.24, 0.65)),
	"point": Clip.make(1.3, [[0.0, {}], [0.045, {"chest": [6, 34], "head": [-4, -30], "arm_r": [104, 32], "fore_r": 0, "arm_l": [-24, 26], "fore_l": 70, "leg_l": [26, 8], "shin_l": 24, "leg_r": [-22, 10], "shin_r": 8}],
		[1.3, {"chest": [6, 34], "head": [-4, -30], "arm_r": [104, 32], "fore_r": 0, "arm_l": [-24, 26], "fore_l": 70, "leg_l": [26, 8], "shin_l": 24, "leg_r": [-22, 10], "shin_r": 8}]]),
	"vine": Clip.make(GRAB_END, [[0.0, {}], [0.055, {"chest": [-10, -46], "spine": -8, "head": [2, 36], "arm_r": [-44, 40], "fore_r": 100, "fist_r": 0.3, "arm_l": [70, 10], "fore_l": 30, "leg_l": [28, 8], "shin_l": 26, "leg_r": [-24, 10], "shin_r": 14}],
		[0.09, {"chest": [16, 44], "spine": 12, "head": [-10, -38], "arm_r": [116, 40], "fore_r": 0, "fist_r": 0.15, "arm_l": [-30, 36], "fore_l": 90, "leg_l": [42, 6], "shin_l": 40, "leg_r": [-36, 8], "shin_r": 8}, "in"],
		[YANK, {"chest": [8, 34], "spine": 6, "head": [-6, -30], "arm_r": [104, 32], "fore_r": 0, "fist_r": 0.75, "arm_l": [-24, 34], "fore_l": 90, "leg_l": [40, 6], "shin_l": 38, "leg_r": [-34, 8], "shin_r": 8}],
		[YANK + 0.07, {"chest": [-14, -40], "spine": -10, "head": [2, 32], "arm_r": [10, 40], "fore_r": 112, "fist_r": 1, "arm_l": [60, 20], "fore_l": 50, "leg_l": [30, 8], "shin_l": 26, "leg_r": [-26, 10], "shin_r": 16}],
		[GRAB_END, {"chest": [-8, -30], "spine": -6, "head": [2, 26], "arm_r": [10, 40], "fore_r": 100, "fist_r": 1}]]),
}


## Drawn back until `back`, there at `hit`: the whole body goes into it, from the rear foot up.
static func _blow_keys(start: float, back: float, hit: float, end: float) -> Array:
	return [[start, {}], [back, {"chest": [-20, -58], "spine": -12, "head": [4, 42], "arm_r": [-56, 50], "fore_r": 132, "arm_l": [92, 4], "fore_l": 10, "leg_l": [32, 8], "shin_l": 34, "leg_r": [-28, 10], "shin_r": 20, "hips_at": [0, -0.1, -0.08]}],
		[hit, {"chest": [16, 56], "spine": 12, "head": [-8, -46], "arm_r": [116, 48], "fore_r": 0, "arm_l": [-44, 40], "fore_l": 104, "leg_l": [50, 6], "shin_l": 48, "leg_r": [-42, 8], "shin_r": 8, "hips_at": [0, -0.14, 0.12]}, "in"],
		[end, {"chest": [13, 48], "spine": 10, "head": [-7, -40], "arm_r": [111, 42], "fore_r": 5, "arm_l": [-36, 40], "fore_l": 100, "leg_l": [46, 6], "shin_l": 44, "leg_r": [-38, 8], "shin_r": 8, "hips_at": [0, -0.12, 0.08]}]]


static func _big() -> Clip:
	return Clip.make(0.72, _blow_keys(0.0, 0.17, 0.26, 0.72))


static func _rush_keys() -> Array:
	var keys := [[0.0, {}]]
	for i in RUSH_HITS + 1:
		var a := "arm_l" if i % 2 == 0 else "arm_r"
		var b := "arm_r" if i % 2 == 0 else "arm_l"
		keys.append([0.1 + i * RUSH_STEP, {a: [112 + (i * 37 % 34) - 17, 18 + (i * 53 % 24)], a.replace("arm", "fore"): 0, b: [10, 44], b.replace("arm", "fore"): 128, "chest": [16, -30 if i % 2 == 0 else 30], "spine": 8, "head": [-14, 18 if i % 2 == 0 else -18],
			"leg_l": [38, 10], "shin_l": 40, "leg_r": [-30, 12], "shin_r": 12, "hips_at": [0, -0.1, 0]}, "line"])
	return keys


## Shows Star Platinum, relative to Jotaro. to: slides there, beginning after `wait`, in `secs_to`.
func _stand(c: Cast, pose: String, secs: float, at := Vector3(0.55, 0.2, -0.75), to := Vector3.INF, wait := 0.0, secs_to := 0.1) -> void:
	var s: Body = c.f.get_meta("stand")
	s.position = at
	c.f.mem.slide = [at, to, -wait, secs_to] if to.is_finite() else []
	s.visible = true
	s.fade(0.12)
	s.play(_POSES[pose])
	c.f.mem.stand = secs + 0.12


## A move of his is over. Before `whole` seconds: broken off, so he goes at once.
static func _put_away(c: Cast, whole: float) -> void:
	var reach: RefCounted = c.f.get_meta("reach")
	reach.home()
	reach.swell = 0.0
	if c.t < whole:
		c.f.mem.stand = minf(c.f.mem.get("stand", 0.0), 0.15)


static func _after_image(c: Cast) -> void:
	var s: Body = c.f.get_meta("stand")
	s.ghost(c.arena.fx, PURPLE, 0.22)


func wiped(f: Fighter) -> void:
	super.wiped(f)
	f.get_meta("shell").visible = false


func tick(f: Fighter, dt: float) -> void:
	var s: Body = f.get_meta("stand")
	var shell: MeshInstance3D = f.get_meta("shell")
	var left_of_it := f.shield() / SHIELD
	if left_of_it > 0.0: # Doesn't recharge while he has it.
		f.cooldowns[5] = POSE_AGAIN
		f.cooldown_full[5] = POSE_AGAIN
	shell.visible = left_of_it > 0.0
	if shell.visible: # Fainter the less is left; flickers when its time is nearly up.
		var ends: float = f.buffs.shield.left
		shell.scale = Vector3(0.95, 1.25, 0.95) * smoothstep(0.0, 0.15, SHIELD_FOR - ends)
		(shell.material_override as ShaderMaterial).set_shader_parameter("strength", (0.15 + 0.35 * left_of_it) * (1.0 if ends > 1.0 or sin(ends * 40.0) > 0.0 else 0.3))
	if f.mem.get("stand", 0.0) > 0.0:
		f.mem.stand -= dt
		s.fade(clampf(1.0 - f.mem.stand * 7.0, 0.12, 1.0))
	else:
		s.visible = false
	if s.visible:
		var way: Array = f.mem.get("slide", [])
		if not way.is_empty():
			way[2] += dt
			var x := clampf(way[2] / way[3], 0.0, 1.0)
			s.position = (way[0] as Vector3).lerp(way[1], 1.0 - pow(1.0 - x, 2.0))
		s.animate(dt, Vector3.ZERO, "ground", f.intent.pitch)
	if f.mem.has("stop"): # The seconds nobody else has. Twice as fast toward the end.
		var left: float = f.mem.stop - f.arena.clock
		var tick_no := ceili(left) if left > 2.0 else ceili(left * 2.0) - 100
		if left < STOP - 1.5 and tick_no != f.mem.get("tock", 0):
			f.mem.tock = tick_no
			Sfx.at("sfx/jotaro/clock", f.center(), 2.0)
		if left < SWELL and not f.mem.has("swell"): # Grows until everything goes on.
			f.mem.swell = true
			Sfx.at("sfx/jotaro/time_resume", f.center())
	if f.mem.has("stop") and f.arena.clock >= f.mem.stop:
		f.mem.erase("stop")
		f.mem.erase("swell")


# --- As a computer player --------------------------------------------------------------------------------------------

## Guerilla warfare: he keeps the length of his own punch away, pokes and pulls from there, goes in with the rush, and is gone again.
func habits(f: Fighter, b: Bot) -> void:
	if f.mem.has("stop"):
		_while_it_stands(f, b)
		return
	var now := f.arena.clock
	if b.doing(1):
		b.memo.out_till = now + 1.8
	var out := now < float(b.memo.get("out_till", 0.0))
	b.keep = Vector2(6.5, 9.0) if out else Vector2(4.2, 5.8)
	b.from[0] = Vector2(0.0, 6.6) # The step he takes with it is part of its reach.
	b.from[1] = Vector2(1.5, 7.5)
	b.want[1] = 0.0 if out or b.goal.untouchable() else (6.0 if b.busy(b.goal) else 1.5) # Best on somebody he has just pulled in.
	b.from[4] = Vector2(4.5, 12.5)
	b.want[4] = 3.0
	var marked := Mark.of(f)
	b.want[2] = 1.5 if marked.is_empty() else 0.0
	b.from[2] = Vector2(3.0, 30.0)
	for v in marked: # Now it is Time Skip.
		if v.global_position.distance_to(f.global_position) > 4.0 and not b.doing(1):
			b.want[2] = 2.0
			b.anywhere = [2]
	b.want[5] = 0.0
	if b.near > 6.5 and b.near < 25.0 and f.shield() <= 0.0 and not b.doing(1): # Before they are on him.
		b.want[5] = 1.5
		b.anywhere.append(5)
	b.want[3] = 1.0 if b.around(12.0) > 0 else 0.0
	b.from[3] = Vector2(0.0, 14.0)


## The World: only fists. Whoever has had enough to be finished when time goes on is done, and the next one is due.
func _while_it_stands(f: Fighter, b: Bot) -> void:
	b.keep = Vector2(0.0, 3.4)
	b.want = {1: 1.5, 2: 0.0, 4: 0.0, 5: 0.0}
	b.from[0] = Vector2(0.0, 6.6)
	b.from[1] = Vector2(0.0, 10.0)
	var left: float = f.mem.stop - f.arena.clock
	if left < 1.5: # Too late to start one of those.
		b.want[1] = 0.0
	if f.cast and f.cast.t < f.cast.move.cancel: # First what he is doing.
		return
	if b.memo.get("stood", 0.0) == f.mem.stop and not _had_enough(f, b.goal):
		return
	var next: Fighter = null
	var score := INF
	for v in f.arena.enemies(f):
		var far := v.global_position.distance_to(f.global_position)
		if v.untouchable() or _had_enough(f, v) or far > speed * left:
			continue
		var s := far + (v.health - _waiting(f, v)) * 0.25
		if s < score:
			score = s
			next = v
	b.memo.stood = f.mem.stop
	b.turn_to(next)
	b.stick()


## The damage that lands on them when time goes on.
static func _waiting(f: Fighter, v: Fighter) -> float:
	return float(f.arena._kept.get(v.seat, {}).get("d", 0.0)) * v.stat("taken")


static func _had_enough(f: Fighter, v: Fighter) -> bool:
	var got := _waiting(f, v)
	return got >= v.health + 2.0 or got >= 45.0


func fancies(f: Fighter, v: Fighter) -> float:
	if f.mem.has("stop"): # Those he can finish.
		return -30.0 if _had_enough(f, v) else (1.0 - Bot.life(v)) * 14.0
	return 4.0 if v in Mark.of(f) else 0.0
