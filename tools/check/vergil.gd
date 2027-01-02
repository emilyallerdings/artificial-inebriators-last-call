extends "res://tools/check/flow.gd"
## Vergil's moves, one rule after another. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/vergil.tscn -- --nosteam [--only=parry,dash,cuts,rise,line,drink,hour,chair,bots]     add --out=folder without --headless for pictures

const Vergil := preload("res://src/roster/vergil.gd")
const Raider := preload("res://src/roster/parts/raider.gd")

var out := ""
var cam: Camera3D
var w: Fighter ## A third one, further off.


func shot(what: String, from := Vector3(3.0, 1.7, -3.4), high := 0.9) -> void:
	if out == "":
		return
	cam.look_at_from_position(a.global_position + from, a.global_position + Vector3(0, high, 0))
	cam.reset_physics_interpolation()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/vergil_%s.png" % [out, what])


func clean() -> void:
	for f in arena.fighters:
		f.stop_cast()
		f.mem.clear()
		f.intent.set_buttons(0)
		f.intent.move = Vector3.ZERO
	await fresh()
	w.global_position = Vector3(30, 0.1, 30)
	a.intent.yaw = 0.0
	a.intent.pitch = 0.0
	a.facing = 0.0
	v.intent.yaw = PI
	await ticks(14)


func does(slot: int, step := 0, at := 1) -> void:
	arena.cast_move.rpc(0, slot, step, a.global_position, a.intent.yaw, a.intent.pitch, at, 5)


func hit_him(o: Dictionary, slot := 1) -> float:
	var was := a.health
	arena.report_hit(v, a, {"dmg": 10.0, "knock": 18.0}.merged(o, true), a.global_position - v.global_position, slot)
	await ticks(1)
	return was - a.health


func _parry() -> void:
	await clean()
	var at := a.global_position
	say("standing still: a blow does 1", await hit_him({}) == 1.0 and a.state == Fighter.S.FREE)
	await shot("parry")
	say("...nor does a shot, nor an ultimate, one after another", await hit_him({"melee": false}) == 1.0 and await hit_him({"dmg": 40.0}, 3) == 1.0 and await hit_him({"dmg": 0.5}) == 0.5)
	await ticks(6)
	say("...and he stays where he is, unhurt by what came with it", a.global_position.distance_to(at) < 0.05 and a.state == Fighter.S.FREE, a.global_position.distance_to(at))
	say("...no buff gets on him", await hit_him({"buff": ["burn", 2.0, {}]}) == 1.0 and not a.has_buff("burn"))
	v.global_position = Vector3(0, 0.1, -3)
	v.intent.yaw = PI
	v.def = Game.def("trickshot")
	var c := Cast.new()
	c.f = v
	c.arena = arena
	c.move = Move.new("x")
	var s: Shot = arena.add_shot(c, "t:1", {"dmg": 12.0, "speed": 40.0, "from": v.center(), "dir": a.center() - v.center()})
	var was := a.health
	await ticks(40)
	say("a shot in flight is stopped", was - a.health == 1.0 and not is_instance_valid(s), was - a.health)
	v.def = Game.def("zangief")
	await clean()
	say("a grab gets through", await hit_him({"hold": 0.5, "dmg": 3.0}) == 3.0 and a.state == Fighter.S.HELD, a.state)
	await clean()
	say("what burns gets through", await hit_him({"quiet": true, "dmg": 3.0}) == 3.0)
	await clean()
	a.intent.move = Vector3.RIGHT
	await ticks(20)
	say("walking: hit", await hit_him({}) == 10.0)
	await clean()
	does(0)
	await ticks(1)
	say("attacking: hit", await hit_him({}) == 10.0)
	await clean()
	a.global_position.y = 4.0
	a.velocity = Vector3.ZERO
	await ticks(3)
	say("in the air: hit", await hit_him({}) == 10.0)


