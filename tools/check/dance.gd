extends Node3D
## Pink's dance (or any move of one of Frank's three) as a dense strip, seen from the side and from the front, with somebody to dance on.
##   godot --path . res://tools/check/dance.tscn -- --windowed --shy --nosteam --out=folder [--from=0 --to=2.95 --count=30] [--who=1 --slot=1] [--alone]

func _ready() -> void:
	var a: Dictionary = Game.args
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "frank"), Game.seat(Game.Kind.BOT, "miku")]
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	var me := arena.fighters[0]
	var c := Camera3D.new()
	add_child(c)
	c.fov = 34
	c.make_current()
	await get_tree().create_timer(1.2).timeout
	me.def._become(me, int(a.get("who", 1)))
	me.global_position = Vector3(0, 0.02, 0)
	me.intent.yaw = 0.0
	me.facing = 0.0
	arena.fighters[1].global_position = Vector3(12, 0.1, -9) if a.has("alone") else Vector3(0, 0.05, -1.7)
	await get_tree().create_timer(1.0).timeout
	Engine.time_scale = 0.12
	var n := int(a.get("count", 30))
	var from := float(a.get("from", 0.0))
	var to := float(a.get("to", 2.9))
	var per := 10
	var sheet := Image.create_empty(192 * per, 200 * ceili(float(n) / per), false, Image.FORMAT_RGB8)
	arena.cast_move.rpc(0, int(a.get("slot", 1)), 0, me.global_position, 0.0, 0.0, 1, 5)
	for i in n:
		var at := lerpf(from, to, float(i) / maxi(n - 1, 1))
		while me.cast and me.cast.t < at:
			await get_tree().process_frame
		var o := me.get_global_transform_interpolated().origin
		c.look_at_from_position(o + (Vector3(0.6, 1.3, -4.6) if a.has("front") else Vector3(4.4, 1.3, -1.6)), o + Vector3(0, 0.75, 0))
		if a.has("close"):
			c.fov = 32.0
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var p := get_viewport().get_texture().get_image()
		p.convert(Image.FORMAT_RGB8)
		var h := p.get_height()
		p = p.get_region(Rect2i((p.get_width() - int(h * 0.96)) / 2, 0, int(h * 0.96), h))
		p.resize(192, 200, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(p, Rect2i(0, 0, 192, 200), Vector2i(i % per * 192, i / per * 200))
	if int(a.get("who", 1)) == 1:
		print("OK  farthest a planted hand or foot was from its spot: %.3f m" % me.get_meta("dance").slip)
	sheet.save_png("%s/dance%s.png" % [a.out, a.get("name", "")])
	get_tree().quit()
