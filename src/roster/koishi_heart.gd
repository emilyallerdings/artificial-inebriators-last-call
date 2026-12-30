extends "res://src/roster/koishi.gd"
## Koishi as she is played: with the moves she has in Antinomy of Common Flowers. Everything but the attacks comes from koishi.gd, whose own
## moves are kept but not offered (see Game.REMADE).
## The frames they were made after, by their names there: Right + Z, X + Hold, Back + C, C (3 versions) and her Last Word.

const Shapes := preload("res://src/roster/parts/koishi_shapes.gd")
const Cords := preload("res://src/roster/parts/heart_cords.gd")
const Briar := preload("res://src/roster/parts/briar_vine.gd")
const Marks := preload("res://src/roster/parts/heart_marks.gd")
const CORDS := "The cords of her third eye. A hit makes the next one better and ready sooner: a short stab, a long one, then one that catches, pulls them in and blows up. A miss sets it back."
## The Last Word: when it catches, what she says and when, when she stands behind them, and when the knife comes.
const CATCH := 0.35
const OPEN := 0.95 ## Until then it catches whoever is in the circle, or comes into it.
const CALL_WIDE := 5.0 ## Metres.
const CALL := "Calling" ## While she has this buff nothing stops her.
const LINES := [[1.15, "IT'S ME, MARY."], [2.2, "RIGHT NOW, I'M..."], [3.25, "BEHIND YOU."]]
const SEEN := [[1.35, 9.0], [1.9, 6.6], [2.45, 4.4], [2.95, 2.6]] ## When she shows herself in the dark, and how far from them.
const BEHIND := 3.2
const CUT := 3.95
const LIGHT := CUT + 0.32 ## And when everything is back.


func setup() -> void:
	super.setup()
	attack = [_heart(0), _heart(1), _heart(2), _heart(3)]
	_cords = [_cord(0), _cord(1), _cord(2)]
	special = _cords[0]
	power = _string()
	gadget = _briar()
	for m: Move in attack + [power]: # Whoever these kill falls down on the spot.
		m.drops = true
	ult = Arts.tune(Arts.ult(_phone_call()), "ult_koishi", CUT + 0.8)
	trick.anim = _hide()
	# Her own sounds say it all: nothing shared under them.
	sounds = {"dash": "sfx/koishi/dash", "jump": "sfx/koishi/jump", "land": "sfx/koishi/land", "whoosh": "", "launch": "", "power_down": "", "ult_start": "",
		"punch": "sfx/koishi/thorn", "punch_heavy": "sfx/koishi/cut_hit"}


## Subconscious: the knife goes behind her back, her other hand over the third eye, and under the hat she is gone.
static func _hide() -> Clip:
	var shut := {"spine": [10, 6], "chest": [8, 8], "head": [16, -8, 10], "arm_l": [34, -12], "fore_l": 112, "fist_l": 0.1, "arm_r": [-38, 10], "fore_r": 42}
	return Clip.make(0.45, [[0.0, {}], [0.12, shut], [0.3, shut, "line"], [0.45, {}]], {"aims": false})


const EXACT := 1000000
var _cords: Array[Move] = []


func dress(f: Fighter, body: Body) -> void:
	super.dress(f, body)
	Marks.on(f, body)


## The cords come in three stages, kept in mem.cord (0-2). Which one a use is goes to everybody (counted from EXACT), so that they all have
## the same one; asked without that, it is the one she is at.
func version(f: Fighter, slot: int, step: int) -> int:
	return EXACT + _stage(f) if slot == 1 else step % attack.size() if slot == 0 else step


func pick(f: Fighter, slot: int, step: int) -> Move:
	if slot == 1:
		return _cords[clampi(step - EXACT, 0, 2) if step >= EXACT else _stage(f)]
	return super.pick(f, slot, step)


static func _stage(f: Fighter) -> int:
	return clampi(int(f.mem.get("cord", 0)), 0, 2)


func stage(f: Fighter, slot: int) -> Vector2i:
	return Vector2i(_stage(f) + 1, 3) if slot == 1 else Vector2i.ZERO


func steering(f: Fighter) -> float:
	return float(f.mem.get("vine", -1.0))


func ready(f: Fighter, slot: int) -> bool:
	return not (slot == 4 and f.mem.get("string", false)) # One of them at a time.


func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	super.on_hit(f, v, tag)
	match tag:
		"cord0", "cord1":
			f.mem.cord = int(tag.right(1)) + 1
			f.cooldowns[1] = minf(f.cooldowns[1], AGAIN)
		"cord2": # It has caught somebody: from the start again.
			f.mem.cord = 0
		"string":
			f.mem.stung = v.seat
			f.cooldowns[4] = power.cooldown
			f.cooldown_full[4] = power.cooldown


## A miss: her own machine knows, and says so.
func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	super.told(f, what, a, b)
	if what == "cord":
		f.mem.cord = int(a.x)


# --- Right + Z (right click) -------------------------------------------------------------------------------------------------------

const BACK := {"spine": [-2, -14], "chest": [-4, -34], "head": [2, 38], "arm_r": [-30, 50], "fore_r": 96, "arm_l": [52, 26], "fore_l": 40, "fist_l": 0.2}
const OUT := {"spine": [14, 10], "chest": [10, 30], "head": [-16, -34], "arm_r": [114, -4], "fore_r": 4, "arm_l": [106, -10], "fore_l": 14, "fist_l": 0.4}


