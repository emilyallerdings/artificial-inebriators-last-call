extends Node3D
## Pharmacokinetics: can every room be walked to, and does anybody get out when they are thrown about?
##   godot --headless --fixed-fps 60 --path . res://tools/check/enclosed.tscn -- --nosteam [--walk | --throw=1]

const ROOMS := {
	"street": Vector3(-26, 0, -6), "alley": Vector3(14, 0, 37), "end of alley": Vector3(48, 0, 34.5), "hall upstairs": Vector3(-9, 12, 9), "hall north": Vector3(0, 12, -23),
	"bedroom west": Vector3(-7, 12, -31), "bedroom east": Vector3(8, 12, -31), "divine door": Vector3(20, 12, -23), "courtyard": Vector3(33, 4, -14),
	"meeting room": Vector3(28, 3, 4), "kitchen": Vector3(47.5, 3, -5), "lab": Vector3(18, 0, 25), "lab upstairs": Vector3(44, 13, 15),
	"behind the terror door": Vector3(-66, 0, -1.5), "little house": Vector3(-36, 0, 35), "corner house": Vector3(-44, 0, 4), "roof": Vector3(-53, 16, -10.5),
}
## The box round everything the flood in fit_pharmacokinetics.py reached, and a little more.
const BOX := AABB(Vector3(-85, -6, -43), Vector3(158, 41, 91))

var arena: Arena


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "pharmacokinetics", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats.assign(["epic_gamer", "foxtrot", "jotaro", "miku", "tyler1", "suika", "dedede", "zangief"].map(func(id: String) -> Dictionary: return Game.seat(Game.Kind.BOT, id)))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	await ticks(30)
	for list: Array in [arena.map.spawns, arena.map.drink_spots, arena.map.king_spots]:
		for p: Vector3 in list:
			var h := arena.ray(p + Vector3.UP * 1.5, p + Vector3.DOWN * 3.0)
			if h.is_empty() or absf(h.position.y - p.y) > 0.3:
				print("BAD SPOT %s: floor at %s" % [p, h.get("position")])
	if not Game.args.has("throw"):
		await _walk()
	if not Game.args.has("walk"):
		await _throw(int(Game.args.get("throw", "1")))
	get_tree().quit()


func _walk() -> void:
	var names := ROOMS.keys()
	for first in range(0, names.size(), 8):
		var paths := []
		var at := []
		var still := []
		var hops := []
		var aside := []
		for i in mini(8, names.size() - first):
			var f := arena.fighters[i]
			f.spawn(arena.map.spawns[0], 0.0)
			paths.append(arena.path(f.global_position, ROOMS[names[first + i]]))
			at.append(1)
			still.append([Vector3.INF, 0])
			hops.append(0)
			aside.append(0)
		for t in 60 * 45:
			await ticks(1)
			for i in paths.size():
				var f := arena.fighters[i]
				while at[i] < paths[i].size() and ((paths[i][at[i]] - f.global_position) * Vector3(1, 0, 1)).length() < 0.5:
					at[i] += 1
				f.intent.move = ((paths[i][at[i]] - f.global_position) * Vector3(1, 0, 1)).normalized() if at[i] < paths[i].size() else Vector3.ZERO
				f.health = f.def.max_health()
				still[i][1] = still[i][1] + 1 if f.global_position.distance_to(still[i][0]) < 0.02 and f.intent.move != Vector3.ZERO else 0
				still[i][0] = f.global_position
				if still[i][1] > 15 and f.is_on_floor(): # What a bot does too: hop, and to one side, then the other.
					still[i][1] = 0
					hops[i] += 1
					aside[i] = 20
					f._buffer[Intent.JUMP] = 0.1
				aside[i] -= 1
				if aside[i] > 0:
					f.intent.move = f.intent.move.rotated(Vector3.UP, 0.9 if hops[i] % 2 else -0.9)
		for i in paths.size():
			var f := arena.fighters[i]
			var goal: Vector3 = ROOMS[names[first + i]]
			print("WALK %-24s %s  stands %.1f m from it at %s, %d hops%s" % [names[first + i], "ok" if f.global_position.distance_to(goal) < 2.5 else "BAD", f.global_position.distance_to(goal), f.global_position.snapped(Vector3.ONE * 0.1), hops[i], "" if at[i] >= paths[i].size() else ", stuck on the way to %s" % paths[i][at[i]]])
			f.intent.move = Vector3.ZERO


func _throw(number: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = number
	var from: Array = ROOMS.values() + arena.map.spawns
	var out := 0
	var top := -INF
	for round_ in 40:
		for f in arena.fighters:
			f.spawn(from[r.randi() % from.size()] + Vector3.UP * 0.3, 0.0)
			f.health = f.def.max_health()
		await ticks(2)
		var began := arena.fighters.map(func(f: Fighter) -> Vector3: return f.global_position)
		for kick in 3:
			for f in arena.fighters:
				f.velocity = Vector3(r.randf_range(-1, 1), r.randf_range(0.1, 1.2), r.randf_range(-1, 1)).normalized() * r.randf_range(35, 80)
				f.state = Fighter.S.LAUNCHED if "LAUNCHED" in Fighter.S else f.state
			for t in 45:
				await ticks(1)
				for i in arena.fighters.size():
					var p := arena.fighters[i].global_position
					top = maxf(top, p.y)
					if not BOX.has_point(p):
						out += 1
						print("OUT: %s from %s at %s" % [arena.fighters[i].def.name, began[i], p])
						arena.fighters[i].spawn(from[0], 0.0)
	print("THROWN %d times, out %d, highest %.1f m" % [40 * 3 * 8, out, top])