func _dash() -> void:
	await clean()
	a.intent.move = Vector3.RIGHT
	var at := a.global_position
	await ticks(60)
	var walked := a.global_position.distance_to(at)
	say("a gentle pace", walked > 3.1 and walked < 3.9, walked)
	await shot("walks")
	a.intent.move = Vector3.ZERO
	await clean()
	at = a.global_position
	a.intent.move = Vector3.LEFT
	a.intent.set_buttons(Intent.DODGE)
	await ticks(1)
	a.intent.set_buttons(0)
	a.intent.move = Vector3.ZERO
	await ticks(1)
	say("the dash: there at once", absf(a.global_position.distance_to(at) - Vergil.BLINK) < 0.3 and a.dodge_t <= 0.0, a.global_position.distance_to(at))
	await ticks(2)
	await shot("blink", Vector3(6.0, 2.2, -5.0))
	say("...and then it recharges", a.dodge_wait > 1.0, a.dodge_wait)
	# A teleport is still a dash to a baby zombie that hangs on to him.
	await clean()
	var imp := Thing.new()
	imp.look = Node3D.new()
	for side in ["l", "r"]:
		var arm := Node3D.new()
		arm.name = "arm_" + side
		imp.look.add_child(arm)
	imp.add_child(imp.look)
	imp.cast = Cast.new()
	imp.cast.f = w
	imp.cast.arena = arena
	arena.add_child(imp)
	imp.set_physics_process(false)
	w.set_meta("raider", imp)
	for wait: int in [150, 80]:
		Raider.grab(imp, a)
		var seen := 0
		for i in wait + 20:
			if i in [5, 5 + wait]:
				arena.show_dodge.rpc(0, Vector3.RIGHT if i == 5 else Vector3.LEFT)
			imp.age += 1.0 / 60.0
			imp.mem.bite = 9.0
			Raider._hangs(imp, a, 1.0 / 60.0)
			seen = maxi(seen, imp.mem.dashes.size())
			await ticks(1)
			if imp.mem.get("on") == null:
				break
		if wait == 150:
			say("a zombie on him: two slow dashes don't help", imp.mem.get("on") == a and seen == 2, seen)
		else:
			say("...two quick ones do", imp.mem.get("on") == null)
	imp.queue_free()
	await clean()
	a.global_position = Vector3(0, 0.1, 0)
	for i in 10:
		arena.show_dodge.rpc(0, Vector3.RIGHT)
		await ticks(1)
	await ticks(60)
	say("never through a wall or into one", a.alive() and not a.test_move(a.global_transform, Vector3.ZERO), a.global_position)


func _cuts() -> void:
	await clean()
	a.global_position = Vector3(0, 0.1, 5)
	await ticks(12)
	var seen := []
	var hurt := []
	var was := v.health
	var t := 0
	a.intent.assist = 5.0
	while seen.size() < 7 and t < 200:
		a.intent.set_buttons(Intent.ATTACK if t % 4 < 2 else 0) # Pressed again and again.
		v.safe = 0.0
		await ticks(1)
		t += 1
		if a.cast and (seen.is_empty() or a.cast.id != seen[-1]):
			seen.append(a.cast.id)
			hurt.append(was - v.health)
		if seen.size() == 3 and out != "" and a.cast and a.cast.t > 0.07 and not has_meta("cut"):
			set_meta("cut", true)
			await shot("cut")
	a.intent.set_buttons(0)
	await ticks(16)
	hurt.append(was - v.health)
	say("seven steps in a row, all of them hit", is_equal_approx(was - v.health, 27.0), hurt)
	say("...quickly", t < 130, t / 60.0)
	say("...he went along", a.global_position.distance_to(v.global_position) < 3.4, a.global_position.distance_to(v.global_position))
	await clean()
	a.global_position = Vector3(0, 5, 1.6)
	v.global_position = Vector3(0, 5, 0)
	a.velocity = Vector3.ZERO
	v.velocity = Vector3.ZERO
	does(0)
	await ticks(8)
	var high := Vector2(a.global_position.y, v.global_position.y)
	await ticks(50)
	say("neither falls for a second after a hit", absf(a.global_position.y - high.x) < 0.1 and absf(v.global_position.y - high.y) < 0.1, [high, a.global_position.y, v.global_position.y])
	await shot("afloat", Vector3(4.0, 1.0, -3.0), 0.8)
	await ticks(40)
	say("...then both do", a.global_position.y < high.x - 0.5 and v.global_position.y < high.y - 0.5, [a.global_position.y, v.global_position.y])
	await clean()
	a.global_position = Vector3(0, 0.1, 9)
	does(0)
	await ticks(10)
	say("a miss keeps nobody up", not a.has_buff("afloat") and not v.has_buff("afloat"))


