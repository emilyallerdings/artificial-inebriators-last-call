extends Node3D
## Pharmacokinetics, Summoners Rift and Wilderness: can every place be walked to, and does anybody get out, or get stuck, when they are thrown about?
##   godot --headless --fixed-fps 60 --path . res://tools/check/enclosed.tscn -- --nosteam [--rift | --wild] [--walk | --throw=1 | --edge (Rift) | --lava | --ladders (Wilderness)]

const ROOMS := {
	"street": Vector3(-26, 0, -6), "alley": Vector3(14, 0, 37), "end of alley": Vector3(48, 0, 34.5), "hall upstairs": Vector3(-9, 12, 9), "hall north": Vector3(0, 12, -23),
	"bedroom west": Vector3(-7, 12, -31), "bedroom east": Vector3(8, 12, -31), "divine door": Vector3(20, 12, -23), "courtyard": Vector3(33, 4, -14),
	"meeting room": Vector3(28, 3, 4), "kitchen": Vector3(47.5, 3, -5), "lab": Vector3(18, 0, 25), "lab upstairs": Vector3(44, 13, 15),
	"behind the terror door": Vector3(-66, 0, -1.5), "little house": Vector3(-36, 0, 35), "corner house": Vector3(-44, 0, 4), "roof": Vector3(-53, 16, -10.5),
}
## The box round everything the flood in fit_pharmacokinetics.py reached, and a little more.
const BOX := AABB(Vector3(-85, -6, -43), Vector3(158, 41, 91))
const RIFT := {
	"blue fountain": Vector3(-73, 0.5, 69), "red fountain": Vector3(71, 0.5, -73), "top lane": Vector3(-56, 0, -56), "bot lane": Vector3(58, 0, 56), "blue base": Vector3(-50, 0.3, 50),
	"red base": Vector3(50, 0.3, -50), "baron": Vector3(-26, -1, -26), "dragon": Vector3(26, -1, 24), "river top": Vector3(-45, -1, -38), "river bot": Vector3(46, -1, 40),
	"blue jungle top": Vector3(-42, 0, 8), "blue jungle bot": Vector3(-3, 0, 36), "red jungle top": Vector3(-8, 0, -36), "red jungle bot": Vector3(38, 0, -12), "top turret": Vector3(-64, 0, -31), "bot turret": Vector3(62, 0, 31),
}
## Heights are looked up. The sea is a way out there, so nobody can get out, only stuck.
const WILD := {
	"ferox enclave": Vector3(-13, 0, 40), "graveyard": Vector3(21, 0, 0), "bandit camp": Vector3(17, 0, -71), "crater": Vector3(-53, 0, -26), "dark warriors": Vector3(-146, 0, 45), "chaos temple": Vector3(105, 0, 73),
	"lava maze": Vector3(-82, 0, -233), "rogues castle": Vector3(159, 0, -320), "mage arena": Vector3(-57, 0, -317), "snow": Vector3(-226, 0, -305), "ditch": Vector3(20, 0, 172), "east coast": Vector3(255, 0, -59),
	"demonic ruins": Vector3(170, 0, -218), "green hills": Vector3(160, 0, -167), "south-west": Vector3(-232, 0, 136), "ruins in the west": Vector3(-220, 0, -35),
}
const RIFT_BOX := AABB(Vector3(-86, -2.6, -86), Vector3(172, 40, 172))

