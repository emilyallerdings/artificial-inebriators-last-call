extends FighterDef
## Tilda Tock: whatever she touches becomes an alarm clock. Whether it rings is up to her.
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const BRASS := Color("e8b450")
const ALARM := Color("ff5fa8")

var ring: Move
var ring_wait: Move ## The same while nobody stands near the alarm: bots leave it alone.


func setup() -> void:
	name = "Tilda Tock"
	tagline = "Your time is up, dear."
	role = "Trickster"
	color = ALARM
	height = 1.7
	radius = 0.38
	speed = 8.2
	stance = {
		"hips": Vector3(4, 10, 0), "spine": Vector3(22, 0, 0), "chest": Vector3(12, 0, 0), "head": Vector3(-28, -6, 8), "arm_r": Vector3(24, 14, 0), "fore_r": Vector3(74, 0, 0), "arm_l": Vector3(36, -10, 0), "fore_l": Vector3(110, 0, 0),
		"leg_l": Vector3(22, 5, 10), "leg_r": Vector3(4, 7, 14), "shin_l": Vector3(26, 0, 0), "shin_r": Vector3(20, 0, 0), "hips_at": Vector3(0, -0.05, 0), "fist_l": Vector3(0.3, 0, 0),
	}
	gait = {"stride": 1.45, "leg": 34.0, "knee": 58.0, "lift": 0.03, "lean": 16.0, "twist": 14.0, "sway": 4.0, "arm": 28.0, "elbow": 100.0, "spread": 24.0, "head": -10.0}
	attack = [_key(0), _key(1), _key(2)]
	special = Move.new("Wind Up", "Touch somebody (or the floor) to turn them into an alarm, then press again to make it ring.").time(0.46, 0.34).with(
		{"cooldown": 0.6, "reach": 2.4, "lunge": 4.0, "icon": "WIND", "anim": Clip.make(0.46, [[0.0, {}], [0.1, {"chest": [0, 34], "arm_l": [10, 40], "fore_l": 120, "arm_r": [-20, 30]}], [0.17, {"chest": [10, -34], "arm_l": [92, 0], "fore_l": 0, "fist_l": 0.0, "head": [-20, 24]}],
			[0.32, {"chest": [10, -30], "arm_l": [92, 0], "fore_l": 6, "fist_l": 1.0, "hand_l": [0, 80, 0], "head": [-20, 22]}, "line"], [0.46, {}, "in"]])}) \
		.at(0.15, func(c: Cast) -> void:
			c.f.mem.alarm_at = null
			c.melee({"dmg": 3.0, "knock": 2.0, "reach": 2.5, "arc": 90.0, "tag": "wound", "stun": 0.3})
			c.fx().sparks(c.f.muzzle(1.0, -0.1), c.aim(), ALARM, 6, 5.0)
			c.sound("grab")) \
		.at(0.3, func(c: Cast) -> void:
			if c.f.mem.get("alarm") != null:
				return
			var t := c.thing({"at": Kit.floor_at(c.arena, c.f.global_position + c.flat() * 1.1), "life": 12.0, "look": _clock(0.32)})
			c.f.mem.clock = t
			c.f.mem.alarm_t = 12.0)
	ring = Move.new("Ring", "Touch somebody (or the floor) to turn them into an alarm, then press again to make it ring.").time(0.42, 0.3).with(
		{"cooldown": 5.5, "reach": 60.0, "walk": 0.5, "icon": "RING", "anim": Clip.make(0.42, [[0.0, {}], [0.09, {"chest": [-10, 10], "arm_l": [140, 40], "fore_l": 50, "head": [-20, 0, -10]}], [0.14, {"chest": [14, -8], "arm_l": [70, 20], "fore_l": 90, "fist_l": 1.0, "head": [-10, 0, 14]}], [0.3, {"chest": [12, -8], "arm_l": [70, 20], "fore_l": 92, "fist_l": 1.0, "head": [-10, 0, 14]}], [0.42, {}, "in"]])}) \
		.at(0.12, func(c: Cast) -> void:
			var at := _alarm_spot(c.f)
			if at == Vector3.INF:
				return
			var worn := is_instance_valid(c.f.mem.get("alarm"))
			_clear(c.f)
			c.blast({"at": at, "radius": 3.1, "dmg": 14.0 if worn else 12.0, "knock": 17.0, "lift": 0.65, "melee": false, "through": true, "word": "RRRING!"})
			c.fx().explosion(at, 2.6, ALARM)
			for i in 3:
				c.fx().ring(at, 1.6 + i, BRASS, 0.22 + i * 0.1, Vector3(1, 0.3 * i, 0.4))
			Sfx.at("bell", at, 3.0))
	ring_wait = Move.new(ring.name, ring.info).with({"duration": ring.duration, "cancel": ring.cancel, "cooldown": ring.cooldown, "reach": 0.0, "icon": ring.icon, "walk": ring.walk, "anim": ring.anim, "events": ring.events})
	trick = Move.new("Clockwork Mouse", "Winds up a tin mouse that scurries after the nearest person and goes bang.").time(0.6, 0.46).with(
		{"cooldown": 8.0, "reach": 16.0, "icon": "MOUSE", "anim": Clip.make(0.6, [[0.0, {}], [0.16, {"spine": 46, "chest": 20, "arm_l": [50, 0], "arm_r": [50, 0], "fore_l": 40, "fore_r": 40, "head": -40, "hips_at": [0, -0.3, 0], "leg_l": [70, 10], "shin_l": 100, "leg_r": [30, 10], "shin_r": 90}], [0.4, {"spine": 48, "chest": 20, "arm_l": [60, 6], "arm_r": [44, 0], "fore_l": 10, "fore_r": 50, "head": -44, "hips_at": [0, -0.3, 0], "leg_l": [70, 10], "shin_l": 100, "leg_r": [30, 10], "shin_r": 90}, "line"], [0.6, {}]], {"aims": false})}) \
		.at(0.3, func(c: Cast) -> void:
			c.sound("pickup")
			c.thing({"at": Kit.floor_at(c.arena, c.f.global_position + c.flat() * 1.2), "life": 5.5, "look": "wind_mouse", "scale": 1.3, "health": 8.0, "sync": true, "tick": _mouse, "end": func(t: Thing) -> void:
				var up := t.global_position + Vector3.UP * 0.4
				c.fx().explosion(up, 2.2, BRASS)
				Sfx.at("explosion", up)
				if t.health > 0.0:
					c.blast({"at": up, "radius": 2.4, "dmg": 10.0, "knock": 12.5, "lift": 0.8, "key": t.key, "melee": false})}))
	ult = Move.new("Stroke of Midnight", "Two giant clock hands sweep the floor: jump them, and be gone when it strikes twelve.").time(1.0, 0.75).with(
		{"reach": 7.0, "icon": "XII", "walk": 0.0, "tough": true, "anim": Clip.make(1.0, [[0.0, {}], [0.24, {"spine": -10, "chest": -16, "arm_r": [178, 6], "arm_l": [174, 6], "fore_r": 0, "fore_l": 10, "head": -10, "hips_at": [0, 0.1, 0]}], [0.38, {"spine": 34, "chest": 24, "arm_r": [66, 0], "arm_l": [66, 0], "fore_r": 0, "fore_l": 0, "head": -40, "hips_at": [0, -0.24, 0], "leg_l": [50, 10], "shin_l": 74, "leg_r": [10, 10], "shin_r": 60}, "in"], [0.76, {"spine": 32, "chest": 22, "arm_r": [66, 0], "arm_l": [66, 0], "head": -40, "hips_at": [0, -0.22, 0], "leg_l": [50, 10], "shin_l": 74, "leg_r": [10, 10], "shin_r": 60}], [1.0, {}]], {"aims": false})}) \
		.at(0.37, func(c: Cast) -> void:
			c.sound("bell", 2.0)
			c.thing({"at": Kit.floor_at(c.arena, c.f.global_position), "life": 5.2, "look": _dial(), "tick": _hands}))


