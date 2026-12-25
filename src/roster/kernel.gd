extends FighterDef
## Awake since Tuesday. Types at people, leaves bugs in them, and naps in the middle of a fight.

const Kit := preload("res://src/roster/parts/roster2_kit.gd")
const BLUE := Color("4aa8ff")
const KEYS: Array[Color] = [Color("efe9dc"), Color("9fd0ff"), Color("ff9fb0")]
const BOXES := ["Not responding", "Are you sure?", "Disk full", "Unknown error 0", "Try again later", "Out of memory", "Update now?", "File not found"]


func setup() -> void:
	name = "KERNEL PANIC"
	tagline = "Works on five hours of sleep a week."
	role = "Shooter"
	color = BLUE
	height = 1.8
	speed = 8.0
	stance = {
		"hips_at": Vector3(0, -0.04, 0), "hips": Vector3(2, 0, -3), "spine": Vector3(14, 0, 5), "chest": Vector3(14, 0, 0), "neck": Vector3(8, 0, 0), "head": Vector3(-14, 0, 10),
		"arm_l": Vector3(40, 10, 60), "fore_l": Vector3(74, 0, 0), "arm_r": Vector3(34, 6, 40), "fore_r": Vector3(80, 0, 0),
		"leg_l": Vector3(8, 4, -4), "leg_r": Vector3(4, 5, -6), "shin_l": Vector3(16, 0, 0), "shin_r": Vector3(18, 0, 0),
		"fist_l": Vector3(0.6, 0, 0), "fist_r": Vector3(0.3, 0, 0),
	}
	# Shuffles: slippers never leave the floor.
	gait = {"kind": "stiff", "stride": 1.25, "leg": 26.0, "knee": 40.0, "lift": 0.0, "lean": 11.0, "twist": 5.0, "sway": 5.0, "arm": 0.0, "head": 6.0}
	attack = [_key(0), _key(1), _key(2)]
	special = Move.new("Known Issue", "Smacks a bug into somebody; three seconds later it crashes, harder for every hit they took since.").time(0.62, 0.46).with(
		{"cooldown": 7.0, "reach": 2.8, "lunge": 4.0, "walk": 0.3, "icon": "BUG", "anim": Clip.make(0.62, [
			[0.0, {}],
			[0.16, {"chest": [-6, 48], "spine": [2, 14], "head": [-6, -40], "arm_l": [60, 94], "fore_l": 50, "arm_r": [50, 20], "fore_r": 110}],
			[0.22, {"chest": [16, -40], "spine": [12, -14], "head": [-20, 34], "arm_l": [84, -20], "fore_l": 6, "arm_r": [-20, 40], "fore_r": 80}, "in"],
			[0.42, {"chest": [16, -48], "spine": [12, -16], "head": [-20, 40], "arm_l": [82, -34], "fore_l": 12, "arm_r": [-20, 40], "fore_r": 80}], [0.62, {}]])}) \
		.at(0.19, func(c: Cast) -> void:
			c.melee({"dmg": 5.0, "knock": 4.0, "reach": 3.0, "arc": 100.0, "stun": 0.35, "tag": "bug", "word": "BUGGED"})
			c.fx().slash(c.f, BLUE, 2.7, 70.0, -70.0, 6.0)
			_caps(c.arena, c.f.muzzle(1.4, 0.0), 8, 7.0)
			c.sound("ui_error", 0.0, 0.8)
			c.sound("whoosh", -2.0, 0.9))
	trick = Move.new("Sleep Mode", "Slips out from under the blanket: he slides away unseen, and whoever hits the heap gets a pillow in the face.").time(0.5, 0.36).with(
		{"cooldown": 7.5, "reach": 8.0, "walk": 0.0, "icon": "ZZZ", "anim": Clip.make(0.5, [
			[0.0, {}],
			[0.08, {"hips_at": [0, -0.5, 0], "hips": 10, "spine": 40, "chest": 26, "head": 10, "arm_l": [60, 6, 80], "arm_r": [60, 6, 80], "fore_l": 120, "fore_r": 120, "leg_l": [88, 6], "leg_r": [84, 6], "shin_l": 116, "shin_r": 114}],
			[0.2, {"hips_at": [0, -0.3, -0.1], "hips": -24, "spine": 6, "chest": 4, "head": 14, "arm_l": [40, 70], "arm_r": [30, 74], "fore_l": 30, "fore_r": 30, "leg_l": [58, 12], "leg_r": [50, 12], "shin_l": 34, "shin_r": 44, "foot_l": -24, "foot_r": -24}],
			[0.36, {"hips_at": [0, -0.3, -0.1], "hips": -24, "spine": 6, "chest": 4, "head": 14, "arm_l": [50, 74], "arm_r": [20, 70], "fore_l": 30, "fore_r": 30, "leg_l": [58, 12], "leg_r": [50, 12], "shin_l": 34, "shin_r": 44, "foot_l": -24, "foot_r": -24}], [0.5, {}]], {"aims": false})}) \
		.at(0.07, func(c: Cast) -> void:
			var d := c.f.intent.move * Vector3(1, 0, 1)
			d = d.normalized() if d.length() > 0.2 else c.flat().cross(Vector3.UP) * (1.0 if c.rng.randf() < 0.5 else -1.0)
			c.f.safe = maxf(c.f.safe, 0.2)
			c.f.buff("sleep", 0.8, {"unseen": true})
			c.dash(d * 20.0, 0.26)
			c.sound("dash", -4.0, 1.4)
			_heap(c))
	ult = Move.new("Fatal Exception", "Error windows pile up ahead of him until everything crashes at once.").time(2.5, 2.25).with(
		{"reach": 12.0, "walk": 0.1, "tough": true, "turn": false, "icon": "ERR", "anim": Clip.make(2.5, _typing(), {"aims": false})}) \
		.at(0.0, func(c: Cast) -> void:
			Kit.jam(c, "music/ult_test_mage_brawler", 2.2)
			c.data.dir = c.flat()
			c.data.base = c.f.global_position
			c.data.boxes = []) \
		.every(0.1, 0.08, 6, func(c: Cast, i: int) -> void:
			c.sound("ui_click", 2.0, 0.9 + (i % 3) * 0.15)
			_caps(c.arena, c.f.muzzle(0.5, 0.0), 2, 4.0)) \
		.every(0.6, 0.12, 10, _window) \
		.at(2.0, _crash)


