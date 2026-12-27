extends Node3D
## Yandere Dev's moves one after another, twice: pictures of the first round, the slowest frame of every move in both.
##   godot --path . res://tools/check/dev_moves.tscn -- --windowed --shy --map=last_call --out=folder

var _worst := 0.0
var _last := 0


func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	_worst = maxf(_worst, (now - _last) / 1000.0)
	_last = now


func _ready() -> void:
	var a: Dictionary = Game.args
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": a.get("map", "last_call"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "yandere_dev"), Game.seat(Game.Kind.BOT, "miku"), Game.seat(Game.Kind.BOT, "harambe")]
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	var me := arena.fighters[0]
	var c := Camera3D.new()
	add_child(c)
	c.fov = 62
	c.make_current()
	await get_tree().create_timer(1.2).timeout
	var home := me.global_position
	var way := (-home * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP)
	# name, slot, when to take pictures, how long to hold the button
	var plan: Array = [["chain", 0, [0.55, 0.95], 0.0], ["toss", 1, [0.45, 1.6], 0.0], ["brush", 4, [0.3, 0.75], 0.0], ["drink", 5, [1.0, 3.4], 2.6], ["power", 0, [0.5], 0.0], ["revert", 2, [0.2, 0.6], 0.0], ["slam", 3, [0.45, 0.72, 0.95, 1.3, 2.4], 0.0], ["both", 0, [0.5], 0.0]]
	for turn in 2:
		for p: Array in plan:
			arena.fighters[1].global_position = home + way * 6.5 + side * 0.9 + Vector3.UP * 0.2
			arena.fighters[2].global_position = home + way * 8.0 - side * 1.6 + Vector3.UP * 0.2
			for v in arena.fighters:
				v.health = v.def.max_health()
			if p[0] == "revert":
				me.global_position = home + side * 3.5 + way * 2.0
				await get_tree().create_timer(0.5).timeout
			elif p[0] not in ["power", "both"]:
				me.global_position = home
				me.mem.milk = 100.0
			var eye := home - way * 3.6 + side * 2.4 + Vector3.UP * (2.2 if p[0] != "slam" else 4.2)
			if p[0] == "slam":
				eye = home + way * 7.0 + side * 5.0 + Vector3.UP * 3.6
			elif p[0] in ["drink", "power"]:
				eye = home + way * 2.2 + side * 2.6 + Vector3.UP * 1.7
			c.look_at_from_position(eye, home + (way * 0.4 if p[0] in ["slam", "drink", "power"] else way * 2.4) + Vector3.UP * 0.9)
			await get_tree().create_timer(0.35).timeout
			_worst = 0.0
			var t := 0.0
			var step := 0
			var pics: Array = p[2].duplicate()
			me.intent.yaw = atan2(-way.x, -way.z)
			while not pics.is_empty() or (p[1] == 0 and step < 5):
				if (me.cast == null and p[1] == 0) or step == 0:
					arena.cast_move.rpc(0, p[1], step, me.global_position, me.intent.yaw, 0.0, 1, 7 + step)
					step += 1
				me.intent.held = Intent.SLOTS[p[1]] if t < p[3] else 0
				await get_tree().process_frame
				t += get_process_delta_time()
				if not pics.is_empty() and t >= pics[0]:
					if turn == 0:
						var keep := _worst
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [a.get("out", "user://"), p[0], int(pics[0] * 100)])
						await get_tree().process_frame
						await get_tree().process_frame
						_worst = keep
					pics.pop_front()
			print("%s round %d: slowest frame %.0f ms" % [p[0], turn + 1, _worst])
			await get_tree().create_timer(0.3).timeout
	# What somebody hit by the brush sees.
	var layer := CanvasLayer.new()
	add_child(layer)
	var v := View.new()
	v.size = get_viewport().get_visible_rect().size
	layer.add_child(v)
	v.setup(arena, arena.fighters[1])
	arena.fighters[1].buff("ghosting", 3.0, {})
	for i in 40:
		arena.fighters[1].intent.yaw += 0.03
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/ghosting.png" % a.get("out", "user://"))
	await get_tree().create_timer(3.2).timeout
	print("GHOSTING GONE: ", not v.has_node("Ghosting"))
	get_tree().quit()