var arena: Arena
var rift := false
var wild := false
var rooms := ROOMS
var box := BOX


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	if Game.args.has("rift"):
		rift = true
		rooms = RIFT
		box = RIFT_BOX
	if Game.args.has("wild"):
		wild = true
		rooms = WILD.duplicate()
		box = AABB(Vector3(-900, -900, -900), Vector3(1800, 1800, 1800))
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "summoners_rift" if rift else "wilderness" if wild else "pharmacokinetics", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats.assign(["epic_gamer", "foxtrot", "jotaro", "miku", "tyler1", "suika", "dedede", "zangief"].map(func(id: String) -> Dictionary: return Game.seat(Game.Kind.BOT, id)))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	if wild:
		for k: String in rooms:
			rooms[k] = arena.map._on(rooms[k].x, rooms[k].z, 0.1)
		rooms["mage arena"].y = 5.3 # On the platform, not under it.
	await ticks(30)
	var began := Time.get_ticks_msec()
	while NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, arena.map.spawns[0]).distance_to(arena.map.spawns[0]) > 3.0 and Time.get_ticks_msec() < began + 30000:
		await ticks(1)
	print("paths ready after another %d ms" % (Time.get_ticks_msec() - began))
	if wild: # The nearest place where somebody can stand.
		for k: String in rooms:
			var p := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, rooms[k])
			if p.distance_to(rooms[k]) > 4.0:
				print("FAR: %s, %s from %s" % [k, p, rooms[k]])
			rooms[k] = p
	for list: Array in [arena.map.spawns, arena.map.drink_spots, arena.map.king_spots]:
		for p: Vector3 in list:
			var h := arena.ray(p + Vector3.UP * 1.5, p + Vector3.DOWN * 3.0)
			if h.is_empty() or absf(h.position.y - p.y) > 0.3:
				print("BAD SPOT %s: floor at %s" % [p, h.get("position")])
	if Game.args.has("lava"):
		await _hot()
		get_tree().quit()
		return
	if Game.args.has("ladders"):
		await _climb()
		get_tree().quit()
		return
	if Game.args.has("edge"):
		await _edge()
		get_tree().quit()
		return
	if not Game.args.has("throw"):
		await _walk()
	if not Game.args.has("walk"):
		await _throw(int(Game.args.get("throw", "1")))
	get_tree().quit()


## Whether somebody gets from one place to another. A single search gives up after 4096 pieces, so on large maps it takes several, as for bots.
func _reaches(p: Vector3, goal: Vector3) -> bool:
	for i in 40:
		var way := arena.path(p, goal)
		if way.is_empty() or (i == 0 and ((way[0] - p) * Vector3(1, 0, 1)).length() > 2.0):
			return false
		if way[-1].distance_to(goal) < 3.0:
			return true
		if way[-1].distance_to(goal) > p.distance_to(goal) - 1.0 and way[-1].distance_to(p) < 5.0:
			return false
		p = way[-1]
	return false


## The whole way, however far: the usual search gives up after 4096 pieces.
func _whole(from: Vector3, to: Vector3) -> PackedVector3Array:
	var q := NavigationPathQueryParameters3D.new()
	q.map = get_world_3d().navigation_map
	q.start_position = from
	q.target_position = to
	q.path_search_max_polygons = 0
	var r := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q, r)
	return r.path


func _walk() -> void:
	var names := rooms.keys()
	for first in range(0, names.size(), 8):
		var paths := []
		var at := []
		var still := []
		var hops := []
		var aside := []
		for i in mini(8, names.size() - first):
			var f := arena.fighters[i]
			f.spawn(arena.map.spawns[0], 0.0)
			paths.append(_whole(f.global_position, rooms[names[first + i]]))
			at.append(1)
			still.append([Vector3.INF, 0])
			hops.append(0)
			aside.append(0)
		for t in 60 * (150 if wild else 45):
			await ticks(1)
			for i in paths.size():
				var f := arena.fighters[i]
				if at[i] >= paths[i].size() and t % 120 == 0 and f.global_position.distance_to(rooms[names[first + i]]) > 2.5:
					paths[i] = _whole(f.global_position, rooms[names[first + i]])
					at[i] = 1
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
			var goal: Vector3 = rooms[names[first + i]]
			print("WALK %-24s %s  stands %.1f m from it at %s, %d hops%s" % [names[first + i], "ok" if f.global_position.distance_to(goal) < 2.5 else "BAD", f.global_position.distance_to(goal), f.global_position.snapped(Vector3.ONE * 0.1), hops[i], "" if at[i] >= paths[i].size() else ", stuck on the way to %s" % paths[i][at[i]]])
			f.intent.move = Vector3.ZERO


## People put into lava at many places, and onto every obelisk.
func _hot() -> void:
	Game.rules.hazards = true
	var map: ArenaMap = arena.map
	var spots := []
	for i in range(0, map._hot.size(), 131):
		if map._hot[i] == 1:
			spots.append(Vector2(map._corner.x + (i % 896 + 0.5) * map._tile * 0.5, map._corner.y - (i / 896 + 0.5) * map._tile * 0.5))
	var bad := 0
	var burnt := 0
	for first in range(0, spots.size(), 8):
		var n := mini(8, spots.size() - first)
		for i in n:
			arena.fighters[i].spawn(map._on(spots[first + i].x, spots[first + i].y, 0.1), 0.0)
			arena.fighters[i].health = arena.fighters[i].def.max_health()
		await ticks(300)
		for i in n:
			var f := arena.fighters[i]
			burnt += int(f.health < f.def.max_health())
			if f.alive() and f.is_on_floor() and map._burns(f.global_position.x, f.global_position.z) and f.global_position.y < map._h(f.global_position.x, f.global_position.z) + 0.4:
				bad += 1
				print("STILL IN LAVA from %s, %d health" % [spots[first + i], f.health])
	print("LAVA %d places, %d burnt, %d still in it after 5 s" % [spots.size(), burnt, bad])
	for i in map.OBELISKS.size():
		var p: Vector2 = map.OBELISKS[i]
		var f := arena.fighters[0]
		f.spawn(map._on(p.x, p.y, 0.1), 0.0)
		await ticks(90)
		print("OBELISK %d: %s -> %s, %s" % [i, p, f.global_position, "ok" if f.global_position.distance_to(map._on(p.x, p.y)) > 15.0 and f.is_on_floor() else "BAD"])