static func _typing() -> Array:
	var keys := [[0.0, {}]]
	for i in 15:
		var s := 13.0 if i % 2 == 0 else -13.0
		keys.append([0.08 + i * 0.1, {"spine": 20, "chest": 18, "head": [-14, s * 0.5], "arm_l": [44, 6, 40], "arm_r": [44, 6, 40], "fore_l": 62 + s, "fore_r": 62 - s, "fist_l": 0.4, "fist_r": 0.4}, "line"])
	keys.append([1.8, {"hips_at": [0, 0.04, -0.05], "spine": -12, "chest": [-14, -20], "head": [-14, 16], "arm_l": [44, 6, 40], "fore_l": 60, "arm_r": [176, 20], "fore_r": 40, "fist_r": 0, "leg_l": [16, 8], "leg_r": [-4, 8]}])
	keys.append([1.98, {"hips_at": [0, -0.2, 0.1], "spine": 26, "chest": [24, 16], "head": [-24, -10], "arm_l": [50, 6, 40], "fore_l": 50, "arm_r": [66, 0], "fore_r": 10, "fist_r": 0, "leg_l": [56, 10], "shin_l": 60, "leg_r": [-14, 10], "shin_r": 30}, "in"])
	keys.append([2.28, {"hips_at": [0, -0.2, 0.1], "spine": 26, "chest": [24, 16], "head": [-24, -10], "arm_l": [50, 6, 40], "fore_l": 50, "arm_r": [62, 0], "fore_r": 10, "fist_r": 0, "leg_l": [56, 10], "shin_l": 60, "leg_r": [-14, 10], "shin_r": 30}])
	keys.append([2.5, {}])
	return keys


func dress(_f: Fighter, body: Body) -> void:
	var board := body.attach("keyboard", "DEF-hand.L", "blade", Vector3.ZERO)
	if board.get_parent() == null:
		var n := Kit.group([Kit.part(ArenaMap.bevel_box(Vector3(0.2, 0.035, 0.62), 0.012), ArenaMap.paint(Color("2a2c33"), 0.7), Vector3(0, 0, 0.3))])
		for r in 4:
			for k in 11:
				n.add_child(Kit.part(ArenaMap.bevel_box(Vector3(0.036, 0.02, 0.042), 0.006), ArenaMap.paint(KEYS[0 if (r + k * 3) % 7 else 1 + k % 2], 0.6), Vector3(-0.066 + r * 0.044, 0.025, 0.05 + k * 0.05)))
		body.attach(n, "DEF-hand.L")


