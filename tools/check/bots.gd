extends Node
## Lets bots play and writes down how each of them does it: which buttons, from how far, how often they fall off by themselves, and for
## some of them whether they keep to what they are good at.
##   --headless --fixed-fps 60 res://tools/check/bots.tscn -- --nosteam --seats=a,b,c,d --map=last_call --time=120 --level=4 --seed=1
##   --still=0 (these seats don't keep off whoever has to get close, to see what that is good for)
##   --plain=1,3 (these seats play without their habits, to see whether habits are any good)   --king
## A line reads "button:how often@metres from the nearest enemy=damage while that move was going on"; a blow that lands later counts for the
## next move. "STOP": what waits for whom when Jotaro's time goes on.


var arena: Arena
var notes := {} ## seat -> name -> [how often, sum]
var last := {} ## seat -> the cast counted last
var ups := {} ## seat -> damage counted so far


## Asks for nothing.
class Plain extends Bot:
	func _consider() -> void:
		super()
		keep = Vector2.ZERO
		want = {}
		from = {}
		anywhere = []
		go = Vector3.ZERO
		look = Vector3.INF
		hold = 0
		tilt = 0.55
		guard = false


func _ready() -> void:
	var a: Dictionary = Game.args
	seed(int(a.get("seed", "1")))
	Game.rules.map = a.get("map", "last_call")
	Game.rules.minutes = float(a.get("time", "120")) / 60.0
	if a.has("king"):
		Game.rules.mode = Game.Mode.KING
	Game.seats.clear()
	for id: String in str(a.get("seats", "jotaro,trickshot,frank,dedede")).split(","):
		Game.seats.append(Game.seat(Game.Kind.BOT, id, {"level": int(a.get("level", Game.USUAL_LEVEL)), "kit": 0}))
	Engine.max_physics_steps_per_frame = 32
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for i in str(a.get("plain", "")).split(",", false):
		arena.fighters[int(i)].bot = Plain.new(arena.fighters[int(i)], int(a.get("level", Game.USUAL_LEVEL)))
	for i in str(a.get("still", "")).split(",", false):
		arena.fighters[int(i)].bot.kites = false
	arena.knocked_out.connect(func(v: Fighter, by: Fighter, _how: String) -> void:
		_note(v, "out")
		if by == null or by == v:
			_note(v, "out by himself")
		else:
			_note(by, "ko"))
	arena.finished.connect(func(r: Array) -> void: _tell(r))
	await get_tree().create_timer(0.3).timeout
	arena.begin.rpc()


func _note(f: Fighter, what: String, much := 1.0) -> void:
	var n: Array = notes.get_or_add(f.seat, {}).get_or_add(what, [0, 0.0])
	n[0] += 1
	n[1] += much


func _near(f: Fighter) -> float:
	var best := 99.0
	for v in arena.enemies(f):
		best = minf(best, v.global_position.distance_to(f.global_position))
	return best


func _physics_process(_dt: float) -> void:
	if arena == null or not arena.running():
		return
	for f in arena.fighters:
		if not f.alive():
			continue
		var near := _near(f)
		if near < 90.0:
			_note(f, "~near", near)
			_note(f, "~close", float(near < 5.0))
			_note(f, "~kiting", float(f.bot != null and f.bot.kiting))
		if f.def.id == "frank":
			_note(f, "~pink", float(int(f.mem.get("who", 0)) == 1))
			_note(f, "~frank", float(int(f.mem.get("who", 0)) == 0))
			_note(f, "~salamander", float(int(f.mem.get("who", 0)) == 2))
		if f.def.id == "epic_gamer" and f.mem.has("heart"):
			_note(f, "~heart near", near)
		if f.def.id == "flowery":
			_note(f, "~near powered" if f.has_buff("flower_power") else "~near usual", near)
		if f.def.id == "yandere_dev":
			_note(f, "~near milk" if f.has_buff("milk") or f.has_buff("free") else "~near dry", near)
			if f.has_buff("milk"):
				_note(f, "~stacks", float(f.mem.get("stacks", 0)))
		if f.def.id == "jotaro" and f.mem.has("stop") and f.mem.stop - arena.clock < 0.05 and not f.has_meta("told"):
			f.set_meta("told", true)
			for v in arena.enemies(f):
				if arena._kept.has(v.seat):
					var got: float = arena._kept[v.seat].d * v.stat("taken")
					print("  STOP %s waits for %d of %d on %s" % [arena.clock, got, v.health, v.def.id])
		elif not f.mem.has("stop"):
			f.remove_meta("told")
		var more: float = arena.dealt[f.seat] - float(ups.get(f.seat, 0.0))
		ups[f.seat] = arena.dealt[f.seat]
		if more > 0.0:
			_note(f, "dmg%d" % (f.cast.slot if f.cast else 6), more)
			if f.def.id == "frank":
				_note(f, "+as " + ["frank", "pink", "salamander"][int(f.mem.get("who", 0))], more)
		if f.cast == null or last.get(f.seat) == f.cast:
			continue
		last[f.seat] = f.cast
		var slot := f.cast.slot
		_note(f, str(slot), near)
		var g: Fighter = f.bot.goal if f.bot else null
		if g == null or not is_instance_valid(g):
			continue
		match f.def.id:
			"jotaro":
				if slot == 2:
					_note(f, "~finger is a skip", float(f.cast.move.name == "Time Skip"))
				if f.mem.has("stop") and slot != 3:
					_note(f, "~stop only 0/1", float(slot < 2))
			"cyborg":
				if slot == 5 or slot == 3:
					_note(f, "~above at %d" % slot, f.global_position.y - g.global_position.y)
			"epic_gamer":
				if slot == 1:
					_note(f, "~fed far", f.global_position.distance_to(g.global_position))
					_note(f, "~fed health", g.health / g.def.max_health())


func _tell(r: Array) -> void:
	for x: Dictionary in r:
		var f := arena.fighters[x.seat]
		var n: Dictionary = notes.get(f.seat, {})
		var line := "%s%s: %d ko %d out (%d by itself) dmg %d |" % [f.def.id, " (plain)" if f.bot is Plain else "", n.get("ko", [0])[0], n.get("out", [0])[0], n.get("out by himself", [0])[0], x.damage]
		for slot in 6:
			var s: Array = n.get(str(slot), [0, 0.0])
			line += " %d:%d@%.0f=%d" % [slot, s[0], s[1] / maxf(s[0], 1), n.get("dmg%d" % slot, [0, 0.0])[1]]
		line += " later=%d" % n.get("dmg6", [0, 0.0])[1]
		line += " |"
		for k: String in n:
			if k[0] == "+":
				line += " %s %d" % [k.substr(1), n[k][1]]
			if k[0] == "~":
				line += " %s %.2f" % [k.substr(1), n[k][1] / n[k][0]]
		print("BOT ", line)
	get_tree().quit()