const FAR := [2.9, 7.0, 11.5] ## How far each of the three goes.
const WIDE := 1.1 ## How far beside them somebody can be.
const FAST := 36.0
const AGAIN := 0.8 ## Seconds until the next one after a hit.
const REEL := 0.3 ## From the catch: seconds until they are in front of her...
const SHUT := 0.36 ## ...the rose closes round them...
const BLOOM := 0.66 ## ...and she kicks it to pieces.
const SHUT_IN := {"spine": [6, 0], "chest": [8, 0], "head": [-10, 0], "arm_l": [84, -10], "arm_r": [84, -10], "fore_l": 26, "fore_r": 26, "fist_l": 0.8}
const PULL := {"spine": [-14, -8], "chest": [-12, -20], "head": [12, 22], "arm_r": [30, 20], "fore_r": 100, "arm_l": [30, 20], "fore_l": 100, "fist_l": 0.9}
const COCK := {"spine": [-10, -8], "chest": [-8, -10], "head": [8, 14], "arm_l": [20, 60], "arm_r": [-20, 50], "fore_l": 30, "fore_r": 40, "leg_r": [58, 4], "shin_r": 104, "leg_l": [-6, 4], "shin_l": 10}
const KICK := {"spine": [-18, 6], "chest": [-8, 10], "head": [16, -10], "arm_l": [-20, 60], "arm_r": [10, 66], "fore_l": 24, "fore_r": 20, "leg_r": [94, 2], "shin_r": 4, "foot_r": 26, "leg_l": [-14, 4], "shin_l": 12}
static var _FINISH := Clip.make(1.0, [[0.0, OUT], [0.12, PULL, "in"], [REEL, PULL], [SHUT + 0.04, SHUT_IN], [0.5, SHUT_IN, "line"], [0.6, COCK], [BLOOM, KICK, "in"], [0.82, KICK], [1.0, {}]], {"aims": false})


## The cords fly out until they meet somebody, a wall or their end, and stay there for a moment. The third stage takes whoever it is
## along: `hold` keeps them, holds() draws them in, a rose closes there, and it is blown up.
func _cord(i: int) -> Move:
	var over: float = [0.5, 0.62, 1.9][i]
	var arm := OUT if i != 1 else {"spine": [14, -10], "chest": [10, -30], "head": [-16, 34], "arm_l": [114, -4], "fore_l": 4, "arm_r": [106, -10], "fore_r": 14, "fist_l": 0.4}
	var clip := Clip.make(over, [[0.0, {}], [0.1, BACK], [0.15, arm, "in"], [minf(over - 0.15, 0.6), arm, "line"], [minf(over, 0.9), {}], [over + 0.01, {}]])
	var o := {"lunge": [1.0, 0.4, 0.0][i], "walk": [0.75, 0.65, 0.5][i]}
	o.cooldown = 4.5
	return blow("Growing Pain", CORDS, ["STAB", "LONG", "GRAB"][i], over, [0.36, 0.48, 1.9][i], FAR[i], clip, o) \
		.at(0.02, func(c: Cast) -> void:
			c.f.mem.cord = i
			if i == 2: # Now comes the one that catches.
				c.fx().ring(c.f.center(), 1.7, PINK_RING, 0.3)) \
		.at(0.13, func(c: Cast) -> void:
			var from := Cords.root(c.f, c.f.global_position)
			c.data.way = (c.arena.aim_point(c.f, FAR[i]) - from).normalized()
			c.data.far = 0.0
			c.data.how = "out"
			c.data.cords = Cords.start(c.f)
			c.f.body.squash(0.08)
			c.sound("aocf_cord", 0.0, [1.12, 1.0, 0.9][i])) \
		.during(0.13, over, func(c: Cast, dt: float) -> void: _reach(c, dt, i)) \
		.after(func(c: Cast) -> void:
			for k: String in ["cords", "bud"]:
				if is_instance_valid(c.data.get(k)):
					c.data[k].queue_free()
			if c.mine() and c.data.has("missed") and c.landed == 0:
				c.arena.tell.rpc(c.f.seat, "cord", Vector3(maxi(i - 1, 0), 0, 0), Vector3.ZERO))


const PINK_RING := Color("ff8ad8")


func _reach(c: Cast, dt: float, i: int) -> void:
	if not is_instance_valid(c.data.get("cords")):
		return
	var cords: Node3D = c.data.cords
	var from := Cords.root(c.f, c.f.global_position)
	var held: Array[Fighter] = []
	if i == 2:
		held = Kit2.held(c)
		if not held.is_empty() and not c.data.has("got"):
			c.data.got = c.t
			c.data.how = "got"
			c.f.body.play(_FINISH)
	match c.data.how:
		"out": _fly(c, dt, i, from)
		"on": # In somebody, or in a wall.
			if is_instance_valid(c.data.get("who")) and c.data.who.alive():
				cords.tip = c.data.who.center()
			if c.t - c.data.since > (0.1 if i < 2 else 0.4):
				_back(c)
		"back":
			var x: float = (c.t - c.data.since) / 0.13
			cords.slack = sin(clampf(x, 0.0, 1.0) * PI)
			cords.tip = (c.data.end as Vector3).lerp(from, smoothstep(0.0, 1.0, x))
			if x >= 1.0:
				cords.visible = false
				cords.set_process(false)
				if i == 2: # Nobody in it.
					c.finish()
		"got": _finish_off(c, held)


static func _back(c: Cast) -> void:
	c.data.how = "back"
	c.data.since = c.t
	c.data.end = c.data.cords.tip


