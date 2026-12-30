extends Node
## Plays a list of matches between bots, one after the other in one process, and writes down for each of them who won, what every move did to
## whom, and every knockout. Changes nothing about the game: it only listens.
##   --headless --fixed-fps 60 res://tools/check/tourney.tscn -- --nosteam --jobs=<file> --out=<file>
## jobs: one JSON a line, {"id": 1, "map": "last_call", "seats": ["jotaro", "miku"], "seed": 1, "secs": 120, "level": 3}. out: one JSON a line.
## "levels": [3, 4] gives every seat its own; "brains": [{"eye": 2.0, "wary": null}, {}] changes what a seat's level can do (see Bot.BRAINS; null: not at all).

var arena: Counted
var jobs: Array = []
var out: FileAccess


## The arena, with somebody taking notes. Everything is decided by the real one.
class Counted extends Arena:
	var dmg := {} ## "attacker,victim,move" -> [damage, hits]
	var kos: Array = [] ## [seconds, by, victim, move, how]
	var name_of := {} ## seat * 10 + slot -> what the move is called that this button did last
	var _held := {} ## victim -> "attacker,move" -> damage that waits for time to go on
	var _last := {} ## victim -> [attacker, move]
	var _now := ""
	var counted: Array[float] = [] ## Health lost that is accounted for, since the last look.

	func label(h: Dictionary) -> String:
		if h.get("t", "") == "parried":
			return "2|(sent back)"
		if h.get("how", "") == "map":
			return "-|(the map)"
		var n: int = h.get("n", -1)
		if n >= 0:
			return "%d|%s" % [n, name_of.get(int(h.a) * 10 + n, "?")]
		return "x|" + str(h.get("t", h.get("w", h.get("snd", "")))) + ("|quiet" if h.get("q", false) else "")

	func note(a: int, v: int, what: String, much: float, hits := 1) -> void:
		var e: Array = dmg.get_or_add("%d,%d,%s" % [a, v, what], [0.0, 0])
		e[0] += much
		e[1] += hits

	func _keep(h: Dictionary) -> void:
		var all: Dictionary = _held.get_or_add(h.v, {})
		var key := "%d,%s" % [h.a, label(h)]
		all[key] = float(all.get(key, 0.0)) + float(h.d)
		super(h)

	func _judge(h: Dictionary) -> void:
		var v := by_seat(h.v)
		if v == null or h.a < 0:
			super(h)
			return
		var was: float = dealt[h.a]
		var hp := v.health
		var before := _now
		_now = label(h)
		var parts: Dictionary = _held.get(h.v, {}) if h.get("kept", false) else {}
		if not parts.is_empty():
			var most := 0.0
			for key: String in parts:
				if parts[key] > most:
					most = parts[key]
					_now = key.get_slice(",", 1)
		var said := _now
		super(h)
		_now = before
		var d := minf(dealt[h.a] - was, hp)
		if d <= 0.0:
			return
		counted[h.v] += d
		_last[h.v] = [h.a, said]
		if parts.is_empty():
			note(h.a, h.v, said, d)
			return
		var sum := 0.0
		for key: String in parts:
			sum += parts[key]
		for key: String in parts:
			note(int(key.get_slice(",", 0)), h.v, key.get_slice(",", 1), d * float(parts[key]) / maxf(sum, 0.01))
		_held.erase(h.v)

	func _ko(seat: int, by: int, vel: Vector3, how: String) -> void:
		var what := _now
		if how != "hit" and _last.has(seat) and _last[seat][0] == by:
			what = _last[seat][1]
		kos.append([snappedf(clock, 0.1), by, seat, what if by >= 0 else "", how])
		_held.erase(seat)
		super(seat, by, vel, how)


func _ready() -> void:
	jobs = Array(FileAccess.get_file_as_string(Game.args.jobs).split("\n", false)).map(func(l: String) -> Dictionary: return JSON.parse_string(l))
	out = FileAccess.open(Game.args.out, FileAccess.WRITE)
	Engine.max_physics_steps_per_frame = 32
	for job: Dictionary in jobs:
		await _play(job)
	out.close()
	get_tree().quit()


