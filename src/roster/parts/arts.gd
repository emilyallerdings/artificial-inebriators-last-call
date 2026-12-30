extends RefCounted
## Attack types any fighter can be built from. Each function returns a finished Move; a fighter picks some and sets the numbers.
## cd 0 with ult() around it makes an ultimate. Hit fields: see Cast.

const Kit := preload("res://src/roster/parts/crew_kit.gd")

static var _THROW := Clip.make(0.5, [[0.0, {}], [0.13, {"chest": [-6, -32], "arm_r": [-40, 40], "fore_r": 70, "head": [0, 22]}],
	[0.19, {"chest": [10, 28], "arm_r": [94, 0], "fore_r": 2, "head": [-4, -20]}, "in"], [0.36, {"chest": [8, 24], "arm_r": [90, 0], "fore_r": 6, "head": [-4, -20]}], [0.5, {}]])
static var _LOB := Clip.make(0.55, [[0.0, {}], [0.15, {"chest": [-16, -20], "spine": -8, "arm_r": [170, 20], "fore_r": 70}],
	[0.22, {"chest": [18, 22], "spine": 12, "arm_r": [80, 0], "fore_r": 8}, "in"], [0.4, {"chest": [16, 20], "spine": 10, "arm_r": [66, 0], "fore_r": 12}], [0.55, {}]])
static var _WIDE := Clip.make(0.6, [[0.0, {}], [0.16, {"spine": 16, "chest": 14, "arm_l": [50, 0], "arm_r": [50, 0], "fore_l": 115, "fore_r": 115}],
	[0.24, {"spine": -10, "chest": -12, "head": -8, "arm_l": [30, 95], "arm_r": [30, 95], "fore_l": 6, "fore_r": 6}, "in"], [0.44, {"spine": -10, "chest": -12, "head": -8, "arm_l": [30, 92], "arm_r": [30, 92], "fore_l": 10, "fore_r": 10}], [0.6, {}]], {"aims": false})
static var _TUCK := Clip.make(0.6, [[0.0, {}], [0.1, {"spine": 22, "chest": [16, 24], "head": -26, "arm_r": [50, 20], "fore_r": 110, "arm_l": [-40, 24], "fore_l": 40}],
	[0.45, {"spine": 24, "chest": [18, 26], "head": -28, "arm_r": [54, 20], "fore_r": 112, "arm_l": [-44, 24], "fore_l": 40}], [0.6, {}]], {"aims": false})
static var _GUARD := Clip.make(1.0, [[0.0, {}], [0.08, {"spine": 10, "chest": 12, "head": 6, "arm_l": [84, -14], "arm_r": [84, -14], "fore_l": 110, "fore_r": 110}],
	[0.8, {"spine": 10, "chest": 12, "head": 6, "arm_l": [84, -14], "arm_r": [84, -14], "fore_l": 110, "fore_r": 110}], [1.0, {}]], {"aims": false})
static var _RAISE := Clip.make(0.7, [[0.0, {}], [0.16, {"spine": -10, "chest": -12, "head": -14, "arm_l": [165, 20], "arm_r": [165, 20], "fore_l": 14, "fore_r": 14}],
	[0.5, {"spine": -10, "chest": -12, "head": -14, "arm_l": [168, 24], "arm_r": [168, 24], "fore_l": 14, "fore_r": 14}], [0.7, {}]], {"aims": false})
static var _DIVE := Clip.make(1.2, [[0.0, {}], [0.12, {"spine": -12, "chest": -10, "arm_l": [160, 20], "arm_r": [160, 20], "fore_l": 30, "fore_r": 30}],
	[0.5, {"spine": -12, "chest": -10, "arm_l": [168, 20], "arm_r": [168, 20], "fore_l": 30, "fore_r": 30}], [0.75, {"spine": 26, "chest": 20, "head": -24, "arm_l": [60, 14], "arm_r": [60, 14], "fore_l": 4, "fore_r": 4}, "in"], [1.2, {}]], {"aims": false})


