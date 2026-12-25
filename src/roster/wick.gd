extends FighterDef
## Wick: leaves burning wax on people, then snuffs it out all at once.
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const FLAME := Color("ff8a2e")
const MAX_WAX := 5

var dud: Move ## Snuff while nobody is waxed: the same move, but bots leave it alone.


func setup() -> void:
	name = "Wick"
	tagline = "Short fuse. Shorter candle."
	role = "Brawler"
	weight = Weight.LIGHT
	color = FLAME
	height = 1.72
	radius = 0.36
	speed = 9.4
	stance = {
		"hips": Vector3(8, -24, 0), "spine": Vector3(14, -10, 0), "chest": Vector3(6, -12, 0), "head": Vector3(-18, 40, 0), "arm_r": Vector3(-30, 40, 0), "fore_r": Vector3(38, 0, 0), "arm_l": Vector3(54, 22, 0), "fore_l": Vector3(70, 0, 0),
		"leg_l": Vector3(38, 10, 6), "leg_r": Vector3(-24, 14, 22), "shin_l": Vector3(46, 0, 0), "shin_r": Vector3(34, 0, 0), "hips_at": Vector3(0, -0.12, 0), "foot_r": Vector3(24, 0, 0), "fist_l": Vector3(0.1, 0, 0),
	}
	gait = {"stride": 2.5, "leg": 56.0, "knee": 100.0, "lift": 0.05, "lean": 24.0, "twist": 8.0, "sway": 1.0, "arm": 20.0, "elbow": 30.0, "spread": 34.0}
	attack = [_cut(0), _cut(1), _cut(2)]
	special = Move.new("Snuff", "Pinches the flame: all the wax stuck to people goes off at once, more wax, more bang.").time(0.6, 0.44).with(
		{"cooldown": 5.0, "reach": 12.0, "icon": "SNUFF", "walk": 0.2, "anim": Clip.make(0.6, [[0.0, {}], [0.15, {"chest": [-14, 30], "head": [10, -20], "arm_l": [150, 34], "fore_l": 30, "arm_r": [-30, 70], "fist_l": 0.0}],
			[0.23, {"chest": [16, -14], "head": [-6, 8], "arm_l": [98, -6], "fore_l": 70, "fist_l": 1.0, "arm_r": [-44, 80]}], [0.45, {"chest": [14, -12], "head": [-6, 8], "arm_l": [96, -6], "fore_l": 78, "fist_l": 1.0, "arm_r": [-44, 80]}], [0.6, {}, "in"]])}) \
		.at(0.21, func(c: Cast) -> void:
			c.sound("zap")
			c.fx().sparks(c.f.muzzle(0.6, -0.1), Vector3.UP, FLAME, 10, 5.0)
			for v in c.arena.enemies(c.f):
				var n: int = _wax(v, c.f)
				if n <= 0 or v.global_position.distance_to(c.f.global_position) > 14.0:
					continue
				if c.hit(v, {"dmg": 5.0 + n * 2.6, "knock": 9.0 + n * 2.0, "lift": 0.75, "tag": "snuffed", "melee": false, "word": "POP!" if n >= 4 else ""}):
					pass)
	dud = Move.new(special.name, special.info).with({"duration": special.duration, "cancel": special.cancel, "cooldown": 1.0, "reach": 0.0, "icon": special.icon, "walk": special.walk, "anim": special.anim, "events": special.events})
	trick = Move.new("Blown Out", "Goes up in smoke, slips through everything, and lights again on the other side.").time(0.46, 0.36).with(
		{"cooldown": 6.0, "reach": 7.0, "turn": false, "icon": "SMOKE", "anim": Clip.make(0.46, [[0.0, {}], [0.08, {"spine": 46, "chest": 20, "arm_l": [-60, 20], "arm_r": [-60, 20], "fore_l": 0, "fore_r": 0}], [0.26, {"spine": 50, "chest": 22, "arm_l": [-66, 20], "arm_r": [-66, 20], "fore_l": 0, "fore_r": 0}],
			[0.32, {"spine": -20, "chest": -16, "arm_l": [60, 100], "arm_r": [60, 100], "fore_l": 10, "fore_r": 10, "head": -14}], [0.46, {}]], {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.safe = 0.34
			c.f.body.fade(1.0)
			c.f.body.turner.visible = false
			var to := c.f.intent.move if c.f.intent.move.length() > 0.3 else c.flat()
			c.dash(to.normalized() * 23.0, 0.28)
			c.sound("dash")) \
		.every(0.0, 0.045, 7, func(c: Cast, _i: int) -> void: c.fx().smoke(c.f.center(), 0.75, Color(0.3, 0.27, 0.28, 0.6), 7, 0.7)) \
		.at(0.29, func(c: Cast) -> void:
			c.f.body.turner.visible = true
			c.blast({"radius": 2.4, "dmg": 6.0, "knock": 6.0, "tag": "wax", "stun": 0.35})
			c.fx().burst(c.f.center(), {"count": 30, "speed": 8.0, "color": FLAME * 2.5, "size": 0.3, "life": 0.35, "gravity": -4.0, "drag": 8.0})
			c.fx().light(c.f.center(), FLAME, 8.0, 7.0, 0.3)
			c.sound("launcher")) \
		.after(func(c: Cast) -> void: c.f.body.turner.visible = true)
	ult = Move.new("Candelabra", "Five flames circle her for a while, then hunt down whoever she is looking at.").time(0.8, 0.6).with(
		{"reach": 9.0, "icon": "5 FLAMES", "walk": 0.3, "tough": true, "anim": Clip.make(0.8, [[0.0, {}], [0.2, {"spine": 30, "chest": 20, "arm_l": [30, 6], "arm_r": [30, 6], "fore_l": 110, "fore_r": 110, "hips_at": [0, -0.25, 0], "leg_l": [50, 10], "shin_l": 80, "leg_r": [20, 10], "shin_r": 80}],
			[0.34, {"spine": -14, "chest": -20, "head": -14, "arm_l": [60, 120], "arm_r": [60, 120], "fore_l": 20, "fore_r": 20, "hips_at": [0, 0.08, 0], "leg_l": [4, 12], "leg_r": [4, 12], "shin_l": 4, "shin_r": 4, "fist_l": 0.0}], [0.6, {"spine": -14, "chest": -20, "head": -14, "arm_l": [60, 120], "arm_r": [60, 120], "fore_l": 20, "fore_r": 20, "hips_at": [0, 0.06, 0], "leg_l": [4, 12], "leg_r": [4, 12], "shin_l": 4, "shin_r": 4, "fist_l": 0.0}], [0.8, {}]])}) \
		.at(0.3, func(c: Cast) -> void:
			c.sound("launcher")
			c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 4.0, FLAME, 0.5)
			var n := Node3D.new()
			for i in 5:
				var b := Kit.model("ember_brand")
				n.add_child(b)
				b.scale = Vector3.ONE * 1.15
				var l := OmniLight3D.new()
				l.light_color = FLAME
				l.light_energy = 0.8
				l.omni_range = 4.0
				b.add_child(l)
			c.thing({"look": n, "life": 4.3, "tick": _ring_tick}))


func _ring_tick(t: Thing, _dt: float) -> void:
	var c := t.cast
	if not is_instance_valid(c.f) or not c.f.alive():
		t.finish()
		return
	t.global_position = c.f.center()
	var sent: int = t.mem.get("sent", 0)
	var r := minf(t.age * 5.0, 2.5)
	for i in 5:
		var b: Node3D = t.look.get_child(i)
		b.visible = i >= sent
		var a := t.age * 5.0 + i * TAU / 5.0
		b.position = Vector3(cos(a) * r, sin(t.age * 6.0 + i) * 0.2, sin(a) * r)
		b.rotation = Vector3(0, -a, 0)
	if t.age < 2.7:
		var k := int(t.age / 0.55)
		if k != t.mem.get("k", 0):
			t.mem.k = k
			c.blast({"radius": 2.9, "dmg": 3.5, "knock": 4.0, "key": "orbit%d" % k, "flurry": true, "tag": "wax", "melee": false})
			Sfx.at("whoosh", t.global_position, -4.0)
	elif sent < 5 and t.age > 2.8 + sent * 0.2:
		t.mem.sent = sent + 1
		c.target = c.f.target
		var last := sent == 4
		c.shoot({"look": "ember_brand", "scale": 1.3, "color": FLAME, "speed": 26.0, "homing": 260.0, "radius": 0.5, "life": 1.6, "dmg": 8.0 if last else 4.5, "knock": 21.0 if last else 3.0, "lift": 0.5, "flurry": not last, "from": (t.look.get_child(sent) as Node3D).global_position, "dir": c.f.aim() + Vector3.UP * 0.25})
		Sfx.at("launcher", t.global_position)


func pick(f: Fighter, slot: int, step: int) -> Move:
	if slot == 1 and f.arena.enemies(f).all(func(v: Fighter) -> bool: return _wax(v, f) < (2 if f.bot else 1) or v.global_position.distance_to(f.global_position) > 14.0):
		return dud
	return super.pick(f, slot, step)


func _wax(v: Fighter, by: Fighter) -> int:
	return int(v.mem.get("wax%d" % by.seat, 0))


func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	var key := "wax%d" % f.seat
	if tag == "wax":
		v.mem[key] = mini(_wax(v, f) + 1, MAX_WAX)
		v.mem[key + "t"] = 8.0
	elif tag == "snuffed":
		f.arena.fx.explosion(v.center(), 1.2 + _wax(v, f) * 0.35, FLAME)
		Sfx.at("explosion", v.center())
		v.mem.erase(key)


func tick(f: Fighter, dt: float) -> void:
	var key := "wax%d" % f.seat
	for v in f.arena.enemies(f):
		var n := _wax(v, f)
		if n <= 0:
			continue
		v.mem[key + "t"] = float(v.mem.get(key + "t", 0.0)) - dt
		if v.mem[key + "t"] <= 0.0:
			v.mem.erase(key)
			continue
		v.mem[key + "p"] = float(v.mem.get(key + "p", 0.0)) - dt * n
		if v.mem[key + "p"] <= 0.0: # More wax, more flames: you can read how big the bang will be.
			v.mem[key + "p"] = 0.4
			f.arena.fx.burst(v.center(), {"count": 3, "dir": Vector3.UP, "spread": 25.0, "speed": 1.8, "color": FLAME * 2.5, "size": 0.2, "life": 0.55, "gravity": -3.0, "box": 0.45})


func _cut(i: int) -> Move:
	var secs: float = [0.3, 0.3, 0.52][i]
	var clip: Clip = [
		Clip.make(0.3, [[0.0, {}], [0.07, {"chest": [0, -40], "arm_r": [70, 96], "fore_r": 60, "head": [0, 30]}], [0.13, {"chest": [12, 40], "arm_r": [82, -30], "fore_r": 8, "arm_l": [-30, 50], "head": [0, -30]}], [0.24, {"chest": [10, 34], "arm_r": [76, -38], "fore_r": 20, "arm_l": [-30, 50], "head": [0, -28]}], [0.3, {}, "in"]]),
		Clip.make(0.3, [[0.0, {}], [0.06, {"chest": [4, 44], "arm_r": [50, -46], "fore_r": 60, "head": [0, -34]}], [0.13, {"chest": [-4, -40], "arm_r": [118, 60], "fore_r": 0, "arm_l": [20, 60], "head": [0, 30]}], [0.24, {"chest": [-4, -36], "arm_r": [128, 66], "fore_r": 10, "arm_l": [20, 60], "head": [0, 28]}], [0.3, {}, "in"]]),
		Clip.make(0.52, [[0.0, {}], [0.13, {"spine": 30, "chest": [18, -30], "arm_r": [-50, 30], "fore_r": 10, "arm_l": [60, 20], "hips_at": [0, -0.28, 0], "leg_l": [58, 10], "shin_l": 90, "leg_r": [0, 14], "shin_r": 74}],
			[0.2, {"hips": [0, 30, 0], "spine": -18, "chest": [-20, 34], "arm_r": [170, 6], "fore_r": 0, "arm_l": [-30, 60], "hips_at": [0, 0.16, 0], "leg_l": [50, 8], "shin_l": 60, "leg_r": [-20, 6], "shin_r": 6, "head": -20}], [0.38, {"hips": [0, 30, 0], "spine": -16, "chest": [-18, 34], "arm_r": [178, 10], "fore_r": 10, "arm_l": [-30, 60], "hips_at": [0, 0.12, 0], "leg_l": [46, 8], "shin_l": 60, "leg_r": [-20, 6], "shin_r": 6, "head": -18}], [0.52, {}, "in"]])][i]
	return Move.new("Hot Knife", "Three quick cuts, and each one leaves a drip of burning wax on whoever it touches.").time(secs, secs * 0.82).with({"reach": 2.7, "lunge": 3.4, "icon": "CUT", "anim": clip}) \
		.at([0.1, 0.1, 0.17][i], func(c: Cast) -> void:
			c.melee({"dmg": [4.5, 4.5, 8.0][i], "knock": [3.0, 3.0, 13.0][i], "reach": 2.8, "arc": 120.0, "lift": 0.3 if i < 2 else 0.85, "tag": "wax"})
			c.fx().slash(c.f, FLAME, 2.7, [70.0, -70.0, 26.0][i], [-70.0, 70.0, -26.0][i], [10.0, -24.0, 82.0][i])
			c.fx().burst(c.f.muzzle(1.6, 0.0), {"count": 10, "dir": c.aim(), "spread": 60.0, "speed": 4.0, "color": FLAME * 2.0, "size": 0.16, "life": 0.4, "gravity": -3.0, "box": 0.6})
			c.sound("whoosh", -2.0, 1.0 + i * 0.08))


func dress(_f: Fighter, body: Body) -> void:
	body.attach("ember_brand", "DEF-hand.R", "blade")
