extends "res://src/roster/parts/arts.gd"
## Attack types made for the guest fighters, on top of the shared ones in arts.gd. The same rules: each returns a finished Move.

const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const Props := preload("res://src/roster/parts/props.gd")

static var _OVERHEAD := Clip.make(0.8, [[0.0, {}], [0.3, {"spine": -12, "chest": -14, "arm_r": [185, 6], "arm_l": [176, 8], "fore_r": 40, "fore_l": 46, "head": 4}],
	[0.38, {"spine": 20, "chest": 24, "arm_r": [70, 0], "arm_l": [70, 0], "fore_r": 4, "fore_l": 8, "head": -18}, "in"], [0.62, {"spine": 20, "chest": 22, "arm_r": [66, 0], "arm_l": [66, 0], "fore_r": 6, "fore_l": 10, "head": -18}], [0.8, {}]])
static var _POINT := Clip.make(0.9, [[0.0, {}], [0.12, {"chest": [4, 24], "arm_r": [92, 2], "fore_r": 4, "head": [0, -20], "fist_r": 0}], [0.6, {"chest": [4, 24], "arm_r": [92, 2], "fore_r": 4, "head": [0, -20], "fist_r": 0}],
	[0.68, {"chest": [10, 20], "arm_r": [84, 2], "fore_r": 40, "head": [-4, -18], "fist_r": 1}, "in"], [0.9, {}]])
static var _LIFT := Clip.make(1.5, [[0.0, {}], [0.14, {"spine": 18, "chest": 12, "arm_l": [80, 30], "arm_r": [80, 30], "fore_l": 20, "fore_r": 20}],
	[0.3, {"spine": -8, "chest": -10, "arm_l": [150, 4], "arm_r": [150, 4], "fore_l": 50, "fore_r": 50}], [1.0, {"spine": -8, "chest": -10, "arm_l": [150, 4], "arm_r": [150, 4], "fore_l": 50, "fore_r": 50}],
	[1.12, {"spine": 28, "chest": 22, "head": -20, "arm_l": [54, 8], "arm_r": [54, 8], "fore_l": 6, "fore_r": 6}, "in"], [1.5, {}]], {"aims": false})
static var _AIM := Clip.make(0.5, [[0.0, {}], [0.05, {"arm_r": [84, 6], "fore_r": 10, "arm_l": [88, -14], "fore_l": 30, "chest": [6, 14], "head": [2, -20]}],
	[0.4, {"arm_r": [86, 6], "fore_r": 14, "arm_l": [90, -14], "fore_l": 34, "chest": [2, 14], "head": [0, -20]}], [0.5, {}]])


# --- Dressing a move up ----------------------------------------------------------------------------------------------

## Adds a sound to a move.
static func hear(m: Move, event: String, t := 0.0, db := 0.0, pitch := 1.0) -> Move:
	return m.at(t, func(c: Cast) -> void: c.sound(event, db, pitch))


## Adds words over the fighter's head.
static func shout(m: Move, words: String, t := 0.0, size := 1.1) -> Move:
	return m.at(t, func(c: Cast) -> void: c.fx().word(words, c.f.top() + Vector3.UP * 0.35, c.f.def.color, size, 0.9))


## Adds music that goes with an ultimate.
static func tune(m: Move, event: String, secs: float, loud := false) -> Move:
	return m.at(0.0, func(c: Cast) -> void: Kit2.jam(c, "music/" + event, secs, loud))


## Shows something in the fighter's hand (stored with f.set_meta) only while the move runs, and hides another.
static func wield(m: Move, show: String, hide := "") -> Move:
	return m.at(0.0, func(c: Cast) -> void:
		(c.f.get_meta(show) as Node3D).visible = true
		if hide != "":
			(c.f.get_meta(hide) as Node3D).visible = false) \
		.after(func(c: Cast) -> void:
			(c.f.get_meta(show) as Node3D).visible = false
			if hide != "":
				(c.f.get_meta(hide) as Node3D).visible = true)


## Where a move goes: the person aimed at, or the floor under the reticle.
static func spot(c: Cast, far: float) -> Vector3:
	return Kit.aim_floor(c, far)


# --- Shots -----------------------------------------------------------------------------------------------------------

## Hand it to a shot as on_tick: keeps it on the floor, so it rolls or runs, up steps too.
static func crawl(s: Shot, dt: float, high := 0.3) -> void:
	var ahead := s.global_position + (s.velocity * Vector3(1, 0, 1)).normalized() * 0.5
	var h := s.cast.arena.ray(ahead + Vector3.UP * 1.1, ahead + Vector3.DOWN * 1.6)
	if h.is_empty():
		s.velocity.y -= 24.0 * dt
		return
	s.velocity.y = 0.0
	s.global_position.y = h.position.y + high