func _rise() -> void:
	await clean()
	a.intent.set_buttons(Intent.ATTACK)
	var at := -1
	var was := v.health
	var early := 0.0 ## What he did before.
	for i in 50:
		await ticks(1)
		a.intent.set_buttons(Intent.ATTACK)
		if a.cast and a.cast.step >= Vergil.LAUNCH:
			at = i + 1
			break
		early = was - v.health
	say("held for half a second: the other cut", at >= 29 and at <= 33, at)
	say("...and no cut before it", early == 0.0, early)
	var top := Vector2.ZERO
	var gap := 0.0
	for i in 60:
		await ticks(1)
		top = top.max(Vector2(a.global_position.y, v.global_position.y))
		if i == 32:
			gap = absf(a.global_position.y - v.global_position.y)
			await shot("rise", Vector3(5.0, 0.6, -4.0), 0.6)
	say("it launches them and he goes up along with them", top.x > 2.0 and top.y > 2.0 and gap < 0.8, [top, gap])
	say("...and both stay there", a.global_position.y > top.x - 0.5 and v.global_position.y > top.y - 0.5, [a.global_position.y, v.global_position.y])
	var id := a.cast.id if a.cast else 0
	await ticks(60)
	say("...holding on doesn't start it again", a.cast == null or a.cast.id == id)
	a.intent.set_buttons(0)
	await clean()
	a.intent.set_buttons(Intent.ATTACK)
	await ticks(4)
	a.intent.set_buttons(0)
	await ticks(40)
	say("a tap is only a cut", a.cast == null and v.global_position.y < 0.5)
	await clean()
	was = v.health
	a.intent.set_buttons(Intent.ATTACK)
	await ticks(18)
	var waits := a.cast != null and v.health == was and a.body.clip == Vergil._charge
	a.intent.set_buttons(0)
	await ticks(6)
	say("let go halfway: he gathers himself, and then it is a cut", waits and is_equal_approx(was - v.health, 3.0), [waits, was - v.health])
	await ticks(80)
	say("...and the sword is home again", a.get_meta("home").visible and not a.get_meta("saber").visible and is_equal_approx(a.get_meta("home").position.z, -0.09))
	# Again and again: every time it is held for half a second.
	await clean()
	var ups := []
	for i in 5:
		var id_was := a.cast.id if a.cast else 0
		a.intent.set_buttons(Intent.ATTACK)
		for k in 36:
			await ticks(1)
			a.intent.set_buttons(Intent.ATTACK)
			if a.cast and a.cast.step >= Vergil.LAUNCH and a.cast.id != id_was:
				ups.append(k + 1)
				break
		a.intent.set_buttons(0)
		await ticks(2)
	say("no cooldown: five times in a row", ups.size() == 5 and ups.min() >= 29 and ups.max() <= 33, ups)
	await clean()
	a.intent.set_buttons(Intent.ATTACK)
	await ticks(20)
	arena.report_hit(v, a, {"dmg": 1.0, "knock": 5.0, "stun": 0.5}, Vector3.BACK, 1)
	await ticks(1)
	var reeled := a.state == Fighter.S.HURT
	var waited := 0
	while waited < 60 and not (a.cast and a.cast.step >= Vergil.LAUNCH):
		a.intent.set_buttons(Intent.ATTACK)
		await ticks(1)
		waited += 1
	say("staggered while holding: it comes as soon as he can", reeled and waited >= 20 and waited <= 36, [reeled, waited])
	a.intent.set_buttons(0)
	# Nobody is held up there for good: a jump gets them out between two of them.
	await clean()
	v.health = v.def.max_health()
	var got_out := 0
	var lost := 0.0
	for i in 150:
		a.intent.set_buttons(Intent.ATTACK if i % 33 else 0)
		v.intent.set_buttons(Intent.JUMP if i % 4 == 0 and v.state == Fighter.S.LAUNCHED else 0)
		await ticks(1)
		if got_out == 0 and v.state == Fighter.S.FREE and v.safe > 0.0 and v.velocity.y > 2.0:
			got_out = i
			lost = v.def.max_health() - v.health
	say("...and whoever it hits can jump out before the third one", got_out > 0 and lost == 2.0 * Vergil.RISE, [got_out, lost])
	a.intent.set_buttons(0)
	v.intent.set_buttons(0)
	await ticks(20) # Until the last jump is forgotten.
	# Whoever hangs up there can't walk about on the air, but can jump or dash out of it, and then falls.
	for how: String in ["walk", "jump", "dash"]:
		await clean()
		v.health = v.def.max_health() # Whoever is hurt flies higher.
		does(0, Vergil.LAUNCH)
		await ticks(14)
		var from := v.global_position
		var far := 0.0
		var drift := 0.0 ## While stunned.
		var stunned := 14
		var fastest := 0.0
		v.intent.move = Vector3.RIGHT
		for i in 76:
			if how != "walk" and i in [14, 40]: # The first one is too early.
				v.intent.set_buttons(Intent.JUMP if how == "jump" else Intent.DODGE)
			await ticks(1)
			v.intent.set_buttons(0)
			if v.state == Fighter.S.LAUNCHED:
				stunned += 1
				drift = maxf(drift, ((v.global_position - from) * Vector3(1, 0, 1)).length())
			elif how == "walk":
				fastest = maxf(fastest, Vector2(v.velocity.x, v.velocity.z).length())
			far = maxf(far, ((v.global_position - from) * Vector3(1, 0, 1)).length())
		if how == "walk":
			say("launched: straight up", drift < 0.02 and v.global_position.y > 2.0, [drift, v.global_position.y])
			say("...stunned 0.3 s longer", stunned >= 60 and stunned <= 74, stunned / 60.0)
			say("...then half speed up there", absf(fastest - v.def.speed * 0.5) < 0.1, [fastest, v.def.speed])
			await ticks(20)
			say("...and on the way down", v.velocity.y < -1.0 and absf(v.velocity.x - v.def.speed * 0.5) < 0.1, v.velocity)
			await ticks(26)
			say("...and all of it once they stand", v.grounded() and absf(v.velocity.x - v.def.speed) < 0.1, v.velocity)
		else:
			say("...a %s gets them out of it, but not before" % how, stunned >= 38 and stunned <= 56 and far > 0.5 and not v.has_buff("afloat") and v.velocity.y < -3.0, [far, v.velocity.y, stunned])
	await clean()
	does(0, Vergil.LAUNCH)
	await ticks(45)
	arena.report_hit(a, v, {"dmg": 5.0, "knock": 20.0, "melee": false}, Vector3.RIGHT, 1)
	await ticks(2)
	say("...so does a blow that sends them flying", v.state == Fighter.S.LAUNCHED and v.velocity.x > 10.0 and not v.has_buff("afloat"), v.velocity)
	await clean()
	does(0)
	await ticks(30)
	var stood := v.global_position
	v.intent.move = Vector3.RIGHT
	await ticks(20)
	say("cut on the ground: they can walk", v.global_position.distance_to(stood) > 0.8, v.global_position.distance_to(stood))
	v.intent.move = Vector3.ZERO