func _fly(c: Cast, dt: float, i: int, from: Vector3) -> void:
	var way: Vector3 = c.data.way
	var a: Vector3 = from + way * c.data.far
	var most: float = FAR[i] * c.f.size()
	c.data.far = minf(c.data.far + FAST * dt, most)
	var b: Vector3 = from + way * c.data.far
	var wall := c.arena.ray(a, b)
	if not wall.is_empty():
		b = wall.position
	var first: Fighter = null
	var near := INF
	for v in c.arena.targets(c.f):
		var p := Geometry3D.get_closest_point_to_segment(v.center(), a, b)
		if v.off_line(a, b) <= WIDE + v.radius() and p.distance_to(from) < near and not c.arena.wall_between(from, v.center()):
			near = p.distance_to(from)
			first = v
	c.data.cords.tip = b
	if c.mine():
		c.arena.whack(c.f, b, 0.2, {"dmg": 5.0, "dir": way})
	if first:
		c.data.who = first
		c.data.cords.tip = first.center()
		c.data.how = "on"
		c.data.since = c.t
		var o := {"dmg": 2.5, "knock": 0.0, "hold": 1.5, "flurry": true, "dir": way, "key": "grab", "tag": "cord2", "sound": "sfx/koishi/aocf_grab"} if i == 2 \
			else {"dmg": [7.0, 10.0][i], "knock": [4.0, 3.0][i], "lift": 0.3, "stun": 0.4, "dir": way, "tag": "cord%d" % i, "sound": "sfx/koishi/aocf_cord_hit"}
		c.hit(first, o)
		c.fx().burst(first.center() - way * 0.3, {"count": 7 + i * 4, "speed": 5.0 + i, "color": Color("ffd0ff") if i else Shapes.TIP, "size": 0.16, "life": 0.3, "gravity": 0.0})
		if i > 0:
			c.fx().ring(first.center() - way * 0.3, 1.1 + 0.3 * i, PINK_RING, 0.2, way)
	elif not wall.is_empty() or c.data.far >= most:
		c.fx().burst(b, {"count": 5, "speed": 4.0, "color": Shapes.TIP, "size": 0.13, "life": 0.25, "gravity": 0.0})
		c.data.missed = true
		_back(c)


func _finish_off(c: Cast, held: Array[Fighter]) -> void:
	var s: float = c.t - c.data.got
	var cords: Node3D = c.data.cords
	if s < BLOOM and held.is_empty(): # Somebody got them out of it.
		_back(c)
		return
	if s < SHUT:
		cords.tip = held[0].center()
		cords.who = held[0]
		cords.wrap = clampf(s / 0.14, 0.0, 1.0)
	elif not c.data.has("bud") and s < BLOOM:
		cords.visible = false
		cords.set_process(false)
		c.data.bud = _hang(c, Shapes.bud())
		Shapes.petals(c, c.data.bud.global_position, 22, 7.0)
		c.sound("aocf_bud")
	if is_instance_valid(c.data.get("bud")):
		c.data.bud.scale = Vector3.ONE * (0.98 + 0.04 * sin(s * 30.0)) * clampf((s - SHUT) / 0.08, 0.01, 1.0) * (1.0 + 0.18 * smoothstep(BLOOM - 0.12, BLOOM, s))
		_put(c, c.data.bud)
		if s >= BLOOM:
			var at: Vector3 = c.data.bud.global_position
			c.data.bud.queue_free()
			for v in held:
				c.hit(v, {"dmg": 17.0, "knock": 16.0, "lift": 0.35, "dir": c.flat(), "key": "bloom", "word": "BLOOM", "sound": "sfx/koishi/aocf_cord_hit"})
			Shapes.petals(c, at, 40, 13.0)
			c.fx().explosion(at, 1.8, Shapes.ROSE)
			c.f.body.squash(0.15)
			c.sound("aocf_bloom")
	if s > BLOOM + 0.28:
		c.finish()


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

const VINE := 22.0 ## Metres of it.
const FLOWERS := 0.08 ## Seconds from its end to its roses...
const BURSTS := 0.4 ## ...and to the first one that bursts.
const NEXT := 0.05


## A thorny vine that grows wherever she looks, the way Jotaro's does. When it is done it flowers, and the flowers burst one after the other.
func _briar() -> Move:
	var wait := {"spine": [-6, -10], "chest": [-6, -30], "head": [4, 34], "arm_r": [-24, 40], "fore_r": 110, "arm_l": [30, 50], "fore_l": 70, "fist_l": 0.0}
	var throw := {"spine": [12, 8], "chest": [10, 26], "head": [-14, -30], "arm_r": [114, 0], "fore_r": 4, "arm_l": [-24, 40], "fore_l": 30, "fist_l": 0.0}
	var clip := Clip.make(1.0, [[0.0, {}], [0.07, wait], [0.11, throw, "in"], [0.8, throw, "line"], [1.0, {}]])
	return Move.new("Fiery Briar", "A thorny vine shoots across the room. Steer it by looking around while it shines. Whoever it touches is slowed until the roses along it have burst.") \
		.time(1.0, 0.82).with({"cooldown": 6.5, "reach": 11.0, "icon": "BRIAR", "walk": 0.6, "anim": clip}) \
		.at(0.0, func(c: Cast) -> void: c.sound("aocf_vine")) \
		.at(0.1, func(c: Cast) -> void:
			var vine := Briar.sprout(c.f, c.f.muzzle(0.5, 0.2), c.arena.steer(c.f, c.f.muzzle(0.5, 0.2)))
			c.thing({"at": c.f.global_position, "look": vine, "life": 6.0, "tick": func(t: Thing, dt: float) -> void: _creep(c, t, dt, vine),
				"end": func(_t: Thing) -> void: _untangle(c), "gone": func(_t: Thing) -> void: _untangle(c)})
			c.f.body.squash(0.1))


