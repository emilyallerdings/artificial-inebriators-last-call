extends Node
## Looks at many maps in one run, for checking them:
##   godot --path . res://src/maps/parts/map_tour.tscn -- --windowed --out=folder --tour="pier:x,y,z,tx,ty,tz@seconds;view@seconds|bazaar:..."
## Every stop is a free camera, "view" for a player's own picture, or "views" for four of them. @ sets the map's clock first, to catch a gimmick.

func _ready() -> void:
	for part in str(Game.args.tour).split("|", false):
		var bits := part.split(":")
		await _visit(bits[0], bits[1].split(";", false))
	get_tree().quit()


func _visit(id: String, stops: PackedStringArray) -> void:
	Game.rules.map = id
	Game.rules.minutes = 9.0
	Game.seats.clear()
	var ids := str(Game.args.get("seats", "jotaro,jotaro,jotaro,jotaro")).split(",")
	for f in ids:
		Game.seats.append(Game.seat(Game.Kind.BOT, f, {"level": Game.USUAL_LEVEL}))
	var began := Time.get_ticks_msec()
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	print("TOUR ", id, " built in ", Time.get_ticks_msec() - began, " ms")
	arena.begin()
	var i := 0
	for stop in stops:
		i += 1
		var when := stop.split("@")
		if when.size() > 1:
			arena.clock = float(when[1])
			arena.map.time = float(when[1])
		var eye: Node
		if when[0].begins_with("view"):
			var grid := GridContainer.new()
			grid.set_anchors_preset(Control.PRESET_FULL_RECT)
			grid.columns = 2 if when[0] == "views" else 1
			add_child(grid)
			for k in 4 if when[0] == "views" else 1:
				var v := View.new()
				grid.add_child(v)
				v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				v.size_flags_vertical = Control.SIZE_EXPAND_FILL
				v.setup(arena, arena.fighters[k])
			eye = grid
		else:
			var p := when[0].split_floats(",")
			var c := Camera3D.new()
			add_child(c)
			c.fov = 60.0
			c.look_at_from_position(Vector3(p[0], p[1], p[2]), Vector3(p[3], p[4], p[5]))
			c.make_current()
			eye = c
		for k in 50:
			await get_tree().process_frame
		var from := Time.get_ticks_usec()
		for k in 30:
			await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - from) / 30000.0
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%s_%d.png" % [Game.args.out, id, i])
		print("SHOT %s_%d  %.0f fps  %d draws" % [id, i, 1000.0 / ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		eye.queue_free()
	arena.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
