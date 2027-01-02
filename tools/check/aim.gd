extends Node
## How often do computer players hit what they shoot at? Only the basic attack, from at least 4 m away, and the noscoper's rifle with and without a turn.
##   --headless --fixed-fps 60 res://tools/check/aim.tscn -- --nosteam --level=3 --time=60 --map=last_call --seed=1 [--seats=a,b,...] [--old] [--instant]
## They play as a team against four Tipsy fighters who mostly run, so that levels can be compared. --old: with the aim they had before.

const SCANS := ["lowtiergod", "spy"] ## Theirs hit at once: one cast, one shot.

var arena: Arena
var shots := {} ## fighter -> how many
var hits := {}
var _far := {} ## cast id -> whether it counts
var _seen := {}
var why := {} ## Misses: what was going on with their goal when the shot left.


func _ready() -> void:
	var a: Dictionary = Game.args
	seed(int(a.get("seed", "1")))
	Game.rules.map = a.get("map", "last_call")
	Game.rules.minutes = 99.0
	Game.rules.mode = Game.Mode.TEAMS
	Game.seats.clear()
	for id: String in str(a.get("seats", "master_chief,foxtrot,trickshot,lowtiergod")).split(","):
		Game.seats.append(Game.seat(Game.Kind.BOT, id, {"level": int(a.get("level", "3")), "kit": 0}))
	for id: String in ["jotaro", "miku", "zangief", "suika"]:
		Game.seats.append(Game.seat(Game.Kind.BOT, id, {"level": 3, "team": 1}))
	Engine.max_physics_steps_per_frame = 32
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.views.append(self)
	if a.has("old"):
		for f in arena.fighters:
			f.bot._old = true
	if a.has("instant"): # As if they noticed everything at once.
		for f in arena.fighters:
			f.bot.brain = f.bot.brain.duplicate()
			f.bot.brain.react = [0.0, 0.0]
			f.bot._new_lag()
	await get_tree().create_timer(0.3).timeout
	arena.begin.rpc()
	var t := 0.0
	while t < float(a.get("time", "60")):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		for f in arena.fighters:
			var c := f.cast
			if c == null or f.bot == null or not is_instance_valid(f.bot.goal):
				continue
			if not _far.has(c.id):
				_far[c.id] = f.global_position.distance_to(f.bot.goal.global_position) > 4.0
				if c.slot == 0 and _far[c.id] and f.def.id in SCANS:
					_add(shots, f.def.id)
			if f.def.id == "trickshot" and c.slot == 1 and c.data.has("shot") and not _seen.has(c.id):
				_seen[c.id] = true
				_add(shots, "rifle after a turn" if f.mem.get("spun", false) else "rifle")
		for k: String in arena.shots:
			var s: Shot = arena.shots[k]
			if not _seen.has(k) and is_instance_valid(s):
				_seen[k] = true
				if s.cast.slot == 0 and _far.get(s.cast.id, false):
					_add(shots, s.owner_f.def.id)
					var v: Fighter = s.owner_f.bot.goal if s.owner_f.bot else null
					if is_instance_valid(v):
						var there := v.center() + v.velocity * v.center().distance_to(s.global_position) / s.velocity.length()
						var by := Geometry3D.get_closest_point_to_segment(there, s.global_position, s.global_position + s.velocity).distance_to(there)
						_add(why, "%s %s%s%s" % [s.owner_f.def.id, "untouchable" if v.untouchable() else ["free", "launched", "dead"][clampi(v.state, 0, 2)], " wall" if arena.wall_between(s.global_position, v.center()) else "", " %s" % ("on them" if by < 0.6 else "beside" if by < 1.5 else "far off")])
	var line := "LEVEL %s:" % a.get("level", "3")
	for k: String in shots:
		line += "  %s %d%% of %d" % [k, 100.0 * float(hits.get(k, 0)) / float(shots[k]), shots[k]]
	print(line)
	if a.has("why"):
		print("WHY: ", why)
	get_tree().quit()


func _add(to: Dictionary, what: String) -> void:
	to[what] = to.get(what, 0) + 1


func shake_at(_at: Vector3, _much: float) -> void:
	pass


func on_hit(h: Dictionary) -> void:
	var f := arena.by_seat(h.a) if h.a >= 0 else null
	if f == null:
		return
	var tag := str(h.get("t", ""))
	if tag.begins_with("snipe"):
		_add(hits, "rifle after a turn" if tag.ends_with("360") else "rifle")
	elif h.get("n", -1) == 0 and _far.get(h.get("c", 0), false):
		_add(hits, f.def.id)