func _creep(c: Cast, t: Thing, dt: float, vine: Node3D) -> void:
	if not vine.grown:
		if c.done or vine.length() >= VINE or t.age > 1.0:
			c.f.mem.vine = -1.0
			c.fx().ring(vine.tip(), 0.9, Color("ff5a7c"), 0.25, vine.way)
			_flower(t, vine)
		else:
			vine.grow(dt, c.arena.steer(c.f, vine.tip()))
			c.f.mem.vine = clampf(1.0 - maxf(vine.length() / VINE, t.age), 0.0, 1.0)
			if c.mine():
				c.arena.whack(c.f, vine.tip(), 0.2, {"dmg": 3.0, "dir": vine.way})
	if c.mine(): # Whoever touches it, also while it lies there, is slow until it is over.
		var left: float = t.life if vine.grown else (VINE - vine.length()) / vine.speed + BURSTS + NEXT * 12.0
		for v in c.arena.targets(c.f):
			if not t.mem.has("in%d" % v.seat) and vine.nearest(v.center())[0] < 0.65 + v.radius():
				t.mem["in%d" % v.seat] = c.hit(v, {"dmg": 3.0, "knock": 0.5, "stun": 0.2, "dir": vine.way, "melee": false, "flurry": true, "key": "thorns", "buff": ["thorns%d" % c.f.seat, left + 0.1, {"speed": 0.4, "color": Color("7bd84a")}], "sound": "sfx/koishi/thorn"})
	if not vine.grown or not t.mem.has("from"):
		return
	var age: float = t.age - t.mem.from
	var roses: Array = t.mem.roses
	for i in roses.size():
		var when := BURSTS + NEXT * i
		var r: Node3D = roses[i]
		if age < when:
			var wide := clampf((age - FLOWERS - 0.02 * i) / 0.12, 0.0, 1.0)
			r.scale = Vector3.ONE * maxf((0.5 + 0.18 * (i * 2 % 3)) * wide * (1.0 + 0.3 * smoothstep(when - 0.12, when, age)), 0.01)
		elif r.visible:
			r.visible = false
			var s: float = t.mem.at[i]
			var along: Vector3 = vine.at(s + 0.3) - vine.at(s - 0.3)
			_pop(c, r.global_position, along.normalized() if along.length() > 0.01 else vine.way, "%s-%d" % [t.key, i]) # Up against a wall there is hardly any of it.


## It has blown up, or she is gone.
static func _untangle(c: Cast) -> void:
	if not is_instance_valid(c.f):
		return
	c.f.mem.vine = -1.0
	for v in c.arena.fighters:
		v.unbuff("thorns%d" % c.f.seat)


func _flower(t: Thing, vine: Node3D) -> void:
	vine.grown = true
	var count := maxi(roundi(vine.length() / 1.9), 1)
	t.mem.from = t.age
	t.mem.roses = []
	t.mem.at = []
	t.life = BURSTS + NEXT * count + 0.15
	for i in count:
		var r := Shapes.rose(0.01)
		vine.add_child(r)
		r.global_position = vine.on_it(vine.length() * (i + 0.7) / count)
		t.mem.roses.append(r)
		t.mem.at.append(vine.length() * (i + 0.7) / count)
	Sfx.at("sfx/koishi/aocf_roses", vine.at(vine.length() * 0.5))


## One rose. The second that catches the same person gives them a shove.
func _pop(c: Cast, at: Vector3, way: Vector3, key: String) -> void:
	Shapes.petals(c, at, 8, 7.0)
	c.fx().ring(at, 1.7, Shapes.ROSE, 0.25, way)
	c.fx().burst(at, {"count": 8, "speed": 9.0, "color": Color(2.4, 1.0, 0.25), "size": 0.5, "life": 0.22, "gravity": 0.0, "drag": 10.0})
	c.fx().light(at, Shapes.ROSE, 6.0, 6.0, 0.2)
	Sfx.at("sfx/koishi/aocf_rose_pop", at, -5.0, randf_range(0.95, 1.1))
	if not c.mine():
		return
	var caught: Dictionary = c.data.get_or_add("caught", {})
	for v in c.arena.targets(c.f):
		if v.center().distance_to(at) - v.radius() > 1.9 or c.arena.wall_between(at, v.center()):
			continue
		var second := int(caught.get(v.seat, 0)) == 1
		if c.hit(v, {"dmg": 6.0, "knock": 7.0 if second else 1.5, "lift": 0.3, "stun": 0.4 if second else 0.2, "dir": way, "melee": false, "key": key, "sound": "sfx/koishi/aocf_rose_hit"}):
			caught[v.seat] = int(caught.get(v.seat, 0)) + 1
	c.arena.whack(c.f, at, 1.2, {"dmg": 6.0, "dir": way})


# --- Back + C --------------------------------------------------------------------------------------------------------

const STRING := 10.0 ## How far it reaches...
const TAIL := 1.5 ## ...and how much more of it is seen, fading out...
const FADES := 0.6 ## (Seconds it takes to go once it has hit.)
const ROUND := 2.2 ## ...and how long once round takes.