## A key cap as big as a fist. The wide one is Enter.
static func _cap(wide: bool, i := 0) -> Node3D:
	return Kit.group([Kit.part(ArenaMap.bevel_box(Vector3(0.62 if wide else 0.27, 0.16, 0.27), 0.05), ArenaMap.paint(KEYS[2] if wide else KEYS[i % 2], 0.5)),
		Kit.part(ArenaMap.bevel_box(Vector3(0.5 if wide else 0.18, 0.03, 0.18), 0.012), ArenaMap.glow(BLUE if not wide else Color("ff6a80"), 1.4), Vector3(0, 0.08, 0))])


static func _caps(a: Arena, at: Vector3, count: int, speed: float) -> void:
	for i in 2:
		a.fx.burst(at, {"count": maxi(count / 2, 1), "speed": speed, "color": KEYS[i], "add": false, "size": 0.09, "life": 0.7, "gravity": 16.0, "grow": 1.0})


func _key(i: int) -> Move:
	var enter := i == 2
	var clip := Clip.make(0.56, [
		[0.0, {}],
		[0.13, {"chest": [-4, -24], "spine": 2, "head": [-4, 18], "arm_l": [54, 6, 50], "fore_l": 66, "arm_r": [166, 24], "fore_r": 60, "fist_r": 0}],
		[0.19, {"chest": [26, 18], "spine": 22, "head": [-26, -12], "arm_l": [60, 6, 50], "fore_l": 50, "arm_r": [62, 2], "fore_r": 16, "fist_r": 0}, "in"],
		[0.36, {"chest": [26, 18], "spine": 22, "head": [-26, -12], "arm_l": [60, 6, 50], "fore_l": 50, "arm_r": [58, 2], "fore_r": 18, "fist_r": 0}], [0.56, {}]])
	if i < 2:
		var tap := 1.0 if i == 0 else -1.0
		clip = Clip.make(0.3, [
			[0.0, {"arm_l": [60, 6, 50], "fore_l": 54}],
			[0.05, {"chest": [12, -8 * tap], "head": [-14, 6 * tap, 8], "arm_l": [66, 6, 50], "fore_l": 50, "arm_r": [76, -4, 50], "fore_r": 78, "fist_r": 0.2}],
			[0.1, {"chest": [18, 8 * tap], "head": [-20, -4 * tap, 8], "arm_l": [58, 6, 50], "fore_l": 46, "arm_r": [58, -8, 50], "fore_r": 52, "fist_r": 0.6}, "in"],
			[0.2, {"chest": [18, 9 * tap], "head": [-20, -4 * tap, 8], "arm_l": [58, 6, 50], "fore_l": 46, "arm_r": [56, -8, 50], "fore_r": 50, "fist_r": 0.6}], [0.3, {}]])
	return Move.new(["Tap", "Tap Tap", "ENTER"][i], "Two quick keys, then he slams Enter: a wide one that shoves.").time(clip.length, 0.27 if i < 2 else 0.5).with({"reach": 16.0, "walk": 0.7, "icon": "TYPE", "anim": clip}) \
		.at(0.09 if i < 2 else 0.18, func(c: Cast) -> void:
			c.sound("ui_click" if i < 2 else "metal_hit", 2.0 if i < 2 else -4.0, 1.0 + i * 0.1)
			var from := c.f.muzzle(0.8, -0.1)
			var s := c.shoot({"look": "none", "dmg": 5.0 if enter else 3.0, "knock": 8.0 if enter else 1.8, "stun": 0.3 if enter else 0.16, "speed": 30.0 if enter else 40.0, "radius": 0.6 if enter else 0.34, "life": 1.1, "from": from, "color": BLUE, "scale": 1.0, "spin": 0.0})
			for n in s.get_child(0).get_children():
				if n is MeshInstance3D:
					n.queue_free()
			var cap := _cap(enter, i)
			cap.rotation = Vector3(0.9, 0, 0)
			s.get_child(0).add_child(cap)
			_caps(c.arena, from, 2, 4.0))


func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	var bugs: Dictionary = f.mem.get_or_add("bugs", {})
	if tag == "bug":
		if bugs.has(v.seat):
			return
		var l := Label3D.new()
		l.font = Type.bold()
		l.font_size = 90
		l.pixel_size = 0.006
		l.outline_size = 18
		l.modulate = BLUE
		l.outline_modulate = Color(0.02, 0.05, 0.2, 0.9)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		v.add_child(l)
		l.position.y = v.def.height + 0.55
		bugs[v.seat] = {"left": 3.0, "hits": 0, "label": l}
	elif bugs.has(v.seat):
		bugs[v.seat].hits = mini(bugs[v.seat].hits + 1, 5)