func pick(f: Fighter, slot: int, step: int) -> Move:
	if slot == 1:
		var at := _alarm_spot(f)
		if at == Vector3.INF:
			return special
		return ring if f.arena.enemies(f).any(func(v: Fighter) -> bool: return v.center().distance_to(at) < 2.9) else ring_wait
	return super.pick(f, slot, step)


func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	if tag == "wound":
		_clear(f)
		f.mem.alarm = v
		f.mem.alarm_t = 9.0
		var n := _clock(0.2)
		v.body.add_child(n)
		n.position = Vector3(0, v.def.height + 0.35, 0)
		f.mem.badge = n


func tick(f: Fighter, dt: float) -> void:
	if _alarm_spot(f) == Vector3.INF:
		return
	f.mem.alarm_t = float(f.mem.get("alarm_t", 0.0)) - dt
	var v: Variant = f.mem.get("alarm")
	if f.mem.alarm_t <= 0.0 or (is_instance_valid(v) and not v.alive()):
		_clear(f)
		return
	var beat := int(f.mem.alarm_t * 2.0)
	if beat != f.mem.get("beat", -1):
		f.mem.beat = beat
		var at := _alarm_spot(f)
		f.arena.fx.ring(at, 0.8, ALARM, 0.25)
		Sfx.at("ui_move", at, -6.0, 1.0 if beat % 2 else 1.2)