var _casts: Array = [] ## [seat, slot, name, the cast]
var _seen := {}
var _hp: Array = []
var _down: Array = []
var _gap: Array = []
var _up: Array = []


func _play(job: Dictionary) -> void:
	var from := Time.get_ticks_msec()
	seed(int(job.seed))
	Game.rules.mode = Game.Mode.BRAWL
	Game.rules.map = job.map
	Game.rules.minutes = float(job.secs) / 60.0
	Game.seats.clear()
	for i in job.seats.size():
		Game.seats.append(Game.seat(Game.Kind.BOT, job.seats[i], {"level": int(job.levels[i] if job.has("levels") else job.level), "kit": 0}))
	_casts = []
	_seen = {}
	_hp = []
	_down = []
	_gap = []
	_up = []
	var a := Counted.new()
	add_child(a)
	a.setup()
	for f in a.fighters:
		if job.has("brains"):
			f.bot.brain = f.bot.brain.duplicate()
			for what: String in job.brains[f.seat]:
				if job.brains[f.seat][what] == null:
					f.bot.brain.erase(what)
				else:
					f.bot.brain[what] = job.brains[f.seat][what]
		a.counted.append(0.0)
		_hp.append(f.health)
		_down.append(0)
		_gap.append(0.0)
		_up.append(0)
	await get_tree().create_timer(0.3).timeout
	arena = a
	a.begin.rpc()
	var built := Time.get_ticks_msec() - from
	var r: Array = await a.finished
	arena = null
	var moves := {} # "seat,slot,name" -> [how often, how often it hit somebody]
	for c: Array in _casts:
		var m: Array = moves.get_or_add("%d,%d|%s" % [c[0], c[1], c[2]], [0, 0])
		m[0] += 1
		m[1] += int(c[3].landed > 0)
	for key: String in a.dmg:
		a.dmg[key][0] = snappedf(a.dmg[key][0], 0.1)
	var line := {"id": job.id, "map": job.map, "seats": job.seats, "secs": job.secs, "seed": job.seed, "level": job.get("level", 0), "levels": job.get("levels", []), "brains": job.get("brains", []), "moves": moves, "dmg": a.dmg, "kos": a.kos,
		"score": a.scores, "falls": a.falls, "dealt": a.dealt.map(func(x: float) -> float: return snappedf(x, 0.1)), "order": r.map(func(x: Dictionary) -> int: return x.seat),
		"gap": range(_gap.size()).map(func(i: int) -> float: return snappedf(_gap[i] / maxf(_up[i], 1), 0.01)), "up": _up.map(func(n: int) -> float: return snappedf(n / 60.0, 0.1)),
		"built": built, "ms": Time.get_ticks_msec() - from}
	out.store_line(JSON.stringify(line))
	out.flush()
	_casts = []
	_seen = {}
	a.queue_free()
	for i in 3:
		await get_tree().process_frame


func _physics_process(_dt: float) -> void: # Before the arena and the fighters: what the last tick left behind.
	if arena == null or not arena.running():
		return
	for f in arena.fighters:
		var i := f.seat
		if f.cast and _seen.get(i) != f.cast:
			_seen[i] = f.cast
			_casts.append([i, f.cast.slot, f.cast.move.name, f.cast])
			arena.name_of[i * 10 + f.cast.slot] = f.cast.move.name
		if arena.falls[i] != _down[i] or not f.alive():
			_down[i] = arena.falls[i]
			_hp[i] = f.health if f.alive() else f.def.max_health()
			arena.counted[i] = 0.0
			continue
		var lost: float = _hp[i] - f.health - arena.counted[i]
		if lost > 0.5 and arena.clock - f.last_hit_time < 6.0 and f.last_hit_by >= 0: # Nobody's hit: thrown into a wall.
			arena.note(f.last_hit_by, i, "-|(into a wall)", lost)
		_hp[i] = f.health
		arena.counted[i] = 0.0
		var near := 99.0
		for v in arena.fighters:
			if v != f and v.alive():
				near = minf(near, v.global_position.distance_to(f.global_position))
		if near < 90.0:
			_gap[i] += near
			_up[i] += 1