func _line() -> void:
	await clean()
	a.global_position = Vector3(0, 0.1, 6)
	v.global_position = Vector3(0, 0.1, 1)
	w.global_position = Vector3(0, 0.1, -6)
	await ticks(12)
	var was := [v.health, w.health]
	does(2)
	await ticks(12)
	await shot("line", Vector3(7.0, 2.4, -1.0))
	await ticks(6)
	say("everybody on the line is hurt", v.health == was[0] - 14.0 and w.health == was[1] - 14.0, [was[0] - v.health, was[1] - w.health])
	say("...and he is next to the furthest", a.global_position.distance_to(w.global_position) < 2.4 and a.global_position.distance_to(w.global_position) > 0.7, a.global_position.distance_to(w.global_position))
	await clean()
	a.global_position = Vector3(0, 0.1, 6)
	v.global_position = Vector3(8, 0.1, 0)
	await ticks(12)
	does(2)
	await ticks(30)
	say("nobody hit: he stays", a.global_position.distance_to(Vector3(0, 0, 6)) < 0.6, a.global_position)


func _drinks() -> void:
	await clean()
	v.global_position = Vector3(0, 0.1, -12)
	arena.show_dodge.rpc(0, Vector3.LEFT)
	a.dodge_wait = Fighter.DODGE_EVERY
	var plain := 0
	while a.dodge_wait > 0.0 and plain < 200:
		await ticks(1)
		plain += 1
	does(5)
	await ticks(24)
	await shot("opens", Vector3(0.9, 1.7, -2.0), 1.4)
	await ticks(24)
	await shot("drink", Vector3(0.9, 1.7, -2.0), 1.4)
	await shot("drink_side", Vector3(2.0, 1.7, -0.3), 1.4)
	say("the can is only out while he drinks", a.get_meta("can").visible)
	say("this is power", Sfx.talking(a))
	await ticks(15)
	a.dodge_wait = Fighter.DODGE_EVERY
	var fast := 0
	while a.dodge_wait > 0.0 and fast < 200:
		await ticks(1)
		fast += 1
	say("dashes come back in half the time", absf(plain * 0.5 - fast) <= 1.0, [plain, fast])
	await ticks(60)
	say("...can gone", not a.get_meta("can").visible)
	await ticks(410)
	var on := a.has_buff(Vergil.BUZZ)
	await ticks(110)
	say("...for ten seconds", on and not a.has_buff(Vergil.BUZZ))


