extends "res://src/roster/koishi.gd"
## Koishi with the moves she has in Antinomy of Common Flowers, to try out (see Game.KITS). Everything but the attacks is hers as usual.
## The frames they were made after, by their names there: Right + Z, X + Hold, Back + C, C (3 versions) and her Last Word.

const Shapes := preload("res://src/roster/parts/koishi_shapes.gd")
const CORDS := "Two heart-tipped cords stab straight ahead. Up close, the third one closes round them like a rosebud, and she kicks it open."
## The Last Word: when it catches, what she says and when, when she stands behind them, and when the knife comes.
const CATCH := 0.5
const LINES := [[1.15, "IT'S ME, MARY."], [2.2, "RIGHT NOW, I'M..."], [3.25, "BEHIND YOU."]]
const SEEN := [[1.75, 9.0], [2.75, 4.6]] ## When she shows herself in the dark, and how far from them.
const BEHIND := 3.2
const CUT := 3.95


func setup() -> void:
	super.setup()
	attack = [_cords(0), _cords(1), _rosebud()]
	special = _briar()
	power = _string()
	gadget = _hearts(3)
	_versions = [gadget, _hearts(2), _hearts(1)]
	ult = Arts.tune(Arts.ult(_phone_call()), "ult_koishi", CUT + 0.8)


var _versions: Array[Move] = []


## The moves that depend on how far away somebody is. Her own machine looks once, and the others are told.
func version(f: Fighter, slot: int, step: int) -> int:
	var far := INF
	if is_instance_valid(f.target) and f.target.alive():
		far = f.global_position.distance_to(f.target.global_position) - f.target.radius()
	if slot == 0:
		return 2 if step % 3 == 2 and far < 3.2 else (step % 3) % 2
	if slot == 5:
		return 2 if far < 3.0 else (1 if far < 6.5 else 0)
	return step


func pick(f: Fighter, slot: int, step: int) -> Move:
	return _versions[step % 3] if slot == 5 else super.pick(f, slot, step)


# --- Right + Z -------------------------------------------------------------------------------------------------------

const BACK := {"spine": [-2, -14], "chest": [-4, -34], "head": [2, 38], "arm_r": [-30, 50], "fore_r": 96, "arm_l": [52, 26], "fore_l": 40, "fist_l": 0.2}
const OUT := {"spine": [14, 10], "chest": [10, 30], "head": [-16, -34], "arm_r": [92, -4], "fore_r": 4, "arm_l": [84, -10], "fore_l": 14, "fist_l": 0.4}


func _cords(i: int) -> Move:
	var hard := i == 1 # The one that comes after the ring round her: a bang.
	var clip := Clip.make(0.6, [[0.0, {}], [0.13, BACK], [0.18, OUT, "in"], [0.42, OUT, "line"], [0.6, {}]])
	return blow("Growing Pain", CORDS, "CORD", 0.6, 0.44, 4.6, clip, {"lunge": 1.2}) \
		.at(0.02, func(c: Cast) -> void:
			if hard:
				c.fx().ring(c.f.center(), 1.7, PINK_RING, 0.3)) \
		.at(0.17, func(c: Cast) -> void:
			var from := c.f.global_position + Vector3.UP * c.f.def.height * 0.68 * c.f.size()
			var way := (c.arena.aim_point(c.f) - from).normalized()
			var far := 4.8 * c.f.size()
			c.line({"from": from, "dir_line": way, "length": far, "width": 0.45, "dmg": 7.5 if hard else 5.5, "knock": 10.5 if hard else 4.0, "lift": 0.3, "sound": "sfx/koishi/prick"})
			if c.mine():
				c.arena.whack(c.f, from + way * far * 0.6, far * 0.45, {"dmg": 5.0, "dir": way})
			Shapes.thrust(c, way, maxf(from.distance_to(c.data.line_end), 0.6), 0.2)
			c.fx().burst(c.data.line_end, {"count": 14 if hard else 7, "speed": 8.0 if hard else 5.0, "color": Color("ffd0ff") if hard else Shapes.TIP, "size": 0.16, "life": 0.3, "gravity": 0.0})
			if hard:
				c.fx().ring(c.data.line_end, 1.5, Color.WHITE, 0.2, way)
			c.f.body.squash(0.08)
			c.sound("whoosh", -3.0, 0.95 if hard else 1.15))