static func _move(label: String, info: String, icon: String, cd: float, secs: float, far: float, clip: Clip, more := {}) -> Move:
	var m := Move.new(label, info).time(secs, secs * 0.8).with({"cooldown": cd, "reach": far, "icon": icon, "anim": clip, "walk": 0.45})
	return m.with(more)


## Makes a move an ultimate: hits don't interrupt it. (Fx.ult plays the fanfare.)
static func ult(m: Move) -> Move:
	m.cooldown = 0.0
	m.tough = true
	return m


## Shots. o: Shot fields. count and fan (degrees across), or count and every (seconds between).
static func shots(label: String, info: String, icon: String, cd: float, o: Dictionary, count := 1, fan := 0.0, every := 0.0) -> Move:
	var far := minf(float(o.get("speed", 40.0)) * float(o.get("life", 1.2)) * 0.8, 24.0)
	var secs := 0.5 + every * (count - 1)
	var m := _move(label, info, icon, cd, secs, far, _LOB if o.get("gravity", 0.0) > 0.0 else _THROW, {"reach_min": 2.0, "walk": 0.6})
	return m.every(0.17, every, count, func(c: Cast, i: int) -> void:
		var one := o.duplicate()
		var from := c.f.muzzle()
		one.from = from
		if fan > 0.0 and count > 1:
			one.dir = (c.arena.aim_point(c.f) - from).normalized().rotated(Vector3.UP, deg_to_rad(lerpf(-fan, fan, i / float(count - 1)) * 0.5))
		c.shoot(one)
		if every > 0.0 or i == 0:
			c.fx().light(from, o.get("color", c.f.def.color), 4.0, 4.0, 0.1)
			c.sound(o.get("shot_sound", "launcher"), -4.0, o.get("pitch", 1.0)))


## Flies out and comes back, hitting both ways.
static func boomerang(label: String, info: String, icon: String, cd: float, o: Dictionary) -> Move:
	var full := {"speed": 26.0, "life": 1.5, "pierce": true, "look": "ball", "spin": 900.0, "radius": 0.6, "knock": 6.0}
	full.merge(o, true)
	full.on_tick = func(s: Shot, dt: float) -> void:
		var age: float = s.get_meta("age", 0.0) + dt
		s.set_meta("age", age)
		if age < 0.55:
			return
		if not s.has_meta("back"):
			s.set_meta("back", true)
			s._hits.clear()
		var home := s.cast.f.center() - s.global_position
		s.velocity = s.velocity.move_toward(home.normalized() * 30.0, 130.0 * dt)
		if home.length() < 1.2:
			s.end(s.global_position, Vector3.UP)
	return shots(label, info, icon, cd, full)


## Runs forward and hits whoever is in the way.
static func rush(label: String, info: String, icon: String, cd: float, speed: float, secs: float, hit: Dictionary, more := {}) -> Move:
	var h := {"reach": 1.9, "arc": 170.0, "knock": 14.0, "lift": 0.55, "dmg": 9.0}
	h.merge(hit, true)
	return _move(label, info, icon, cd, secs + 0.2, speed * secs, _TUCK, {"walk": 0.0}).with(more) \
		.at(0.06, func(c: Cast) -> void:
			c.dash(c.flat() * speed, secs, false)
			c.sound("dash")) \
		.during(0.06, secs + 0.08, func(c: Cast, _dt: float) -> void:
			c.melee(h)
			if int(c.t * 60.0) % 5 == 0:
				c.fx().sparks(c.f.global_position + Vector3.UP * 0.15, -c.flat() + Vector3.UP * 0.3, c.f.def.color, 3, 6.0))