func _hour() -> void:
	await clean()
	v.global_position = Vector3(0, 0.1, -3)
	w.global_position = Vector3(4, 0.1, 3)
	await ticks(12)
	var was := [v.health, w.health]
	does(4)
	await ticks(1)
	say("you shall die", Sfx.talking(a))
	if out != "":
		await ticks(22)
		await shot("kneel", Vector3(2.6, 1.2, -2.6), 0.6)
	var opened := -1
	var left_was := 0.0
	var busy := []
	var landed := -1
	var free := [-1, -1]
	var moved := 0.0
	var at := []
	for i in 130:
		if i == 24: # In the middle of something.
			arena.cast_move.rpc(2, 5, 0, w.global_position, 0.0, 0.0, 0, 5)
			arena.cast_move.rpc(1, 1, 0, v.global_position, 0.0, 0.0, 0, 5)
			busy = [v.cast, w.cast]
		for f: Fighter in [v, w]:
			f.intent.move = Vector3.RIGHT if opened >= 0 else Vector3.ZERO
			f.intent.set_buttons(Intent.DODGE | Intent.JUMP if i % 4 == 0 and opened >= 0 else 0)
		await ticks(1)
		if opened < 0 and v.has_buff("judged"):
			opened = i
			say("half a second of warning", absi(i - 30) <= 2 or out != "", i / 60.0)
			say("...then nothing hurts him", await hit_him({"dmg": 30.0}, 3) == 0.0)
			left_was = arena.left
			arena._back[7] = 50.0 # Somebody on their way back.
			at = [v.global_position, w.global_position, v.dashes, w.dashes]
			say("the dome opens: time stops for everybody, and nobody loses what they were doing", w.has_buff("judged") and w.cast != null and v.cast != null and w.cast == busy[1] and v.cast == busy[0] and not a.body.visible)
			say("...without any damage yet", v.health == was[0] and w.health == was[1])
		if opened < 0:
			continue
		if i == opened + 20:
			await shot("hour", Vector3(9.0, 6.0, 9.0), 0.5)
		if i == opened + 45:
			say("back, and the blade goes home", a.body.visible)
			await shot("sheathe", Vector3(-2.2, 1.0, 0.9), 0.7)
		if i == opened + 55:
			say("...the clock and the way back wait as well", arena.left == left_was and arena._back[7] == 50.0, [left_was - arena.left, arena._back[7]])
		if landed < 0 and v.health < was[0]:
			landed = i
			say("...after a second all of it lands at once", absi(i - opened - 60) <= 4 and was[0] - v.health == 20.0 and was[1] - w.health == 20.0, [(i - opened) / 60.0, was[0] - v.health, was[1] - w.health])
		if landed < 0:
			moved = maxf(moved, maxf(v.global_position.distance_to(at[0]), w.global_position.distance_to(at[1])))
		for k in 2:
			var f: Fighter = [v, w][k]
			if free[k] < 0 and (f.dashes > at[2 + k] or f.global_position.distance_to(at[k]) > 0.1):
				free[k] = i
	for f in [v, w]:
		f.intent.move = Vector3.ZERO
		f.intent.set_buttons(0)
	say("...nobody moved until then, and then they can again", moved < 0.1 and free.min() >= opened + 55 and free.max() <= opened + 70, [moved, free[0] - opened, free[1] - opened])
	say("...and go on afterwards", arena.left < left_was and arena._back[7] < 50.0)
	arena._back.erase(7)
	say("...and no more damage after it", was[0] - v.health == 20.0 and was[1] - w.health == 20.0)
	# Nobody presses anything: every kind of move goes on from where it was, the cuts don't end it either.
	var kept := []
	for slot: int in [0, 1, 2, 4, 5, 3]:
		await clean()
		v.global_position = Vector3(0, 0.1, -6)
		w.global_position = Vector3(6, 0.1, 2)
		await ticks(3)
		does(4)
		await ticks(26)
		arena.cast_move.rpc(1, slot, 0, v.global_position, PI, 0.0, -1, 5)
		var c := v.cast
		var n := 0
		while not v.flag("stopped") and n < 20:
			await ticks(1)
			n += 1
		var t := c.t
		var hp := v.health
		while v.flag("stopped") and n < 120:
			await ticks(1)
			n += 1
		await ticks(2)
		kept.append([slot, v.cast == c, snappedf(c.t - t, 0.01), hp - v.health])
	say("no move of his is ended, they only wait", kept.all(func(k: Array) -> bool: return k[1] and k[2] < 0.1 and k[3] > 0.0), kept)
	await clean()
	v.global_position = Vector3(0, 0.1, -3)
	w.global_position = Vector3(0, 0.1, -18)
	await ticks(5)
	was = [v.health, w.health]
	does(4)
	await ticks(50)
	say("outside the dome: time stands still too", v.has_buff("judged") and w.has_buff("judged") and w.flag("stopped") and not a.flag("stopped"))
	v.global_position = Vector3(0, 0.1, -18) # One is taken out of the dome, one comes in.
	w.global_position = Vector3(3, 0.1, -6)
	await ticks(5)
	say("out of the dome: not marked, in it: marked", not v.has_buff("hour0") and w.has_buff("hour0"))
	await ticks(50)
	say("...the cuts only land inside", v.health == was[0] and was[1] - w.health == 20.0 and not w.has_buff("hour0"), [was[0] - v.health, was[1] - w.health])
	await clean()
	v.global_position = Vector3(0, 0.1, -3)
	was = [v.health, w.health]
	does(4)
	await ticks(50)
	a.safe = 0.0
	a.stop_cast()
	await ticks(12)
	say("stopped half way: time goes on at once", not v.has_buff("judged") and not arena.time_stands_still() and v.state == Fighter.S.FREE)
	await ticks(100)
	say("...no cuts, and he can be seen", v.health == was[0] and a.body.visible, was[0] - v.health)