const PINK_RING := Color("ff8ad8")


## The cords go round somebody and tie up behind them; a rose closes there with them inside, and she kicks it to pieces.
func _rosebud() -> Move:
	var grab := {"spine": [10, 0], "chest": [10, 0], "head": [-14, 0], "arm_l": [80, 26], "arm_r": [80, 26], "fore_l": 12, "fore_r": 12, "fist_l": 0.0}
	var shut := {"spine": [6, 0], "chest": [8, 0], "head": [-10, 0], "arm_l": [84, -10], "arm_r": [84, -10], "fore_l": 26, "fore_r": 26, "fist_l": 0.8}
	var cock := {"spine": [-10, -8], "chest": [-8, -10], "head": [8, 14], "arm_l": [20, 60], "arm_r": [-20, 50], "fore_l": 30, "fore_r": 40, "leg_r": [58, 4], "shin_r": 104, "leg_l": [-6, 4], "shin_l": 10}
	var kick := {"spine": [-18, 6], "chest": [-8, 10], "head": [16, -10], "arm_l": [-20, 60], "arm_r": [10, 66], "fore_l": 24, "fore_r": 20, "leg_r": [94, 2], "shin_r": 4, "foot_r": 26, "leg_l": [-14, 4], "shin_l": 12}
	var clip := Clip.make(1.3, [[0.0, {}], [0.12, BACK], [0.17, grab, "in"], [0.3, grab], [0.42, shut], [0.72, shut, "line"], [0.82, cock], [0.88, kick, "in"], [1.08, kick], [1.3, {}]], {"aims": false})
	return blow("Growing Pain", CORDS, "CORD", 1.3, 1.05, 2.6, clip, {"lunge": 1.8, "walk": 0.2}) \
		.at(0.17, func(c: Cast) -> void:
			c.melee({"dmg": 2.5, "knock": 0.0, "reach": 2.9, "arc": 100.0, "hold": 1.0, "flurry": true, "key": "grab", "sound": "grab"})
			c.data.cage = _hang(c, Shapes.cage())
			c.sound("whoosh", -2.0, 0.8)) \
		.during(0.17, 0.88, func(c: Cast, _dt: float) -> void:
			var who := Kit2.held(c)
			if not who.is_empty():
				c.data.got = true
			elif c.t > 0.42 and not c.data.has("got"): # Nobody in it.
				c.finish()
				return
			if is_instance_valid(c.data.get("cage")):
				var x := smoothstep(0.17, 0.24, c.t) * (1.0 - 0.32 * smoothstep(0.28, 0.42, c.t))
				c.data.cage.scale = Vector3.ONE * maxf(1.35 * x, 0.01)
				_put(c, c.data.cage)
			if is_instance_valid(c.data.get("bud")):
				c.data.bud.scale = Vector3.ONE * (0.98 + 0.04 * sin(c.t * 30.0)) * minf((c.t - 0.4) / 0.08, 1.0)
				_put(c, c.data.bud)) \
		.at(0.44, func(c: Cast) -> void:
			c.data.bud = _hang(c, Shapes.bud())
			c.data.cage.queue_free()
			Shapes.petals(c, c.data.bud.global_position, 22, 7.0)
			c.sound("rose", -2.0)) \
		.at(0.88, func(c: Cast) -> void:
			var at: Vector3 = c.data.bud.global_position
			for v in Kit2.held(c):
				c.hit(v, {"dmg": 11.0, "knock": 15.0, "lift": 0.35, "dir": c.flat(), "key": "kick", "word": "BLOOM", "sound": "sfx/koishi/petals"})
			c.data.bud.queue_free()
			Shapes.petals(c, at, 40, 13.0)
			c.fx().explosion(at, 1.8, Shapes.ROSE)
			c.f.body.squash(0.15)
			c.sound("petals")) \
		.after(func(c: Cast) -> void:
			for k: String in ["cage", "bud"]:
				if is_instance_valid(c.data.get(k)):
					c.data[k].queue_free())