## A red string that goes round her until it meets somebody, and strikes them once, hard. It is at the height of her chest: a jump clears it.
## She is free to do other things meanwhile.
func _string() -> Move:
	var turn := {"spine": [-4, 20], "chest": [-4, 34], "head": [0, -30], "arm_l": [40, 70], "arm_r": [-20, 60], "fore_l": 20, "fore_r": 20, "fist_l": 0.0}
	return Move.new("Stinging Mind", "A red string goes round and round her until it meets somebody, and strikes them once, hard. Jump over it.") \
		.time(0.45, 0.3).with({"cooldown": 9.0, "reach": 10.0, "icon": "STRING", "walk": 0.8, "anim": Clip.make(0.45, [[0.0, {}], [0.14, turn], [0.28, turn], [0.45, {}]], {"aims": false})}) \
		.at(0.12, func(c: Cast) -> void:
			for i in 8: # Green hearts fly off her on all sides.
				var a := TAU * i / 8.0
				var way := (Vector3.UP * cos(a) + c.flat().cross(Vector3.UP) * sin(a))
				c.fx().burst(c.f.center() + way * 0.7, {"count": 2, "dir": way, "spread": 5.0, "speed": 5.0, "color": Color("5cff7c"), "size": 0.3, "life": 0.4, "gravity": 0.0})
			c.fx().ring(c.f.center(), 1.8, Color("5cff7c"), 0.3, c.flat())
			c.sound("aocf_string")
			var look := Node3D.new()
			var halo := Shapes.halo()
			var line := Shapes.string()
			look.add_child(halo)
			look.add_child(line)
			var from := c.f.intent.yaw + PI # From behind her.
			var over := func(_t: Thing) -> void:
				if is_instance_valid(c.f):
					c.f.mem.string = false
			c.f.mem.string = true
			c.f.mem.erase("stung")
			c.thing({"at": c.f.center(), "look": look, "life": INF, "end": over, "gone": over, "tick": func(th: Thing, dt: float) -> void: _swing(c, th, dt, halo, line, from)}))


func _swing(c: Cast, th: Thing, dt: float, halo: Node3D, line: MeshInstance3D, start: float) -> void:
	var from := c.f.center()
	th.global_position = from
	if c.f.mem.has("stung"): # Everybody has heard that it got somebody.
		var v := c.arena.by_seat(int(c.f.mem.stung))
		if not th.mem.has("last"):
			th.mem.last = 0.0
			line.visible = true
			th.mem.to = v.center() if v else from
			c.fx().explosion(th.mem.to, 1.8, Shapes.BLOOD)
			c.fx().ring(th.mem.to, 2.2, Shapes.BLOOD, 0.3, (th.mem.to - from).normalized())
			halo.visible = true
			halo.create_tween().tween_property(halo, "scale", Vector3.ONE * 2.2, FADES).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			for p: GPUParticles3D in halo.find_children("*", "GPUParticles3D", true, false):
				p.emitting = false
			Sfx.at("sfx/koishi/aocf_string_round", from, 0.0, 1.15)
		th.mem.last += dt
		var x: float = clampf(th.mem.last / FADES, 0.0, 1.0)
		var left := 1.0 - smoothstep(0.2, 1.0, x) # A flash, then it dies away and loosens.
		Shapes.zigzag(line, from, th.mem.to, 0.03 + 0.09 * left, 0.22 + 0.35 * x, 0.0, left)
		for g: GeometryInstance3D in halo.find_children("*", "GeometryInstance3D", true, false):
			g.transparency = 1.0 - left
		if x >= 1.0:
			c.f.mem.erase("stung")
			th.finish()
		return
	Shapes.run_round(halo, PI * 0.5 + th.age * 3.4)
	var rests := c.f.ulting() or c.f.shut_in() >= 0
	line.visible = not rests
	halo.visible = not rests
	if rests: # Not in the middle of her call.
		return
	var turned: float = th.mem.get("turned", 0.0) + dt * TAU / ROUND
	th.mem.turned = turned
	var way := Vector3.FORWARD.rotated(Vector3.UP, start + turned)
	var far := STRING + TAIL
	var stop := c.arena.ray(from, from + way * far)
	Shapes.zigzag(line, from + way * 0.3, stop.position if not stop.is_empty() else from + way * far, 0.05, 0.2, 0.45 if stop.is_empty() else 0.0, smoothstep(0.0, 0.3, th.age))
	if int(turned / TAU) > int(th.mem.get("rounds", 0)): # Heard each time it comes round.
		th.mem.rounds = int(turned / TAU)
		Sfx.at("sfx/koishi/aocf_string_round", from, -7.0)
	if not c.mine():
		return
	th.mem.wait = maxf(float(th.mem.get("wait", 0.0)) - dt, 0.0)
	if th.mem.wait > 0.0: # It has just touched somebody; whether that counted is on its way.
		return
	for v in c.arena.targets(c.f):
		var d := v.center() - from
		var along := Vector3(d.x, 0, d.z).dot(way)
		if v.state == Fighter.S.HELD and v.held_by == c.f:
			continue
		if along > 0.0 and along < STRING + v.radius() and absf(d.y) < 1.1 and absf(d.dot(way.cross(Vector3.UP))) < 0.3 + v.radius() and not c.arena.wall_between(from, v.center()):
			if c.hit(v, {"dmg": 22.0, "knock": 17.0, "lift": 0.4, "stun": 0.4, "dir": d, "melee": false, "key": "sting%d" % int(turned / PI), "tag": "string", "word": "GOTCHA", "sound": "sfx/koishi/aocf_string_hit"}):
				th.mem.wait = 0.5
				return


# --- C ---------------------------------------------------------------------------------------------------------------