func songs() -> int:
	return a.get_children().filter(func(p: Node) -> bool: return p is AudioStreamPlayer3D and p.bus == &"MusicLoud").size()


func _chair() -> void:
	await clean()
	v.global_position = Vector3(0, 0.1, -5)
	w.global_position = Vector3(4, 0.1, 4)
	await ticks(12)
	a.ult = 100.0
	var spot := a.global_position
	var was := [v.health, w.health]
	does(3)
	await ticks(50)
	var from := [v.global_position, w.global_position]
	var song: AudioStreamPlayer3D = a.cast.data.get("song")
	say("his song is on", song != null and song.playing)
	say("no storm in the first second", v.health == was[0] and (from[0] as Vector3).distance_to(Vector3(0, 0, -5)) < 0.3)
	await shot("sits", Vector3(2.0, 1.5, -2.6), 0.7)
	await shot("sits_side", Vector3(3.0, 1.2, 0.2), 0.7)
	await ticks(70)
	say("the storm takes everybody the way his back is turned", v.global_position.z > from[0].z + 2.0 and w.global_position.z > from[1].z + 2.0, [v.global_position - from[0], w.global_position - from[1]])
	await shot("storm", Vector3(5.0, 3.4, 8.0), 1.0)
	await ticks(17)
	await shot("storm2", Vector3(-7.0, 2.2, 11.0), 3.0)
	v.global_position = a.global_position + Vector3(1.2, 0, -0.6)
	arena.report_hit(v, a, {"dmg": 10.0, "knock": 30.0, "hold": 1.0}, Vector3.LEFT, 1)
	a.intent.set_buttons(Intent.JUMP | Intent.DODGE)
	a.intent.move = Vector3.RIGHT
	await ticks(20)
	a.intent.set_buttons(0)
	say("nothing moves him: no blow, no grab, not he himself", a.global_position.distance_to(spot) < 0.02 and a.ulting() and a.health < a.def.max_health(), [a.global_position.distance_to(spot), a.health])
	a.intent.move = Vector3.ZERO
	for i in 60:
		for f in [v, w]:
			f.global_position = Vector3(5, 0.1, -5)
		await ticks(12)
	say("thirteen seconds of it: 50.0 in all", absf(was[0] - v.health - 50.0) < 0.01 and absf(was[1] - w.health - 50.0) < 0.01, [was[0] - v.health, was[1] - w.health])
	await ticks(30)
	var there := v.global_position
	await ticks(30)
	say("over: no push, no chair, no buff", v.global_position.distance_to(there) < 0.05 and a.cast == null and not a.has_buff("seated"))
	await clean()
	was = [v.health]
	does(3)
	await ticks(120)
	song = a.cast.data.song
	arena.punish(a)
	await ticks(3)
	say("...and ends with him", not is_instance_valid(song))
	was = [v.health]
	await ticks(90)
	say("it ends with him", v.health == was[0])
	say("and so does the song", songs() == 0, songs())