## Hand it to a shot as on_tick: turns round after a while and flies home, hitting again on the way.
static func home_again(s: Shot, dt: float, after: float) -> void:
	var age: float = s.get_meta("age", 0.0) + dt
	s.set_meta("age", age)
	if age < after:
		return
	if not s.has_meta("back"):
		s.set_meta("back", true)
		s._hits.clear()
	var home := s.cast.f.center() - s.global_position
	s.velocity = s.velocity.move_toward(home.normalized() * 32.0, 150.0 * dt)
	if home.length() < 1.3:
		s.end(s.global_position, Vector3.UP)


## A gun as the basic attack. count shots, every seconds apart; rest: seconds until the next pull.
static func gun(label: String, info: String, icon: String, o: Dictionary, count: int, every: float, rest: float, far := 20.0) -> Move:
	var secs := 0.06 + every * (count - 1) + rest
	var c := Clip.make(secs, [[0.0, {}], [0.04, _AIM.keys[1][1]], [secs * 0.85, _AIM.keys[2][1], "line"], [secs, {}]])
	return Move.new(label, info).time(secs, secs * 0.9).with({"reach": far, "walk": 0.75, "icon": icon, "anim": c}) \
		.every(0.06, every, count, func(c2: Cast, i: int) -> void:
			var one := o.duplicate()
			one.from = c2.f.muzzle(0.95, 0.2)
			c2.shoot(one)
			c2.fx().burst(one.from + c2.aim() * float(o.get("barrel", 0.0)), {"count": 4, "dir": c2.aim(), "spread": 18.0, "speed": 5.0, "color": Color(3.0, 2.0, 0.8), "size": 0.2, "life": 0.08, "gravity": 0.0})
			c2.f.body.squash(-0.03)
			if i == 0 or not o.get("one_sound", false):
				c2.sound(o.get("shot_sound", "launcher"), o.get("shot_db", -7.0), o.get("pitch", 1.0)))


# --- Close up --------------------------------------------------------------------------------------------------------

## A wedge in front that keeps hitting. show(cast, index) draws each puff of it.
static func cone(label: String, info: String, icon: String, cd: float, reach: float, arc: float, ticks: int, hit: Dictionary, show: Callable, clip: Clip = null) -> Move:
	return _move(label, info, icon, cd, 0.35 + ticks * 0.1, reach, clip if clip else _THROW, {"walk": 0.5}) \
		.every(0.16, 0.1, ticks, func(c: Cast, i: int) -> void:
			var last := i == ticks - 1
			var h := {"dmg": 1.5, "reach": reach, "arc": arc, "stun": 0.2, "melee": false, "key": "c%d" % i, "flurry": not last}
			h.merge(hit, true)
			h.knock = float(hit.get("knock", 12.0)) if last else 0.8
			if not last:
				h.erase("word")
			c.melee(h)
			show.call(c, i))


