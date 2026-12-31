extends Node3D
## --only=stats,shake,looks runs only those; they don't depend on each other.
## What three of the drinks promise. Blue Lagoon: the basic attack and its cooldown run 25 % faster, and nothing else does.
## Screwdriver: 25 % more damage, and no faster.
## Beer: 40 % bigger for blows, but they still walk through a gap that only just fits them.
##   --headless --fixed-fps 60 res://tools/check/drinks.tscn -- --nosteam

var bad := 0


func _ready() -> void:
	Game.rules.map = "square_one"
	for a in OS.get_cmdline_user_args(): # --map=last_call: how it looks in the dark.
		if a.begins_with("--map="):
			Game.rules.map = a.trim_prefix("--map=")
	Game.rules.minutes = 9999
	Game.rules.drinks = false
	Game.seats = [Game.seat(Game.Kind.BOT, "trickshot"), Game.seat(Game.Kind.BOT, "zangief"), Game.seat(Game.Kind.BOT, "vergil")]
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	for i in 60:
		await get_tree().physics_frame
	var only := "stats,shake,looks"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	if "stats" in only:
		await _stats(arena)
	if "shake" in only:
		for f in arena.fighters:
			await _shake(arena, f)
	if "looks" in only:
		await _looks(arena)
	print("DONE, %d wrong" % bad)
	get_tree().quit(1 if bad else 0)


func _stats(arena: Arena) -> void:
	for f in arena.fighters:
		var plain := await _swing(f)
		arena.drank(f.seat, "fizzy")
		var fast := await _swing(f)
		_say("%s: attack %d -> %d ticks" % [f.def.name, plain, fast], fast < plain and absf(plain / 1.25 - fast) <= 1.5)
		f.buffs.clear()
		var slow := await _wait(f, 0)
		var other := await _wait(f, 1)
		arena.drank(f.seat, "fizzy")
		_say("%s: basic cooldown %d -> %d" % [f.def.name, slow, await _wait(f, 0)], absf(slow / 1.25 - await _wait(f, 0)) <= 1.5)
		_say("%s: special cooldown stays %d" % [f.def.name, other], absi(other - await _wait(f, 1)) <= 1)
		f.buffs.clear()
	for id: Array in [[0, "reload", 1.7], [2, "rest", 3.0]]:
		var f: Fighter = arena.fighters[id[0]]
		var n: Array[int] = []
		for drunk in 2:
			if drunk:
				arena.drank(f.seat, "fizzy")
			f.mem[id[1]] = id[2]
			var t := 0
			while float(f.mem[id[1]]) > 0.0 and t < 600:
				await get_tree().physics_frame
				t += 1
			n.append(t)
		_say("%s: own timer %s %d -> %d" % [f.def.name, id[1], n[0], n[1]], absf(n[0] / 1.25 - n[1]) <= 1.5)
	var z: Fighter = arena.fighters[1]
	arena.drank(z.seat, "double")
	_say("Screwdriver: damage x%.2f, knock x%.2f, attack speed x%.2f" % [z.stat("damage"), z.stat("knock"), z.stat("quick")], is_equal_approx(z.stat("damage"), 1.25) and is_equal_approx(z.stat("quick"), 1.0))
	z.buffs.clear()
	arena.drank(z.seat, "fizzy")
	_say("Blue Lagoon: gravity x%.2f, jump x%.2f" % [z.stat("gravity"), z.stat("jump")], is_equal_approx(z.stat("gravity"), 1.0) and is_equal_approx(z.stat("jump"), 1.0))
	z.buffs.clear()


## A tunnel a little larger than their usual body, high above the map.
func _shake(arena: Arena, f: Fighter) -> void:
	f.buffs.clear()
	f._apply_size()
	var c: CapsuleShape3D = f._shape.shape
	var wide := c.radius * 2.0 * 1.15
	var tall := c.height * 1.1
	var at := Vector3(0, 60, 0)
	var walls: Array[StaticBody3D] = []
	for w: Array in [[Vector3(0, -0.5, 0), Vector3(9, 1, 16)], [Vector3(0, tall + 0.5, 0), Vector3(9, 1, 6)], [Vector3(wide * 0.5 + 1, 1.5, 0), Vector3(2, 3, 6)], [Vector3(-wide * 0.5 - 1, 1.5, 0), Vector3(2, 3, 6)]]:
		var b := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = w[1]
		b.add_child(shape)
		arena.add_child(b)
		b.global_position = at + w[0]
		walls.append(b)
	var before := f.radius()
	var went: Array[bool] = []
	for way in ["shake", "giant"]: # The second one really is that big and has to get stuck, or the tunnel proves nothing.
		f.buffs.clear()
		if way == "shake":
			arena.drank(f.seat, "protein")
			_say("%s: hit radius %.2f -> %.2f" % [f.def.name, before, f.radius()], is_equal_approx(f.radius(), before * 1.4))
		else:
			f.buff("giant", 20.0, {"size": 1.4})
		f.global_position = at + Vector3(0, 0.1, 5.5)
		f.velocity = Vector3.ZERO
		var t := 0
		while f.global_position.z > -4.5 and t < 330:
			f.intent.move = Vector3(0, 0, -1)
			await get_tree().physics_frame
			t += 1
		went.append(f.global_position.z <= -4.5 and f.global_position.y > 59.0)
	f.intent.move = Vector3.ZERO
	_say("%s: through the tunnel with the shake, not as a real giant" % f.def.name, went[0] and not went[1])
	for b in walls:
		b.queue_free()
	f.buffs.clear()
	await get_tree().physics_frame


