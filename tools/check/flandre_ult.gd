extends Node3D
## Flandre's ultimate: whom the sweep and the embers it leaves reach.
##   godot --headless --path . --fixed-fps 60 res://tools/check/flandre_ult.tscn -- --nosteam      with --windowed --out=folder: pictures

var bad := 0


func say(what: String, ok: bool, more: Variant = "") -> void:
	bad += int(not ok)
	print("%s  %s  %s" % ["ok  " if ok else "BAD ", what, more])


func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "flandre"), Game.seat(Game.Kind.BOT, "sandbag")]
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	await wait(60)
	var me := arena.fighters[0]
	var v := arena.fighters[1]
	var home := Vector3(0, me.global_position.y, 0)
	if Game.args.has("out"):
		await _pictures(arena, me, v, home)
		get_tree().quit()
		return
	var most := v.def.max_health()
	for k: Array in [["ahead, near", 0.0, 2.0, true], ["ahead, at the tip", 0.0, 11.5, true], ["to her right", -85.0, 8.0, true], ["to her left", 85.0, 8.0, true], ["out of reach", 0.0, 14.5, false], ["behind her", 180.0, 6.0, false]]:
		me.stop_cast()
		me.buffs.clear()
		me.state = Fighter.S.FREE
		me.velocity = Vector3.ZERO
		me.global_position = home
		var at: Vector3 = home + Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(k[1])) * float(k[2])
		me.intent.yaw = 0.0
		me.intent.pitch = 0.0
		arena.cast_move.rpc(0, 3, 0, home, 0.0, 0.0, -1, 5)
		var sword := 0.0
		var embers := 0.0
		var was := most
		v.health = most
		for i in 330:
			if v.alive():
				v.global_position = at
				v.velocity = Vector3.ZERO
				v.buffs.clear()
				v.state = Fighter.S.FREE
				v.safe = 0.0
			await get_tree().physics_frame
			var took := was - v.health
			if took > 20.0:
				sword += took
			elif took > 0.0:
				embers += took
			v.health = most
			was = most
		say("%s (%.1f m): %s" % [k[0], k[2], "hit" if k[3] else "not hit"], (sword > 40.0) == k[3], "blade %.0f, embers %.0f" % [sword, embers])
	await wait(120)
	say("nothing left over", arena.things.is_empty() and arena.shots.is_empty(), arena.things.size())
	print("FLANDRE ULT %d wrong" % bad)
	get_tree().quit()


func _pictures(arena: Arena, me: Fighter, v: Fighter, home: Vector3) -> void:
	v.global_position = home + Vector3(30, 0, 30)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 65.0
	me.global_position = home
	for view: Array in [["back", Vector3(3.5, 5.0, 10.0), Vector3(0, 0.5, -5)], ["above", Vector3(0, 22, 1), Vector3(0, 0, -4)], ["foe", Vector3(2.0, 1.7, -17.0), Vector3(0, 1.5, 0)]]:
		cam.look_at_from_position(home + view[1], home + view[2])
		cam.make_current()
		me.intent.yaw = 0.0
		me.intent.pitch = 0.0
		arena.cast_move.rpc(0, 3, 0, home, 0.0, 0.0, -1, 5)
		var t := 0
		for at: int in [66, 80, 88, 98, 130, 180]:
			await wait(at - t)
			t = at
			cam.make_current()
			await RenderingServer.frame_post_draw
			var p := get_viewport().get_texture().get_image()
			p.resize(640, 360, Image.INTERPOLATE_BILINEAR)
			p.save_png("%s/%s_%03d.png" % [Game.args.out, view[0], at])
		await wait(220)
