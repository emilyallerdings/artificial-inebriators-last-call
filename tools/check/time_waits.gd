extends "res://tools/check/flow.gd"
## Time stops in the middle of every move of everybody: it has to wait where it is and go on from there. Prints BAD for each that doesn't.
##   godot --headless --path . --fixed-fps 60 res://tools/check/time_waits.tscn -- --nosteam --part=0      parts 0 to 4: seven fighters each

const EACH := 7


func _ready() -> void:
	var all := Game.all_fighters()
	var part := int(Game.args.get("part", "0"))
	var who := all.slice(part * EACH, part * EACH + EACH)
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "jotaro")]
	for id: String in who:
		Game.seats.append(Game.seat(Game.Kind.BOT, id))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	await ticks(30)
	var tried := 0
	for slot in 6:
		for early: int in [3, 14]:
			var ids := {}
			for i in range(1, arena.fighters.size()):
				var f := arena.fighters[i]
				arena._back.clear()
				arena.respawn(i, Vector3(-21 + 6 * i, 0.1, 6 * (i % 2)), 0.0)
			await ticks(12)
			for i in range(1, arena.fighters.size()):
				var f := arena.fighters[i]
				f.safe = 0.0
				f.ult = 100.0
				f.cooldowns.fill(0.0)
				if f.can_use(slot) and not (slot == 3 and f.def.id == "jotaro"): # He would stop all the others himself.
					arena.cast_move.rpc(i, slot, f.def.version(f, slot, 0), f.global_position, 0.0, 0.0, 0, randi())
					ids[i] = f.cast.id if f.cast else 0
			await ticks(early)
			var at := {}
			for i: int in ids:
				var f := arena.fighters[i]
				if f.cast and f.cast.id == ids[i] and f.state == Fighter.S.FREE:
					at[i] = [f.cast.t, f.global_position]
				f.buff("time", 0.7, {"stopped": true, "frozen": true})
			await ticks(36)
			for i: int in at:
				var f := arena.fighters[i]
				tried += 1
				if f.cast == null or f.cast.id != ids[i] or absf(f.cast.t - at[i][0]) > 0.02 or f.global_position.distance_to(at[i][1]) > 0.05:
					say("%s, move %d, after %d ticks: doesn't wait" % [f.def.id, slot, early], false, [f.cast.t if f.cast else -1.0, at[i][0]])
			await ticks(9)
			for i: int in at:
				var f := arena.fighters[i]
				if f.flag("stopped") or (f.cast and f.cast.id == ids[i] and f.cast.t <= at[i][0]) or (f.cast == null and at[i][0] < f.def.pick(f, slot, 0).duration - 0.25):
					say("%s, move %d, after %d ticks: doesn't go on" % [f.def.id, slot, early], false, [f.cast.t if f.cast else -1.0, at[i][0], f.def.pick(f, slot, 0).duration])
			await ticks(70)
	print("DONE %s: %d moves stopped" % [", ".join(who), tried])
	get_tree().quit()