func tick(f: Fighter, dt: float) -> void:
	var bugs: Dictionary = f.mem.get("bugs", {})
	for seat: int in bugs.keys():
		var b: Dictionary = bugs[seat]
		var v := f.arena.by_seat(seat)
		var l: Variant = b.label
		b.left -= dt
		if is_instance_valid(l):
			l.text = "%d%%" % clampi(int(100.0 - b.left * 33.0), 0, 99) + ("  +%d" % b.hits if b.hits > 0 else "")
			l.scale = Vector3.ONE * (1.0 + 0.3 * fmod(maxf(b.left, 0.0) * 1.5, 1.0))
		if b.left > 0.0 and v and v.alive():
			continue
		if is_instance_valid(l):
			l.queue_free()
		bugs.erase(seat)
		if v == null or not v.alive():
			continue
		f.arena.fx.explosion(v.center(), 1.6 + b.hits * 0.2, BLUE)
		_caps(f.arena, v.center(), 20, 9.0)
		if f.is_local and not v.untouchable():
			f.arena.report_hit(f, v, {"dmg": 6.0 + b.hits * 1.4, "knock": 13.0 + b.hits * 1.3, "lift": 0.7, "melee": false, "word": "CRASH"}, v.global_position - f.global_position)


## The plaid of the blanket he wears, for the copy he leaves behind.
static var _plaid: StandardMaterial3D


static func _blanket() -> StandardMaterial3D:
	if _plaid == null:
		var im := Image.create(64, 64, true, Image.FORMAT_RGB8)
		for y in 64:
			for x in 64:
				var dark := int(x % 32 >= 16) + int(y % 32 >= 16)
				im.set_pixel(x, y, Color("e0a848") if x % 64 in [7, 8] or y % 64 in [7, 8] else [Color("8c2636"), Color("5a2040"), Color("2c2448")][dark])
		im.generate_mipmaps()
		_plaid = Kit.stuff("Fabric087", Color.WHITE, 0.45).duplicate()
		_plaid.albedo_texture = ImageTexture.create_from_image(im)
	return _plaid


## What stays behind: his blanket over a heap of pillows, with a bun on top and two slippers sticking out.
static func _heap(c: Cast) -> void:
	var wool := _blanket()
	var linen := Kit.stuff("Fabric087", Color("6a6288"), 0.6)
	var hair := Kit.stuff("Fabric087", Color("4a2f38"), 0.3)
	var fur := Kit.stuff("Fabric087", Color("c9c6cc"), 0.3)
	var pink := ArenaMap.paint(Color("f2b4c4"), 0.95)
	# A hood stuffed with a pillow where a head would be, the blanket slung round it, its hem spread on the floor.
	var n := Kit.group([])
	for p: Array in [[Vector3(0.05, 1.12, 0.06), Vector3(0.5, 0.5, 0.48), Vector3(-10, 0, 8), linen], [Vector3(0.05, 1.18, -0.02), Vector3(0.42, 0.4, 0.42), Vector3.ZERO, hair], [Vector3(0.05, 1.45, 0.04), Vector3(0.2, 0.2, 0.2), Vector3.ZERO, hair], [Vector3(-0.1, 0.72, 0.1), Vector3(0.9, 0.6, 0.5), Vector3(-6, 14, -10), linen],
			[Vector3(0, 0.44, 0), Vector3(1.15, 0.95, 0.95), Vector3(0, 0, 0), wool], [Vector3(0.24, 0.62, 0.12), Vector3(0.75, 0.9, 0.7), Vector3(0, 0, 24), wool], [Vector3(0, 0.12, -0.35), Vector3(1.1, 0.42, 1.2), Vector3(4, 0, 0), wool],
			[Vector3(0, 0.03, 0), Vector3(1.6, 0.12, 1.5), Vector3.ZERO, wool]]:
		var lump := Kit.part(Kit.ball(0.5), p[3], p[0], p[2])
		lump.scale = p[1]
		n.add_child(lump)
	for x: float in [-0.2, 0.2]:
		var toe := Kit.part(Kit.ball(0.13), fur, Vector3(x, 0.12, -0.92))
		toe.scale = Vector3(1, 0.8, 1.5)
		n.add_child(toe)
		for e: float in [-0.05, 0.05]:
			var ear := Kit.part(Kit.ball(0.05), pink, Vector3(x + e, 0.3, -0.92))
			ear.scale = Vector3(0.7, 2.6, 0.5)
			n.add_child(ear)
	var t := c.thing({"at": Kit.floor_at(c.arena, c.f.global_position), "life": 3.0, "health": 1.0, "look": n, "tick": func(x: Thing, _d: float) -> void:
		var breath := sin(x.age * 4.0) * 0.05
		x.look.scale = Vector3(1.0 - breath * 0.4, minf(x.age * 9.0, 1.0) * (1.0 + breath), 1.0 - breath * 0.4)
		if int(x.age * 60.0) % 45 == 20:
			c.arena.fx.word("z", x.global_position + Vector3(0.3, 1.4, 0), Color("cfe4ff"), 0.6, 0.8),
	"end": func(x: Thing) -> void:
		var at := x.global_position + Vector3.UP * 0.8
		c.arena.fx.burst(at, {"count": 34, "speed": 7.0, "color": Color(1.0, 0.98, 0.94, 0.8), "add": false, "size": 0.13, "life": 1.3, "gravity": 2.5, "drag": 4.0, "grow": 0.8})
		if x.health <= 0.0:
			Sfx.at("punch_heavy", at)
			c.blast({"at": at, "radius": 2.9, "dmg": 9.0, "knock": 14.0, "lift": 0.55, "melee": false, "key": "heap", "word": "PILLOW"})})
	t.rotation.y = c.f.facing


