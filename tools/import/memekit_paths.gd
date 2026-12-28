extends Node3D
## Works out where bots can walk in Meme Kit PvP, once, because the map is far too large to do it at the start of every match.
##   godot --headless --path . res://tools/import/memekit_paths.tscn -- --nosteam [--blocks | --meme2 | --pharma]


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
	for part: String in (["world_a", "world_b"] if Game.args.has("meme2") else ["world"] if blocks else ["walls", "things_west", "things_east"]):
		root.add_child((load(folder + part + ".glb") as PackedScene).instantiate())
	var m := Arena.walking()
	if Game.args.has("pharma"):
		m.agent_radius = 0.25 # Or its doors, a metre wide, are closed to bots.
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(m, src, root)
	print("read in %.1f s" % ((Time.get_ticks_msec() - t) / 1000.0))
	NavigationServer3D.bake_from_source_geometry_data(m, src)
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