## There while the drink lasts, gone with it, for the hidden and for the knocked out. --out=folder: pictures of all of them (windowed).
func _looks(arena: Arena) -> void:
	var f: Fighter = arena.fighters[1]
	var s := DrinkSwirl.of(f)
	for kind: String in Arena.DRINKS:
		var called: String = Arena.DRINKS[kind][0]
		_say("%s: the font has every letter" % called, Array(called.split("")).all(func(l: String) -> bool: return Type.bold().has_char(l.unicode_at(0))))
	await _bar(arena)
	for kind: String in ["double", "energy", "protein", "fizzy", "coffee"]:
		f.buffs.clear()
		arena.drank(f.seat, kind)
		await _frames(9)
		if kind == "fizzy":
			await _picture(arena, f, "pour")
		await _frames(45)
		_say("%s shows, in its own glass" % kind, s.visible and s.level == 1.0 and s._glass.kind == kind)
		await _picture(arena, f, kind)
		await _picture(arena, f, kind + "_near", Vector3(0.5, 1.3, 2.1))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): # As whoever plays them sees it.
			f.pad = Pad.new(7)
			f.intent = f.pad.intent
			var view := View.new()
			view.size = Vector2(1200, 1020)
			add_child(view)
			view.setup(arena, f)
			view.cam.make_current()
			await _frames(40)
			await RenderingServer.frame_post_draw
			var pic := view.cam.get_viewport().get_texture().get_image()
			pic.save_png(a.trim_prefix("--out=") + "/own_view.png")
			view.queue_free()
	f.buffs.drink.left = 1.0
	arena.drank(f.seat, "protein")
	f.buffs.drink.left = 4.0
	await _picture(arena, f, "half")
	await _picture(arena, f, "nearly_over")
	f.buff("hide", 5.0, {"unseen": true})
	await _frames(3)
	_say("not on the hidden", not s.visible)
	f.unbuff("hide")
	await _frames(3)
	_say("back when they are", s.visible)
	if DisplayServer.get_name() != "headless": # What it costs the graphics card.
		var port := get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(port, true)
		var cam := Camera3D.new()
		arena.add_child(cam)
		cam.global_position = f.global_position + Vector3(0.6, 1.9, 4.2)
		cam.look_at(f.global_position + Vector3.UP)
		cam.make_current()
		var cost: Array[float] = []
		for on_ in [true, false]:
			if not on_:
				f.unbuff("drink")
			else:
				arena.drank(f.seat, "fizzy")
			await _frames(50)
			var times: Array[float] = []
			for i in 60:
				await _frames(1)
				times.append(RenderingServer.viewport_get_measured_render_time_gpu(port))
			times.sort()
			cost.append(times[30])
		print("GPU ms a frame, with a drink %.2f, without %.2f, at %s" % [cost[0], cost[1], get_viewport().get_visible_rect().size])
	f.unbuff("drink")
	await _frames(30)
	_say("gone with the drink", not s.visible)


## All six as they stand on the map, side by side: full, and under them half empty.
func _bar(arena: Arena) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			var row := Node3D.new()
			arena.add_child(row)
			row.position = Vector3(0, 40, 0)
			var i := 0
			for kind: String in Arena.DRINKS:
				for half in 2:
					var g := DrinkGlass.make(kind)
					row.add_child(g)
					g.position = Vector3(i * 1.15 - 2.9, -1.25 * half, 0)
					g.fill(1.0 - 0.5 * half)
				i += 1
			var cam := Camera3D.new()
			row.add_child(cam)
			cam.position = Vector3(0, 0.5, 5.2)
			cam.look_at(row.position + Vector3(0, -0.6, 0))
			cam.fov = 40
			cam.make_current()
			await _frames(3)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--out=") + "/bar.png")
			row.queue_free()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _picture(arena: Arena, f: Fighter, name_: String, from := Vector3(0.6, 1.9, 4.2)) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			var cam := Camera3D.new()
			arena.add_child(cam)
			cam.global_position = f.global_position + from
			cam.look_at(f.global_position + Vector3.UP * 1.05)
			cam.fov = 48
			cam.make_current()
			await _frames(2)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a.trim_prefix("--out="), name_])
			cam.queue_free()


func _swing(f: Fighter) -> int:
	f.cooldowns[0] = 0.0
	f.begin_cast(0, 0, f.global_position, 0.0, 0.0, -1, 1, 900)
	var t := 0
	while f.cast and t < 600:
		await get_tree().physics_frame
		t += 1
	return t


func _wait(f: Fighter, slot: int) -> int:
	f.cooldowns[slot] = 2.0
	var t := 0
	while f.cooldowns[slot] > 0.0 and t < 600:
		await get_tree().physics_frame
		t += 1
	return t


func _say(what: String, ok: bool) -> void:
	bad += 0 if ok else 1
	print("OK  " if ok else "BAD ", what)
