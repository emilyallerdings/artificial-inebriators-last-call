extends Node
## Loads every script of the game and builds every map, so that a change to what they share can't break one unseen.
##   godot --headless --path . res://tools/check/all_maps.tscn -- --nosteam [--part=0|1|2]     (a third of the maps each)

func _ready() -> void:
	var bad := 0
	var todo := ["res://src"]
	while not todo.is_empty():
		var dir: String = todo.pop_back()
		for d in DirAccess.get_directories_at(dir):
			todo.append(dir + "/" + d)
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var s: GDScript = load(dir + "/" + f)
				if s == null or not s.can_instantiate() and not s.is_abstract():
					bad += 1
					print("BAD  ", dir, "/", f)
	var part := int(Game.args.get("part", "-1"))
	for i in Game.MAPS.size():
		if part >= 0 and i % 3 != part:
			continue
		var s: GDScript = load("res://src/maps/%s.gd" % Game.MAPS[i])
		var n := 0
		if s and s.can_instantiate():
			var m: ArenaMap = s.new()
			add_child(m)
			m.build()
			n = m.spawns.size()
			m.free()
		bad += int(n < 2)
		print("%s  %s, %d starting places" % ["ok  " if n >= 2 else "BAD ", Game.MAPS[i], n])
	print("ALL MAPS %d wrong" % bad)
	get_tree().quit(mini(bad, 1))
