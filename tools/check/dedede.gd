extends "res://tools/check/jet_hammer.gd"
## The rest of Dedede: how high the Super Dedede Jump goes, who gets flattened and who is thrown; what his Waddle Dee does and takes; how the spin of
## the Masked Dedede speeds up. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/dedede.tscn -- --nosteam
## With pictures instead:  godot --path . res://tools/check/dedede.tscn -- --windowed --shy --nosteam --out=folder [--back]


func _numbers() -> void:
	await _jump()
	await _mask()
	await _dee()


func _jump() -> void:
	var third := arena.fighters[2]
	_set_up(7.0)
	third.global_position = home + way * 7.0 + way.cross(Vector3.UP) * 3.4
	await _wait(0.3)
	_go(4)
	me.intent.held = 0
	var t := 0.0
	var top := 0.0
	var hit := 0.0
	while me.cast and t < 5.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		top = maxf(top, me.global_position.y - home.y)
		if hit == 0.0 and foe.health < foe.def.max_health():
			hit = t
			await _wait(0.1)
			t += 0.1
			say("right under him: flattened", foe.has_buff("flattened") and is_equal_approx(foe.stat("speed"), 0.5) and foe.state != Fighter.S.LAUNCHED, "%.1f damage after %.2f s" % [foe.def.max_health() - foe.health, hit])
			say("next to him: thrown, not flattened", third.state == Fighter.S.LAUNCHED and not third.has_buff("flattened"), "%.1f damage" % (third.def.max_health() - third.health))
	var flat := 0.0
	var low := foe.body.scale.y
	while foe.has_buff("flattened") and flat < 4.0:
		await get_tree().physics_frame
		flat += 1.0 / 60.0
	await _wait(0.4)
	say("flattened for three seconds", flat + t - hit > 2.9 and flat + t - hit < 3.3, "%.2f s" % (flat + t - hit))
	say("jump", top > 8.0 and low < 0.25 and absf(foe.body.scale.y - 1.0) < 0.02, "%.1f m high, over after %.2f s, body squashed to %.2f, now %.2f; third is %.1f m away" % [top, t, low, foe.body.scale.y, third.global_position.distance_to(me.global_position)])
	await _wait(0.6)


func _mask() -> void:
	_set_up(2.0)
	foe.health = 9000.0
	await _wait(0.3)
	_go(3)
	me.intent.held = 0
	var t := 0.0
	var was := foe.health
	var turned := 0.0
	var face := me.facing
	var list: Array[String] = []
	while me.cast and t < 8.0:
		if t < 4.2:
			foe.global_position = me.global_position + way * 2.0
		await get_tree().physics_frame
		t += 1.0 / 60.0
		turned += absf(angle_difference(face, me.facing))
		face = me.facing
		if foe.health < was:
			list.append("%.2f:%.1f" % [t, was - foe.health])
			was = foe.health
	say("mask", list.size() > 15 and t > 4.5, "%.2f s, %.0f times round, %.1f damage to somebody who never gets away; when and how much: %s" % [t, turned / TAU, 9000.0 - foe.health, ", ".join(list)])
	await _wait(1.0)


func _dee() -> void:
	const Dee := preload("res://src/roster/parts/waddle_dee.gd")
	_set_up(16.0)
	await _wait(0.3)
	say("ready before", me.can_use(5))
	_go(5)
	me.intent.held = 0
	await _wait(1.5)
	var th: Thing = Dee.all(me)[0] if not Dee.all(me).is_empty() else null
	say("there, and the next one takes a while", th != null and not me.can_use(5) and me.def.ready(me, 5), "%.1f m from him" % (th.global_position.distance_to(me.global_position) if th else -1.0))
	for i in 4:
		me.cooldowns[5] = 0.0
		say("room for number %d" % (i + 2), me.can_use(5))
		_go(5)
		me.intent.held = 0
		await _wait(0.7)
	me.cooldowns[5] = 0.0
	await _wait(1.5)
	var dees := Dee.all(me)
	var close := 99.0
	for x: Thing in dees:
		for y: Thing in dees:
			if x != y:
				close = minf(close, x.global_position.distance_to(y.global_position))
	say("five, side by side, and no sixth", dees.size() == 5 and not me.can_use(5) and close > 0.6, "%.2f m apart" % close)
	if Game.args.has("out"):
		return
	foe.global_position = me.global_position + way * 4.0
	foe.health = 100.0
	foe.safe = 0.0
	await _wait(1.0)
	var before := {}
	for x: Thing in dees:
		before[x] = x.mem.count
	var had := foe.health
	await _wait(3.4)
	say("all five get to poke", dees.all(func(x: Thing) -> bool: return x.mem.count > before[x]), "%.1f damage in 3.4 s, each blow %.1f" % [had - foe.health, Dee.DAMAGE])
	foe.global_position = home + way * 16.0
	dees[4].finish()
	await _wait(0.1)
	say("one of five gone: the next one takes a while", Dee.all(me).size() == 4 and me.cooldowns[5] > 5.0 and me.cooldowns[5] <= 6.0, "%.1f s" % me.cooldowns[5])
	for x: Thing in Dee.all(me):
		if x != th:
			x.finish()
	await _wait(0.1)
	me.intent.move = -way
	await _wait(1.2)
	me.intent.move = Vector3.ZERO
	await _wait(0.8)
	say("comes along", th.global_position.distance_to(me.global_position) < 2.2, "%.1f m from him, who walked %.1f m" % [th.global_position.distance_to(me.global_position), me.global_position.distance_to(home)])
	me.global_position = home + way * 14.0
	foe.global_position = home - way * 6.0
	await _wait(0.8)
	say("fetched when it is left behind", th.global_position.distance_to(me.global_position) < 2.5)
	me.global_position = home
	await _wait(0.6)
	foe.health = 100.0
	foe.global_position = home + way * 6.0
	await _wait(5.0)
	say("pokes whoever is near", foe.health < 100.0, "%.1f damage in 5 s, %.1f m from them" % [100.0 - foe.health, th.global_position.distance_to(foe.global_position)])
	# Their attacks hurt it.
	var hp := th.health
	for i in 6: # One of its pokes may come first and stop them.
		if th.health < hp:
			break
		foe.state = Fighter.S.FREE
		arena.cast_move.rpc(1, 0, 0, foe.global_position, atan2(-(th.global_position - foe.global_position).x, -(th.global_position - foe.global_position).z), 0.0, 0, 4242 + i)
		await _wait(0.8)
	say("attacks hurt it", th.health < hp, "%.1f of %.1f left" % [th.health, Dee.HEALTH])
	arena.whack(foe, th.global_position, 1.0, {"dmg": 200.0})
	await _wait(0.1)
	say("beaten: gone", Dee.all(me).is_empty())
	me.cooldowns[5] = 0.0
	_go(5)
	await _wait(0.5)
	var there := Dee.all(me).size() == 1
	arena.map_hit(me, 900.0, Vector3.UP)
	await _wait(0.3)
	say("gone with him", there and Dee.all(me).is_empty())