## Something that goes along where she holds people.
static func _hang(c: Cast, n: Node3D) -> Node3D:
	c.f.add_child(n)
	n.scale = Vector3.ONE * 0.01
	_put(c, n)
	return n


static func _put(c: Cast, n: Node3D) -> void:
	n.global_position = c.f.hold_point() + Vector3.UP * 0.75
	n.rotation.y = c.f.facing


# --- X + Hold --------------------------------------------------------------------------------------------------------

## A thorny vine straight ahead, longer the longer she waits. A moment later it is in flower, and the flowers burst one after the other.
func _briar() -> Move:
	var wait := {"spine": [-6, -10], "chest": [-6, -30], "head": [4, 34], "arm_r": [-24, 40], "fore_r": 110, "arm_l": [30, 50], "fore_l": 70, "fist_l": 0.0}
	var throw := {"spine": [12, 8], "chest": [10, 26], "head": [-14, -30], "arm_r": [92, 0], "fore_r": 4, "arm_l": [-24, 40], "fore_l": 30, "fist_l": 0.0}
	var clip := Clip.make(0.85, [[0.0, {}], [0.2, wait], [0.26, wait, "line"], [0.32, throw, "in"], [0.62, throw, "line"], [0.85, {}]])
	return Move.new("Fiery Briar", "Hold it: a thorny vine shoots out ahead, longer the longer you wait. Then roses open along it and burst.") \
		.time(0.85, 0.6).with({"cooldown": 5.5, "reach": 10.0, "icon": "BRIAR", "walk": 0.45, "hold": 0.22, "hold_max": 0.9, "anim": clip}) \
		.at(0.0, func(c: Cast) -> void: c.sound("power", -5.0, 1.2)) \
		.during(0.0, 0.24, func(c: Cast, _dt: float) -> void:
			c.data.n = c.data.get("n", 0) + 1
			if c.data.n % 5 == 1: # Blue streaks run together on her.
				c.fx().burst(c.f.center(), {"count": 5, "speed": 6.0 + 4.0 * c.charge, "color": Color("3a62ff"), "size": 0.07, "stretch": 7.0, "life": 0.3, "gravity": 0.0})) \
		.at(0.3, func(c: Cast) -> void:
			var from := c.f.muzzle(0.5, 0.2)
			var way := (c.arena.aim_point(c.f) - from).normalized()
			_grow(c, from, way, 10.0 + 8.0 * c.charge, 5 + roundi(3.0 * c.charge))
			c.f.body.squash(0.1)
			c.sound("whoosh", 0.0, 0.8))


const FLOWERS := 0.5 ## Seconds from the vine to its roses...
const BURSTS := 0.85 ## ...and to the first one that bursts.
const NEXT := 0.075


