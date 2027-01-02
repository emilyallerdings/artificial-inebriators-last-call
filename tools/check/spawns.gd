extends Node
## Where people start and come back (ArenaMap.spawns): room to stand, floor all round, a way from each to each, how far apart a match begins.
##   godot --headless --path . --fixed-fps 60 res://tools/check/spawns.tscn -- --nosteam --map=pier                BAD lines, and distances over many matches
##   ... --find=16 --apart=9 [--low=-1 --top=9] [--box=x0,z0,x1,z1] [--keep=3]     proposes places spread over everywhere people can walk
##   ... --map=wilderness --sections         finds the places and sections of a map where people begin together (`gathers`), writes src/maps/parts/<map>_spawns.gd
##   godot --path . --fixed-fps 60 ... --windowed --shy --out=folder                 a plan (paths, spawns) and what each person sees there

const ROOM := {"bathtime": 0.75, "the_drop": 0.8} ## Free on all sides, where it isn't the usual 1.1 m.

## Where something of the map's own hits, burns or gives way: x, z, how far to stay off.
const HOT := {
	"geyser_steps": [[-10.0, 4.6, 3.0], [10.0, 4.6, 3.0], [0.0, -4.4, 3.0], [-16.6, -5.2, 3.0], [16.6, -5.2, 3.0], [0.0, 9.2, 3.0]],
	"last_call": [[0.0, 5.5, 2.0]],
	"midnight_slice": [[0.0, -12.6, 6.0]],
	"scarlet_mansion": [[0.0, 2.0, 3.6]],
}

var arena: Arena
var map: ArenaMap
var bad := 0
var room := 1.1
var ground: RID ## The paths, for other threads, which may not ask the tree.
var pads: Array[Vector3] = []
var crates: Array[Vector3] = [] ## And kegs and stools, where they stand at the start.


func _ready() -> void:
	var a: Dictionary = Game.args
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": a.get("map", "last_call"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats.assign(range(8).map(func(_i: int) -> Dictionary: return Game.seat(Game.Kind.BOT, "jotaro")))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	map = arena.map
	room = ROOM.get(Game.rules.map, 1.1)
	for f in arena.fighters:
		f.bot = null
		f.visible = false
	for p in map.find_children("*", "JumpPad", true, false):
		pads.append((p as Node3D).global_position)
	for p in arena.find_children("*", "LooseProp", true, false):
		crates.append((p as Node3D).global_position)
	for i in 40:
		await get_tree().physics_frame
	var began := Time.get_ticks_msec()
	while _on_path(map.spawns[0]).distance_to(map.spawns[0]) > 3.0 and Time.get_ticks_msec() < began + 20000:
		await get_tree().physics_frame
	if a.has("sections"):
		_sections()
		get_tree().quit()
		return
	if a.has("find"):
		_find(int(a.find), float(a.get("apart", "9")))
	else:
		print("MIDDLE ", map.spawns.reduce(func(s: Vector3, p: Vector3) -> Vector3: return s + p, Vector3.ZERO) / map.spawns.size())
		_check()
		_matches()
	if a.has("out"):
		_plan(str(a.out))
		if DisplayServer.get_name() != "headless":
			await _views(str(a.out))
	print("SPAWNS %s: %d, %d wrong" % [Game.rules.map, map.spawns.size(), bad])
	get_tree().quit(mini(bad, 1))


func _on_path(p: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(arena.get_world_3d().navigation_map, p)


func _reaches(p: Vector3, goal: Vector3) -> bool:
	var q := NavigationPathQueryParameters3D.new()
	q.map = arena.get_world_3d().navigation_map
	q.start_position = p
	q.target_position = goal
	q.path_search_max_polygons = 0
	var r := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q, r)
	return not r.path.is_empty() and r.path[-1].distance_to(goal) < 2.0


static func _around(n: int) -> Array:
	return range(n).map(func(i: int) -> Vector3: return Vector3(sin(i * TAU / n), 0, cos(i * TAU / n)))


