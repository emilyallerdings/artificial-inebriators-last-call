extends Node3D
## Koishi's second set of moves, one promise after the other: the four hearts, the three stages of her cords and what moves them up and
## down, the vine that is steered, the string that goes round until it hits, and the black room nobody else gets into.
##   godot --headless --path . --fixed-fps 60 res://tools/check/koishi_heart.tscn -- --nosteam
##   godot --path . res://tools/check/koishi_heart.tscn -- --windowed --shy --nosteam --out=folder     and pictures of it

const EXACT := 1000000 ## See koishi_heart.gd.

var arena: Arena
var me: Fighter
var a: Fighter ## Whom she is after.
var b: Fighter ## Somebody else, who is not on her side.
var home := Vector3.ZERO
var way := Vector3.FORWARD
var bad := 0
var good := 0
var cam: Camera3D
var _shots := {}


func say(what: String, ok: bool, more: Variant = "") -> void:
	good += int(ok)
	bad += int(not ok)
	print("%s  %s  %s" % ["ok  " if ok else "BAD ", what, more])


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func place(far: float, other := Vector3(0, 0, 14)) -> void:
	for f in arena.fighters:
		f.stop_cast()
		f.state = Fighter.S.FREE
		f.velocity = Vector3.ZERO
		f.stun = 0.0
		f.safe = 0.0
		f.health = f.def.max_health()
		f.buffs.clear()
		f.cooldowns.fill(0.0)
		f.mem.clear()
	var side := way.cross(Vector3.UP)
	me.global_position = home
	a.global_position = home + way * far
	b.global_position = home + way * other.z + side * other.x
	aim(0.0)
	await ticks(20)
	arena._steady.clear()


func aim(turn: float) -> void:
	me.intent.yaw = atan2(-way.x, -way.z) + turn
	me.facing = me.intent.yaw
	me.intent.pitch = 0.0


func use(slot: int, step := 0) -> void:
	arena.cast_move.rpc(0, slot, step, me.global_position, me.intent.yaw, 0.0, 1, 5)


## One picture. from: metres behind her, to the side, up. seat: through whose eyes (-1: anybody's).
func shot(what: String, off := Vector3(6.5, 2.0, 1.6), seat := -1, on: Fighter = null) -> void:
	if not Game.args.has("out"):
		return
	var mid := me.global_position if on == null else on.global_position
	var side := way.cross(Vector3.UP)
	cam.look_at_from_position(mid + side * off.x + way * off.y + Vector3.UP * off.z, mid + (way * 2.0 if on == null else Vector3.ZERO) + Vector3.UP * 1.1)
	cam.cull_mask = Body.eyes(seat)
	BlackRoom.look(cam, arena.by_seat(seat))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var p := get_viewport().get_texture().get_image()
	p.convert(Image.FORMAT_RGB8)
	p.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	var sheet: String = what.get_slice("/", 0)
	(_shots.get_or_add(sheet, []) as Array).append(p)


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": Game.args.get("map", "square_one"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "koishi"), Game.seat(Game.Kind.BOT, "miku"), Game.seat(Game.Kind.BOT, "yandere_dev")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	cam = Camera3D.new()
	cam.fov = 60
	add_child(cam)
	cam.make_current()
	arena.phase = Arena.Phase.FIGHT
	me = arena.fighters[0]
	a = arena.fighters[1]
	b = arena.fighters[2]
	await ticks(60)
	way = (-me.global_position * Vector3(1, 0, 1)).normalized()
	home = me.global_position + way * 2.0
	await _cords()
	await _hearts()
	await _vine()
	await _string()
	await _room()
	for n: String in _shots:
		var list: Array = _shots[n]
		var sheet := Image.create_empty(640 * 3, 360 * ceili(list.size() / 3.0), false, Image.FORMAT_RGB8)
		for i in list.size():
			sheet.blit_rect(list[i], Rect2i(0, 0, 640, 360), Vector2i(i % 3 * 640, i / 3 * 360))
		sheet.save_png("%s/%s.png" % [Game.args.out, n])
	print("koishi heart: %d right, %d wrong" % [good, bad])
	get_tree().quit(int(bad > 0))


