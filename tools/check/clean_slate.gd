extends Node3D
## Dodging protects from nothing, and nothing goes on past a knockout: every move of every fighter is cut off by one, at two moments.
## Prints BAD for each thing that is wrong, and a line of totals.
##   godot --headless --path . --fixed-fps 60 res://tools/check/clean_slate.tscn -- --nosteam [--only=koishi,frank] [--kit=1 with their old set of moves]

var arena: Arena
var a: Fighter
var v: Fighter
var bad := 0
var good := 0


func say(what: String, ok: bool, more: Variant = "") -> void:
	good += int(ok)
	bad += int(not ok)
	if not ok:
		print("BAD  %s  %s" % [what, more])


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	var ids: Array = Game.all_fighters() if not Game.args.has("only") else Array(str(Game.args.only).split(","))
	for id: String in ids:
		await _one(id)
	print("clean slate: %d right, %d wrong, %d fighters" % [good, bad, ids.size()])
	get_tree().quit(int(bad > 0))


func _place() -> void:
	for f: Fighter in [a, v]:
		f.stop_cast()
		f.state = Fighter.S.FREE
		f.velocity = Vector3.ZERO
		f.stun = 0.0
		f.safe = 0.0
		f.health = f.def.max_health()
		f.intent.move = Vector3.ZERO
		f.intent.set_buttons(0)
		f.cooldowns.fill(0.0)
	a.global_position = Vector3(0, 0.1, 6)
	v.global_position = Vector3(0, 0.1, 3.8)
	a.intent.yaw = 0.0
	a.facing = 0.0
	a.intent.pitch = 0.0
	v.intent.yaw = PI
	a.target = v


func _one(id: String) -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, id, {"kit": int(Game.args.get("kit", 0))}), Game.seat(Game.Kind.BOT, "zangief")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.phase = Arena.Phase.FIGHT
	a = arena.fighters[0]
	v = arena.fighters[1]
	for f in arena.fighters:
		f.bot = null
	await ticks(20)
	# A blow lands on somebody who dodges.
	_place()
	arena.show_dodge.rpc(1, Vector3.FORWARD)
	await ticks(2)
	arena.report_hit(a, v, {"dmg": 5.0, "knock": 2.0}, Vector3.FORWARD, 0)
	say("%s: a hit counts during a dodge" % id, v.health < v.def.max_health() and not v.untouchable(), v.health)
	for slot in 6:
		var m := a.def.pick(a, slot, 0)
		if m == null or m.passive:
			continue
		for late: float in [0.35, 1.05]: # In the middle of it, and just after it.
			_place()
			a.buff("test", 30.0, {"size": 1.3, "speed": 0.5})
			a.intent.set_buttons(Intent.SLOTS[slot])
			arena.cast_move.rpc(0, slot, 0, a.global_position, 0.0, 0.0, 1, 5)
			var long := minf(m.duration, 6.0)
			await ticks(int(long * late * 60.0) + 2)
			if not a.alive(): # Some moves cost their own life.
				_back()
				continue
			a._buffer[Intent.SPECIAL] = 0.16
			a._buffer[Intent.ATTACK] = 0.16
			arena.lives[0] = 99
			arena._ko(0, 1, Vector3.UP * 5.0, "hit")
			var what := "%s, slot %d (%s) at %.0f %%" % [id, slot, m.name, late * 100.0]
			say(what + ": left behind", arena.things.values().all(func(t: Thing) -> bool: return t.cast.f != a or t.o.get("stays", false)) and arena.shots.values().all(func(s: Shot) -> bool: return s.owner_f != a), [arena.things.size(), arena.shots.size()])
			say(what + ": effects", a.buffs.is_empty(), a.buffs.keys())
			v.health = v.def.max_health()
			await ticks(40)
			var stays := arena.things.values().any(func(t: Thing) -> bool: return t.cast.f == a and t.o.get("stays", false)) # Made to go on without them.
			say(what + ": hurts from beyond", stays or v.health >= v.def.max_health() - 0.01 or v.state == Fighter.S.LAUNCHED, v.health)
			_back()
			a.intent.set_buttons(0)
			a.intent.set_buttons(Intent.SLOTS[slot]) # Pressed while they were gone.
			if slot == 0:
				a.intent.held = 0
			await ticks(3)
			say(what + ": goes on in the next life", a.cast == null and a.buffs.is_empty() and a._dash_left <= 0.0 and a.cooldowns.max() == 0.0 and arena.things.values().all(func(t: Thing) -> bool: return t.cast.f != a or t.o.get("stays", false)) and arena.shots.is_empty(), [a.cast, a.buffs.keys(), a.cooldowns])
			await ticks(12)
			say(what + ": size", a.body.scale.is_equal_approx(Vector3.ONE) and a._shape.scale.is_equal_approx(Vector3.ONE), a.body.scale)
	arena.queue_free()
	await ticks(2)


func _back() -> void:
	arena._back.clear()
	arena.respawn.rpc(0, Vector3(0, 0, 6), 0.0)
	if not v.alive():
		arena.respawn.rpc(1, Vector3(0, 0, 3.8), PI)