## What is wrong with standing here, or "".
func _wrong(p: Vector3) -> String:
	var down := arena.ray(p + Vector3.UP * 0.6, p + Vector3.DOWN * 1.0)
	if down.is_empty(): # Or exactly between two triangles of it.
		var by := Vector3(0.04, 0, 0.03)
		down = arena.ray(p + by + Vector3.UP * 0.6, p + by + Vector3.DOWN * 1.0)
	if down.is_empty():
		return "no floor"
	if absf(down.position.y - p.y) > 0.35:
		return "floor is at %.2f" % down.position.y
	if down.normal.y < (0.97 if map.paths == "" and Game.rules.map != "valhalla" else 0.88):
		return "too steep"
	if not arena.ray(p + Vector3.UP * 0.6, p + Vector3.UP * 2.9).is_empty():
		return "no headroom"
	for d: Vector3 in _around(8):
		for y: float in [0.6, 1.4]:
			if not arena.ray(p + Vector3.UP * y, p + Vector3.UP * y + d * room).is_empty():
				return "something beside it"
		var edge := arena.ray(p + d * room + Vector3.UP * 0.9, p + d * room + Vector3.DOWN * 1.2)
		if edge.is_empty():
			return "an edge beside it"
	for h: Array in HOT.get(Game.rules.map, []):
		if Vector2(p.x - h[0], p.z - h[1]).length() < h[2]:
			return "on something dangerous"
	match str(Game.rules.map):
		"the_drop": # The outer plates fall.
			if p.y < 3.0 and Vector2(p.x, p.z).length() > 6.9:
				return "on a plate that falls"
		"glass_ceiling":
			if p.y < 1.0 and absf(p.x) > 1.6 and absf(p.x) < 10.4 and p.z > -8.4 and p.z < 10.4:
				return "on glass"
		"pier":
			var on: Vector3 = map._track.get_closest_point(p)
			if on.distance_to(p) < 2.6:
				return "on the rails"
		"wilderness":
			if absf(p.y - map._h(p.x, p.z)) > 0.5:
				return "not on the ground"
			for d: Vector3 in _around(8):
				if map._burns(p.x + d.x * 2.5, p.z + d.z * 2.5):
					return "beside lava"
				if map._shut(p.x + d.x * 4.0, p.z + d.z * 4.0):
					return "at the fence"
			for v: Vector2 in map.VENTS:
				if v.distance_to(Vector2(p.x, p.z)) < 15.0:
					return "where fireballs land"
			for o: Vector2 in map.OBELISKS:
				if o.distance_to(Vector2(p.x, p.z)) < 4.0:
					return "on an obelisk"
		"tsukuba": # It is a big place, and everything happens at the track.
			if map.car.off(p) > 24.0:
				return "far from the track"
			if p.distance_to(map.car.global_position) < 5.0:
				return "at the car"
		"bathtime":
			if p.y < 1.9:
				return "in the bath"
	for q in pads:
		if q.distance_to(p) < 2.4:
			return "on a jump pad"
	for q in crates:
		if q.distance_to(p) < 1.2:
			return "on a crate"
	if _on_path(p).distance_to(p) > 0.8:
		return "off the paths"
	return ""


## How far one sees, on average, up to 15 m.
func _view(p: Vector3, d: Vector3) -> float:
	var h := arena.ray(p + Vector3.UP * 1.5, p + Vector3.UP * 1.5 + d * 15.0)
	return 15.0 if h.is_empty() else p.distance_to(h.position)


func _open(p: Vector3) -> float:
	return _around(12).reduce(func(sum: float, d: Vector3) -> float: return sum + _view(p, d) / 12.0, 0.0)