func _cords() -> void:
	# [step, how far away they are, whether it gets there]
	for t: Array in [[0, 2.8, true], [0, 5.5, false], [1, 6.0, true], [1, 9.5, false], [2, 10.5, true], [2, 13.5, false]]:
		await place(t[1])
		var full := a.health
		me.dash(Vector3.ZERO, 0.0)
		use(1, EXACT + t[0])
		await ticks(26 if t[0] < 2 else 34)
		await shot("cords/%d" % t[0])
		say("cord %d at %.1f m %s" % [t[0] + 1, t[1], "hits" if t[2] else "falls short"], (a.health < full) == t[2], a.health - full)
		await ticks(60)
	await place(4.0, Vector3(0, 0, 6.5))
	var second := b.health
	use(1, EXACT + 1)
	await ticks(40)
	say("the cords stop at the first one", a.health < a.def.max_health() and b.health == second)
	await place(9.0)
	use(1, EXACT + 2)
	var near := INF
	var held := false
	for i in 80:
		await ticks(1)
		if i in [15, 22, 28, 33, 40, 48, 56, 66, 76]:
			await shot("catch/%d" % i, Vector3(8.5, 4.0, 2.0))
		held = held or a.state == Fighter.S.HELD
		if a.state == Fighter.S.HELD:
			near = minf(near, a.global_position.distance_to(me.global_position))
	say("the third catches", held)
	say("and brings them to her", near < 2.0, near)
	say("and blows them away", a.state == Fighter.S.LAUNCHED or a.health < a.def.max_health() - 12.0, a.health)
	await ticks(60)
	say("nobody is held afterwards", a.state != Fighter.S.HELD and me.cast == null)
	# Up a stage for every hit, down one for every miss, and from the start after the one that catches.
	await place(2.4)
	for i in 3:
		say("stage %d of 3" % (i + 1), me.def.stage(me, 1) == Vector2i(i + 1, 3), me.def.stage(me, 1))
		me._use(1)
		await ticks(16)
		if i == 0:
			await shot("marks/one", Vector3(1.6, 1.8, 1.5))
		await ticks(44)
		if i < 2:
			say("ready again soon after a hit", me.cooldowns[1] < 0.3, me.cooldowns[1])
			await shot("marks/%d" % i, Vector3(1.6, 1.8, 1.5))
			await shot("marks/%d far" % i, Vector3(5.0, 3.0, 1.6))
			a.global_position = home + way * 2.4
			a.velocity = Vector3.ZERO
			a.state = Fighter.S.FREE
			me.global_position = home
			await ticks(20)
	await ticks(60)
	say("after the catch it starts again", me.def.stage(me, 1).x == 1, me.def.stage(me, 1))
	say("and has to recharge", me.cooldowns[1] > 1.5, me.cooldowns[1])
	await place(20.0, Vector3(0, 0, 25.0))
	me.mem.cord = 2
	for want: int in [2, 1, 1]:
		me.cooldowns.fill(0.0)
		me._use(1)
		await ticks(80)
		say("a miss sets it back to stage %d" % want, me.def.stage(me, 1).x == want, me.def.stage(me, 1))
	say("and takes the whole time", me.cooldowns[1] > 2.5, me.cooldowns[1])


func _hearts() -> void:
	await place(2.6)
	var steps := []
	me.intent.held = Intent.ATTACK
	for i in 130:
		if me.cast and (steps.is_empty() or me.cast.id != steps[-1][1]):
			steps.append([me.cast.step, me.cast.id])
		if me.cast and me.cast.t > 0.2 and me.cast.t < 0.217 or me.cast and me.cast.step == 3 and me.cast.t > 0.36 and me.cast.t < 0.377:
			await shot("hearts/%d" % i, Vector3(2.6, -2.6, 1.7))
		await ticks(1)
	me.intent.held = 0
	var order := steps.map(func(s: Array) -> int: return s[0])
	say("holding the button cuts four different hearts", order.slice(0, 4) == [0, 1, 2, 3], order)
	say("no waiting between them", me.cooldowns[0] == 0.0)
	say("they hurt like anybody's", a.def.max_health() - a.health > 14.0, a.def.max_health() - a.health)
	await ticks(60)


## Round and round until somebody is there; then one hard blow and it is over.
func _string() -> void:
	await place(30.0, Vector3(0, 0, 34.0))
	use(4)
	await ticks(400)
	say("the string keeps going round", me.mem.get("string", false) and not arena.things.is_empty())
	say("and there is only one", not me.can_use(4))
	for i in 6: # All of it, down to where it fades.
		await shot("tail/%d" % i, Vector3(0.5, -7.0, 13.0))
		await ticks(22)
	a.global_position = me.global_position + way * 9.0
	var full := a.health
	var hits := 0
	for i in 160:
		var was := a.health
		await ticks(1)
		if a.health < was:
			hits += 1
			for k in 8:
				await shot("string/hit", Vector3(9, 5.0, 4.0))
				await ticks(5)
		if i in [5, 45, 75, 100] and hits == 0:
			await shot("string/round", Vector3(9, 5.0, 4.0))
		if hits == 0:
			a.velocity = Vector3.ZERO
	say("it hits once, hard", hits == 1 and full - a.health >= 20.0, [hits, full - a.health])
	say("and is over then", not me.mem.get("string", false) and arena.things.is_empty())
	say("and has to recharge", me.cooldowns[4] > 5.0, me.cooldowns[4])


