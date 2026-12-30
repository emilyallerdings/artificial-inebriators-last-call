extends Node3D
## The Roaring Knight's moves, counted: every hit on somebody who stands still, and on somebody who gets out of the way.
##   godot --headless --path . --fixed-fps 60 res://tools/check/knight.tscn -- --nosteam
## Or filmed, some pictures a second, from the side and from where his player sees it:
##   godot --path . --fixed-fps 60 res://tools/check/knight.tscn -- --nosteam --windowed --film=folder [--only=1,3] [--map=last_call]

var casts := 5
var arena: Arena
var bad := 0


func _ready() -> void:
	var film: String = Game.args.get("film", "")
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": Game.args.get("map", "square_one"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "roaring_knight"), Game.seat(Game.Kind.BOT, "sandbag" if film == "" else "miku")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	for i in 30:
		await get_tree().physics_frame
	if film != "":
		if Game.args.get("only", "") == "bar":
			await _bar(film)
			get_tree().quit()
			return
		await _film(film)
		get_tree().quit()
		return
	arena.phase = Arena.Phase.FIGHT
	# [button, how far away, sidestep from this second on (0: never), least, most, what]
	for t: Array in [[0, 2.0, 0.0, 19.0, 21.0, "all three"], [1, 9.0, 0.0, 14.0, 14.0, ""], [1, 9.0, 0.2, 0.0, 0.0, "steps aside"], [2, 6.0, 0.0, 11.0, 11.0, ""], [4, 3.0, 0.0, 0.0, 0.0, "hurts nobody"],
			[5, 9.0, 0.0, 13.0, 13.0, ""], [5, 9.0, 0.3, 0.0, 0.0, "steps aside"], [3, 5.0, 0.0, 24.0, 45.0, ""], [3, 2.0, 0.0, 24.0, 45.0, ""], [3, 9.0, 4.7, 0.0, 25.0, "steps out of the line"], [3, 12.0, 0.0, 24.0, 45.0, "far"], [3, 26.0, 0.0, 20.0, 20.0, "outside, in the line"]]:
		await _count(t)
	await _falls()
	await _back()
	await _carry()
	await _tough()
	print("KNIGHT %d wrong" % bad)
	get_tree().quit(bad)


func _place(far: float) -> void:
	var me := arena.fighters[0]
	var v := arena.fighters[1]
	me.stop_cast()
	me.global_position = Vector3(0, 0.1, 14) if Game.rules.map == "square_one" else Vector3(0, -0.5, 4)
	me.velocity = Vector3.ZERO
	v.global_position = me.global_position + Vector3(0, 0, -far)
	v.velocity = Vector3.ZERO
	v.buffs.clear()
	v.state = Fighter.S.FREE
	v.health = v.def.max_health()
	me.intent.yaw = 0.0
	me.intent.pitch = 0.0


func _cast(slot: int, step := 0) -> void:
	var me := arena.fighters[0]
	casts += 1
	arena.cast_move.rpc(0, slot, step, me.global_position, 0.0, 0.0, 1, casts)


func _count(t: Array) -> void:
	_place(t[1])
	var v := arena.fighters[1]
	var before: float = arena.dealt[0]
	var last := before
	var hits: PackedStringArray = []
	_cast(t[0])
	var step := 0
	for i in 420 if t[0] == 3 else 170:
		await get_tree().physics_frame
		if t[0] == 0 and step < 2 and arena.fighters[0].cast and arena.fighters[0].cast.t >= 0.42:
			step += 1
			v.global_position = arena.fighters[0].global_position + Vector3(0, 0, -2)
			_cast(0, step)
		if t[2] > 0.0 and i / 60.0 >= t[2] and i / 60.0 < t[2] + 0.35:
			v.global_position += Vector3(0.16, 0, 0) if t[0] != 5 else Vector3(0.6, 0, 0.1)
		if arena.dealt[0] > last + 0.001:
			hits.append("%.2f:%.1f" % [i / 60.0, arena.dealt[0] - last])
			last = arena.dealt[0]
	var sum := last - before
	var ok: bool = sum >= t[3] - 0.01 and sum <= t[4] + 0.01
	bad += 0 if ok else 1
	print("%s button %d from %.1f m %s: %.1f damage [%s]" % ["ok " if ok else "BAD", t[0], t[1], t[5], sum, " ".join(hits)])


func _say(ok: bool, what: String) -> void:
	bad += 0 if ok else 1
	print("%s %s" % ["ok " if ok else "BAD", what])