func _find(most: int, apart: float) -> void:
	var a := Game.args
	var nav := arena._nav.navigation_mesh
	var pts := nav.get_vertices()
	var area: PackedStringArray = str(a.get("box", "-999,-999,999,999")).split(",")
	var tris: Array = []
	var sums := PackedFloat32Array()
	var sum := 0.0
	for i in nav.get_polygon_count():
		var poly := nav.get_polygon(i)
		for k in range(1, poly.size() - 1):
			var t := [pts[poly[0]], pts[poly[k]], pts[poly[k + 1]]]
			sum += (t[1] - t[0]).cross(t[2] - t[0]).length()
			tris.append(t)
			sums.append(sum)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.get("seed", "7"))
	var good: Array = []
	for n in int(a.get("tries", "5000")):
		var t: Array = tris[mini(sums.bsearch(rng.randf() * sum), tris.size() - 1)]
		var u := rng.randf()
		var v := rng.randf()
		if u + v > 1.0:
			u = 1.0 - u
			v = 1.0 - v
		var p: Vector3 = t[0] + (t[1] - t[0]) * u + (t[2] - t[0]) * v
		if p.x < float(area[0]) or p.z < float(area[1]) or p.x > float(area[2]) or p.z > float(area[3]) or p.y < float(a.get("low", "-99")) - 0.5 or p.y > float(a.get("top", "99")) + 0.5:
			continue
		var h := arena.ray(p + Vector3.UP * 1.0, p + Vector3.DOWN * 1.5)
		if h.is_empty():
			continue
		p = h.position + Vector3.UP * 0.1
		if _wrong(p) == "":
			var o := _open(p)
			if o > float(a.get("open", "4.5")):
				good.append([o + rng.randf() * 5.0, p])
	good.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var home := map.spawns[0]
	var out: Array[Vector3] = map.spawns.slice(0, int(a.get("keep", "0")))
	for g: Array in good:
		var p: Vector3 = g[1]
		if out.size() < most and out.all(func(q: Vector3) -> bool: return ((p - q) * Vector3(1, 2, 1)).length() > apart) and _reaches(home, p) and _reaches(p, home):
			out.append(p)
	print("%d places to stand, %d taken" % [good.size(), out.size()])
	map.spawns = out
	map.looks = out.map(_best_look)
	_say()


## How far one walks from one place to another, or INF if it is farther than `most` or there is no way. May run on other threads.
func _walk(from: Vector3, to: Vector3, most: float) -> float:
	var q := NavigationPathQueryParameters3D.new()
	q.map = ground
	q.navigation_layers = 1 # No ladders.
	q.start_position = from
	q.target_position = to
	q.path_search_max_distance = most
	var r := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q, r)
	if r.path.is_empty() or r.path[-1].distance_to(to) > 2.5:
		return INF
	var sum := 0.0
	for i in range(1, r.path.size()):
		sum += r.path[i].distance_to(r.path[i - 1])
	return sum if sum <= most else INF


const SECTION := 42.0 ## How far a section goes from its middle, and...
const DETOUR := 1.35 ## ...how much longer the way there may be.
const SECTIONS_APART := 38.0