func _alarm_spot(f: Fighter) -> Vector3:
	var v: Variant = f.mem.get("alarm")
	if is_instance_valid(v):
		return v.center()
	var t: Variant = f.mem.get("clock")
	return t.global_position + Vector3.UP * 0.4 if is_instance_valid(t) and not t.is_queued_for_deletion() else Vector3.INF


func _clear(f: Fighter) -> void:
	if is_instance_valid(f.mem.get("clock")):
		f.mem.clock.finish()
	if is_instance_valid(f.mem.get("badge")):
		f.mem.badge.queue_free()
	for k: String in ["alarm", "clock", "badge"]:
		f.mem.erase(k)


## A little alarm clock with two bells.
func _clock(r: float) -> Node3D:
	var n := Node3D.new()
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("c9973f")
	brass.metallic = 0.8
	brass.roughness = 0.3
	var body := Kit.disc(r, r * 0.7, brass)
	n.add_child(body)
	body.rotation.x = PI * 0.5
	body.position.y = r * 1.2
	var glass := Kit.disc(r * 0.84, r * 0.74, Kit.glow(ALARM, 0.8))
	body.add_child(glass)
	for s: float in [-1.0, 1.0]:
		var bell := Kit.orb(r * 0.36, brass)
		n.add_child(bell)
		bell.position = Vector3(s * r * 0.6, r * 2.2, 0)
		var leg := Kit.orb(r * 0.16, brass)
		n.add_child(leg)
		leg.position = Vector3(s * r * 0.6, r * 0.2, 0)
	return n


func _dial() -> Node3D:
	var n := Node3D.new()
	for i in 12:
		var m := Kit.bar(Vector3(0.12 if i % 3 else 0.3, 0.05, 0.9), Kit.glow(BRASS, 1.0))
		n.add_child(m)
		m.position = Vector3(sin(i * TAU / 12.0), 0, cos(i * TAU / 12.0)) * 7.4 + Vector3.UP * 0.06
		m.rotation.y = i * TAU / 12.0
	for long: float in [7.4, 5.0]:
		var arm := Node3D.new()
		n.add_child(arm)
		var b := Kit.bar(Vector3(0.24, 0.3, long), Kit.glow(BRASS if long > 6.0 else ALARM, 1.3))
		arm.add_child(b)
		b.position = Vector3(0, 0.45, long * 0.5)
		var tip := Kit.bar(Vector3(0.62, 0.3, 0.62), Kit.glow(BRASS if long > 6.0 else ALARM, 1.3))
		arm.add_child(tip)
		tip.position = Vector3(0, 0.45, long * 0.86)
		tip.rotation.y = PI * 0.25
	return n


func _hands(t: Thing, dt: float) -> void:
	var c := t.cast
	var strike := t.age > 4.6
	for k in 2:
		var arm: Node3D = t.look.get_child(12 + k)
		var rate := (2.5 + t.age * 0.35) if k == 0 else -1.7
		if t.age < 0.5 or strike:
			rate = 0.0
		var was := arm.rotation.y
		arm.rotation.y += rate * dt
		if rate == 0.0 or not c.mine():
			continue
		for v in c.arena.enemies(c.f):
			var d := v.global_position - t.global_position
			var far := Vector2(d.x, d.z).length()
			if far > (7.8 if k == 0 else 5.4) or far < 0.4 or absf(d.y) > 0.75:
				continue
			var off := wrapf(atan2(d.x, d.z) - was, -PI, PI)
			if absf(off) < 0.09 + v.radius() / far:
				var side := Vector3(d.z, 0, -d.x).normalized() * signf(rate)
				c.hit(v, {"dmg": 9.0 if k == 0 else 7.0, "knock": 11.0, "lift": 0.8, "dir": side, "key": "hand%d_%d" % [k, int(t.age / 1.3)], "melee": false, "flurry": true})
	if strike and not t.mem.has("struck"):
		t.mem.struck = true
		c.blast({"at": t.global_position + Vector3.UP, "radius": 7.6, "dmg": 16.0, "knock": 23.0, "lift": 0.6, "key": "twelve", "melee": false, "word": "MIDNIGHT"})
		c.fx().explosion(t.global_position + Vector3.UP * 0.5, 4.0, BRASS)
		c.fx().ring(t.global_position + Vector3.UP * 0.3, 8.0, ALARM, 0.5)
		Sfx.at("bell", t.global_position, 4.0)


