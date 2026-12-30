extends "res://tools/check/jet_hammer.gd"
## Dedede's Inhale: from how far it gets people, that they are inside and out of reach, come out as a star, hit others with it and are themselves again. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/inhale.tscn -- --nosteam
## With pictures instead:  godot --path . res://tools/check/inhale.tscn -- --windowed --shy --nosteam --out=folder [--back]


func _numbers() -> void:
	for far: float in [2.5, 6.0, 9.0, 11.5]:
		await _one(far, 1.6)
	await _one(6.0, 9.0) # Never let go.
	for off: Array in [["too far away", way * 15.0], ["behind him", way * -4.0]]:
		_set_up(6.0)
		foe.global_position = home + off[1]
		await _wait(0.3)
		_go(2)
		await _wait(1.6)
		me.intent.held = 0
		await _wait(0.4)
		say("%s: nothing" % off[0], foe.health == foe.def.max_health() and me.cast == null and foe.global_position.distance_to(home + off[1]) < 0.5)
	# Walking meanwhile.
	for held: bool in [false, true]:
		_set_up(6.0)
		foe.global_position = home - way * 6.0
		await _wait(0.3)
		if held:
			_go(2)
			await _wait(0.4)
		me.intent.move = way
		await _wait(0.4)
		var speed := Vector2(me.velocity.x, me.velocity.z).length()
		me.intent.move = Vector3.ZERO
		me.intent.held = 0
		if held:
			say("walks at a quarter of his speed", absf(speed / me.def.speed - 0.25) < 0.02, "%.2f of %.2f m/s" % [speed, me.def.speed])
		await _wait(0.6)
	# Knocked out with somebody inside: they are free, visible and can be hit.
	_set_up(3.0)
	await _wait(0.3)
	_go(2)
	await _wait(0.9)
	var was := foe.has_buff("inside")
	arena.map_hit(me, 500.0, Vector3.UP * 5.0)
	await _wait(0.3)
	say("he is knocked out meanwhile: they are free", was and foe.body.visible and foe.buffs.is_empty() and foe.state != Fighter.S.HELD and foe.alive())
	me.intent.held = 0
	await _wait(3.2)
	# The star hits somebody else.
	var third := arena.fighters[2]
	_set_up(3.0)
	third.global_position = home + way * 17.0
	await _wait(0.3)
	_go(2)
	await _wait(1.0)
	me.intent.held = 0
	await _wait(2.4)
	say("the star hits somebody else", third.health < third.def.max_health(), "%.1f damage" % (third.def.max_health() - third.health))
	# Two at once.
	_set_up(3.0)
	third.global_position = home + way * 4.0 + way.cross(Vector3.UP)
	await _wait(0.3)
	_go(2)
	await _wait(1.0)
	var both := foe.has_buff("inside") and third.has_buff("inside")
	me.intent.held = 0
	await _wait(2.6)
	say("two at once", both and foe.body.visible and third.body.visible and foe.buffs.is_empty() and third.buffs.is_empty(), "%.1f m apart afterwards, %.1f and %.1f damage" % [foe.global_position.distance_to(third.global_position), foe.def.max_health() - foe.health, third.def.max_health() - third.health])
	# Into a wall.
	_set_up(3.0)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12, 8, 12)
	shape.shape = box
	wall.add_child(shape)
	add_child(wall)
	wall.look_at_from_position(home + way * 16.0 + Vector3.UP * 3.0, home + Vector3.UP * 3.0)
	await _wait(0.3)
	_go(2)
	await _wait(1.0)
	me.intent.held = 0
	var star := 0.0
	for i in 150:
		await get_tree().physics_frame
		star += 1.0 / 60.0 if foe.has_buff("starred") else 0.0
	var dealt := foe.def.max_health() - foe.health
	say("into a wall: over at once, and it hurts more", absf(dealt - 29.0) < 0.1 and star < 1.0 and foe.body.visible, "%.1f damage, a star for %.2f s" % [dealt, star])
	wall.queue_free()


func _one(far: float, held: float) -> void:
	_set_up(far)
	await _wait(0.3)
	_go(2)
	var t := 0.0
	var got := -1.0
	var out := -1.0
	var star := 0.0
	var before := 0.0
	var hidden := true
	var safe_there := true
	while t < 8.0 and (me.cast or foe.has_buff("starred")):
		if t >= held:
			me.intent.held = 0
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if foe.has_buff("inside"):
			if got < 0.0:
				got = t
			elif t > got + 0.1:
				hidden = hidden and not foe.body.visible
				safe_there = safe_there and foe.shut_in() == me.seat
		if foe.has_buff("starred"):
			if out < 0.0:
				out = t
			star += 1.0 / 60.0
			before = foe.def.max_health() - foe.health
	me.intent.held = 0
	await _wait(0.2)
	var dealt := foe.def.max_health() - foe.health
	var good := got > 0.0 and out > minf(held, 3.2) and out < held + 0.6 and hidden and safe_there and star > 0.9 and dealt - before > 10.0 and foe.body.visible and foe.buffs.is_empty() and not me.has_buff("full") and foe.state != Fighter.S.HELD
	say("from %.1f m, held for %.1f s" % [far, held], good, "swallowed after %.2f s, out after %.2f s, a star for %.2f s, %.1f damage, %.1f of it for turning back, %.1f m away" % [got, out, star, dealt, dealt - before, foe.global_position.distance_to(me.global_position)])
	await _wait(1.0)


func _pictures(a: Dictionary) -> void:
	var side := way.cross(Vector3.UP)
	var back := a.has("back")
	_set_up(9.0)
	await _wait(0.3)
	_go(2)
	me.intent.move = way
	var sheet := Image.create_empty(480 * 4, 360 * 6, false, Image.FORMAT_RGB8)
	for i in 24:
		await _wait(0.1)
		if i == 13:
			me.intent.held = 0
			me.intent.move = Vector3.ZERO
		if not back:
			cam.look_at_from_position(home + way * 4.5 + side * 9.5 + Vector3.UP * 2.6, home + way * 4.8 + Vector3.UP * 1.3)
		sheet.blit_rect(await _shot(side, back, back), Rect2i(0, 0, 480, 360), Vector2i(i % 4 * 480, i / 4 * 360))
	sheet.save_png("%s/inhale%s.png" % [a.out, "_back" if back else ""])
