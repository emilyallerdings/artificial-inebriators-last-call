extends Node3D
## Works out the ways of the child in Gorilla World (src/maps/parts/zoo_child.gd) from the bots' paths. Again after those have changed:
##   godot --headless --path . res://tools/import/gorilla_world/child_paths.tscn -- --nosteam

const PLACES := {"hill": Vector2(12, 21.5), "hill north": Vector2(3, 6.6), "moat north": Vector2(11.4, 4.4), "moat middle": Vector2(22, 18.4), "moat south": Vector2(31, 28.4), "yard": Vector2(9.4, -3.6),
	"north": Vector2(12, -26), "main way": Vector2(34, -11), "east": Vector2(56, 5), "shelter": Vector2(29.6, 10.9), "path by the moat": Vector2(19, 7.4), "wood": Vector2(42, 14), "south loop": Vector2(48, 32)}


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "gorilla_world", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "sandbag"), Game.seat(Game.Kind.BOT, "sandbag")]
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	for i in 10:
		await get_tree().physics_frame
	var at := {"door": arena.map._in(24.5, 0.1, 9.0)}
	for n: String in PLACES:
		at[n] = arena.map.on(PLACES[n].x, PLACES[n].y, 0.1)
	var names := at.keys()
	var legs := {}
	for i in names.size():
		for k in range(i + 1, names.size()):
			var line := arena.path(at[names[i]], at[names[k]])
			if line.size() < 2 or line[-1].distance_to(at[names[k]]) > 1.5:
				print("NO WAY ", names[i], " - ", names[k])
				continue
			legs["%s|%s" % [names[i], names[k]]] = Array(line).map(func(p: Vector3) -> Array: return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)])
	var f := FileAccess.open("res://assets/maps/gorilla_world/child.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"places": names, "legs": legs}, "", false) + "\n")
	f.close()
	print("WAYS ", legs.size(), " of ", names.size() * (names.size() - 1) / 2)
	get_tree().quit()