## Breathes people in, then spits whoever was swallowed.
static func inhale(label: String, info: String, icon: String, cd: float, reach: float, dmg: float, knock: float) -> Move:
	return _move(label, info, icon, cd, 1.45, reach, Clip.make(1.45, [[0.0, {}], [0.15, {"spine": -8, "chest": -12, "head": -10, "arm_l": [30, 60], "arm_r": [30, 60]}], [0.85, {"spine": -10, "chest": -16, "head": -12, "arm_l": [30, 66], "arm_r": [30, 66]}],
			[1.12, {"spine": 18, "chest": 20, "head": -14, "arm_l": [-20, 40], "arm_r": [-20, 40]}, "in"], [1.45, {}]]), {"walk": 0.35, "tough": true}) \
		.every(0.12, 0.08, 8, func(c: Cast, i: int) -> void:
			if c.mine():
				for v in c.arena.targets(c.f):
					var d := v.global_position - c.f.global_position
					if d.length() < reach and absf(d.y) < 2.5 and c.flat().angle_to(d * Vector3(1, 0, 1)) < 0.75 and not c.arena.wall_between(c.f.center(), v.center()):
						c.hit(v, {"dmg": 0.3, "knock": 6.0, "lift": 0.1, "stun": 0.2, "dir": -d, "melee": false, "flurry": true, "key": "in%d" % i})
			for k in 3:
				var off := Vector3(c.rng.randf_range(-1.4, 1.4), c.rng.randf_range(-0.8, 1.2), 0)
				var from := c.f.muzzle() + Basis(Vector3.UP, c.f.intent.yaw) * (off + Vector3(0, 0, -reach * 0.8))
				c.fx().burst(from, {"count": 3, "dir": c.f.muzzle() - from, "spread": 4.0, "speed": reach * 3.0, "color": Color(1.0, 1.0, 1.0, 0.6), "size": 0.12, "stretch": 5.0, "life": 0.28, "gravity": 0.0, "drag": 0.0})
			if i % 3 == 0:
				c.sound("whoosh", -2.0, 0.6)) \
		.at(0.78, func(c: Cast) -> void:
			c.data.got = c.melee({"dmg": 1.0, "knock": 0.0, "reach": 2.6, "arc": 130.0, "hold": 0.9, "flurry": true, "key": "swallow", "sound": "grab"})) \
		.during(0.8, 1.08, func(c: Cast, _dt: float) -> void:
			for v in Kit2.held(c): # Inside him for a moment.
				Kit2.carry(c, v, Basis(Vector3.UP, c.f.facing) * Vector3(0, -0.1, 0.6))) \
		.at(1.1, func(c: Cast) -> void:
			for v in Kit2.held(c):
				c.hit(v, {"dmg": dmg, "knock": knock, "lift": 0.3, "dir": c.flat(), "key": "spit", "word": "PTOO!", "sound": "punch_heavy"})
			c.shoot({"made": Props.star.bind(Color("ffd84a"), 0.45), "color": Color("ffd84a"), "speed": 30.0, "life": 0.7, "dmg": 5.0, "knock": 8.0})
			c.f.body.squash(0.25)
			c.sound("launch", 0.0, 1.3)) \
		.after(func(c: Cast) -> void: Kit2.let_go(c))


## Grabs somebody, jumps up spinning with them upside down, and drives them into the floor. drops above 1: slams them that often first.
static func piledriver(label: String, info: String, icon: String, cd: float, dmg: float, knock: float, up: float, drops := 0) -> Move:
	var lead := drops * 0.42
	var land := lead + 0.45 + up / 18.0
	var clip := Clip.make(land + 0.4, [[0.0, {}], [0.14, _LIFT.keys[1][1]], [0.3, _LIFT.keys[2][1]], [land - 0.1, _LIFT.keys[3][1], "line"], [land, _LIFT.keys[4][1], "in"], [land + 0.4, {}]], {"aims": false})
	var m := _move(label, info, icon, cd, land + 0.4, 2.4, clip, {"lunge": 3.2, "walk": 0.2, "tough": true, "turn": false}) \
		.at(0.14, func(c: Cast) -> void:
			c.melee({"dmg": 2.0, "knock": 0.0, "reach": 2.6, "arc": 120.0, "hold": land + 0.3, "flurry": true, "key": "grab", "sound": "grab"})
			c.sound("whoosh", -2.0, 0.7)) \
		.during(0.15, land, func(c: Cast, dt: float) -> void:
			var who := Kit2.held(c)
			if not who.is_empty():
				c.data.got = true
			elif c.t > 0.34 and not c.data.has("got"):
				c.finish()
				return
			var x := clampf((c.t - 0.2) * 6.0, 0.0, 1.0)
			for v in who:
				Kit2.carry(c, v, (Basis(Vector3.UP, c.f.facing) * Vector3(0, 0, 0.5) + Vector3.UP * 0.9) * x, Vector3(180.0 * x, rad_to_deg(c.f.facing), 0))
			if c.data.has("got") and c.t > lead + 0.42:
				c.f.facing += dt * 24.0
				if int(c.t * 60.0) % 4 == 0:
					c.fx().ring(c.f.global_position + Vector3.UP * 0.4, 1.3, c.f.def.color, 0.22)
				if c.mine() and c.t > land - 0.24:
					c.f.velocity.y = -30.0)
	for i in drops:
		m.at(0.5 + i * 0.42, func(c: Cast) -> void:
			for v in Kit2.held(c):
				c.hit(v, {"dmg": dmg * 0.22, "knock": 0.0, "flurry": true, "key": "drop%d" % i, "sound": "slam"})
			c.fx().dust(c.f.global_position, 14)
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 2.2, c.f.def.color, 0.25)
			c.f.body.squash(-0.3))
	return m.at(lead + 0.42, func(c: Cast) -> void:
			if c.data.has("got"):
				c.hop(up)
				c.sound("launch", -2.0, 0.8)) \
		.at(land, func(c: Cast) -> void:
			for v in Kit2.held(c):
				c.hit(v, {"dmg": dmg * (1.0 - 0.22 * drops), "knock": knock, "lift": 0.7, "dir": c.flat(), "key": "pile", "word": label.to_upper() + "!", "sound": "punch_heavy"})
			c.blast({"radius": 3.0, "dmg": 5.0, "knock": 11.0, "lift": 0.5, "key": "near"})
			c.fx().explosion(c.f.global_position + Vector3.UP * 0.2, 2.0, c.f.def.color)
			c.fx().dust(c.f.global_position, 24)
			c.f.body.squash(-0.4)
			c.sound("slam", 3.0, 0.7)) \
		.after(func(c: Cast) -> void: Kit2.let_go(c))