func _grow(c: Cast, from: Vector3, way: Vector3, far: float, count: int) -> void:
	c.line({"from": from, "dir_line": way, "length": far, "width": 0.4, "dmg": 3.0, "knock": 1.0, "stun": 0.2, "melee": false, "flurry": true, "key": "thorns", "buff": ["thorns", 0.7, {"speed": 0.45}], "sound": "sfx/koishi/prick"})
	far = maxf(from.distance_to(c.data.line_end), 0.8)
	var look := Node3D.new()
	var stalk := Shapes.vine(far)
	stalk.scale.z = 0.02
	look.add_child(stalk)
	var roses := []
	for i in count:
		var r := Shapes.rose(0.01)
		r.position = Shapes.on_vine(far * (i + 0.7) / count)
		look.add_child(r)
		roses.append(r)
	var ends := BURSTS + NEXT * count + 0.2
	var th := c.thing({"at": from, "look": look, "life": ends, "tick": func(t: Thing, dt: float) -> void:
		stalk.scale = Vector3(1, 1, minf(t.age / 0.1, 1.0)) * clampf((ends - t.age) / 0.2, 0.01, 1.0)
		if t.age >= FLOWERS and not t.mem.has("open"):
			t.mem.open = true
			Sfx.at("sfx/koishi/rose", t.global_position + way * far * 0.5, -3.0)
		for i in count:
			var when := BURSTS + NEXT * i
			var r: Node3D = roses[i]
			if t.age < when:
				var open := clampf((t.age - FLOWERS - 0.03 * i) / 0.12, 0.0, 1.0)
				r.scale = Vector3.ONE * maxf((0.62 + 0.22 * (i * 2 % 3)) * open * (1.0 + 0.3 * smoothstep(when - 0.12, when, t.age)), 0.01)
			elif t.age - dt < when:
				r.visible = false
				_pop(c, r.global_position, way, t.key + str(i))})
	th.quaternion = Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT).get_rotation_quaternion()


## One rose. The second that catches the same person throws them.
func _pop(c: Cast, at: Vector3, way: Vector3, key: String) -> void:
	Shapes.petals(c, at, 8, 7.0)
	c.fx().ring(at, 1.7, Shapes.ROSE, 0.25, way)
	c.fx().burst(at, {"count": 8, "speed": 9.0, "color": Color(2.4, 1.0, 0.25), "size": 0.5, "life": 0.22, "gravity": 0.0, "drag": 10.0})
	c.fx().light(at, Shapes.ROSE, 6.0, 6.0, 0.2)
	Sfx.at("sfx/koishi/petals", at, -6.0, randf_range(0.95, 1.1))
	if not c.mine():
		return
	var caught: Dictionary = c.data.get_or_add("caught", {})
	for v in c.arena.enemies(c.f):
		if v.center().distance_to(at) - v.radius() > 1.9 or c.arena.wall_between(at, v.center()):
			continue
		var second := int(caught.get(v.seat, 0)) == 1
		if c.hit(v, {"dmg": 6.0, "knock": 17.0 if second else 1.5, "lift": 0.5, "stun": 0.2, "dir": way, "melee": false, "key": key, "sound": "sfx/koishi/hit"}):
			caught[v.seat] = int(caught.get(v.seat, 0)) + 1
	c.arena.whack(c.f, at, 1.2, {"dmg": 6.0, "dir": way})


# --- Back + C --------------------------------------------------------------------------------------------------------

const SWEEP := 2.0
const STRING := 7.5


## A red string that starts behind her, comes round once, and goes off on whoever she looks at. She is free to do other things meanwhile.
func _string() -> Move:
	var turn := {"spine": [-4, 20], "chest": [-4, 34], "head": [0, -30], "arm_l": [40, 70], "arm_r": [-20, 60], "fore_l": 20, "fore_r": 20, "fist_l": 0.0}
	return Move.new("Stinging Mind", "A red string swings round from behind her for two seconds, then goes off on whoever she is looking at.") \
		.time(0.45, 0.3).with({"cooldown": 9.0, "reach": 9.0, "icon": "STRING", "walk": 0.8, "anim": Clip.make(0.45, [[0.0, {}], [0.14, turn], [0.28, turn], [0.45, {}]], {"aims": false})}) \
		.at(0.12, func(c: Cast) -> void:
			for i in 8: # Green hearts fly off her on all sides.
				var a := TAU * i / 8.0
				var way := (Vector3.UP * cos(a) + c.flat().cross(Vector3.UP) * sin(a))
				c.fx().burst(c.f.center() + way * 0.7, {"count": 2, "dir": way, "spread": 5.0, "speed": 5.0, "color": Color("5cff7c"), "size": 0.3, "life": 0.4, "gravity": 0.0})
			c.fx().ring(c.f.center(), 1.8, Color("5cff7c"), 0.3, c.flat())
			c.sound("danmaku")
			var look := Node3D.new()
			var halo := Shapes.halo()
			var line := Shapes.string()
			look.add_child(halo)
			look.add_child(line)
			c.thing({"at": c.f.center(), "look": look, "life": SWEEP + 0.62, "tick": func(th: Thing, _dt: float) -> void: _swing(c, th, halo, line)}))