## Jumps toward the aim; the landing hits everybody round it.
static func leap(label: String, info: String, icon: String, cd: float, up: float, ahead: float, radius: float, hit: Dictionary) -> Move:
	var h := {"radius": radius, "knock": 15.0, "lift": 0.65, "dmg": 11.0, "key": "land"}
	h.merge(hit, true)
	return _move(label, info, icon, cd, 1.7, ahead * 0.6, _DIVE, {"walk": 0.3}) \
		.at(0.08, func(c: Cast) -> void:
			c.dash(c.flat() * ahead, 0.55, false)
			c.hop(up)
			c.f.body.squash(0.25)
			c.sound("launch", -5.0)) \
		.during(0.35, 1.7, func(c: Cast, dt: float) -> void:
			if c.data.has("down"):
				return
			if c.mine() and c.t > 0.5:
				c.f.velocity.y -= 34.0 * dt
			if not c.f.grounded():
				var fell: float = c.data.get("fell", 0.0) # Off a ledge it takes longer: the move waits for the floor, but not for ever.
				if c.t > 1.5 and fell < 3.0:
					c.data.fell = fell + dt
					c.t = 1.5
				return
			c.data.down = true
			c.blast(h)
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, radius, c.f.def.color, 0.4)
			c.fx().dust(c.f.global_position, 18)
			c.f.body.squash(-0.35)
			c.sound("slam", 0.0, 0.8)
			c.t = maxf(c.t, 1.45))


## Everybody close is hit at once.
static func pulse(label: String, info: String, icon: String, cd: float, radius: float, hit: Dictionary) -> Move:
	var h := {"radius": radius, "knock": 13.0, "lift": 0.5, "dmg": 9.0}
	h.merge(hit, true)
	return _move(label, info, icon, cd, 0.6, radius * 0.85, _WIDE) \
		.at(0.22, func(c: Cast) -> void:
			c.blast(h)
			c.fx().ring(c.f.global_position + Vector3.UP * 0.3, radius, c.f.def.color, 0.35)
			c.fx().burst(c.f.center(), {"count": 24, "speed": radius * 3.0, "color": c.f.def.color, "size": 0.12, "life": 0.45, "gravity": 2.0})
			c.f.body.squash(0.2)
			c.sound("slam", -3.0, 1.2))


## Turns on the spot, hitting all round again and again; the last turn launches.
static func spin(label: String, info: String, icon: String, cd: float, turns: int, reach: float, dmg: float, more := {}) -> Move:
	var secs := 0.2 + turns * 0.16
	return _move(label, info, icon, cd, secs + 0.15, reach, _WIDE, {"walk": 0.85, "tough": true, "turn": false}).with(more) \
		.during(0.1, secs, func(c: Cast, dt: float) -> void: c.f.facing += dt * 26.0) \
		.every(0.14, 0.16, turns, func(c: Cast, i: int) -> void:
			var last := i == turns - 1
			c.melee({"dmg": dmg * (2.0 if last else 1.0), "knock": 16.0 if last else 1.5, "lift": 0.5, "reach": reach, "arc": 360.0, "flurry": not last, "key": "s%d" % i})
			c.fx().slash(c.f, c.f.def.color, reach, -170.0, 170.0, 6.0, 0.16)
			c.sound("whoosh", -4.0, 0.9 + 0.05 * i))


## A line that catches the first people on it and yanks them close.
static func hook(label: String, info: String, icon: String, cd: float, far: float, hit := {}) -> Move:
	return _move(label, info, icon, cd, 0.5, far, _THROW, {"reach_min": 2.5}) \
		.at(0.17, func(c: Cast) -> void:
			var from := c.f.muzzle()
			var way := c.arena.aim_point(c.f) - from
			var h := {"from": from, "dir_line": way, "length": far, "width": 0.5, "dmg": 6.0, "knock": 9.5, "lift": 0.4, "stun": 0.5, "dir": -way}
			h.merge(hit, true)
			c.line(h)
			c.fx().beam(from, c.data.line_end, c.f.def.color, 0.08, 0.28)
			c.sound("hook" if Sfx.has("hook") else "whoosh", 0.0, 1.2))


