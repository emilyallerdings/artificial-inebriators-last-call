extends Node3D
## Pharmacokinetics, Summoners Rift, Wilderness and Lumbridge: can every place be walked to, and does anybody get out, or get stuck, when they are thrown about?
##   godot --headless --fixed-fps 60 --path . res://tools/check/enclosed.tscn -- --nosteam [--rift | --wild | --lum] [--walk | --throw=1 | --edge (Rift) | --lava | --fire (Wilderness) | --fence | --ladders (Wilderness, Lumbridge)]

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
## Heights are looked up.
const WILD := {
	"ferox enclave": Vector3(-13, 0, 40), "graveyard": Vector3(21, 0, 0), "bandit camp": Vector3(17, 0, -71), "crater": Vector3(-53, 0, -26), "dark warriors": Vector3(-146, 0, 45), "chaos temple": Vector3(105, 0, 73),
	"lava maze": Vector3(-82, 0, -233), "rogues castle": Vector3(159, 0, -320), "mage arena": Vector3(-57, 0, -317), "snow": Vector3(-226, 0, -305), "ditch": Vector3(20, 0, 172), "east coast": Vector3(255, 0, -59),
	"demonic ruins": Vector3(170, 0, -218), "green hills": Vector3(160, 0, -167), "south-west": Vector3(-232, 0, 136), "ruins in the west": Vector3(-220, 0, -35),
	"fountain of rune": Vector3(271, 0, -266), "volcano": Vector3(262, 0, -290),
}
## Heights of 0 are looked up.
const LUM := {
	"castle hall": Vector3(-30, 4.4, 0), "castle upstairs": Vector3(-30, 6.7, 9), "castle roof": Vector3(-35, 8.9, 8), "castle yard": Vector3(-17, 0, 0), "church": Vector3(9.5, 0, 7), "river": Vector3(17, 0, 0),
	"graveyard": Vector3(8, 0, 28), "general store": Vector3(-7, 0, -25), "axe shop": Vector3(-6, 0, 17), "goblin house": Vector3(11.6, 0, -33), "gate of al kharid": Vector3(36, 0, -11), "cow field": Vector3(31, 0, -82),
	"chickens": Vector3(8, 0, -92), "north bridge": Vector3(11, 0, -52), "cabbages": Vector3(-69, 0, -92), "mill": Vector3(-86, 0, -104), "farm": Vector3(-107, 0, -94), "south-west": Vector3(-94, 0, 5),
	"south houses": Vector3(3, 0, 34), "west woods": Vector3(-95, 0, -40), "north-west": Vector3(-122, 0, -112), "watermill": Vector3(-14, 0, -90), "gate tower": Vector3(-7.8, 6.8, 4.5), "east bank": Vector3(24, 0, 10),
}
const LUM_BOX := AABB(Vector3(-128.7, -3, -119.5), Vector3(169.7, 48.5, 158.5))
const RIFT_BOX := AABB(Vector3(-86, -2.6, -86), Vector3(172, 40, 172))

var arena: Arena
var rift := false
var wild := false
var lum := false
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
	if Game.args.has("lum"):
		lum = true
		rooms = LUM.duplicate()
		box = LUM_BOX
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "summoners_rift" if rift else "wilderness" if wild else "lumbridge" if lum else "pharmacokinetics", "minutes": 9999, "drinks": false, "hazards": false}, true)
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
	if lum:
		for k: String in rooms:
			if rooms[k].y == 0.0:
				rooms[k] = arena.map._on(rooms[k].x, rooms[k].z, 0.1)
	await ticks(30)
	var began := Time.get_ticks_msec()
	while NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, arena.map.spawns[0]).distance_to(arena.map.spawns[0]) > 3.0 and Time.get_ticks_msec() < began + 30000:
		await ticks(1)
	print("paths ready after another %d ms" % (Time.get_ticks_msec() - began))
	if wild or lum: # The nearest place where somebody can stand.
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
	if Game.args.has("fence"):
		await _fence()
		get_tree().quit()
		return
	if Game.args.has("fire"):
		await _fire()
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
		for t in 60 * (150 if wild else 75 if lum else 45):
			await ticks(1)
			for i in paths.size():
				var f := arena.fighters[i]
				if at[i] >= paths[i].size() and t % 120 == 0 and f.global_position.distance_to(rooms[names[first + i]]) > 2.5:
					paths[i] = _whole(f.global_position, rooms[names[first + i]])
					at[i] = 1
				while at[i] < paths[i].size() and ((paths[i][at[i]] - f.global_position) * Vector3(1, 0, 1)).length() < 0.5:
					at[i] += 1
				f.intent.move = ((paths[i][at[i]] - f.global_position) * Vector3(1, 0, 1)).normalized() if at[i] < paths[i].size() else Vector3.ZERO
				if not f.ladder.is_empty() and at[i] < paths[i].size() and paths[i][at[i]].y > f.global_position.y - 0.5: # Up, as bots do.
					f.intent.move = f.ladder.into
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