func _swing(c: Cast, th: Thing, halo: Node3D, line: MeshInstance3D) -> void:
	if not c.f.alive():
		th.finish()
		return
	th.global_position = c.f.center()
	Shapes.run_round(halo, PI * 0.5 + th.age * 3.4)
	var from := c.f.center()
	if th.age < SWEEP:
		var way := c.flat().rotated(Vector3.UP, PI * (1.0 - smoothstep(0.0, SWEEP, th.age)))
		var stop := c.arena.ray(from, from + way * STRING)
		Shapes.zigzag(line, from + way * 0.3, stop.position if not stop.is_empty() else from + way * STRING, 0.03, 0.22)
		if int(th.age * 60.0) % 20 == 0:
			Sfx.at("zap", from, -14.0, 1.5)
		if c.mine():
			for v in c.arena.enemies(c.f):
				var d := v.center() - from
				var along := Vector3(d.x, 0, d.z).dot(way)
				if along > 0.0 and along < STRING + v.radius() and absf(d.y) < 1.6 and absf(d.dot(way.cross(Vector3.UP))) < 0.35 + v.radius() and not c.arena.wall_between(from, v.center()):
					c.hit(v, {"dmg": 4.0, "knock": 3.0, "stun": 0.2, "dir": way.cross(Vector3.UP), "melee": false, "flurry": true, "key": "swing"})
		return
	# It has come round: five stings and a bang, on the one she looks at or straight ahead.
	var n := int((th.age - SWEEP) / 0.08)
	if not th.mem.has("way"):
		var v := c.f.target
		var near := is_instance_valid(v) and v.alive() and v.center().distance_to(from) < 12.0
		th.mem.way = (v.center() - from).normalized() if near else c.flat()
		halo.create_tween().tween_property(halo, "scale", Vector3.ONE * 2.4, 0.2)
		Sfx.at("beam", from, -4.0, 1.3)
	if n >= 7:
		line.visible = false
		halo.visible = false
		return
	var to: Vector3 = from + th.mem.way * 12.0
	var wall := c.arena.ray(from, to)
	if not wall.is_empty():
		to = wall.position
	Shapes.zigzag(line, from + th.mem.way * 0.3, to, 0.07, 0.3)
	if n == int(th.mem.get("n", -1)) or n > 5:
		return
	th.mem.n = n
	var last := n == 5
	var hit := {"from": from, "dir_line": th.mem.way, "length": 12.0, "width": 0.7, "dmg": 6.0 if last else 1.6, "knock": 18.0 if last else 0.8, "lift": 0.45, "stun": 0.25,
		"melee": false, "flurry": not last, "key": "sting%d" % n, "sound": "sfx/koishi/hit"}
	if last:
		hit.word = "GOTCHA"
	for v in c.line(hit):
		if last:
			_burst.call_deferred(c, v.center())
	c.fx().burst(to, {"count": 8, "speed": 9.0, "color": Color(2.6, 0.5, 0.3), "size": 0.3, "life": 0.3, "gravity": 0.0})


static func _burst(c: Cast, at: Vector3) -> void:
	if is_instance_valid(c.f):
		c.fx().explosion(at, 1.8, Shapes.BLOOD)


# --- C ---------------------------------------------------------------------------------------------------------------

const STEP := 0.4