## A straight beam through everybody. ticks above 1: keeps burning.
static func beam(label: String, info: String, icon: String, cd: float, far: float, width: float, ticks: int, hit: Dictionary, wait := 0.2) -> Move:
	return _move(label, info, icon, cd, wait + ticks * 0.09 + 0.25, far, _THROW if ticks < 3 else _GUARD, {"walk": 0.25, "hover": true}) \
		.at(0.0, func(c: Cast) -> void: c.fx().ring(c.f.muzzle(), 0.9, c.f.def.color, wait, c.aim())) \
		.every(wait, 0.09, ticks, func(c: Cast, i: int) -> void:
			var from := c.f.muzzle()
			var last := i == ticks - 1
			var h := {"from": from, "dir_line": c.arena.aim_point(c.f) - from, "length": far, "width": width, "dmg": 8.0, "melee": false, "key": "b%d" % i, "flurry": not last}
			h.merge(hit, true)
			h.knock = float(hit.get("knock", 13.0)) if last else 0.6
			c.line(h)
			c.fx().beam(from, c.data.line_end, c.f.def.color, width * 0.6, 0.14)
			if i % 3 == 0:
				c.sound("beam" if ticks > 2 else "zap", -4.0))


## Grabs somebody, holds them, throws them where you aim.
static func grab(label: String, info: String, icon: String, cd: float, dmg: float, knock: float, lift := 0.4) -> Move:
	return _move(label, info, icon, cd, 0.95, 2.4, _GUARD, {"lunge": 3.0, "walk": 0.5, "tough": true}) \
		.at(0.16, func(c: Cast) -> void:
			c.data.got = c.melee({"dmg": 3.0, "knock": 0.0, "reach": 2.5, "arc": 110.0, "hold": 1.0, "flurry": true, "key": "grab", "sound": "grab"})
			c.sound("whoosh", -3.0, 0.7)) \
		.at(0.66, func(c: Cast) -> void:
			for v: Fighter in c.data.get("got", []):
				if is_instance_valid(v) and v.held_by == c.f:
					c.hit(v, {"dmg": dmg, "knock": knock, "lift": lift, "dir": c.flat(), "key": "throw", "sound": "punch_heavy"})
			c.fx().slash(c.f, c.f.def.color, 2.6, 60.0, -60.0, 70.0)
			c.sound("whoosh", 1.0, 0.6))


## Hold the button to load it, let go to hit. A full load hits about three times as hard.
static func windup(label: String, info: String, icon: String, cd: float, dmg: float, reach := 3.0) -> Move:
	return _move(label, info, icon, cd, 0.7, reach, Clip.make(0.7, [[0.0, {}], [0.2, {"chest": [-8, -46], "spine": -6, "arm_r": [-50, 40], "fore_r": 110, "head": [0, 34]}],
			[0.27, {"chest": [20, 40], "spine": 14, "arm_r": [96, 0], "fore_r": 0, "head": [-10, -28]}, "in"], [0.5, {"chest": [18, 36], "spine": 12, "arm_r": [90, 0], "fore_r": 6}], [0.7, {}]]),
			{"hold": 0.2, "hold_max": 0.9, "lunge": 3.0, "walk": 0.5, "tough": true}) \
		.at(0.26, func(c: Cast) -> void:
			c.melee({"dmg": dmg * (1.0 + 1.6 * c.charge), "knock": 11.0 + 11.0 * c.charge, "lift": 0.45, "reach": reach, "arc": 120.0, "sound": "punch_heavy", "word": "FULL SWING" if c.charge > 0.9 else ""})
			c.fx().slash(c.f, c.f.def.color, reach * (1.0 + 0.3 * c.charge), -70.0, 70.0, 0.0)
			c.f.body.squash(0.1 + 0.2 * c.charge)
			c.sound("whoosh", 0.0, 1.0 - 0.3 * c.charge))


