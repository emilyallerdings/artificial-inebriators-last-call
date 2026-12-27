extends Node3D
## Climbs every ladder and vine of a map and steps on every warp plate, eight fighters at a time; what goes wrong is tried again alone.
##   godot --headless --fixed-fps 60 --path . res://tools/check/climbing.tscn -- --nosteam --on=meme_kit [--part=0 --of=4]

var arena: Arena


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": str(Game.args.get("on", "meme_kit")), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats.assign(["epic_gamer", "foxtrot", "jotaro", "miku", "tyler1", "suika", "pker", "zangief"].map(func(id: String) -> Dictionary: return Game.seat(Game.Kind.BOT, id)))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	await ticks(5)
	var of := int(Game.args.get("of", 1)) # Large maps in several runs side by side.
	var mine := []
	for i in arena.map.ladders.size():
		if i * of / arena.map.ladders.size() == int(Game.args.get("part", 0)):
			mine.append(arena.map.ladders[i])
	print("%d CLIMBS" % mine.size())
	var again := await _climb(mine, 8)
	await ticks(30)
	print("AGAIN %d, STILL NOT %d" % [again.size(), (await _climb(again, 1)).size()])
	var f := arena.fighters[0]
	var good := 0
	var plates := arena.map.find_children("*", "WarpPlate", true, false)
	for p: WarpPlate in plates:
		await ticks(90)
		f.spawn(p.global_position + Vector3.UP * 0.1, 0.0)
		await ticks(3)
		var there := f.global_position
		var right := p.to.any(func(q: Vector3) -> bool: return q.distance_to(there) < 1.0)
		await ticks(40)
		var off := f.global_position - there
		var falls := not arena.ray(there + Vector3.UP, there + Vector3.DOWN * 60.0).is_empty() and Vector2(off.x, off.z).length() < 1.5 # Dropped in from the air.
		var stands := f.alive() and (f.is_on_floor() and off.length() < 1.5 or falls)
		good += int(right and stands)
		if not (right and stands):
			print("WARP %s: arrived %s, stands %s, at %s then %s" % [p.label, right, stands, there, f.global_position])
	print("WARPS %d of %d" % [good, plates.size()])
	get_tree().quit()


## Gives back the ones that didn't work.
func _climb(all: Array, many: int) -> Array:
	var bad := []
	for first in range(0, all.size(), many):
		var best := []
		var held := []
		var longest := 0.0
		for i in mini(many, all.size() - first):
			var f := arena.fighters[i]
			var l: Dictionary = all[first + i]
			f.spawn(l.at - l.into * 0.05 + Vector3.UP * 0.05, 0.0)
			f._off_ladder = 0.0
			f.intent.move = l.into
			best.append(-999.0)
			held.append(false)
			longest = maxf(longest, l.top - l.at.y)
		for t in int(60 + longest * 12):
			await ticks(1)
			for i in best.size():
				var f := arena.fighters[i]
				held[i] = held[i] or f.climbing
				best[i] = maxf(best[i], f.global_position.y)
				if held[i] and not f.climbing: # Off at the top: stand there.
					f.intent.move = Vector3.ZERO
		for i in best.size():
			var l: Dictionary = all[first + i]
			var f := arena.fighters[i]
			if not held[i] or best[i] < l.top - 0.15 or (f.climbing and not l.hang):
				bad.append(l)
				if many == 1:
					print("BAD %s %s vine %s hang %s, held %s, got to %.2f of %.2f" % [l.at, l.into, l.vine, l.hang, held[i], best[i], l.top])
			f.intent.move = Vector3.ZERO
			f.leave_ladder()
	return bad