## Hearts drawn with the knife, one for each step she needs to get there: one close up, three from afar. The last one throws them up.
func _hearts(count: int) -> Move:
	var up := {"spine": [-8, -10], "chest": [-10, -20], "head": [0, 20], "arm_r": [176, 30], "fore_r": 30, "arm_l": [40, 60], "fore_l": 30, "leg_r": [34, 6], "shin_r": 80, "foot_r": 24, "hips_at": [0, 0.16, 0]}
	var across := {"spine": [12, 20], "chest": [12, 36], "head": [-12, -36], "arm_r": [70, -46], "fore_r": 10, "arm_l": [-10, 60], "fore_l": 20, "hips_at": [0, 0.06, 0]}
	var low := {"spine": [22, -14], "chest": [16, -30], "head": [-26, 26], "arm_r": [34, 44], "fore_r": 6, "arm_l": [60, 30], "fore_l": 50, "leg_l": [62, 6], "shin_l": 84, "leg_r": [-10, 8], "shin_r": 60, "hips_at": [0, -0.26, 0]}
	var keys := [[0.0, {}]]
	for i in count:
		var t := i * STEP
		keys.append_array([[t + 0.1, up], [t + 0.17, across, "in"], [t + 0.27, low, "in"], [t + 0.34, low]])
	var over := count * STEP + 0.3
	keys.append([over, {}])
	var m := Move.new("Catch and Rose", "Cuts hearts into the air on her way to them: one close up, two or three from farther off. The last one throws them up.") \
		.time(over, over - 0.18).with({"cooldown": 6.0, "reach": [2.6, 5.5, 9.0][count - 1], "icon": "HEART", "walk": 0.3, "tough": count > 1, "anim": Clip.make(over, keys, {"aims": false})})
	for i in count:
		var t := i * STEP
		var last := i == count - 1
		m.at(t + 0.02, func(c: Cast) -> void:
			if c.mine():
				_step(c, 3.6, 0.13)
			c.fx().ring(c.f.center(), 1.5, Color("5cff7c"), 0.3)) \
		.at(t + 0.15, func(c: Cast) -> void:
			Shapes.heart(c, 1.2, 1.55, 0.1)
			c.melee({"dmg": 5.0 if last else 3.0, "knock": 1.5, "lift": 0.4, "stun": 0.3, "reach": 2.9, "arc": 140.0, "key": "pink%d" % i, "flurry": true, "sound": "sfx/koishi/knife"})
			c.sound("whoosh", -3.0, 1.2)) \
		.at(t + 0.25, func(c: Cast) -> void:
			c.melee({"dmg": 8.0 if last else 3.0, "knock": 17.0 if last else 1.5, "lift": 0.85, "stun": 0.3, "reach": 2.9, "arc": 140.0, "height": 3.0, "key": "blue%d" % i, "flurry": not last, "sound": "sfx/koishi/knife"})
			if last:
				c.f.body.squash(-0.15)
			c.sound("whoosh", -3.0, 0.95))
	return m


## A step toward them. Unlike Cast.lunge it also goes when they are still too far away to be reached with it.
static func _step(c: Cast, far: float, secs: float) -> void:
	var way := c.flat()
	var go := far
	if is_instance_valid(c.target) and c.target.alive():
		var to := (c.target.global_position - c.f.global_position) * Vector3(1, 0, 1)
		if to.length() > 0.1:
			way = to.normalized()
		go = clampf(to.length() - c.f.radius() - c.target.radius() - 0.5, 0.0, far)
	if go > 0.05:
		c.f.dash(way * go / secs, secs, false)


# --- Last Word -------------------------------------------------------------------------------------------------------

