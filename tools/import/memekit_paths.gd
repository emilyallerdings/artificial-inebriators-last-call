extends Node3D
## Works out where bots can walk in Meme Kit PvP, once, because the map is far too large to do it at the start of every match.
##   godot --headless --path . res://tools/import/memekit_paths.tscn -- --nosteam [--blocks | --meme2 | --pharma | --rift | --wild | --lum | --rat | --park | --gorilla | --yandere]


func _ready() -> void:
	var t := Time.get_ticks_msec()
	var blocks := Game.args.has("blocks")
	var folder := "res://assets/maps/memekit%s/" % ("_blocks" if blocks else "")
	if Game.args.has("meme2"):
		blocks = true
		folder = "res://assets/maps/meme2/"
	if Game.args.has("pharma"):
		blocks = true
		folder = "res://assets/maps/pharmacokinetics/"
	var root := Node3D.new()
	add_child(root)
	var built := "summoners_rift" if Game.args.has("rift") else "wilderness" if Game.args.has("wild") else "lumbridge" if Game.args.has("lum") else "rat_chefs_kitchen" if Game.args.has("rat") else "koyo_nishi_park" if Game.args.has("park") else "gorilla_world" if Game.args.has("gorilla") else "yandere_high" if Game.args.has("yandere") else ""
	if built != "": # As the map puts itself together, because of what it adds to the model.
		folder = "res://assets/maps/%s/" % built
		var map: ArenaMap = (load("res://src/maps/%s.gd" % built) as GDScript).new()
		root.add_child(map)
		map.build()
		for n in map.find_children("lava*", "", true, false) + map.find_children("lid*", "", true, false):
			n.free()
	for part: String in ([] if built != "" else ["world_a", "world_b"] if Game.args.has("meme2") else ["world"] if blocks else ["walls", "things_west", "things_east"]):
		root.add_child((load(folder + part + ".glb") as PackedScene).instantiate())
	var m := Arena.walking()
	if built == "yandere_high" or Game.args.has("pharma") or Game.args.has("wild") or Game.args.has("lum"):
		m.agent_radius = 0.25 # Or their doors, a metre wide, are closed to bots.
	if Game.args.has("wild") or Game.args.has("lum"): # So large that it only just fits: more than 65535 corners come out as nothing at all.
		m.region_min_size = 16.0 if Game.args.has("wild") else 11.0 # Lower, and the space behind a counter becomes an island.
		m.region_merge_size = 40.0
		m.edge_max_error = 2.0
		m.agent_max_slope = 54.0 # The bridge into the fortress. Bots hop up it.
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(m, src, root)
	print("read in %.1f s" % ((Time.get_ticks_msec() - t) / 1000.0))
	NavigationServer3D.bake_from_source_geometry_data(m, src)
	if m.get_polygon_count() == 0:
		print("FAILED: nothing came out, nothing saved")
		get_tree().quit(1)
		return
	_mend(m)
	# Which floors hang together.
	var points := m.get_vertices()
	var of := {}
	for i in m.get_polygon_count():
		for k in m.get_polygon(i):
			(of.get_or_add(points[k], []) as Array).append(i)
	var seen := {}
	var parts := []
	for first in m.get_polygon_count():
		if seen.has(first):
			continue
		seen[first] = true
		var todo := [first]
		var box := AABB(points[m.get_polygon(first)[0]], Vector3.ZERO)
		var area := 0.0
		while not todo.is_empty():
			var poly := m.get_polygon(todo.pop_back())
			for n in range(2, poly.size()):
				area += (points[poly[n - 1]] - points[poly[0]]).cross(points[poly[n]] - points[poly[0]]).length() * 0.5
			for k in poly:
				box = box.expand(points[k])
				for i: int in of[points[k]]:
					if not seen.has(i):
						seen[i] = true
						todo.append(i)
		parts.append([area, box])
	parts.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for p: Array in parts.slice(0, 22):
		print("%6.0f m2  %s to %s" % [p[0], p[1].position, p[1].end])
	print("%d parts, %d pieces, %.1f s, saved %d" % [parts.size(), m.get_polygon_count(), (Time.get_ticks_msec() - t) / 1000.0, ResourceSaver.save(m, folder + "paths.res", ResourceSaver.FLAG_COMPRESS)])
	get_tree().quit()


## Some corners come out without a height (16383 m). They get that of the corners next to them.
func _mend(m: NavigationMesh) -> void:
	var points := m.get_vertices()
	var near := {}
	for i in m.get_polygon_count():
		var poly := m.get_polygon(i)
		for k in poly:
			if points[k].y > 1000.0:
				for o in poly:
					if points[o].y < 1000.0:
						(near.get_or_add(k, []) as Array).append(points[o])
	for k: int in near:
		var best: Vector3 = near[k][0]
		for o: Vector3 in near[k]:
			if Vector2(o.x - points[k].x, o.z - points[k].z).length() < Vector2(best.x - points[k].x, best.z - points[k].z).length():
				best = o
		points[k].y = best.y
	var left := Array(points).filter(func(p: Vector3) -> bool: return p.y > 1000.0).size()
	m.set_vertices(points)
	print("%d corners mended, %d left" % [near.size(), left])