## Several overhead slams in a row, each a shockwave in front.
static func slams(label: String, info: String, icon: String, cd: float, count: int, step: float, radius: float, hit: Dictionary, noise := "slam") -> Move:
	var keys := [[0.0, {}]]
	for i in count:
		var t := i * step
		keys.append([t + step * 0.4, _OVERHEAD.keys[1][1]])
		keys.append([t + step * 0.52, _OVERHEAD.keys[2][1], "in"])
		keys.append([t + step * 0.8, _OVERHEAD.keys[3][1]])
	keys.append([count * step + 0.15, {}])
	return _move(label, info, icon, cd, count * step + 0.15, radius, Clip.make(count * step + 0.15, keys, {"aims": false}), {"walk": 0.6, "tough": true, "lunge": 3.0}) \
		.every(step * 0.5, step, count, func(c: Cast, i: int) -> void:
			var at := Kit.floor_at(c.arena, c.f.global_position + c.flat() * 1.6)
			var h := {"at": at + Vector3.UP * 0.7, "radius": radius, "dmg": 12.0, "knock": 16.0, "lift": 0.55, "key": "s%d" % i}
			h.merge(hit, true)
			if i < count - 1: # Pinned until the last one.
				h.merge({"knock": 2.5, "stun": step, "flurry": true}, true)
			c.blast(h)
			c.fx().ring(at + Vector3.UP * 0.1, radius, c.f.def.color, 0.35)
			c.fx().explosion(at + Vector3.UP * 0.3, radius * 0.55, c.f.def.color)
			c.fx().dust(at, 14)
			c.f.body.squash(-0.25)
			c.sound(noise, 1.0))


# --- From afar -------------------------------------------------------------------------------------------------------

## Things fall on the aimed place after a warning. o: made (callable), lead (s), radius, far, count, step, spread, spin,
## color, noise, after (callable: cast, place). The last one is hit_last if there is one.
static func fall(label: String, info: String, icon: String, cd: float, o: Dictionary, hit: Dictionary, hit_last := {}) -> Move:
	var lead: float = o.get("lead", 0.6)
	var count: int = o.get("count", 1)
	return _move(label, info, icon, cd, 0.7, float(o.get("far", 14.0)) * 0.9, _RAISE, {"walk": 0.35, "reach_min": 1.5}) \
		.at(0.18, func(c: Cast) -> void:
			var mid := spot(c, o.get("far", 14.0))
			var col: Color = o.get("color", c.f.def.color)
			var wide: float = o.get("spread", 0.0)
			for i in count:
				var last := i == count - 1
				var r: float = o.get("radius", 3.0) * (1.4 if last and not hit_last.is_empty() else 1.0)
				var off := Vector3.ZERO if last or wide <= 0.0 else Vector3(c.rng.randf_range(-wide, wide), 0, c.rng.randf_range(-wide, wide))
				var place := Kit.floor_at(c.arena, mid + off)
				var lands: float = lead + float(o.get("step", 0.16)) * i
				var what: Node3D = (o.made as Callable).call()
				if last and not hit_last.is_empty():
					what.scale *= 1.8
				Kit.warn(c, place, r, lands, col)
				c.thing({"at": place + Vector3.UP * 24.0, "look": Kit2.group([what]), "life": lands,
					"tick": func(th: Thing, dt: float) -> void:
						th.global_position = place + Vector3.UP * 24.0 * clampf((lands - th.age) / 0.4, 0.0, 1.0)
						th.look.rotation.y += dt * float(o.get("spin", 0.0)),
					"end": func(th: Thing) -> void:
						var h := {"at": place + Vector3.UP * 0.6, "radius": r, "dmg": 10.0, "knock": 14.0, "lift": 0.65, "melee": false, "key": th.key}
						h.merge(hit, true)
						if last:
							h.merge(hit_last, true)
						c.blast(h)
						c.arena.fx.explosion(place + Vector3.UP * 0.4, r * 0.75, col)
						Sfx.at(o.get("noise", "explosion"), place, -2.0)
						if o.has("after"):
							o.after.call(c, place)}))