## Places all over the map, and sections: one place in the middle and those round it that can be walked to without going round something large.
func _sections() -> void:
	var apart := float(Game.args.get("apart", "11.5"))
	ground = arena.get_world_3d().navigation_map
	var began := Time.get_ticks_msec()
	var nav := arena._nav.navigation_mesh
	var pts := nav.get_vertices()
	var mids: Array[Vector3] = []
	for i in nav.get_polygon_count(): # Evenly over the ground: a point in each square of it.
		var poly := nav.get_polygon(i)
		var box := AABB(pts[poly[0]], Vector3.ZERO)
		var flat := PackedVector2Array()
		for k in poly:
			box = box.expand(pts[k])
			flat.append(Vector2(pts[k].x, pts[k].z))
		for x in range(ceili((box.position.x - 0.3) / 2.0), floori((box.end.x - 0.3) / 2.0) + 1):
			for z in range(ceili((box.position.z - 0.3) / 2.0), floori((box.end.z - 0.3) / 2.0) + 1):
				var on := Vector2(x, z) * 2.0 + Vector2.ONE * 0.3 # Not on the edges of the tiles, where the slope is anybody's guess.
				if Geometry2D.is_point_in_polygon(on, flat):
					mids.append(Vector3(on.x, box.end.y, on.y))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(mids.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var m := mids[i]
		mids[i] = mids[k]
		mids[k] = m
	print("%d points after %d ms" % [mids.size(), Time.get_ticks_msec() - began])
	var all: Array[Vector3] = []
	var squares := {}
	for m in mids:
		var at := Vector2i(int(floorf(m.x / apart)), int(floorf(m.z / apart)))
		var free := true
		for x in range(-1, 2):
			for z in range(-1, 2):
				for q: Vector3 in squares.get(at + Vector2i(x, z), []):
					free = free and Vector2(q.x - m.x, q.z - m.z).length() > apart
		if not free:
			continue
		var on: float = map._h(m.x, m.z) if map.has_method("_h") else m.y
		var h := arena.ray(Vector3(m.x, on + 1.0, m.z), Vector3(m.x, on - 1.5, m.z))
		if h.is_empty():
			continue
		var p: Vector3 = (h.position + Vector3.UP * 0.1).snapped(Vector3(0.1, 0.01, 0.1)) # As it is written down.
		if _wrong(p) == "" and _open(p) > 7.0:
			all.append(p)
			(squares.get_or_add(at, []) as Array).append(p)
	print("%d places after %d ms" % [all.size(), Time.get_ticks_msec() - began])
	var ways: Array = all.map(func(_p: Vector3) -> Array: return [])
	var joined := range(all.size()) # Which can be walked to from which.
	var long: Array = all.map(func(_p: Vector3) -> Dictionary: return {})
	var one := func(i: int) -> void:
		for k in range(i + 1, all.size()):
			if all[i].distance_to(all[k]) < SECTION:
				long[i][k] = _walk(all[i], all[k], SECTION * DETOUR + 8.0)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(one, all.size(), 6))
	for i in all.size():
		for k: int in long[i]:
			var far := all[i].distance_to(all[k])
			var w: float = long[i][k]
			if w < INF and joined[i] != joined[k]:
				var old: int = joined[k]
				for n in all.size():
					if joined[n] == old:
						joined[n] = joined[i]
			if w < far * DETOUR + 3.0:
				ways[i].append(k)
				ways[k].append(i)
	print("ways after %d ms" % (Time.get_ticks_msec() - began))
	var main: int = -1
	for j: int in joined:
		if main < 0 or joined.count(j) > joined.count(main):
			main = j
	var number := {}
	var kept: Array[Vector3] = []
	for i in all.size():
		if joined[i] == main:
			number[i] = kept.size()
			kept.append(all[i])
	print("%d places hang together" % kept.size())
	var found: Array = []
	var near: Array = []
	for i: int in number:
		near.append(ways[i].map(func(k: int) -> int: return number[k]))
		if ways[i].size() >= (12 if Game.rules.map == "tsukuba" else 20): # Its straight is narrow.
			found.append([ways[i].size(), number[i]])
	all = kept
	if Game.rules.map == "tsukuba": # Fences cut it up: whoever would begin next to somebody with a long way round between them is left out.
		for f: Array in found:
			var of: Array = near[f[1]].duplicate()
			while true:
				var worst := -1
				var most := 0
				for i: int in of:
					var n := of.filter(func(k: int) -> bool: return k != i and all[i].distance_to(all[k]) < 24.0 and not near[i].has(k)).size()
					if n > most:
						most = n
						worst = i
				if worst < 0:
					break
				of.erase(worst)
			f[0] = of.size()
			f.append(of)
		found = found.filter(func(f: Array) -> bool: return f[0] >= 11)
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var taken: Array = []
	for s: Array in found:
		if taken.all(func(t: Array) -> bool: return all[t[1]].distance_to(all[s[1]]) > SECTIONS_APART):
			taken.append(s)
	for t: Array in taken:
		if t.size() > 2:
			near[t[1]] = t[2]
	var out := "extends RefCounted\n## Written by tools/check/spawns.tscn -- --map=%s --sections. Don't change by hand.\n\n" % Game.rules.map
	out += "## Where people can begin and come back.\nconst PLACES: Array[Vector3] = [\n"
	for p in all:
		out += "\tVector3(%.1f, %.2f, %.1f),\n" % [p.x, p.y, p.z]
	out += "]\n\n## The numbers of the places near each that can be walked to without a long way round.\nconst WAYS := [\n"
	for w: Array in near:
		out += "\t[%s],\n" % ", ".join(w.map(func(k: int) -> String: return str(k)))
	out += "]\n\n## The middles of the parts of the map a match can begin in. What belongs to them is in WAYS.\nconst SECTIONS := [%s]\n" % ", ".join(taken.map(func(t: Array) -> String: return str(t[1])))
	FileAccess.open("res://src/maps/parts/%s_spawns.gd" % Game.rules.map, FileAccess.WRITE).store_string(out)
	print("SECTIONS %d of %d places, the smallest %d: %s" % [taken.size(), all.size(), taken[-1][0], taken.map(func(t: Array) -> String: return "%d,%d" % [all[t[1]].x, all[t[1]].z])])


