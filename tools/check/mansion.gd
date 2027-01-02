extends Node
## Scarlet Devil Mansion: whom the chandelier hits and how often, and where the jump pads put people down.
##   godot --headless --path . --fixed-fps 60 res://tools/check/mansion.tscn -- --nosteam

var arena: Arena
var bad := 0


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "scarlet_mansion", "minutes": 9999, "drinks": false, "hazards": true}, true)
	Game.seats.assign(range(8).map(func(_i: int) -> Dictionary: return Game.seat(Game.Kind.BOT, "tyler1")))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	var m: ArenaMap = arena.map
	await _wait(10)
	# Who stands where when it falls, and whether they should be hit.
	var places := [[Vector3(0, 0.1, 2), true], [Vector3(2.4, 0.1, 2), true], [Vector3(-1.5, 0.1, 4), true], [Vector3(4.2, 0.1, 2), false], [Vector3(-8.5, 5.6, 2), false], [Vector3(0, 5.6, 6.6), false], [Vector3(0, 11.1, 2), false], [Vector3(-5, 0.1, 2), false]]
	for i in 8:
		arena.fighters[i].spawn(places[i][0], 0.0)
	await _wait(150) # Whoever comes back can't be hurt at first.
	for i in 8:
		arena.fighters[i].buffs.clear()
		arena.fighters[i].health = arena.fighters[i].def.max_health()
	arena.clock = m.FALL - 0.5
	m.time = m.FALL - 0.5
	await _wait(90)
	for i in 8:
		var f := arena.fighters[i]
		var lost := f.def.max_health() - f.health
		var fine: bool = (lost > 25.0 and lost < 45.0) if places[i][1] else lost < 1.0
		bad += int(not fine)
		print("%s  at %s lost %.0f" % ["ok  " if fine else "BAD ", places[i][0], lost])
	# The pads.
	var n := 0
	for p: JumpPad in m.find_children("*", "JumpPad", true, false):
		var f := arena.fighters[n]
		n += 1
		f.spawn(p.global_position + Vector3.UP * 0.4, 0.0)
		await _wait(20)
		for t in 400:
			await get_tree().physics_frame
			if f.is_on_floor() and t > 60:
				break
		var off := ((f.global_position - p.to) * Vector3(1, 0, 1)).length()
		var fine := off < 3.0 and absf(f.global_position.y - p.to.y) < 0.4
		bad += int(not fine)
		print("%s  pad %s to %s lands at %s" % ["ok  " if fine else "BAD ", p.position, p.to, f.global_position.snapped(Vector3.ONE * 0.1)])
	print("MANSION %d wrong" % bad)
	get_tree().quit(mini(bad, 1))


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