## Marks one person; a moment later it goes off on them, wherever they are, if they can still be seen. A wall in between beats it.
static func doom(label: String, info: String, icon: String, cd: float, far: float, wait: float, hit: Dictionary, made: Callable, noise := "explosion") -> Move:
	return _move(label, info, icon, cd, wait + 0.2, far, Clip.make(wait + 0.2, [[0.0, {}], [0.12, _POINT.keys[1][1]], [wait - 0.06, _POINT.keys[2][1]], [wait, _POINT.keys[3][1], "in"], [wait + 0.2, {}]]), {"walk": 0.6, "reach_min": 1.0}) \
		.at(0.1, func(c: Cast) -> void:
			var v := c.target
			if not is_instance_valid(v) or not v.alive() or v.global_position.distance_to(c.f.global_position) > far:
				c.sound("ui_error", -4.0)
				c.finish()
				return
			c.data.eye = c.thing({"at": v.center(), "look": Kit2.group([made.call()]), "life": wait - 0.1, "tick": func(th: Thing, _dt: float) -> void:
				if not is_instance_valid(v) or not v.alive():
					th.finish()
					return
				var to := (c.f.center() - v.center()).normalized()
				th.global_position = v.center() + to * (v.radius() + 0.35)
				th.look.look_at(th.global_position - to, Vector3.UP)
				th.look.scale = Vector3.ONE * (1.0 + 0.8 * th.age / wait)})) \
		.at(wait, func(c: Cast) -> void:
			var v := c.target
			if not is_instance_valid(v) or not v.alive() or not c.data.has("eye"):
				return
			c.fx().explosion(v.center(), 1.8, c.f.def.color)
			Sfx.at(noise if "/" in noise else "common/" + noise, v.center(), 0.0)
			if c.mine() and not c.arena.wall_between(c.f.center(), v.center()):
				var h := {"dmg": 13.0, "knock": 15.0, "lift": 0.6, "melee": false}
				h.merge(hit, true)
				c.hit(v, h)) \
		.after(func(c: Cast) -> void:
			if is_instance_valid(c.data.get("eye")):
				(c.data.eye as Thing).finish())


## A ring of shots round the aimed place that closes in. Out by a jump over it.
static func cage(label: String, info: String, icon: String, cd: float, count: int, wide: float, secs: float, hit: Dictionary, made: Callable) -> Move:
	return _move(label, info, icon, cd, 0.55, 13.0, _RAISE, {"walk": 0.5, "reach_min": 1.5}) \
		.at(0.16, func(c: Cast) -> void:
			var look := Node3D.new()
			for i in count:
				var p: Node3D = made.call()
				look.add_child(p)
			c.sound("danmaku", -2.0)
			c.thing({"at": spot(c, 15.0) + Vector3.UP * 0.9, "look": look, "life": secs + 0.35, "tick": func(th: Thing, dt: float) -> void:
				var r := lerpf(wide, 0.3, clampf((th.age - 0.35) / secs, 0.0, 1.0))
				look.rotation.y += dt * 2.4
				for i in count:
					(look.get_child(i) as Node3D).position = Vector3(cos(TAU * i / count), 0, sin(TAU * i / count)) * r
				if not c.mine() or th.age < 0.35:
					return
				for v in c.arena.targets(c.f):
					var d := v.global_position + Vector3.UP * 0.9 - th.global_position
					if absf(d.y) < 1.3 and absf(Vector2(d.x, d.z).length() - r) < 0.4 + v.radius():
						var h := {"dmg": 9.0, "knock": 11.0, "lift": 0.5, "melee": false, "dir": -d, "key": th.key}
						h.merge(hit, true)
						c.hit(v, h),
			"end": func(th: Thing) -> void: c.arena.fx.ring(th.global_position, 1.6, c.f.def.color, 0.25)}))