## Up every ladder.
func _climb() -> void:
	var good := 0
	for l: Dictionary in arena.map.ladders:
		var f := arena.fighters[0]
		f.spawn(l.at + Vector3.UP * 0.1, 0.0)
		await ticks(10)
		f.intent.move = l.into
		var top := 0.0
		for t in 200:
			await ticks(1)
			top = maxf(top, f.global_position.y)
			if f.is_on_floor() and f.global_position.y > l.top - 0.3:
				break
		f.intent.move = Vector3.ZERO
		await ticks(20)
		if absf(f.global_position.y - l.top) < 0.35:
			good += 1
		else:
			print("BAD LADDER at %s to %s: got to %s, highest %.2f" % [l.at, l.top, f.global_position, top])
	print("LADDERS %d of %d ok" % [good, arena.map.ladders.size()])


## People right at the fence, all the way round, who then walk toward the middle and hop now and then.
func _edge() -> void:
	var caught := 0
	for round_ in 45:
		var way := []
		for i in 8:
			var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * (round_ * 8 + i) / 360.0)
			var hit := arena.ray(Vector3(0, 25, 0), Vector3(0, 25, 0) + out * 200.0)
			var at: Vector3 = hit.position - out * 0.9
			var floor_ := arena.ray(at, at + Vector3.DOWN * 40.0)
			if floor_.is_empty():
				print("NO FLOOR at %s" % at)
				floor_ = {"position": Vector3.ZERO}
			way.append(-out)
			arena.fighters[i].spawn(floor_.position + Vector3.UP * 0.1, 0.0)
			arena.fighters[i].health = arena.fighters[i].def.max_health()
		await ticks(20)
		var began := arena.fighters.map(func(f: Fighter) -> Vector3: return f.global_position)
		for t in 210:
			for i in 8:
				arena.fighters[i].intent.move = way[i]
				if t % 70 == 10 or t % 70 == 32:
					arena.fighters[i]._buffer[Intent.JUMP] = 0.1
			await ticks(1)
		for i in 8:
			var f := arena.fighters[i]
			if f.global_position.distance_to(began[i]) < 4.0:
				caught += 1
				print("CAUGHT at %s, later at %s" % [began[i], f.global_position])
			f.intent.move = Vector3.ZERO
	print("EDGE 360 places, %d caught" % caught)


func _throw(number: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = number
	var from: Array = rooms.values() + arena.map.spawns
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
					if not box.has_point(p):
						out += 1
						print("OUT: %s from %s at %s" % [arena.fighters[i].def.name, began[i], p])
						arena.fighters[i].spawn(from[0], 0.0)
		for t in 60: # Whoever lies on the ground now must find the way back.
			await ticks(1)
		for f in arena.fighters:
			var p := f.global_position
			if ((rift and p.y < 1.0) or (wild and f.alive() and p.y < arena.map._h(p.x, p.z) + 1.0)) and f.is_on_floor() and not _reaches(p, arena.map.spawns[0]):
				var mesh := arena.get_world_3d().navigation_map
				for t in 240: # Hops toward the nearest place that has a way.
					var to := (NavigationServer3D.map_get_closest_point(mesh, f.global_position) - f.global_position) * Vector3(1, 0, 1)
					f.intent.move = to.normalized() if to.length() > 0.3 else Vector3.ZERO
					if t % 40 == 0:
						f._buffer[Intent.JUMP] = 0.1
					await ticks(1)
				f.intent.move = Vector3.ZERO
				if not _reaches(f.global_position, arena.map.spawns[0]):
					print("STUCK at %s, later at %s" % [p, f.global_position])
				else:
					print("got away from %s" % p)
	print("THROWN %d times, out %d, highest %.1f m" % [40 * 3 * 8, out, top])
