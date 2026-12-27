extends Node3D
## Pictures of time stopping: godot --path . res://tools/check/time_stop.tscn -- --windowed --shy --map=last_call --out=folder


func _ready() -> void:
	var a: Dictionary = Game.args
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": a.get("map", "last_call"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "jotaro"), Game.seat(Game.Kind.BOT, "epic_gamer"), Game.seat(Game.Kind.BOT, "miku")]
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	var me := arena.fighters[0]
	var c := Camera3D.new()
	add_child(c)
	c.fov = 70
	c.make_current()
	await get_tree().create_timer(1.0).timeout
	var at := me.global_position
	var way := (-at * Vector3(1, 0, 1)).normalized()
	arena.fighters[1].global_position = at + way * 4.0 + way.cross(Vector3.UP) * 1.4 + Vector3.UP * 0.2
	arena.fighters[2].global_position = at + way * 5.0 - way.cross(Vector3.UP) * 1.8 + Vector3.UP * 0.2
	c.look_at_from_position(at - way * 5.5 + Vector3(0, 2.6, 0) + way.cross(Vector3.UP) * 1.2, at + way * 3.0 + Vector3.UP * 1.1)
	await get_tree().create_timer(0.8).timeout
	Engine.time_scale = 0.15
	arena.cast_move.rpc(0, 3, 0, me.global_position, atan2(-way.x, -way.z), 0.0, 0, 1)
	var t := 0.0
	for want: float in [0.34, 0.46, 0.62, 0.72, 0.9, 1.25, 1.42, 2.0, 2.9, 2.98]:
		while t < want:
			await get_tree().process_frame
			t += get_process_delta_time()
			if t > 1.6 and t < 1.7 and me.cast == null:
				arena.cast_move.rpc(0, 0, 2, me.global_position, atan2(-way.x, -way.z), 0.0, 0, 1)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/t_%03d.png" % [a.get("out", "user://"), int(round(want * 100))])
	print("LENS LEFT: ", arena.map.find_children("*", "WorldEnvironment", true, false)[0].compositor)
	get_tree().quit()