func _vine() -> void:
	await place(14.0, Vector3(6.5, 0, 6.8)) # Somebody straight ahead, and somebody round the corner.
	var full := b.health
	var ahead := a.health
	var fast := 0.0
	use(5)
	for i in 130:
		if i > 10 and i < 60:
			aim(-minf((i - 10) * 0.2, 1.5))
			me.intent.pitch = -0.13 # At them, not over their heads.
		if i == 20:
			say("she knows that she steers it", me.def.steering(me) > 0.0, me.def.steering(me))
		if i > 20 and b.has_buff("thorns0") and not me.mem.has("slowed"):
			me.mem.slowed = i
		if me.mem.has("slowed") and b.has_buff("thorns0"):
			me.mem.until = i
		fast = maxf(fast, b.velocity.length())
		await ticks(1)
		if i in [16, 26, 40, 60, 76, 90]:
			await shot("vine/%d" % i, Vector3(-4.0, -5.0, 6.0))
	say("the vine goes round the corner", b.health < full, full - b.health)
	say("and not straight on", a.health == ahead)
	say("whoever it caught is slow until it has burst", me.mem.get("until", 0) - me.mem.get("slowed", 0) > 40 and not b.has_buff("thorns0"), [me.mem.get("slowed"), me.mem.get("until")])
	say("and isn't thrown about", fast < 12.0 and b.state != Fighter.S.LAUNCHED, fast)
	say("nobody steers anything any more", me.def.steering(me) < 0.0)
	await ticks(60)
	say("nothing of it is left", arena.things.is_empty())


func _room() -> void:
	await place(2.2, Vector3(0, 0, 9.0))
	me.ult = 100.0
	use(3)
	await ticks(45)
	say("caught", a.state == Fighter.S.HELD and a.shut_in() == 0, a.shut_in())
	say("the other isn't", b.shut_in() == -1)
	say("she is in there too", me.shut_in() == 0)
	say("nobody aims at them", arena.enemies(b).is_empty())
	var c := Cast.new()
	c.f = b
	c.arena = arena
	c.move = b.def.attack[0]
	var was := [a.health, me.health]
	c.hit(a, {"dmg": 20.0, "knock": 20.0})
	c.hit(me, {"dmg": 20.0, "knock": 20.0})
	arena.map_hit(a, 15.0, Vector3.UP * 12.0)
	say("nor hurts them", [a.health, me.health] == was and a.state == Fighter.S.HELD)
	say("nobody outside sees her", me.seen_by > 0 and me.seen_by & 3 == 0)
	await shot("outside/0", Vector3(7, 3.0, 2.4))
	for i in 260:
		await ticks(1)
		var t := me.cast.t if me.cast else 99.0
		for w: Array in [[1.2, "1"], [1.4, "2"], [1.95, "3"], [2.5, "4"], [3.0, "5"], [3.4, "6"], [3.9, "7"], [3.97, "8"], [4.03, "9"], [4.1, "A"], [4.2, "B"], [4.32, "C"]]:
			if t >= w[0] and t < w[0] + 0.0167:
				await shot("inside/" + w[1], Vector3(0.6, -4.8, 2.3), 1, a)
				if w[0] > 3.8:
					await shot("outside/" + w[1], Vector3(7, 3.0, 2.4))
				if w[0] in [1.4, 3.4, 4.03]:
					await shot("hers/" + w[1], Vector3(0.6, -4.8, 2.3), 0, me)
	say("the cut lands", a.health < was[0] - 30.0, was[0] - a.health)
	say("and everybody is back", a.shut_in() == -1 and me.shut_in() == -1 and a.seen_by == 0 and me.seen_by == 0)
	# Knocked out in the middle of it: nothing stays black.
	await place(2.2)
	use(3)
	await ticks(60)
	say("caught again", a.shut_in() == 0)
	arena._ko(0, 1, Vector3.UP * 5.0, "hit")
	await ticks(5)
	say("her knockout lets them go", a.shut_in() == -1 and a.seen_by == 0 and a.state != Fighter.S.HELD)
	await ticks(5)
	say("and nothing of the room is left", arena.get_children().filter(func(n: Node) -> bool: return n is BlackRoom).is_empty())