## The right button held down: on somebody, past them, on them and then away, and with a step aside once it can't turn any more.
func _falls() -> void:
	var me := arena.fighters[0]
	var v := arena.fighters[1]
	for t: Array in [["on them", 0.0, 0.0, 14.0, 1], ["past them", 1.2, 1.2, 0.0, -1], ["from them to nobody", 0.0, 1.2, 0.0, -1], ["from nobody to them", 1.2, 0.0, 14.0, 1], ["on them, who steps aside", 0.0, 0.0, 0.0, 1]]:
		_place(9.0)
		var before: float = arena.dealt[0]
		me.intent.held = Intent.SPECIAL
		me.intent.yaw = t[1]
		_cast(1)
		me.intent.yaw = t[1]
		for i in 40:
			await get_tree().physics_frame
			if i == 20:
				me.intent.yaw = t[2]
		var chosen: int = me.mem.get("fall", -9)
		_say(chosen == t[4] and me.cast != null and arena.shots.is_empty(), "held %s: picked %d, no sword yet" % [t[0], chosen])
		me.intent.held = 0
		var side := 99.0
		var across := Vector3.ZERO
		for i in 100:
			await get_tree().physics_frame
			if i == 6 and not arena.shots.is_empty():
				var s: Shot = arena.shots.values()[0]
				across = (s.global_position - v.center()).cross(Vector3.UP).normalized() # Out of its way, wherever it comes from.
				side = (arena.shots.values()[0] as Shot).global_position.distance_to(v.center() if t[4] == 1 else me.center())
			if "aside" in t[0] and i > 51 and i < 73:
				v.global_position += across * 0.17
		_say(absf(arena.dealt[0] - before - t[3]) < 0.01 and absf(side - (5.6 if t[4] == 1 else 1.0)) < 0.8, "let go: %.1f damage, the sword was %.1f m from %s" % [arena.dealt[0] - before, side, "them" if t[4] == 1 else "him"])


## F gives back 75% of what he lost in the last three seconds, and the health bar says so only while it is ready.
func _back() -> void:
	var me := arena.fighters[0]
	for late in 2:
		_place(9.0)
		me.cooldowns.fill(0.0)
		me.health = 90.0
		await get_tree().physics_frame
		await get_tree().physics_frame
		me.mem.lost = []
		arena.set_health.rpc(0, 70.0)
		for i in 60:
			await get_tree().physics_frame
		arena.set_health.rpc(0, 50.0)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_say(absf(me.def.gives_back(me) - 30.0) < 0.1, "bar shows %.1f after losing 20 and 20" % me.def.gives_back(me))
		if late:
			for i in 150:
				await get_tree().physics_frame
			_say(absf(me.def.gives_back(me) - 15.0) < 0.1, "bar shows %.1f when the first is too long ago" % me.def.gives_back(me))
		_cast(4)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_say(absf(me.health - (65.0 if late else 80.0)) < 0.1, "F: back to %.1f" % me.health)
		arena.set_health.rpc(0, 40.0)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_say(me.def.gives_back(me) == 0.0, "nothing on the bar while it recharges")
		for i in 130:
			await get_tree().physics_frame


## Who is in the way of the bird comes along.
func _carry() -> void:
	_place(4.0)
	var me := arena.fighters[0]
	var v := arena.fighters[1]
	var from := v.global_position
	var held := 0
	_cast(2)
	for i in 36:
		await get_tree().physics_frame
		held += 1 if v.state == Fighter.S.HELD and v.held_by == me else 0
	_say(held > 15 and v.global_position.distance_to(from) > 4.0, "bird: held for %d frames, carried %.1f m" % [held, v.global_position.distance_to(from)])
	for i in 60:
		await get_tree().physics_frame
	_say(v.state != Fighter.S.HELD and me.body.visible, "bird: let go, and he is himself again")


## Half damage during the ultimate, all of it again afterwards, also when it is cut short.
func _tough() -> void:
	var me := arena.fighters[0]
	for short in 2:
		_place(9.0)
		_cast(3)
		for i in 60:
			await get_tree().physics_frame
		_say(me.stat("taken") == 0.5, "ult: takes %.2f of it" % me.stat("taken"))
		if short:
			me.stop_cast()
		for i in 5 if short else 320:
			await get_tree().physics_frame
		_say(me.stat("taken") == 1.0, "and %.2f afterwards" % me.stat("taken"))