## Vanishes, then stands behind the person aimed at and hits. rings: how often a sound warns them first.
static func behind(label: String, info: String, icon: String, cd: float, far: float, wait: float, hit: Dictionary, rings := 0, noise := "") -> Move:
	var m := _move(label, info, icon, cd, wait + 0.5, far, Clip.make(wait + 0.5, [[0.0, {}], [0.15, {"head": 10, "arm_l": [20, 6], "arm_r": [20, 6]}], [wait, {"chest": [-6, -36], "arm_r": [40, 50], "fore_r": 100, "head": [0, 26]}],
			[wait + 0.12, {"chest": [14, 36], "arm_r": [94, -6], "fore_r": 4, "head": [-6, -26]}, "in"], [wait + 0.5, {}]]), {"walk": 0.9, "reach_min": 2.0}) \
		.at(0.06, func(c: Cast) -> void:
			c.f.buff("gone", wait, {"unseen": true})
			c.fx().smoke(c.f.center(), 1.0, Color(c.f.def.color, 0.4), 12, 0.7))
	if rings > 0:
		m.every(0.1, (wait - 0.35) / rings, rings, func(c: Cast, i: int) -> void:
			c.sound(noise)
			if is_instance_valid(c.target) and c.target.alive():
				Sfx.at("sfx/%s/%s" % [c.f.def.id, noise], c.target.center())
				c.fx().word(["RING RING", "I'M NEAR THE BAR", "I'M IN THE ROOM"][mini(i, 2)], c.target.top() + Vector3.UP * 0.5, c.f.def.color, 1.0, 0.6)
				c.fx().ring(c.target.center(), 1.6, c.f.def.color, 0.4))
	return m.at(wait, func(c: Cast) -> void:
			var v := c.target
			if is_instance_valid(v) and v.alive() and v.global_position.distance_to(c.f.global_position) < far * 1.5:
				var back := Basis(Vector3.UP, v.facing) * Vector3(0, 0, 1.3 + v.radius())
				if c.arena.wall_between(v.center(), v.center() + back) or c.arena.ray(v.center() + back, v.center() + back + Vector3.DOWN * 6.0).is_empty():
					back = back.normalized() * 0.4
				if c.mine():
					c.f.global_position = v.global_position + back + Vector3.UP * 0.1
					c.f.velocity = Vector3.ZERO
					c.f.reset_physics_interpolation()
					c.f.safe = maxf(c.f.safe, 0.15)
			c.fx().smoke(c.f.center(), 0.8, Color(c.f.def.color, 0.4), 10, 0.5)) \
		.at(wait + 0.12, func(c: Cast) -> void:
			var h := {"radius": 2.4, "dmg": 9.0, "knock": 12.0, "lift": 0.45}
			h.merge(hit, true)
			c.blast(h)
			c.fx().slash(c.f, c.f.def.color, 2.6, -80.0, 80.0, 10.0)
			c.fx().ring(c.f.center(), 2.2, c.f.def.color, 0.25)
			c.sound("whoosh", 0.0, 1.2))


# --- Left in the arena -----------------------------------------------------------------------------------------------

## A place that keeps hitting, with its own look. o: radius, life, every, aimed (m), follow, pull, color, sound, made (callable),
## pulse (callable: thing) each time it hits.
static func field(label: String, info: String, icon: String, cd: float, o: Dictionary, hit: Dictionary) -> Move:
	var far: float = o.get("aimed", 0.0)
	var r: float = o.get("radius", 3.0)
	return _move(label, info, icon, cd, 0.5, maxf(far, r * 0.8), _LOB if far > 0.0 else _WIDE) \
		.at(0.2, func(c: Cast) -> void:
			var col: Color = o.get("color", c.f.def.color)
			var look := Node3D.new()
			look.add_child(Kit.disc(r, 0.04, Kit.glow(col, 0.3, float(o.get("alpha", 0.35)))))
			if o.has("made"):
				look.add_child((o.made as Callable).call())
			c.sound(o.get("sound", "splash"), -2.0)
			c.thing({"at": (spot(c, far) if far > 0.0 else Kit.floor_at(c.arena, c.f.global_position)) + Vector3.UP * 0.05, "look": look, "life": o.get("life", 4.0), "tick": func(th: Thing, dt: float) -> void:
				if o.get("follow", false):
					th.global_position = c.f.global_position + Vector3.UP * 0.05
					if not c.f.alive():
						th.finish()
						return
				th.mem.wait = th.mem.get("wait", 0.15) - dt
				if th.mem.wait > 0.0:
					return
				th.mem.wait = o.get("every", 0.5)
				th.mem.n = th.mem.get("n", 0) + 1
				if o.has("pulse"):
					o.pulse.call(th)
				else:
					c.arena.fx.ring(th.global_position + Vector3.UP * 0.05, r, col, 0.3)
				if not c.mine():
					return
				for v in c.arena.targets(c.f):
					var d := v.global_position - th.global_position
					if absf(d.y) > 2.4 or Vector2(d.x, d.z).length() > r + v.radius():
						continue
					var h := {"dmg": 2.0, "knock": 1.0, "stun": 0.1, "melee": false, "flurry": true, "key": "%s/%d" % [th.key, th.mem.n]}
					h.merge(hit, true)
					h.dir = -d if o.get("pull", false) else d
					c.hit(v, h)}))