## Towards the middle if there is something to see that way, or else where the view is widest.
func _best_look(p: Vector3) -> float:
	var home := (map.middle - p) * Vector3(1, 0, 1)
	var best := Vector3.FORWARD
	var most := -INF
	for d: Vector3 in _around(24):
		var side := Vector3(d.z, 0, -d.x) * 0.25
		var much := minf(_view(p, d), minf(_view(p, (d + side).normalized()), _view(p, (d - side).normalized()))) + d.dot(home.normalized()) * 5.0
		if much > most:
			most = much
			best = d
	return roundf(rad_to_deg(atan2(-best.x, -best.z)))


func _say() -> void:
	print("PLACES [%s]" % ", ".join(map.spawns.map(func(p: Vector3) -> String: return "Vector3(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z])))
	print("LOOKS [%s]" % ", ".join(Array(map.looks).map(func(x: float) -> String: return "%d" % x)))


func _check() -> void:
	for i in map.spawns.size():
		var p := map.spawns[i]
		var why := _wrong(p)
		if why == "" and not ((Game.rules.map == "the_drop" and p.y > 3.0 or Game.rules.map == "bathtime" and p.z > 9.8)) and map.sections.is_empty() and not (_reaches(map.spawns[0], p) and _reaches(p, map.spawns[0])):
			why = "no way there or back"
		var ahead := _view(p, -Vector3(sin(arena._yaw_in(p)), 0, cos(arena._yaw_in(p))))
		if why == "" and ahead < 3.0 and map.sections.is_empty(): # There they face each other.
			why = "faces a wall %.1f m off" % ahead
		if why != "":
			bad += 1
			print("BAD  %d %s: %s" % [i, p, why])


## A few hundred matches: how far the nearest other person is at the start, and how often each place is used.
func _matches() -> void:
	if not map.sections.is_empty():
		_together()
		return
	for people: int in [2, 4, 8]:
		var near: Array[float] = []
		var used := {}
		for n in 300:
			var at := arena._starts(n * 7919 + 1, people)
			for p in at:
				used[p] = used.get(p, 0) + 1
				near.append(at.filter(func(q: Vector3) -> bool: return q != p).map(func(q: Vector3) -> float: return p.distance_to(q)).min())
			if at.any(func(p: Vector3) -> bool: return at.count(p) > 1):
				bad += 1
				print("BAD  two people in one place")
		near.sort()
		print("%d people: the nearest other is %.0f m off at least, usually %.0f, at most %.0f; %d of %d places used, the rarest %d times, the commonest %d" % [people, near[0], near[near.size() / 2], near[-1], used.size(), map.spawns.size(), used.values().min(), used.values().max()])


## The same for a map where people begin together: how far the next person is, how far the farthest, on foot too, and how far those who come back.
func _together() -> void:
	ground = arena.get_world_3d().navigation_map
	for people: int in [2, 3, 4, 6, 8]:
		var near: Array[float] = []
		var wide: Array[float] = []
		var foot: Array[float] = []
		var parts := {}
		for n in 120:
			var at := arena._starts(n * 7919 + 1, people)
			if at != arena._starts(n * 7919 + 1, people):
				bad += 1
				print("BAD  not the same twice")
			parts[map.king_spots[0]] = true
			for p in at:
				var rest := at.filter(func(q: Vector3) -> bool: return q != p)
				if rest.size() != people - 1:
					bad += 1
					print("BAD  two people in one place")
				rest.sort_custom(func(x: Vector3, y: Vector3) -> bool: return x.distance_to(p) < y.distance_to(p))
				near.append(p.distance_to(rest[0]))
				wide.append(p.distance_to(rest[-1]))
				if n < 40:
					foot.append(_walk(p, rest[0], 300.0))
		near.sort()
		wide.sort()
		foot.sort()
		if foot[-1] > 80.0:
			bad += 1
			print("BAD  a long way to the nearest")
		print("%d people: next one %.0f to %.0f m off, usually %.0f (on foot %.0f, at most %.0f); farthest one usually %.0f, at most %.0f; %d parts of the map in 120 matches" % [people, near[0], near[-1], near[near.size() / 2], foot[foot.size() / 2], foot[-1], wide[wide.size() / 2], wide[-1], parts.size()])
	var back: Array[float] = []
	var ways: Array[float] = []
	var took := 0
	for n in 60:
		var at := arena._starts(n * 31 + 5, 8)
		var others := at.slice(1).map(func(p: Vector3) -> Array: return [p, false])
		var t := Time.get_ticks_usec()
		var p := arena._rejoin(others)
		took = maxi(took, Time.get_ticks_usec() - t)
		var who: Vector3 = at.slice(1).reduce(func(x: Vector3, y: Vector3) -> Vector3: return x if x.distance_to(p) < y.distance_to(p) else y)
		back.append(p.distance_to(who))
		ways.append(_walk(p, who, 300.0))
	back.sort()
	ways.sort()
	print("coming back among 7: %.0f to %.0f m from the nearest, on foot at most %.0f; takes at most %.1f ms" % [back[0], back[-1], ways[-1], took / 1000.0])


## Everywhere people can walk, lighter the higher it is, and the spawns with the way they face.
func _plan(folder: String) -> void:
	var nav := arena._nav.navigation_mesh
	var pts := nav.get_vertices()
	var box := AABB(map.spawns[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	var s := 1000.0 / maxf(box.size.x, box.size.z)
	var im := Image.create(1000, 1000, false, Image.FORMAT_RGB8)
	var to := func(p: Vector3) -> Vector2: return Vector2(p.x - box.position.x, p.z - box.position.z) * s
	var polys := range(nav.get_polygon_count())
	polys.sort_custom(func(x: int, y: int) -> bool: return pts[nav.get_polygon(x)[0]].y < pts[nav.get_polygon(y)[0]].y)
	for i: int in polys:
		var flat := PackedVector2Array()
		for k in nav.get_polygon(i):
			flat.append(to.call(pts[k]))
		var r := Rect2(flat[0], Vector2.ZERO)
		for q in flat:
			r = r.expand(q)
		var c := Color.from_hsv(0.6 - 0.45 * clampf((pts[nav.get_polygon(i)[0]].y - box.position.y) / maxf(box.size.y, 1.0), 0.0, 1.0), 0.5, 0.6)
		for y in range(int(r.position.y), int(r.end.y) + 1):
			for x in range(int(r.position.x), int(r.end.x) + 1):
				if Geometry2D.is_point_in_polygon(Vector2(x, y), flat):
					im.set_pixel(clampi(x, 0, 999), clampi(y, 0, 999), c)
	for p in map.spawns:
		var q: Vector2 = to.call(p)
		im.fill_rect(Rect2i(int(q.x) - 7, int(q.y) - 7, 14, 14), Color.WHITE)
		var yaw := arena._yaw_in(p)
		for k in range(8, 28):
			var e := q - Vector2(sin(yaw), cos(yaw)) * k
			im.fill_rect(Rect2i(int(e.x) - 1, int(e.y) - 1, 3, 3), Color.YELLOW)
	im.save_png("%s/%s_plan.png" % [folder, Game.rules.map])


func _views(folder: String) -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 75.0
	cam.cull_mask = Body.eyes()
	cam.current = true
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var wide := 5
	var sheet := Image.create(384 * wide, 216 * ceili(map.spawns.size() / float(wide)), false, Image.FORMAT_RGB8)
	var f := arena.fighters[0]
	f.visible = true
	for i in map.spawns.size():
		var p := map.spawns[i]
		var yaw := arena._yaw_in(p)
		f.spawn(p, yaw)
		var way := Vector3(sin(yaw), 0, cos(yaw))
		cam.look_at_from_position(p + Vector3.UP * 2.1 + way * minf(3.4, maxf(_view(p, way) - 0.3, 0.5)), p + Vector3.UP * 1.5 - way * 3.0)
		for k in 14:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(384, 216, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(0, 0, 384, 216), Vector2i(384 * (i % wide), 216 * (i / wide)))
	sheet.save_png("%s/%s_views.png" % [folder, Game.rules.map])