const CUTS := "Hearts cut into the air with the knife: one half, the other half, a whole one all round her, and a big one that bursts into petals."


## Her basic attack, four blows: the pink half of a heart, the blue half, a turn with a heart on either side, and a big one at the end.
func _heart(i: int) -> Move:
	var up := {"spine": [-8, -10], "chest": [-10, -20], "head": [0, 20], "arm_r": [140, 46], "fore_r": 6, "arm_l": [40, 60], "fore_l": 30}
	var across := {"spine": [12, 20], "chest": [12, 36], "head": [-12, -36], "arm_r": [70, -46], "fore_r": 10, "arm_l": [-10, 60], "fore_l": 20}
	var low := {"spine": [16, 26], "chest": [14, 40], "head": [-20, -40], "arm_r": [30, -30], "fore_r": 40, "arm_l": [50, 30], "fore_l": 50}
	var back := {"spine": [6, -24], "chest": [4, -40], "head": [-6, 44], "arm_r": [60, 80], "fore_r": 6, "arm_l": [70, 0], "fore_l": 50}
	var wide := {"spine": [2, 0], "chest": [4, 0], "head": [-4, 0], "arm_r": [78, 78], "fore_r": 4, "arm_l": [60, 70], "fore_l": 20, "leg_r": [44, 8], "shin_r": 92, "hips_at": [0, 0.05, 0]}
	var high := {"spine": [-12, -10], "chest": [-14, -20], "head": [4, 20], "arm_r": [146, 44], "fore_r": 8, "arm_l": [60, 50], "fore_l": 40, "leg_r": [34, 6], "shin_r": 80, "foot_r": 24, "hips_at": [0, 0.16, 0]}
	var down := {"spine": [22, 14], "chest": [16, 30], "head": [-26, -26], "arm_r": [40, -20], "fore_r": 6, "arm_l": [20, 60], "fore_l": 40, "leg_l": [58, 6], "shin_l": 80, "leg_r": [-10, 8], "shin_r": 56, "hips_at": [0, -0.22, 0]}
	var secs: float = [0.42, 0.42, 0.56, 0.82][i]
	# The knife has to be through before the blow lands: a hit holds her still for a moment, just as she is.
	var keys: Array = [
		[[0.0, {}], [0.05, up], [0.09, across, "line"], [0.26, low], [secs, {}]],
		[[0.0, across], [0.04, low], [0.09, back, "line"], [0.26, back], [secs, {}]],
		[[0.0, {}], [0.08, wide], [0.4, wide, "line"], [secs, {}]],
		[[0.0, {}], [0.13, high], [0.18, across, "line"], [0.29, down, "in"], [0.52, down, "line"], [secs, {}]]][i]
	var m := blow("Catch and Rose", CUTS, "HEART", secs, [0.27, 0.27, 0.4, 0.62][i], 2.8, Clip.make(secs, keys, {"aims": false}), {"lunge": 3.0 if i < 3 else 3.4})
	match i:
		0, 1:
			return m.at(0.11, func(c: Cast) -> void:
				Shapes.heart(c, 1.2, 1.3, 0.0, 1.0 if i == 0 else -1.0)
				c.melee({"dmg": 4.0, "knock": 3.0, "lift": 0.3, "reach": 2.8, "arc": 120.0, "sound": "sfx/koishi/aocf_heart_hit"})
				c.sound("aocf_heart", -1.0, 1.1 if i == 0 else 1.0))
		2:
			m.at(0.14, func(c: Cast) -> void:
				for way: float in [1.2, -1.2]:
					Shapes.heart(c, way, 1.15, 0.05)
				c.fx().ring(c.f.center(), 2.4, PINK_RING, 0.3)
				c.melee({"dmg": 4.5, "knock": 3.0, "lift": 0.3, "reach": 2.7, "arc": 360.0, "sound": "sfx/koishi/aocf_heart_hit"})
				c.sound("aocf_heart_big", -1.0))
			return pirouette(m, 0.06, 0.4)
	return m.at(0.2, func(c: Cast) -> void:
			Shapes.heart(c, 1.35, 1.95, 0.1)
			c.melee({"dmg": 2.5, "knock": 1.0, "lift": 0.2, "reach": 3.1, "arc": 110.0, "key": "pink", "flurry": true, "sound": "sfx/koishi/aocf_heart_hit"})
			c.sound("aocf_heart_big", 0.0, 0.92)) \
		.at(0.31, func(c: Cast) -> void:
			c.melee({"dmg": 6.0, "knock": 13.0, "lift": 0.4, "reach": 3.1, "arc": 110.0, "height": 2.8, "key": "blue", "sound": "sfx/koishi/aocf_heart_hit"})
			Shapes.petals(c, c.f.center() + c.flat() * 1.35, 16, 8.0)
			c.f.body.squash(-0.15)
			c.sound("aocf_rose_pop", -3.0, 1.1))


# --- Last Word -------------------------------------------------------------------------------------------------------

