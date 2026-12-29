extends Node
## What the computer's noscoper does with his kit: how many rifle shots and tomahawks come out of a full turn, how many of the rifle's come after a
## drink, and what they hit.  --headless --fixed-fps 60 res://tools/check/noscoper_bot.tscn -- --nosteam --level=4 --map=last_call --seed=1 --time=90

var arena: Arena
var n := {}
var seen := {}


func _ready() -> void:
	var a: Dictionary = Game.args
	seed(int(a.get("seed", "1")))
	Game.rules.map = a.get("map", "last_call")
	Game.rules.minutes = 9.0
	Game.seats.clear()
	for id: String in ["trickshot", "jotaro", "trickshot", "flandre"]:
		Game.seats.append(Game.seat(Game.Kind.BOT, id, {"level": int(a.get("level", "4")), "kit": 0}))
	Engine.max_physics_steps_per_frame = 32
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.views.append(self)
	await get_tree().create_timer(0.3).timeout
	arena.begin.rpc()
	var t := 0.0
	var was := {}
	while t < float(a.get("time", "90")):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		for f in arena.fighters:
			if f.def.id == "trickshot":
				var on: bool = f.bot.memo.has("turn")
				if on and not was.get(f.seat, false):
					_add("turns begun")
				was[f.seat] = on
			if f.def.id != "trickshot" or f.cast == null or not is_instance_valid(f.cast) or seen.get(f.seat, -1) == f.cast.id:
				continue
			var c := f.cast
			if c.slot == 1 and c.data.has("shot") or c.slot == 2 and c.t > 0.16 or c.slot == 5 and c.t > 1.0:
				seen[f.seat] = c.id
				var what: String = {1: "rifle", 2: "tomahawk", 5: "tube"}[c.slot]
				_add(what)
				if f.mem.get("spun", false):
					_add(what + " 360" + (" with Dew" if f.has_buff("Dew and Doritos") else ""))
				if f.has_buff("Dew and Doritos"):
					_add(what + " with Dew")
	var keys := n.keys()
	keys.sort()
	print("LEVEL %s: %s" % [a.get("level", "4"), ", ".join(keys.map(func(k: String) -> String: return "%s %d" % [k, n[k]]))])
	print("DONE")
	get_tree().quit()


func _add(what: String) -> void:
	n[what] = n.get(what, 0) + 1


func shake_at(_at: Vector3, _much: float) -> void:
	pass


func on_hit(h: Dictionary) -> void:
	var tag := str(h.get("t", ""))
	if tag.begins_with("snipe") or tag.begins_with("toma"):
		_add("HIT " + tag)
	elif arena.fighters[h.a].def.id == "trickshot" and str(h.get("w", h.get("word", ""))) == "TUBED":
		_add("HIT tube")