func _film(folder: String) -> void:
	var c := Camera3D.new()
	add_child(c)
	c.fov = 60
	c.make_current()
	var only: String = Game.args.get("only", "")
	# [name, button, how far off the other one is, seconds, pictures a second]
	for t: Array in [["intro", -1, 6.0, 3.0, 8.0], ["cut", 0, 2.2, 0.7, 20.0], ["cleave", 10, 2.4, 0.8, 16.0], ["sword", 1, 8.0, 1.3, 12.0], ["fall", 13, 8.0, 2.0, 7.5], ["bird", 2, 7.0, 1.0, 14.0], ["nines", 4, 4.0, 1.7, 12.0], ["lines", 5, 8.0, 1.2, 12.0], ["ult", 3, 5.0, 6.3, 4.0], ["dodge", 11, 9.0, 0.5, 20.0], ["gun", 1, 8.0, 0.6, 16.0], ["hit", 12, 2.2, 0.8, 18.0]]:
		if only != "" and t[0] not in only.split(","):
			continue
		for from: String in ["side", "own"] + (["theirs"] if t[1] in [1, 13] else []):
			arena.phase = Arena.Phase.FIGHT if t[1] >= 0 else Arena.Phase.INTRO
			_place(t[2])
			for i in 40:
				await get_tree().physics_frame
				_look(c, from, t)
			match t[1]:
				-1: arena.announced.emit("3", Color.WHITE)
				10: _cast(0, 2)
				11: arena.show_dodge.rpc(0, Vector3(1, 0, 0))
				12: arena.fighters[0].take({"a": 1, "v": 0, "d": 8.0, "hp": 80.0, "s": 0.06, "l": false, "k": Vector3(0, 0, 4), "st": 0.4})
				13:
					arena.fighters[0].intent.held = Intent.SPECIAL
					_cast(1)
				_: _cast(t[1])
			var next := 0.0
			var shots: Array[Image] = []
			for i in int(float(t[3]) * 60.0):
				await get_tree().physics_frame
				_look(c, from, t)
				if t[1] == 13 and i in [12, 24, 40]:
					arena.fighters[0].intent.yaw = 0.9 if i == 24 else 0.0
					arena.fighters[0].intent.held = 0 if i == 40 else Intent.SPECIAL
				if i / 60.0 >= next:
					next += 1.0 / t[4]
					await RenderingServer.frame_post_draw
					var img := get_viewport().get_texture().get_image()
					img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
					img.convert(Image.FORMAT_RGB8)
					shots.append(img)
			var sheet := Image.create(480 * 5, 270 * ceili(shots.size() / 5.0), false, Image.FORMAT_RGB8)
			for i in shots.size():
				sheet.blit_rect(shots[i], Rect2i(0, 0, 480, 270), Vector2i(i % 5 * 480, i / 5 * 270))
			sheet.save_png("%s/%s_%s.png" % [folder, t[0], from])
			print("FILM ", t[0], " ", from)


func _look(c: Camera3D, from: String, t: Array) -> void:
	c.cull_mask = Body.eyes(1 if from == "theirs" else 0)
	var at := arena.fighters[0].global_position
	if from == "own":
		c.look_at_from_position(at + Vector3(0.8, 2.5, 4.6), at + Vector3(0, 1.3, -8))
	elif t[0] == "gun":
		c.look_at_from_position(at + (Vector3(-1.7, 2.1, -1.5) if from == "side" else Vector3(0.6, 2.5, -2.2)), at + Vector3(-0.1, 1.95, -0.8))
	elif from == "theirs":
		at = arena.fighters[1].global_position
		c.look_at_from_position(at + Vector3(-5.5, 3.2, 6.5), at + Vector3(0, 1.6, 0))
	else:
		var far := 5.0 if t[1] in [0, 10] else 11.0 if t[1] == 3 else 6.5
		at = Vector3(0, at.y, -t[2] * 0.4 + (14.0 if Game.rules.map == "square_one" else 4.0))
		c.look_at_from_position(at + Vector3(-far * 0.8, far * 0.38, far * 0.45), at + Vector3(0, 1.1, 0))


## --film=folder --only=bar: the violet part of the health bar, as he sees it and as an enemy does.
func _bar(folder: String) -> void:
	arena.phase = Arena.Phase.FIGHT
	_place(5.0)
	arena.fighters[1].intent.yaw = PI
	for i in 2:
		var view := View.new()
		add_child(view)
		view.setup(arena, arena.fighters[i])
		view.size = Vector2(get_viewport().get_visible_rect().size)
		arena.fighters[0].cooldowns.fill(0.0)
		arena.set_health.rpc(0, 90.0)
		await get_tree().physics_frame
		await get_tree().physics_frame
		arena.set_health.rpc(0, 45.0)
		for k in 40:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/bar_%d.png" % [folder, i])
		view.queue_free()