## "I'm Going to Call You Now, So Answer the Phone!" Whoever stands in the red circle is alone in the dark, and the phone rings.
func _phone_call() -> Move:
	var over := CUT + 0.95
	var open := {"spine": -8, "chest": -10, "head": -6, "arm_l": [20, 80], "arm_r": [20, 80], "fore_l": 14, "fore_r": 14, "fist_l": 0.0}
	var phone := {"spine": [2, 0], "chest": [2, 0], "head": [4, 0, 14], "arm_l": [58, 20], "fore_l": 142, "fist_l": 0.9, "arm_r": [4, 8], "fore_r": 10}
	var high := {"spine": [-10, -8], "chest": [-12, -24], "head": [6, 26, 10], "arm_r": [146, 44], "fore_r": 8, "arm_l": [58, 20], "fore_l": 142, "fist_l": 0.9}
	var down := {"spine": [22, 16], "chest": [18, 34], "head": [-24, -34], "arm_r": [40, -30], "fore_r": 0, "arm_l": [20, 50], "fore_l": 60, "leg_l": [50, 6], "shin_l": 60, "leg_r": [-20, 6], "shin_r": 40, "hips_at": [0, -0.2, 0]}
	var clip := Clip.make(over, [[0.0, {}], [0.3, phone], [CATCH, open, "over"], [0.95, open, "line"], [1.2, phone], [CUT - 0.35, phone, "line"], [CUT - 0.1, high], [CUT, down, "in"], [CUT + 0.45, down], [over, {}]], {"aims": false})
	var m := Move.new("I'm Going to Call You Now", "\"So answer the phone!\" Whoever stands close is alone with her in the black, where nobody else can reach them. She keeps calling. Then she is behind them.") \
		.time(over, over).with({"reach": 3.4, "icon": "CALL", "walk": 0.0, "hover": true, "anim": clip}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.mem.erase("calls")
			c.f.buff(CALL, LIGHT, {"anchored": true, "deathless": true, "unstoppable": true})
			c.sound("spell_card", -2.0)
			c.fx().ring(c.f.center(), 3.0, Color("ffe45a"), 0.4, c.flat())
			c.fx().burst(c.f.center(), {"count": 30, "speed": 16.0, "color": Color(2.4, 2.1, 0.7), "size": 0.12, "stretch": 9.0, "life": 0.35, "gravity": 0.0})) \
		.at(CATCH, func(c: Cast) -> void:
			if c.mine():
				c.arena.whack(c.f, c.f.center(), CALL_WIDE, {"dmg": 3.0})
			c.sound("aocf_call")
			var circle := Ring.circle(CALL_WIDE, Shapes.BLOOD)
			circle.scale = Vector3.ONE * 0.1
			c.thing({"at": Kit.floor_at(c.arena, c.f.global_position) + Vector3.UP * 0.08, "look": circle, "life": 0.7, "tick": func(th: Thing, _dt: float) -> void:
				circle.scale = Vector3.ONE * maxf(minf(th.age / 0.12, 1.0) * clampf(th.life / 0.2, 0.0, 1.0), 0.01)})
			c.fx().explosion(c.f.center(), 3.2, Shapes.BLOOD)) \
		.during(CATCH, 1.2, func(c: Cast, _dt: float) -> void:
			if c.mine():
				_ring_up(c)
			for v in Kit2.held(c): # Whoever's news comes a moment later than the others'.
				_take_in(c, v)
			if c.t > OPEN + 0.2 and not c.data.has("room"): # Nobody answered.
				c.finish()) \
		.after(func(c: Cast) -> void:
			c.f.unbuff(CALL)
			if is_instance_valid(c.data.get("room")):
				c.data.room.close()
			for n: Variant in c.data.get("shades", []):
				if is_instance_valid(n):
					n.queue_free())
	for i in LINES.size():
		m.at(LINES[i][0], func(c: Cast) -> void: _say(c, LINES[i][1], i))
	for s: Array in SEEN:
		m.at(s[0], func(c: Cast) -> void: _shade(c, s[1]))
	m.at(BEHIND, func(c: Cast) -> void: _step_behind(c))
	m.at(CUT - 0.42, func(c: Cast) -> void:
		if not _them(c).is_empty(): # The knife goes up.
			c.sound("aocf_blade"))
	m.at(CUT - 0.14, func(c: Cast) -> void: _slash(c))
	m.at(CUT, func(c: Cast) -> void: _cut(c))
	m.at(LIGHT, func(c: Cast) -> void:
		if is_instance_valid(c.data.get("room")):
			c.data.room.close())
	return m


## Her own machine: takes everybody in the circle, for as long as it is open. Who can't be grabbed (an ultimate, armour) is taken as soon as
## they can be. If that never happens, the knife finds them right where they are.
static func _ring_up(c: Cast) -> void:
	if c.data.has("shut"):
		return
	var tries: Dictionary = c.data.get_or_add("tries", {})
	var shut: bool = c.t >= OPEN
	for v in c.arena.targets(c.f):
		if v.center().distance_to(c.f.center()) - v.radius() > CALL_WIDE or c.arena.wall_between(c.f.center() + Vector3.UP * 0.3, v.center()):
			continue
		if v.state == Fighter.S.HELD and v.held_by == c.f:
			continue
		if v.ulting() or v.flag("anchored"):
			if shut:
				c.hit(v, {"dmg": 43.0, "knock": 0.0, "key": "cut", "last": true, "word": "FOUND YOU", "sound": "sfx/koishi/cut_hit"})
		elif c.t - float(tries.get(v.seat, -9.0)) > 0.25: # Again if it didn't take; the news of it may need a moment.
			if c.hit(v, {"dmg": 0.0 if tries.has(v.seat) else 3.0, "knock": 0.0, "hold": CUT - c.t + 0.6, "key": "call%d" % tries.get("n", 0), "sound": "sfx/koishi/aocf_cord_hit"}):
				tries[v.seat] = c.t
				tries.n = int(tries.get("n", 0)) + 1
	if shut:
		c.data.shut = true


