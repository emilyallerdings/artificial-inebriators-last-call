extends Node3D
## Flandre's bats hurt whoever they fly through without pushing them, and her doubles look like her, move and find people by themselves.
##   godot --headless --path . --fixed-fps 60 res://tools/check/flandre_moves.tscn -- --nosteam      with --windowed --out=folder: pictures

var bad := 0


func say(what: String, ok: bool, more: Variant = "") -> void:
	bad += int(not ok)
	print("%s  %s  %s" % ["ok  " if ok else "BAD ", what, more])


func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "flandre"), Game.seat(Game.Kind.BOT, "sandbag"), Game.seat(Game.Kind.BOT, "sandbag")]
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	await wait(60)
	var me := arena.fighters[0]
	var a := arena.fighters[1]
	var b := arena.fighters[2]
	var home := Vector3(0, me.global_position.y, 0)
	var most := a.def.max_health()
	var ready := func(at_a: Vector3, at_b: Vector3) -> void:
		for p: Array in [[me, Vector3.ZERO], [a, at_a], [b, at_b]]:
			var f: Fighter = p[0]
			f.stop_cast()
			f.buffs.clear()
			f.state = Fighter.S.FREE
			f.velocity = Vector3.ZERO
			f.health = f.def.max_health()
			f.safe = 0.0
			f.global_position = home + p[1]
			f.reset_physics_interpolation()
		me.intent.yaw = 0.0
		me.intent.pitch = 0.0
	# Bats: 8 m straight ahead (-Z).
	for k: Array in [["halfway", Vector3(0.3, 0, -4), true], ["at the end", Vector3(0.3, 0, -7.6), true], ["2.5 m beside", Vector3(2.5, 0, -4), false], ["behind her", Vector3(0, 0, 4), false]]:
		ready.call(k[1], Vector3(25, 0, 25))
		await wait(3)
		var was := a.global_position
		arena.cast_move.rpc(0, 2, 0, home, 0.0, 0.0, -1, 5)
		var fast := 0.0
		for i in 40:
			await get_tree().physics_frame
			fast = maxf(fast, Vector2(a.velocity.x, a.velocity.z).length())
		var took := most - a.health
		say("bats, somebody %s: %s" % [k[0], "bitten once" if k[2] else "left alone"], absf(took - (9.0 if k[2] else 0.0)) < 0.1 and fast < 0.5 and a.state == Fighter.S.FREE, "%.1f damage, moved %.2f m" % [took, was.distance_to(a.global_position)])
	# Doubles: one foe ahead, one behind her back, and she looks at neither.
	ready.call(Vector3(-9, 0, -5), Vector3(9, 0, 7))
	arena.cast_move.rpc(0, 4, 0, home, 0.0, 0.0, -1, 5)
	await wait(16)
	var two: Array = me.get_meta("doubles", []).duplicate()
	say("three doubles", two.size() == 3, two.size())
	var walked := [0.0, 0.0, 0.0]
	var at := two.map(func(d: Node3D) -> Vector3: return d.global_position)
	var faces := 0
	var seen := {}
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(home + Vector3(0, 7, 13), home + Vector3(0, 0.5, 0))
	for i in 185:
		await get_tree().physics_frame
		for n in two.size():
			if not is_instance_valid(two[n]):
				continue
			var d: Node3D = two[n]
			walked[n] += d.global_position.distance_to(at[n])
			at[n] = d.global_position
			if d.target:
				seen[d.target.seat] = true
				if i == 90:
					faces += int((-d.global_basis.z).normalized().dot(((d.target.global_position - d.global_position) * Vector3(1, 0, 1)).normalized()) > 0.9)
		if Game.args.has("out") and i in [2, 40, 90, 150]:
			cam.make_current()
			await RenderingServer.frame_post_draw
			var p := get_viewport().get_texture().get_image()
			p.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			p.save_png("%s/double_%03d.png" % [Game.args.out, i])
	say("they walk", walked.min() > 5.0, walked.map(func(x: float) -> float: return snappedf(x, 0.1)))
	say("they face whom they go for", faces == 3, faces)
	say("they go for both", seen.size() == 2, seen.keys())
	say("both are hurt, without her aiming", a.health < most - 2.0 and b.health < most - 2.0, "%.1f and %.1f" % [most - a.health, most - b.health])
	await wait(60)
	say("gone afterwards", me.get_meta("doubles").is_empty() and arena.things.is_empty())
	print("FLANDRE MOVES %d wrong" % bad)
	get_tree().quit()