## "I'm Going to Call You Now, So Answer the Phone!" Whoever stands in the red circle is alone in the dark, and the phone rings.
func _phone_call() -> Move:
	var over := CUT + 0.95
	var open := {"spine": -8, "chest": -10, "head": -6, "arm_l": [20, 80], "arm_r": [20, 80], "fore_l": 14, "fore_r": 14, "fist_l": 0.0}
	var phone := {"spine": [2, 0], "chest": [2, 0], "head": [4, 0, 14], "arm_l": [58, 20], "fore_l": 142, "fist_l": 0.9, "arm_r": [4, 8], "fore_r": 10}
	var high := {"spine": [-10, -8], "chest": [-12, -24], "head": [6, 26, 10], "arm_r": [170, 34], "fore_r": 40, "arm_l": [58, 20], "fore_l": 142, "fist_l": 0.9}
	var down := {"spine": [22, 16], "chest": [18, 34], "head": [-24, -34], "arm_r": [40, -30], "fore_r": 0, "arm_l": [20, 50], "fore_l": 60, "leg_l": [50, 6], "shin_l": 60, "leg_r": [-20, 6], "shin_r": 40, "hips_at": [0, -0.2, 0]}
	var clip := Clip.make(over, [[0.0, {}], [0.3, phone], [CATCH, open, "over"], [0.95, open, "line"], [1.2, phone], [CUT - 0.35, phone, "line"], [CUT - 0.1, high], [CUT, down, "in"], [CUT + 0.45, down], [over, {}]], {"aims": false})
	var m := Move.new("I'm Going to Call You Now", "\"So answer the phone!\" Whoever stands close is alone in the dark with her calls. Then she is behind them.") \
		.time(over, over).with({"reach": 3.4, "icon": "CALL", "walk": 0.0, "hover": true, "anim": clip}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.mem.erase("calls")
			c.sound("spell_card", -2.0)
			c.fx().ring(c.f.center(), 3.0, Color("ffe45a"), 0.4, c.flat())
			c.fx().burst(c.f.center(), {"count": 30, "speed": 16.0, "color": Color(2.4, 2.1, 0.7), "size": 0.12, "stretch": 9.0, "life": 0.35, "gravity": 0.0})) \
		.at(CATCH, func(c: Cast) -> void:
			c.blast({"radius": 4.2, "dmg": 3.0, "knock": 0.0, "hold": CUT - CATCH + 0.6, "key": "call", "sound": "sfx/koishi/surprise"})
			var circle := Ring.circle(4.2, Shapes.BLOOD)
			circle.scale = Vector3.ONE * 0.1
			c.thing({"at": Kit.floor_at(c.arena, c.f.global_position) + Vector3.UP * 0.08, "look": circle, "life": 0.7, "tick": func(th: Thing, _dt: float) -> void:
				circle.scale = Vector3.ONE * maxf(minf(th.age / 0.12, 1.0) * clampf(th.life / 0.2, 0.0, 1.0), 0.01)})
			c.fx().explosion(c.f.center(), 3.2, Shapes.BLOOD)) \
		.during(CATCH, 1.0, func(c: Cast, _dt: float) -> void:
			if c.data.has("who"):
				return
			var who := Kit2.held(c)
			if not who.is_empty():
				_hang_up(c, who)
			elif c.t > 0.95: # Nobody answered.
				c.finish()) \
		.during(CUT + 0.02, over, func(c: Cast, _dt: float) -> void: _lights_on(c)) \
		.after(func(c: Cast) -> void:
			_lights_on(c)
			c.f.unbuff("call")
			for n: Variant in c.data.get("shades", []):
				if is_instance_valid(n):
					n.queue_free())
	for i in LINES.size():
		m.at(LINES[i][0], func(c: Cast) -> void: _say(c, LINES[i][1], i))
	for s: Array in SEEN:
		m.at(s[0], func(c: Cast) -> void: _shade(c, s[1]))
	m.at(BEHIND, func(c: Cast) -> void: _step_behind(c))
	m.at(CUT, func(c: Cast) -> void: _cut(c))
	return m


## Where somebody she holds hangs: during the call, right where it caught them.
func holds(f: Fighter, v: Fighter) -> Variant:
	if f.alive() and f.ulting():
		return (f.mem.get_or_add("calls", {}) as Dictionary).get_or_add(v.seat, v.global_position)
	return super.holds(f, v)