## Film strips of the string, the charge and the upward cut, from the side. Only with --only=film and --out.
func _film() -> void:
	var was := v.def.max_health()
	for what: String in ["string", "rise", "quarter", "behind", "away", "walks"]:
		if Game.args.has("film") and Game.args.film != what:
			continue
		await clean()
		v.health = was
		a.global_position = Vector3(0, 0.05, 1.5)
		await ticks(20)
		var n := 0
		for i in (110 if what in ["string", "quarter"] else 84):
			if what in ["string", "quarter"]:
				a.intent.set_buttons(Intent.ATTACK if i % 4 < 2 else 0)
			else:
				a.intent.set_buttons(Intent.ATTACK if i < (4 if what == "away" else 60) else 0)
			a.intent.move = Vector3.RIGHT if what == "walks" else Vector3.ZERO
			v.safe = 0.0
			await ticks(1)
			if i % (2 if what in ["string", "quarter"] else 3) != 0:
				continue
			var at := a.global_position
			cam.look_at_from_position(at + {"string": Vector3(4.2, 1.5, 0.2), "rise": Vector3(3.4, 1.4, -1.6), "quarter": Vector3(2.4, 1.7, 3.2), "behind": Vector3(0.9, 2.1, 3.9), "away": Vector3(-1.6, 1.4, -2.8), "walks": Vector3(1.2, 1.6, -3.4)}[what], at + Vector3(0, 1.0, -0.5))
			cam.reset_physics_interpolation()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [out, what, n])
			n += 1
		a.intent.set_buttons(0)
		a.intent.move = Vector3.ZERO


func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="):
			out = x.trim_prefix("--out=")
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "training_ring", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "vergil"), Game.seat(Game.Kind.BOT, "zangief"), Game.seat(Game.Kind.BOT, "steve")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.begin()
	a = arena.fighters[0]
	v = arena.fighters[1]
	w = arena.fighters[2]
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 45
	if out != "":
		cam.make_current()
	await ticks(60)
	await clean()
	await shot("stands")
	await shot("side", Vector3(-3.4, 1.4, -0.6))
	await shot("back", Vector3(-2.4, 1.8, 3.0))
	var all := {"parry": _parry, "dash": _dash, "cuts": _cuts, "rise": _rise, "line": _line, "drink": _drinks, "hour": _hour, "chair": _chair}
	var only := str(Game.args.get("only", "")).split(",", false)
	if "film" in only and out != "":
		await _film()
	for k: String in all:
		if only.is_empty() or k in only:
			await all[k].call()
	get_tree().quit()