## Wilderness and Lumbridge: well behind the fence, not only where it cuts a corner.
func _beyond(p: Vector3) -> bool:
	var m: ArenaMap = arena.map
	return m._shut(p.x, p.z) and m._shut(p.x + 1.3, p.z) and m._shut(p.x - 1.3, p.z) and m._shut(p.x, p.z + 1.3) and m._shut(p.x, p.z - 1.3)


## People all along the fence who run and hop at it, and then away from it.
func _fence() -> void:
	var m: ArenaMap = arena.map
	var spots := []
	for k in range(1, m._tiles - 1):
		for i in range(1, m._tiles - 1):
			if m._closed[k * m._tiles + i] == 0:
				var out := Vector2(m._closed[k * m._tiles + i + 1] - m._closed[k * m._tiles + i - 1], m._closed[(k - 1) * m._tiles + i] - m._closed[(k + 1) * m._tiles + i])
				if out != Vector2.ZERO:
					spots.append([m._corner.x + (i + 0.5) * m._tile, m._corner.y - (k + 0.5) * m._tile, Vector3(out.x, 0, out.y).normalized()])
	var step := 5 if lum else 23
	var part := int(Game.args.fence) if str(Game.args.fence).is_valid_int() else 0
	var out_ := 0
	var caught := 0
	var number := 0
	for first in range(part * 5, spots.size() - 8 * step, 8 * step):
		var began := []
		for i in 8:
			var s: Array = spots[first + i * step]
			arena.fighters[i].spawn(m._on(s[0], s[1], 0.3), 0.0)
			arena.fighters[i].health = 100.0
		await ticks(15)
		for t in 180:
			for i in 8:
				var f := arena.fighters[i]
				f.intent.move = spots[first + i * step][2] * (1.0 if t < 80 else -1.0)
				if t % 35 == 8:
					f._buffer[Intent.JUMP] = 0.1
				if t == 80:
					began.append(f.global_position)
			await ticks(1)
		for i in 8:
			var f := arena.fighters[i]
			number += 1
			f.intent.move = Vector3.ZERO
			if _beyond(began[i]) or _beyond(f.global_position) or not f.alive():
				out_ += 1
				print("OUT at %s, later %s" % [began[i], f.global_position])
			elif f.global_position.distance_to(began[i]) < 1.0:
				var far := 0.0 # Something in the way? Then in any other direction.
				for k in 16:
					f.spawn(began[i], 0.0)
					for t in 70:
						f.intent.move = Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 16.0)
						if t % 40 == 8:
							f._buffer[Intent.JUMP] = 0.1
						await ticks(1)
					far = maxf(far, f.global_position.distance_to(began[i]))
					f.intent.move = Vector3.ZERO
				if far < 4.0:
					caught += 1
					print("CAUGHT at %s" % began[i])
	print("FENCE %d of %d places, %d out, %d caught" % [number, spots.size(), out_, caught])