static func _window(c: Cast, i: int) -> void:
	var d: Vector3 = c.data.dir
	var side := d.cross(Vector3.UP)
	var at: Vector3 = c.data.base + d * (2.4 + i * 1.15) + side * ([-1.5, 1.3, -0.2, 1.9, -1.9][i % 5])
	at = Kit.floor_at(c.arena, at + Vector3.UP * 0.8)
	var n := Node3D.new()
	n.add_child(Kit.part(ArenaMap.bevel_box(Vector3(2.0, 1.25, 0.1), 0.03), ArenaMap.paint(Color("d9dce2"), 0.7)))
	n.add_child(Kit.part(ArenaMap.bevel_box(Vector3(1.94, 0.22, 0.12), 0.02), ArenaMap.glow(BLUE, 0.9), Vector3(0, 0.49, 0)))
	for x: float in [-0.42, 0.42]:
		n.add_child(Kit.part(ArenaMap.bevel_box(Vector3(0.62, 0.22, 0.14), 0.03), ArenaMap.paint(Color("b3b8c2"), 0.6), Vector3(x, -0.4, 0)))
	for face: float in [0.0, PI]:
		var l := Label3D.new()
		l.text = BOXES[i % BOXES.size()]
		l.font = Type.bold()
		l.font_size = 64
		l.pixel_size = 0.0042
		l.outline_size = 0
		l.double_sided = false
		l.modulate = Color("20242e")
		l.position = Vector3(0, 0.06, 0.06 if face == 0.0 else -0.06)
		l.rotation.y = face
		n.add_child(l)
	n.position.y = 1.1 + (i % 3) * 0.25
	var holder := Kit.group([n])
	holder.rotation.y = atan2(-d.x, -d.z) + c.rng.randf_range(-0.3, 0.3)
	Sfx.at("ui_error", at, 0.0, 0.8 + i * 0.07)
	c.arena.fx.light(at + Vector3.UP * 1.2, BLUE, 3.0, 5.0, 0.2)
	c.data.boxes.append(at)
	c.thing({"at": at, "look": holder, "life": 2.06 - (0.6 + 0.12 * i), "tick": func(t: Thing, _d: float) -> void:
		var x := minf(t.age / 0.12, 1.0)
		n.scale = Vector3(x, 1.0 if x >= 1.0 else 0.06 + x * 0.6, 1.0)
		if t.life < 0.25:
			n.position.x = sin(t.age * 90.0) * 0.05})
	c.blast({"at": at + Vector3.UP * 1.0, "radius": 1.7, "dmg": 4.5, "knock": 6.0, "lift": 0.2, "stun": 0.5, "dir": d, "melee": false, "flurry": true, "key": "box%d" % (i / 2)})


static func _crash(c: Cast) -> void:
	c.sound("zap", 3.0, 0.5)
	for i: int in c.data.boxes.size():
		var at: Vector3 = c.data.boxes[i] + Vector3.UP
		c.arena.fx.explosion(at, 1.5, BLUE)
		_caps(c.arena, at, 8, 9.0)
		c.blast({"at": at, "radius": 2.7, "dmg": 20.0, "knock": 23.0, "lift": 0.65, "melee": false, "key": "crash", "word": "FATAL"})
	Sfx.at("explosion", c.data.base + c.data.dir * 6.0, 3.0, 0.8)