## Straight up through whoever is in front.
static func rise(label: String, info: String, icon: String, cd: float, up: float, hit: Dictionary) -> Move:
	var h := {"dmg": 9.0, "knock": 15.0, "lift": 0.95, "reach": 2.4, "arc": 200.0, "height": 3.0}
	h.merge(hit, true)
	return _move(label, info, icon, cd, 0.6, 2.4, _RAISE, {"walk": 0.4, "lunge": 1.5}) \
		.at(0.08, func(c: Cast) -> void:
			c.hop(up)
			c.f.body.squash(0.3)
			c.fx().smoke(c.f.global_position, 0.8, Color(c.f.def.color, 0.3), 8, 0.7)
			c.sound("launch", -4.0, 1.2)) \
		.during(0.08, 0.36, func(c: Cast, _dt: float) -> void: c.melee(h))


## Is suddenly somewhere else; whoever stands there is hit.
static func blink(label: String, info: String, icon: String, cd: float, far: float, hit := {}) -> Move:
	return _move(label, info, icon, cd, 0.35, far, _TUCK, {"reach_min": 3.0, "walk": 0.8}) \
		.at(0.05, func(c: Cast) -> void:
			var from := c.f.center()
			var way := c.f.intent.move.normalized() if c.f.pad and c.f.intent.move.length() > 0.3 else c.flat()
			var wall := c.arena.ray(from, from + way * (far + 0.8))
			var go := far if wall.is_empty() else maxf(from.distance_to(wall.position) - 0.9, 0.0)
			c.fx().burst(from, {"count": 18, "speed": 5.0, "color": c.f.def.color, "size": 0.14, "life": 0.5, "gravity": 0.0})
			c.fx().beam(from, from + way * go, c.f.def.color, 0.1, 0.22)
			if c.mine():
				c.f.global_position += way * go
				c.f.stand_up()
				c.f.reset_physics_interpolation()
			c.sound("dash", 0.0, 1.6)) \
		.at(0.14, func(c: Cast) -> void:
			c.fx().ring(c.f.center(), 1.8, c.f.def.color, 0.25)
			if not hit.is_empty():
				var h := {"radius": 2.0, "knock": 8.0, "dmg": 6.0}
				h.merge(hit, true)
				c.blast(h))


## Goes back to where they stood three seconds ago (FighterDef.tick keeps the trail: see guest.gd).
static func rewind(label: String, info: String, icon: String, cd: float, hit: Dictionary) -> Move:
	return _move(label, info, icon, cd, 0.4, 3.0, _GUARD) \
		.at(0.08, func(c: Cast) -> void:
			var h := {"radius": 2.6, "knock": 12.0, "dmg": 7.0}
			h.merge(hit, true)
			c.blast(h)
			c.fx().explosion(c.f.center(), 1.4, c.f.def.color)
			var trail: Array = c.f.mem.get("trail", [])
			if c.mine() and not trail.is_empty():
				c.f.global_position = trail[0]
				c.f.velocity = Vector3.ZERO
				c.f.reset_physics_interpolation()
			c.f.safe = maxf(c.f.safe, 0.4)
			c.sound("time_stop", -6.0, 1.6))


## Changes the fighter for a while. fields: see Fighter.buff.
static func boost(label: String, info: String, icon: String, cd: float, secs: float, fields: Dictionary) -> Move:
	var full := fields.duplicate()
	return _move(label, info, icon, cd, 0.45, 9.0, _RAISE, {"walk": 0.8}) \
		.at(0.15, func(c: Cast) -> void:
			full.color = c.f.def.color
			c.f.buff(label, secs, full)
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 2.2, c.f.def.color, 0.4)
			c.fx().burst(c.f.center(), {"count": 20, "speed": 4.0, "color": c.f.def.color, "size": 0.12, "life": 0.7, "gravity": -4.0})
			c.sound("star" if not full.has("unseen") else "power_down", -3.0))