## People round the volcano for a minute: who gets hit by what falls down, and what burning costs.
func _fire() -> void:
	Game.rules.hazards = true
	var m: ArenaMap = arena.map
	var hits := 0
	var before := {}
	for t in 60 * 60:
		if t % 240 == 0:
			for i in 8:
				var v: Vector2 = m.VENTS[i % 5]
				var at := Vector2.ZERO
				for tries in 60:
					at = v + Vector2.from_angle(randf() * TAU) * randf_range(3, 9)
					if not m._shut(at.x, at.y) and not m._burns(at.x, at.y):
						break
				arena.fighters[i].spawn(m._on(at.x, at.y, 0.2), 0.0)
				arena.fighters[i].health = 100.0
		await ticks(1)
		for f in arena.fighters:
			var lost: float = float(before.get(f.seat, 100.0)) - f.health
			if lost > 9.0:
				hits += 1
				if hits < 6:
					print("FIREBALL %s lost %.1f, burning %s" % [f.def.name, lost, f.has_buff(m.BURN)])
			before[f.seat] = f.health
	var landed := 0
	for b: Dictionary in m._balls:
		landed += int(b.n) + 1
	print("FIRE %d balls due, %d people hit in a minute" % [landed, hits])
	# Burning alone: one hit of lava, then away from it.
	var f: Fighter = arena.fighters[0]
	f.spawn(arena.map.spawns[0], 0.0)
	f.safe = 0.0
	f.health = 100.0
	await ticks(30)
	m._ignite(f, 8.0, Vector3.UP * 3.0, "HOT!")
	for i in 8:
		await ticks(30)
		print("BURN %.1f s: %.1f health, burning %s" % [(i + 1) * 0.5, f.health, f.has_buff(m.BURN)])


## People put into lava at many places, and onto every obelisk.
func _hot() -> void:
	Game.rules.hazards = true
	var map: ArenaMap = arena.map
	var spots := []
	for i in range(0, map._hot.size(), 131):
		if map._hot[i] == 1:
			spots.append(Vector2(map._corner.x + (i % (map._tiles * 2) + 0.5) * map._tile * 0.5, map._corner.y - (i / (map._tiles * 2) + 0.5) * map._tile * 0.5))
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
	var past := [0, 0, 0, 0, 0, 0, 0, 0]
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
					past[i] = past[i] + 1 if (wild or lum) and _beyond(p) else 0 # The map puts them back at once.
					if not box.has_point(p) or past[i] > 3:
						out += 1
						print("OUT: %s from %s at %s" % [arena.fighters[i].def.name, began[i], p])
						arena.fighters[i].spawn(from[0], 0.0)
		for t in 60: # Whoever lies on the ground now must find the way back.
			await ticks(1)
		for f in arena.fighters:
			var p := f.global_position
			if ((rift and p.y < 1.0) or ((wild or lum) and f.alive() and p.y < arena.map._h(p.x, p.z) + 1.0)) and f.is_on_floor() and not _reaches(p, arena.map.spawns[0]):
				var mesh := arena.get_world_3d().navigation_map
				for t in 240: # Hops toward the nearest place that has a way.
					var to := (NavigationServer3D.map_get_closest_point(mesh, f.global_position) - f.global_position) * Vector3(1, 0, 1)
					f.intent.move = to.normalized() if to.length() > 0.3 else Vector3.ZERO
					if t % 40 == 0:
						f._buffer[Intent.JUMP] = 0.1
					await ticks(1)
				f.intent.move = Vector3.ZERO
				if not _reaches(f.global_position, arena.map.spawns[0]):
					var here := f.global_position
					var far := 0.0
					for k in 16: # A person would try every direction.
						f.spawn(here, 0.0)
						await ticks(5)
						for t in 90:
							f.intent.move = Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 16.0)
							if t % 40 == 5 or t % 40 == 24: # Twice, once in the air.
								f._buffer[Intent.JUMP] = 0.1
							await ticks(1)
							far = maxf(far, (f.global_position - here).length())
						f.intent.move = Vector3.ZERO
					print("%s at %s, later at %s, hopping takes them %.1f m" % ["hops out" if far > 5.0 else "STUCK", p, here, far])
				else:
					print("got away from %s" % p)
	print("THROWN %d times, out %d, highest %.1f m" % [40 * 3 * 8, out, top])