## A dome that other people's shots can't get into.
static func dome(label: String, info: String, icon: String, cd: float, r: float, life: float) -> Move:
	return _move(label, info, icon, cd, 0.4, 9.0, _LOB, {"reach_min": 4.0}) \
		.at(0.16, func(c: Cast) -> void:
			var ball := Kit2.part(Kit2.ball(r), Kit2.bubble(c.f.def.color.lerp(Color("ffc85a"), 0.6), 0.9), Vector3.ZERO, Vector3.ZERO, false)
			var look := Kit2.group([ball, Kit.disc(0.3, 0.12, Kit.matte(Color("50545c"), 0.4))])
			c.sound("bubble_up")
			c.thing({"at": Kit.floor_at(c.arena, c.f.global_position), "look": look, "life": life, "tick": func(th: Thing, _dt: float) -> void:
				ball.scale = Vector3.ONE * minf(th.age * 6.0, 1.0)
				for s: Shot in c.arena.shots.values():
					if s.owner_f in c.arena.enemies(c.f) and s.global_position.distance_to(th.global_position) < r and s._flown > 0.5 and s.host == null:
						c.arena.fx.ring(s.global_position, 0.7, c.f.def.color, 0.2, s.global_position - th.global_position)
						s.o.erase("blast") # Stopped, not set off.
						s.end(s.global_position, Vector3.UP),
				"end": func(th: Thing) -> void:
					c.arena.fx.ring(th.global_position + Vector3.UP, r, c.f.def.color, 0.3)
					Sfx.at("sfx/%s/bubble_down" % c.f.def.id, th.global_position)}))


## Copies of the fighter stand round them for a while and shoot whenever they can. shot: Shot fields.
static func copies(label: String, info: String, icon: String, cd: float, count: int, life: float, every: float, shot: Dictionary) -> Move:
	return _move(label, info, icon, cd, 0.7, 14.0, _RAISE, {"walk": 0.4}) \
		.at(0.2, func(c: Cast) -> void:
			var look := Node3D.new()
			var th := c.thing({"at": c.f.global_position, "look": look, "life": life, "tick": func(t: Thing, dt: float) -> void:
				if not c.f.alive():
					t.finish()
					return
				t.global_position = c.f.global_position
				t.mem.wait = t.mem.get("wait", 0.3) - dt
				var fire: bool = t.mem.wait <= 0.0
				if fire:
					t.mem.wait = every
				for i in look.get_child_count():
					var b := look.get_child(i) as Body
					b.position = Basis(Vector3.UP, c.f.intent.yaw) * Vector3([-2.0, 2.0, 0.0][i % 3], 0.1, [0.3, 0.3, 1.9][i % 3])
					b.rotation.y = c.f.intent.yaw
					b.animate(dt, c.f.velocity, "ground", c.f.intent.pitch)
					if fire:
						b.play(_THROW)
						var one := shot.duplicate()
						one.from = b.global_position + Vector3.UP * c.f.def.height * 0.7
						one.dir = (c.f.bot.astray(one.from, c.target.center(), 1.0, c.target) - one.from) if c.f.bot and is_instance_valid(c.target) and c.target.alive() else c.arena.aim_point(c.f) - one.from
						if one.has("colors"):
							one.color = one.colors[(i + int(t.age / every)) % one.colors.size()]
							one.made = Props.gem.bind(one.color, 1.2)
						c.shoot(one)
				if fire:
					Sfx.at("danmaku", t.global_position, -8.0),
				"end": func(t: Thing) -> void:
					for b: Node3D in look.get_children():
						c.arena.fx.smoke(b.global_position + Vector3.UP, 0.8, Color(c.f.def.color, 0.4), 8, 0.6)})
			for i in count:
				var b := c.f.def.make_body()
				look.add_child(b)
				b.setup(c.f.def)
				b.wear(c.f.body.alt)
				c.fx().burst(th.global_position + Vector3.UP, {"count": 14, "speed": 6.0, "color": c.f.def.color, "size": 0.16, "life": 0.5, "gravity": 0.0}))