## Covers up: takes little damage, then gives it back all round.
static func counter(label: String, info: String, icon: String, cd: float, hit: Dictionary) -> Move:
	var h := {"radius": 3.2, "knock": 16.0, "dmg": 9.0}
	h.merge(hit, true)
	return _move(label, info, icon, cd, 1.0, 3.0, _GUARD, {"walk": 0.1, "tough": true}) \
		.at(0.02, func(c: Cast) -> void:
			c.f.buff("guard", 0.72, {"taken": 0.25, "tough": true, "color": c.f.def.color})
			c.data.hp = c.f.health
			c.sound("metal_hit", -6.0, 0.7)) \
		.at(0.74, func(c: Cast) -> void:
			var hurt := c.f.health < float(c.data.hp) - 0.1
			var big := h.duplicate()
			big.dmg = float(h.dmg) * (2.0 if hurt else 1.0)
			c.blast(big)
			c.fx().explosion(c.f.center(), 2.6 if hurt else 1.6, c.f.def.color)
			c.f.body.squash(0.3)
			c.sound("explosion", -2.0 if hurt else -8.0, 1.2))


## A patch that keeps hitting whoever stands in it. o: radius, life, every (s), follow (true: goes with the fighter),
## aimed (metres; 0 at the feet), pull (true: drags toward the middle), solid colour from the fighter; hit: hit fields.
static func zone(label: String, info: String, icon: String, cd: float, o: Dictionary, hit: Dictionary) -> Move:
	var far: float = o.get("aimed", 0.0)
	var r: float = o.get("radius", 3.0)
	return _move(label, info, icon, cd, 0.5, maxf(far, r * 0.8), _LOB if far > 0.0 else _WIDE) \
		.at(0.2, func(c: Cast) -> void:
			var at := Kit.aim_floor(c, far) if far > 0.0 else Kit.floor_at(c.arena, c.f.global_position)
			var col := c.f.def.color
			var look := Node3D.new()
			look.add_child(Kit.disc(r, 0.04, Kit.glow(col, 0.5, 0.2)))
			var rim := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = r * 0.96
			t.outer_radius = r
			rim.mesh = t
			rim.material_override = Kit.glow(col, 1.6, 0.8)
			look.add_child(rim)
			c.sound("splash", -4.0)
			c.thing({"at": at + Vector3.UP * 0.06, "look": look, "life": o.get("life", 4.0), "tick": func(th: Thing, dt: float) -> void:
				if o.get("follow", false):
					th.global_position = c.f.global_position + Vector3.UP * 0.06
				th.mem.wait = th.mem.get("wait", 0.15) - dt
				if th.mem.wait > 0.0:
					return
				th.mem.wait = o.get("every", 0.5)
				th.mem.n = th.mem.get("n", 0) + 1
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


## Left on the floor; goes off when somebody else comes near.
static func mine(label: String, info: String, icon: String, cd: float, radius: float, hit: Dictionary, life := 14.0) -> Move:
	return _move(label, info, icon, cd, 0.45, 3.5, _LOB, {"walk": 0.7}) \
		.at(0.18, func(c: Cast) -> void:
			var col := c.f.def.color
			var look := Node3D.new()
			look.add_child(Kit.disc(0.42, 0.12, Kit.matte(Color("2b2a33"))))
			var lamp := Kit.orb(0.16, Kit.glow(col, 2.5))
			lamp.position.y = 0.12
			look.add_child(lamp)
			c.sound("grab", -4.0, 1.4)
			c.thing({"at": Kit.floor_at(c.arena, c.f.global_position + c.flat() * 1.2) + Vector3.UP * 0.07, "look": look, "life": life, "health": 6.0,
				"tick": func(th: Thing, _dt: float) -> void:
					lamp.scale = Vector3.ONE * (1.0 + 0.3 * sin(th.age * 9.0))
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
					c.arena.fx.explosion(th.global_position + Vector3.UP * 0.4, radius * 0.7, col)
					Sfx.at("explosion", th.global_position, -2.0)}))


## A wall people and shots can't get through until it breaks.
static func wall(label: String, info: String, icon: String, cd: float, size: Vector3, life: float, strength: float) -> Move:
	return _move(label, info, icon, cd, 0.4, 7.0, _RAISE, {"reach_min": 3.0}) \
		.at(0.14, func(c: Cast) -> void:
			var slab := Kit.bar(size, Kit.glow(c.f.def.color, 0.5, 0.55))
			slab.position.y = size.y * 0.5
			var look := Node3D.new()
			look.add_child(slab)
			var th := c.thing({"at": Kit.floor_at(c.arena, c.f.global_position + c.flat() * 2.2), "look": look, "life": life, "health": strength, "solid": size,
				"end": func(t: Thing) -> void:
					c.arena.fx.debris(t.global_position + Vector3.UP)
					Sfx.at("glass", t.global_position)})
			th.rotation.y = c.f.intent.yaw
			c.fx().dust(th.global_position, 12)
			c.sound("door_slam", -2.0))


## Balls that circle the fighter and hit whoever comes close.
static func orbit(label: String, info: String, icon: String, cd: float, count: int, r: float, life: float, dmg: float) -> Move:
	return _move(label, info, icon, cd, 0.4, r + 1.0, _WIDE, {"walk": 0.8}) \
		.at(0.15, func(c: Cast) -> void:
			var look := Node3D.new()
			for i in count:
				var b := Kit.orb(0.2, Kit.glow(c.f.def.color, 2.5))
				b.position = Vector3(cos(TAU * i / count), 0, sin(TAU * i / count)) * r
				look.add_child(b)
			c.sound("star")
			c.thing({"at": c.f.center(), "look": look, "life": life, "tick": func(th: Thing, dt: float) -> void:
				th.global_position = c.f.center()
				look.rotation.y += dt * 5.0
				if not c.f.alive():
					th.finish()
					return
				if c.mine():
					for v in c.arena.targets(c.f):
						for b: Node3D in look.get_children():
							if b.global_position.distance_to(v.center()) < 0.75 + v.radius():
								c.hit(v, {"dmg": dmg, "knock": 7.0, "melee": false, "flurry": true, "key": "%s/%d" % [th.key, int(th.age / 0.5)]})
								break}))


## Things fall from above round the aim, each with a warning on the floor.
static func rain(label: String, info: String, icon: String, cd: float, count: int, spread: float, r: float, hit: Dictionary, step := 0.16) -> Move:
	return _move(label, info, icon, cd, 0.7, 13.0, _RAISE, {"walk": 0.3, "reach_min": 2.0}) \
		.at(0.2, func(c: Cast) -> void:
			var mid := Kit.aim_floor(c, 15.0)
			var col := c.f.def.color
			c.sound("whoosh", 0.0, 0.6)
			for i in count:
				var off := Vector3.ZERO if i == 0 else Vector3(c.rng.randf_range(-spread, spread), 0, c.rng.randf_range(-spread, spread))
				var spot := Kit.floor_at(c.arena, mid + off)
				var lands := 0.7 + step * i
				var rock := Kit.orb(r * 0.28, Kit.glow(col, 2.0))
				Kit.warn(c, spot, r, lands, col)
				c.thing({"at": spot + Vector3.UP * 26.0, "look": rock, "life": lands, "tick": func(th: Thing, _dt: float) -> void:
						th.global_position = spot + Vector3.UP * 26.0 * clampf((lands - th.age) / 0.45, 0.0, 1.0),
					"end": func(th: Thing) -> void:
						var h := {"at": spot + Vector3.UP * 0.6, "radius": r, "dmg": 9.0, "knock": 13.0, "lift": 0.65, "melee": false, "key": th.key}
						h.merge(hit, true)
						c.blast(h)
						c.arena.fx.explosion(spot + Vector3.UP * 0.4, r * 0.8, col)
						Sfx.at("explosion", spot, -5.0)}))
