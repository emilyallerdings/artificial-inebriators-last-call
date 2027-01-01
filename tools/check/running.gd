extends Node3D
## How everybody stands, walks and runs, from the side: a row of twelve pictures each (two standing, three walking, five running, two in the air).
##   godot --path . res://tools/check/running.tscn -- --windowed --shy --nosteam --out=folder [--only=id,id]


func _ready() -> void:
	var a: Dictionary = Game.args
	var ids: Array = Game.all_fighters() if not a.has("only") else Array(str(a.only).split(","))
	var sheet := Image.create_empty(12 * 200, ids.size() * 200, false, Image.FORMAT_RGB8)
	for r in ids.size():
		Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
		Game.seats = [Game.seat(Game.Kind.BOT, ids[r])]
		var arena := Arena.new()
		add_child(arena)
		arena.setup()
		arena.phase = Arena.Phase.FIGHT
		var f := arena.fighters[0]
		f.bot = null
		var c := Camera3D.new()
		arena.add_child(c)
		c.fov = 40
		c.make_current()
		f.global_position = Vector3(-20, 0.1, 0)
		f.intent.yaw = -PI / 2
		f.facing = f.intent.yaw
		await get_tree().create_timer(0.8).timeout
		for i in 12:
			f.intent.move = Vector3.RIGHT * (0.0 if i < 2 else (0.4 if i < 5 else 1.0))
			f.intent.set_buttons(Intent.JUMP if i == 10 else 0)
			await get_tree().create_timer(0.35 if i in [2, 5] else 0.13).timeout
			var at := f.get_global_transform_interpolated().origin + Vector3.UP * (f.def.height * 0.5 + 0.1)
			c.look_at_from_position(at + Vector3(0.6, 0.5, 4.4), at)
			await RenderingServer.frame_post_draw
			var p := get_viewport().get_texture().get_image()
			p.convert(Image.FORMAT_RGB8)
			var h := p.get_height()
			p = p.get_region(Rect2i((p.get_width() - h) / 2, 0, h, h))
			p.resize(200, 200, Image.INTERPOLATE_BILINEAR)
			sheet.blit_rect(p, Rect2i(0, 0, 200, 200), Vector2i(i * 200, r * 200))
		arena.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	sheet.save_png("%s/running_%s.png" % [a.get("out", "user://"), ids[0]])
	get_tree().quit()