# --- Pictures --------------------------------------------------------------------------------------------------------

func _pictures(a: Dictionary) -> void:
	var side := way.cross(Vector3.UP)
	var back := a.has("back")
	var tag := "_back" if back else ""
	var third := arena.fighters[2]
	# The jump.
	_set_up(6.0)
	third.global_position = home + way * 6.0 + way.cross(Vector3.UP) * -3.0
	await _wait(0.3)
	_go(4)
	me.intent.held = 0
	var frames: Array[Image] = []
	Engine.time_scale = 0.2
	for x: float in [0.05, 0.12, 0.18, 0.22, 0.26, 0.32, 0.4, 0.55, 0.7, 0.8, 0.88, 0.95, 1.05, 1.15, 1.61, 1.64, 1.68, 1.74, 1.8, 1.9, 2.0, 2.1]:
		while me.cast and me.cast.t < x:
			await get_tree().process_frame
		if not back:
			cam.look_at_from_position(home + way * 4.0 + side * 12.0 + Vector3.UP * 3.4, home + way * 3.6 + Vector3.UP * (3.4 if x < 1.6 else 1.4))
		frames.append(await _shot(side, back, false))
	Engine.time_scale = 1.0
	for i in 6: # Flat, and themselves again.
		await _wait(0.3)
		cam.look_at_from_position(foe.global_position + side * 4.0 + way * 2.0 + Vector3.UP * 3.0, foe.global_position + Vector3.UP * 0.3)
		frames.append(await _shot(side, false, false))
	_save(frames, "%s/jump%s.png" % [a.out, tag])
	await _wait(1.0)
	# The Waddle Dee.
	_set_up(9.0)
	await _wait(0.3)
	_go(5)
	me.intent.held = 0
	frames = []
	for i in 20:
		await _wait(0.1 if i < 6 else 0.22)
		if i == 6:
			me.intent.move = side
		if i == 9:
			me.intent.move = Vector3.ZERO
			foe.global_position = me.global_position + way * 5.0
		if i == 16:
			arena.whack(foe, arena.things.values()[0].global_position, 1.0, {"dmg": 14.0})
		var th: Thing = arena.things.values()[0] if not arena.things.is_empty() else null
		var at := th.global_position if th else me.global_position
		if i < 12:
			cam.look_at_from_position(at + way * 3.0 + side * 1.6 + Vector3.UP * 1.5, at + Vector3.UP * 0.7)
		else:
			cam.look_at_from_position(at + side * 3.4 + Vector3.UP * 1.3, at + way * 0.5 + Vector3.UP * 0.7)
		frames.append(await _shot(side, back, false))
	_save(frames, "%s/dee%s.png" % [a.out, tag])
	await _dee()
	frames = []
	for i in 8:
		if i == 2:
			foe.health = 9000.0
			foe.global_position = me.global_position + way * 4.0
		cam.look_at_from_position(me.global_position + way * 6.0 + side * 3.5 + Vector3.UP * 3.0, me.global_position + way * 0.8 + Vector3.UP * 0.6)
		frames.append(await _shot(side, back, false))
		await _wait(0.35)
	_save(frames, "%s/five%s.png" % [a.out, tag])
	# The mask.
	_set_up(2.5)
	foe.health = 900.0
	await _wait(0.3)
	_go(3)
	me.intent.held = 0
	frames = []
	for i in 24:
		await _wait(0.235)
		if not back:
			cam.look_at_from_position(me.global_position + side * 8.0 + Vector3.UP * 2.6, me.global_position + Vector3.UP * 1.0)
		frames.append(await _shot(side, back, false))
	_save(frames, "%s/mask%s.png" % [a.out, tag])


func _save(frames: Array[Image], file: String) -> void:
	var sheet := Image.create_empty(480 * 4, 360 * ceili(frames.size() / 4.0), false, Image.FORMAT_RGB8)
	for i in frames.size():
		sheet.blit_rect(frames[i], Rect2i(0, 0, 480, 360), Vector2i(i % 4 * 480, i / 4 * 360))
	sheet.save_png(file)