## Where somebody she holds hangs: during the call, right where it caught them. On her cords they come to her.
func holds(f: Fighter, v: Fighter) -> Variant:
	if not f.alive() or f.cast == null:
		return null
	var c := f.cast
	if f.ulting():
		return (f.mem.get_or_add("calls", {}) as Dictionary).get_or_add(v.seat, v.global_position)
	if c.slot != 1 or not c.data.has("cords"):
		return null
	var from: Vector3 = c.data.get_or_add("from%d" % v.seat, v.global_position)
	if not c.data.has("got"):
		return from
	var x: float = clampf((c.t - c.data.got) / REEL, 0.0, 1.0)
	return from.lerp(f.hold_point(), x * x * (3.0 - 2.0 * x)) + Vector3.UP * 0.5 * sin(x * PI)


static func _take_in(c: Cast, v: Fighter) -> void:
	if not c.data.has("room"):
		c.data.room = BlackRoom.open(c.f, LIGHT - c.t + 0.5)
		c.data.who = [] as Array[Fighter]
	if v in c.data.who:
		return
	c.data.who.append(v)
	c.data.room.take_in(v, LIGHT - c.t + 0.5)


## Those of them who are still there.
static func _them(c: Cast) -> Array:
	return c.data.get("who", []).filter(func(v: Variant) -> bool: return is_instance_valid(v) and v.alive() and v.has_buff("black"))


## Level, the way somebody is looking.
static func _eyes(v: Fighter) -> Vector3:
	return Basis(Vector3.UP, v.intent.yaw) * Vector3.FORWARD


static func _say(c: Cast, words: String, i: int) -> void:
	var them := _them(c)
	if not them.is_empty(): # Once, however many of them there are.
		var mid := Vector3.ZERO
		for v: Fighter in them:
			mid += v.top() / them.size()
		c.data.room.put(func() -> void:
			c.fx().word(words, mid + Vector3.UP * 0.5, Shapes.BLOOD, 1.25 + 0.2 * i, 0.75)
			for v: Fighter in them:
				c.fx().ring(v.center(), 1.6 + 0.5 * i, Shapes.BLOOD, 0.45))
		Sfx.at("sfx/koishi/aocf_line", mid, 1.0)
	if i == LINES.size() - 1:
		c.voice("behind")


## Only the outline of her in the black, right where they are looking, nearer every time.
func _shade(c: Cast, far: float) -> void:
	for v: Fighter in _them(c):
		var b := Body.new()
		c.data.room.put(func() -> void:
			c.fx().add_child(b)
			b.setup(self)
			dress(c.f, b))
		(c.data.get_or_add("shades", []) as Array).append(b)
		var way := _eyes(v)
		b.global_position = v.global_position + way.rotated(Vector3.UP, 0.16 if int(far * 10.0) % 4 == 2 else -0.16) * far
		b.rotation.y = atan2(way.x, way.z)
		b.reset_physics_interpolation()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("d9142e")
		for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = m
		b.animate(0.016, Vector3.ZERO, "ground", 0.0)
		var t := b.create_tween()
		t.tween_interval(0.36)
		t.tween_callback(b.queue_free)


static func _step_behind(c: Cast) -> void:
	if _them(c).is_empty():
		return
	var v: Fighter = _them(c)[0]
	var back := -_eyes(v) * (1.25 + v.radius())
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
	c.data.room.step_in()


static func _slash(c: Cast) -> void:
	var them := _them(c)
	if them.is_empty():
		return
	var mid := Vector3.ZERO
	for v: Fighter in them:
		mid += v.center() / them.size()
	c.data.room.put(func() -> void:
		RedSlash.across(c.fx(), mid, 16.0)
		for i in 7: # Sparks torn out along it.
			var side: Vector3 = c.flat().cross(Vector3.UP) * (i - 3.0) * 1.5
			c.fx().burst(mid + side + Vector3.UP * (i - 3.0) * 0.6, {"count": 9, "dir": side.normalized() + Vector3.UP * 0.3, "spread": 35.0, "speed": 15.0, "color": Color(2.6, 0.25, 0.35), "size": 0.09, "stretch": 6.0, "life": 0.7, "gravity": 3.0}), true)
	c.sound("aocf_cut", 2.0)


static func _cut(c: Cast) -> void:
	var them := _them(c)
	if them.is_empty():
		return
	c.data.room.burst()
	for v: Fighter in them:
		c.hit(v, {"dmg": 40.0, "knock": 24.0, "lift": 0.45, "dir": c.data.get("way", c.flat()), "key": "cut", "last": true, "word": "FOUND YOU", "sound": "sfx/koishi/cut_hit"})
		c.data.room.put(func() -> void: c.fx().explosion(v.center(), 3.0, Shapes.BLOOD), true)
	c.f.body.squash(-0.2)
	for view: Variant in c.arena.views:
		view.shake_at(c.f.center(), 0.6)


# --- As a computer player --------------------------------------------------------------------------------------------

## Nobody notices her coming: she shuts her eye on the way in, or on the way out. The string goes round her before she is close.
func habits(f: Fighter, b: Bot) -> void:
	var hurt := Bot.life(f) < 0.3
	var hidden := f.flag("unseen")
	b.want = {2: 2.0 if (b.far > 5.0 and b.far < 16.0) or hurt else 0.0, 4: 2.0 if b.near < 10.0 else 0.0, 5: 1.5 if b.far > 4.0 else 0.3, 1: 2.0}
	b.from[2] = Vector2(0.0, 16.0)
	b.want[3] = 0.0 if b.goal.untouchable() else 2.0
	if hurt and hidden:
		b.keep = Vector2(7.0, 11.0)