static func _hang_up(c: Cast, who: Array[Fighter]) -> void:
	c.data.who = who
	c.data.way = ((who[0].global_position - c.f.global_position) * Vector3(1, 0, 1)).normalized()
	if c.data.way == Vector3.ZERO:
		c.data.way = c.flat()
	c.data.dark = true
	Darkness.begin(c.arena, who[0].global_position)
	c.f.buff("call", BEHIND - c.t, {"unseen": true, "vanish": true})


static func _lights_on(c: Cast) -> void:
	if c.data.get("dark", false):
		c.data.dark = false
		if is_instance_valid(c.arena):
			Darkness.end(c.arena, c.f.global_position)


## Those of them who are still there.
static func _them(c: Cast) -> Array:
	return c.data.get("who", []).filter(func(v: Variant) -> bool: return is_instance_valid(v) and v.alive())


static func _say(c: Cast, words: String, i: int) -> void:
	for v: Fighter in _them(c):
		c.fx().word(words, v.top() + Vector3.UP * 0.5, Shapes.BLOOD, 1.15 + 0.15 * i, 0.75)
		Sfx.at("sfx/koishi/ring", v.center(), 1.0)
		c.fx().ring(v.center(), 1.6, Shapes.BLOOD, 0.4)
	if i == LINES.size() - 1:
		c.voice("behind")


## Only the outline of her, in the dark, nearer every time.
func _shade(c: Cast, far: float) -> void:
	if _them(c).is_empty():
		return
	var v: Fighter = _them(c)[0]
	var b := Body.new()
	c.fx().add_child(b)
	(c.data.get_or_add("shades", []) as Array).append(b)
	b.setup(self)
	dress(c.f, b)
	b.global_position = Kit.floor_at(c.arena, v.global_position - c.data.way * far)
	b.rotation.y = atan2(-c.data.way.x, -c.data.way.z)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("c4ccff")
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m
	b.add_to_group("in_the_dark")
	b.animate(0.016, Vector3.ZERO, "ground", 0.0)
	var t := b.create_tween()
	t.tween_interval(0.45)
	t.tween_callback(b.queue_free)


static func _step_behind(c: Cast) -> void:
	c.f.unbuff("call")
	if _them(c).is_empty():
		return
	var v: Fighter = _them(c)[0]
	var back: Vector3 = c.data.way * (1.25 + v.radius())
	if c.arena.wall_between(v.center(), v.center() + back) or c.arena.ray(v.center() + back, v.center() + back + Vector3.DOWN * 6.0).is_empty():
		back = -back # No room there: from the front, then.
	c.data.way = -back.normalized()
	if c.mine():
		c.f.global_position = v.global_position + back + Vector3.UP * 0.05
		c.f.velocity = Vector3.ZERO
		c.f.reset_physics_interpolation()
	c.f.facing = atan2(back.x, back.z)
	if c.f.pad: # They look the way she does.
		c.f.pad.intent.yaw = c.f.facing
	c.f.intent.yaw = c.f.facing


static func _cut(c: Cast) -> void:
	var way: Vector3 = c.data.way
	for v: Fighter in _them(c):
		c.hit(v, {"dmg": 40.0, "knock": 24.0, "lift": 0.45, "dir": way, "key": "cut", "word": "FOUND YOU", "sound": "sfx/koishi/knife"})
		var side := way.cross(Vector3.UP) * 5.0 + Vector3.UP * 2.6 # One long red cut through everything.
		c.fx().beam(v.center() - side, v.center() + side, Shapes.BLOOD, 0.5, 0.6)
		c.fx().beam(v.center() - side, v.center() + side, Color("ffd8d8"), 0.2, 0.45)
		c.fx().explosion(v.center(), 3.0, Shapes.BLOOD)
	c.f.body.squash(-0.2)
	c.sound("knife", 3.0, 0.8)