func _mouse(t: Thing, dt: float) -> void:
	var c := t.cast
	if not c.mine():
		t.global_position += t.velocity * dt
	else:
		var best: Fighter = null
		var near := 22.0
		for v in c.arena.enemies(c.f):
			var d := v.global_position.distance_to(t.global_position)
			if d < near and not v.flag("unseen"):
				near = d
				best = v
		var want := Vector3.ZERO
		if best:
			var path := c.arena.path(t.global_position, best.global_position)
			want = ((path[1] if path.size() > 1 else best.global_position) - t.global_position) * Vector3(1, 0, 1)
			if near < 1.25 + best.radius() and t.age > 0.35:
				t.life = 0.0
		t.velocity = t.velocity.lerp(want.normalized() * 9.5, 1.0 - exp(-dt * 7.0))
		var next := t.global_position + t.velocity * dt
		var wall := c.arena.ray(t.global_position + Vector3.UP * 0.4, next + Vector3.UP * 0.4 + t.velocity.normalized() * 0.25)
		if not wall.is_empty():
			next = t.global_position
		next.y = move_toward(t.global_position.y, Kit.floor_at(c.arena, next).y, dt * 12.0)
		t.global_position = next
	if t.velocity.length() > 0.5:
		t.look.rotation.y = atan2(t.velocity.x, t.velocity.z)
	t.look.position.y = absf(sin(t.age * 26.0)) * 0.05


func _key(i: int) -> Move:
	var secs: float = [0.34, 0.34, 0.56][i]
	var clip: Clip = [
		Clip.make(0.34, [[0.0, {}], [0.07, {"chest": [6, -30], "arm_r": [-30, 20], "fore_r": 110}], [0.13, {"chest": [14, 34], "arm_r": [92, -4], "fore_r": 0, "head": [-20, -28]}], [0.26, {"chest": [12, 30], "arm_r": [90, -4], "fore_r": 6, "head": [-20, -26]}], [0.34, {}, "in"]]),
		Clip.make(0.34, [[0.0, {}], [0.07, {"chest": [0, 40], "arm_r": [70, -50], "fore_r": 70, "head": [-20, -30]}], [0.13, {"chest": [8, -44], "arm_r": [74, 60], "fore_r": 0, "arm_l": [-10, 40], "head": [-20, 36]}], [0.26, {"chest": [8, -40], "arm_r": [72, 66], "fore_r": 10, "arm_l": [-10, 40], "head": [-20, 34]}], [0.34, {}, "in"]]),
		Clip.make(0.56, [[0.0, {}], [0.16, {"spine": 0, "chest": [-22, -20], "arm_r": [172, 24], "fore_r": 60, "arm_l": [150, 10], "fore_l": 70, "head": -4}], [0.23, {"spine": 34, "chest": [26, 14], "arm_r": [70, -6], "fore_r": 0, "arm_l": [60, 0], "fore_l": 20, "head": -44}, "in"], [0.42, {"spine": 33, "chest": [24, 14], "arm_r": [66, -6], "fore_r": 0, "arm_l": [56, 0], "fore_l": 20, "head": -42}], [0.56, {}, "in"]])][i]
	return Move.new("Clock Key", "Poke, swat, and a two-handed whack with the big brass key.").time(secs, secs * 0.8).with({"reach": 2.7, "lunge": 3.0, "icon": "KEY", "anim": clip}) \
		.at([0.11, 0.11, 0.22][i], func(c: Cast) -> void:
			c.melee({"dmg": [5.0, 5.0, 9.0][i], "knock": [3.0, 3.0, 13.5][i], "reach": 2.8, "arc": [60.0, 130.0, 90.0][i], "lift": 0.35})
			if i == 0:
				c.fx().beam(c.f.muzzle(0.8, 0.2), c.f.muzzle(2.6, 0.1), BRASS, 0.06, 0.12)
			else:
				c.fx().slash(c.f, BRASS, 2.7, [0.0, 70.0, 20.0][i], [0.0, -80.0, -20.0][i], [0.0, -4.0, 80.0][i])
			c.sound("whoosh", -2.0, 1.1 - i * 0.1))


func dress(_f: Fighter, body: Body) -> void:
	body.attach("clock_key", "DEF-hand.R", "blade")
