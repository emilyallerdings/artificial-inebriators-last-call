extends Node3D
## Any fighter's moves as film strips: one sheet of pictures for each move, a few of every blow, against two others who stand still.
##   godot --path . res://tools/check/strip.tscn -- --windowed --shy --nosteam --id=zangief --out=folder [--moves=0,1,5] [--map=square_one] [--back=6] [--step=3 for one blow of the basic attack only] [--who=1 as whom, for Frank] [--far=7 metres to the first of them] [--secs=3.5 pictures over so many seconds, also after the move] [--eyes seen from behind them] [--kit=1 their second set of moves] [--foes=sandbag who gets hit] [--version=2 of a move that comes in several]


func _ready() -> void:
	var a: Dictionary = Game.args
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": a.get("map", "square_one"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	var foes: PackedStringArray = str(a.get("foes", "miku,yandere_dev")).split(",")
	Game.seats = [Game.seat(Game.Kind.BOT, a.get("id", "zangief"), {"kit": int(a.get("kit", 0))}), Game.seat(Game.Kind.BOT, foes[0]), Game.seat(Game.Kind.BOT, foes[-1])]
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	var me := arena.fighters[0]
	var c := Camera3D.new()
	add_child(c)
	c.fov = 50
	c.make_current()
	await get_tree().create_timer(1.2).timeout
	var home := me.global_position
	var way := (-home * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP)
	home += way * 3.0
	Engine.time_scale = 0.3
	if a.has("who"):
		me.def._become(me, int(a.who))
	for n: String in str(a.get("moves", "0,1,2,3,4,5")).split(","):
		var slot := int(n)
		var list: Array = me.def.attack if slot == 0 else [[null, me.def.special, me.def.trick, me.def.ult, me.def.power, me.def.gadget][slot]]
		if a.has("who") and slot < 2:
			list = me.def.kits[int(a.who)][0] if slot == 0 else [me.def.kits[int(a.who)][1]]
		var sheet := Image.create_empty(320 * 6, 267 * (2 if list.size() < 5 else (list.size() + 1) / 2), false, Image.FORMAT_RGB8)
		var k := 0
		for step in list.size():
			if a.has("step") and slot == 0 and step != int(a.step):
				continue
			var m: Move = list[step]
			me.global_position = home
			me.velocity = Vector3.ZERO
			arena.fighters[1].global_position = home + way * float(a.get("far", 2.1 if slot != 4 else 4.6)) + Vector3.UP * 0.05
			arena.fighters[2].global_position = home + way * 9.0 + side * 6.0
			for v in arena.fighters:
				v.state = Fighter.S.FREE
				v.stun = 0.0
				v.safe = 0.0
				v.health = v.def.max_health()
				v.velocity = Vector3.ZERO
			var back := float(a.get("back", 6.5))
			c.look_at_from_position(home + side * back + way * 2.6 + Vector3.UP * 2.0, home + way * 0.7 + Vector3.UP * 1.35)
			await get_tree().create_timer(0.35).timeout
			me.intent.yaw = atan2(-way.x, -way.z)
			me.facing = me.intent.yaw
			arena.cast_move.rpc(0, slot, int(a.get("version", step)), me.global_position, me.intent.yaw, 0.0, 1, 70 + slot * 5 + step)
			var before: float = arena.dealt[0]
			var each: int = 12 if a.has("step") else {1: 12, 2: 6, 3: 4}.get(list.size(), 3)
			for i in each:
				var at := m.duration * (0.08 + 0.84 * i / maxf(each - 1, 1))
				var t := 0.0
				if a.has("secs"):
					await get_tree().create_timer(float(a.secs) / each).timeout
				while not a.has("secs") and me.cast and me.cast.t < at and t < 3.0:
					await get_tree().process_frame
					t += get_process_delta_time()
				var mid := me.global_position + way * 0.7
				c.look_at_from_position(mid + side * back + way * 1.9 + Vector3.UP * 0.9, mid + Vector3.UP * 1.35)
				if a.has("eyes"):
					c.look_at_from_position(me.global_position - way * 3.4 + side * 0.7 + Vector3.UP * 2.2, me.global_position + way * 5.0 + Vector3.UP * 1.0)
				await RenderingServer.frame_post_draw
				var p := get_viewport().get_texture().get_image()
				p.convert(Image.FORMAT_RGB8)
				var high := p.get_height()
				var wide := int(high * 1.2)
				p = p.get_region(Rect2i((p.get_width() - wide) / 2, 0, wide, high))
				p.resize(320, 267, Image.INTERPOLATE_BILINEAR)
				if k < 24:
					sheet.blit_rect(p, Rect2i(0, 0, 320, 267), Vector2i(k % 6 * 320, k / 6 * 267))
				k += 1
			while me.cast:
				await get_tree().process_frame
			await get_tree().create_timer(0.5 if slot == 0 else 1.5).timeout
			print("DAMAGE %s, step %d: %.1f" % [m.name, step, arena.dealt[0] - before])
		sheet.save_png("%s/%s%s_%d.png" % [a.get("out", "user://"), a.get("id", "zangief"), a.get("who", ""), slot])
	Engine.time_scale = 1.0
	get_tree().quit()