## Runs where the fighter looks, so it can be steered, and hits whoever is in the way.
static func steer(label: String, info: String, icon: String, cd: float, speed: float, secs: float, hit: Dictionary, more := {}) -> Move:
	var h := {"reach": 1.9, "arc": 170.0, "knock": 14.0, "lift": 0.55, "dmg": 9.0}
	h.merge(hit, true)
	var fields := more.duplicate()
	fields.erase("noise") # Another sound than the usual whoosh, or "" for none.
	var noise: String = more.get("noise", "dash")
	return _move(label, info, icon, cd, secs + 0.2, minf(speed * secs, 16.0), _TUCK, {"walk": 0.0, "tough": true}).with(fields) \
		.at(0.06, func(c: Cast) -> void:
			if noise != "":
				c.sound(noise)) \
		.during(0.06, secs, func(c: Cast, _dt: float) -> void:
			c.f.dash(c.flat() * speed, 0.1, false)
			c.melee(h)
			if int(c.t * 60.0) % 5 == 0:
				c.fx().dust(c.f.global_position, 3, -c.flat()))


## One or more quick hits at given moments; the last one uses finish on top of hit. swing: a pair of styles from guest.gd.
static func spec(label: String, info: String, icon: String, cd: float, times: Array, secs: float, hit: Dictionary, finish: Dictionary, noise: String, swing: Array) -> Move:
	var keys := [[0.0, {}]]
	var m := _move(label, info, icon, cd, secs, 2.8, null, {"lunge": 3.4, "walk": 0.3, "tough": true})
	for i in times.size():
		var t: float = times[i]
		var last := i == times.size() - 1
		var from: float = times[i - 1] if i > 0 else 0.0
		keys.append([lerpf(from, t, 0.55), swing[1][0]])
		keys.append([t, swing[1][1], "in"])
		m.at(t, func(c: Cast) -> void:
			var h := {"dmg": 6.0, "knock": 3.0, "lift": 0.45, "reach": 2.8, "arc": 120.0, "key": "p%d" % i, "flurry": not last}
			h.merge(hit, true)
			if last:
				h.merge(finish, true)
			c.melee(h)
			c.fx().slash(c.f, c.f.def.color, h.reach, -70.0, 70.0, 80.0)
			c.f.body.squash(-0.15)
			c.sound(noise))
	keys.append([lerpf(times[-1], secs, 0.6), swing[1][1]])
	keys.append([secs, {}])
	m.anim = Clip.make(secs, keys)
	return m


## Left on the floor and looks harmless; goes off when somebody else comes near.
static func gift(label: String, info: String, icon: String, cd: float, radius: float, hit: Dictionary, made: Callable, noise: String) -> Move:
	return _move(label, info, icon, cd, 0.45, 3.5, _LOB, {"walk": 0.7}) \
		.at(0.18, func(c: Cast) -> void:
			c.thing({"at": Kit.floor_at(c.arena, c.f.global_position + c.flat() * 1.2) + Vector3.UP * 0.02, "look": Kit2.group([made.call()]), "life": 14.0, "health": 6.0,
				"tick": func(th: Thing, _dt: float) -> void:
					th.look.scale = Vector3.ONE * (1.0 + 0.06 * sin(th.age * 7.0))
					if th.age < 0.6:
						return
					for v in c.arena.enemies(c.f):
						if v.global_position.distance_to(th.global_position) < 1.5 + v.radius():
							th.finish()
							return,
				"end": func(th: Thing) -> void:
					var h := {"at": th.global_position + Vector3.UP * 0.5, "radius": radius, "dmg": 13.0, "knock": 16.0, "lift": 0.75, "melee": false, "key": th.key}
					h.merge(hit, true)
					c.blast(h)
					c.arena.fx.explosion(th.global_position + Vector3.UP * 0.4, radius * 0.7, c.f.def.color)
					Sfx.at(noise, th.global_position)}))


## A solid wall with its own look.
static func barrier(label: String, info: String, icon: String, cd: float, size: Vector3, life: float, strength: float, made: Callable) -> Move:
	return _move(label, info, icon, cd, 0.4, 7.0, _RAISE, {"reach_min": 3.0}) \
		.at(0.14, func(c: Cast) -> void:
			var th := c.thing({"at": Kit.floor_at(c.arena, c.f.global_position + c.flat() * 2.2), "look": Kit2.group([made.call(size)]), "life": life, "health": strength, "solid": size,
				"end": func(t: Thing) -> void:
					c.arena.fx.debris(t.global_position + Vector3.UP, "keg")
					Sfx.at("metal_hit", t.global_position)})
			th.rotation.y = c.f.intent.yaw
			c.fx().dust(th.global_position, 12)
			c.sound("metal_hit", 2.0, 0.6))
