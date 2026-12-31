extends "res://tools/check/flow.gd"
## His punches in every direction, Star Grab with its punch, Star Finger that comes back as Time Skip, and JoJo Pose with its shield. Prints OK or BAD; with --out in a window it also takes pictures.
##   godot --headless --path . --fixed-fps 60 res://tools/check/jotaro.tscn -- --nosteam [--only=ora,grab,finger,pose,rush]
##   godot --path . --fixed-fps 60 res://tools/check/jotaro.tscn -- --nosteam --windowed --shy --out=folder

const EXACT := 1000000
var cam: Camera3D


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "training_ring", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "jotaro"), Game.seat(Game.Kind.BOT, "miku"), Game.seat(Game.Kind.BOT, "frank")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	a = arena.fighters[0]
	v = arena.fighters[1]
	arena.phase = Arena.Phase.FIGHT
	if Game.args.has("out"):
		cam = Camera3D.new()
		add_child(cam)
		cam.fov = 45
		cam.make_current()
	for what: String in str(Game.args.get("only", "ora,grab,finger,pose,rush")).split(","):
		await call("_" + what)
	print("DONE")
	get_tree().quit()


func anew(gap: float) -> void:
	for i in 3:
		arena._back.clear()
		arena.respawn(i, [Vector3(0, 0.1, 4.0), Vector3(0, 0.1, 4.0 - gap), Vector3(5.5, 0.1, 5.0)][i], 0.0)
	await ticks(40)
	for f in arena.fighters:
		f.safe = 0.0
		f.cooldowns.fill(0.0)


## As if the button were pressed.
func press(slot: int) -> bool:
	if not a.can_use(slot):
		return false
	arena.cast_move.rpc(0, slot, a.def.version(a, slot, 0), a.global_position, a.intent.yaw, 0.0, 1, 5)
	return true


func label() -> String:
	return a.def.pick(a, 2, 0).name


func shot(name_: String) -> void:
	if cam == null:
		return
	var way := Basis(Vector3.UP, a.facing) * Vector3.FORWARD
	for from: String in ["front", "side", "back"]:
		var at := a.global_position + (way * 4.2 + way.cross(Vector3.UP) * 1.6 if from == "front" else way.cross(Vector3.UP) * 4.6 if from == "side" else way * -4.0 + way.cross(Vector3.UP) * 0.8) + Vector3.UP * 1.7
		cam.look_at_from_position(at, a.global_position + Vector3.UP * 1.25)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [Game.args.out, name_, from])


## The punch goes where he aims, and he goes with it. How far that way he gets, and what somebody there takes.
func _ora() -> void:
	for t: Array in [["ahead", 0.0, 0.0], ["up", 0.0, 60.0], ["straight up", 0.0, 85.0], ["up in the air", 5.0, 45.0], ["level in the air", 5.0, 0.0], ["down from the air", 7.0, -60.0], ["on the floor, aiming down", 0.0, -40.0]]:
		await anew(30.0)
		a.global_position.y = 0.1 + t[1]
		a.velocity = Vector3.ZERO
		a.intent.yaw = 0.0
		a.intent.pitch = deg_to_rad(t[2])
		await ticks(1)
		var way := Vector3(0, sin(deg_to_rad(t[2])), -cos(deg_to_rad(t[2]))) if t[1] > 0.0 or t[2] > 0.0 else Vector3.FORWARD
		var from := a.global_position
		v.buff("still", 9.0, {"gravity": 0.0})
		v.velocity = Vector3.ZERO
		v.global_position = a.center() + way * 4.6 - Vector3.UP * v.def.height * 0.5
		arena.cast_move.rpc(0, 0, 0, a.global_position, 0.0, a.intent.pitch, -1, 5)
		var far := 0.0
		for i in 40:
			await ticks(1)
			far = maxf(far, (a.global_position - from).dot(way))
		a.intent.pitch = 0.0
		say("ORA %s: he goes there, and hits" % t[0], far > 0.8 and absf(v.def.max_health() - v.health - 8.0) < 0.1, "%.1f m, %.1f damage" % [far, v.def.max_health() - v.health])


func _grab() -> void:
	for t: Array in [[8.0, 0.0, true], [8.0, 1.4, true], [8.0, 2.2, false]]: # How far ahead, how far aside, whether it gets them.
		await anew(t[0])
		v.global_position.x += t[1]
		await ticks(2)
		a.intent.yaw = 0.0
		press(4)
		var health := v.health
		var least := 99.0
		var thrown := false
		var n := 0
		var list := []
		var was := health
		for i in 80: # After that they fly into the ropes.
			await ticks(1)
			if v.health < was:
				list.append("%.1f at %.2f s" % [was - v.health, i / 60.0])
				was = v.health
			least = minf(least, a.global_position.distance_to(v.global_position))
			thrown = thrown or v.state == Fighter.S.LAUNCHED
			n += 1 if a.cast else 0
		say("star grab, %.1f m aside: %s" % [t[1], "pulls them in and punches" if t[2] else "misses, and is over sooner"], (absf(health - v.health - 14.0) < 0.1 and least < 3.5 and thrown) if t[2] else (health == v.health and n < 50), "%s, came to %.1f m, over after %.2f s, ends at %s" % [list, least, n / 60.0, v.global_position])


func _finger() -> void:
	await anew(8.0)
	say("at first it is the finger", label() == "Star Finger" and a.def.gadget.name == "JoJo Pose", label())
	v.global_position.x += 4.0
	press(2)
	await ticks(30)
	say("a miss: still the finger, recharging", label() == "Star Finger" and a.cooldowns[2] > 2.0, a.cooldowns[2])
	await anew(8.0)
	press(2)
	await ticks(5)
	say("a hit turns the button into Time Skip", label() == "Time Skip" and v.health < v.def.max_health(), [label(), v.health])
	await ticks(18)
	say("which can be used at once", a.can_use(2), a.cooldowns[2])
	var health := v.health
	var far := a.global_position.distance_to(v.global_position)
	press(2)
	await ticks(12)
	await shot("skip")
	var there := a.global_position.z < v.global_position.z
	await ticks(20)
	say("he is behind them and hits", there and v.health < health - 9.0, [far, health - v.health])
	say("then it is the finger again, recharging", label() == "Star Finger" and a.cooldowns[2] > 7.0, a.cooldowns[2])
	await anew(8.0)
	press(2)
	await ticks(60 * 8 + 20)
	say("the mark runs out: the finger, ready", label() == "Star Finger" and a.can_use(2), label())
	await anew(8.0)
	press(2)
	await ticks(6)
	arena.harm(v, 999.0)
	await ticks(25)
	say("the marked one is knocked out: the finger", label() == "Star Finger", label())


func _pose() -> void:
	var blow := func(dmg: float, knock := 4.0) -> void:
		arena.report_hit(v, a, {"dmg": dmg, "knock": knock, "stun": 0.3, "lift": 0.5}, Vector3.RIGHT, 1)
		await ticks(3)
	await anew(6.0)
	var full := a.def.max_health()
	var n := 0
	press(5)
	await ticks(30)
	await shot("pose")
	await blow.call(10.0)
	say("while he poses a blow of 10 does 10, and he goes on", a.health == full - 10.0 and a.cast != null and a.shield() == 0.0, [a.health, a.shield()])
	await ticks(45)
	say("after a second: the shield", a.shield() == 33.0, a.shield())
	await shot("shield")
	await blow.call(20.0)
	say("a blow of 20 goes into it", a.health == full - 10.0 and a.shield() == 13.0 and not press(5) and a.cooldowns[5] >= 7.9, [a.health, a.shield()])
	await blow.call(28.0)
	say("one of 28 breaks it, and the other 15 get through", a.health == full - 25.0 and a.shield() == 0.0 and not a.has_buff("shield"), [a.health, a.shield()])
	n = 0
	while not a.can_use(5) and n < 900:
		await ticks(1)
		n += 1
	say("then it recharges for 8 s", absf(n / 60.0 - 8.0) < 0.6, n / 60.0)
	await anew(6.0)
	press(5)
	await ticks(65)
	n = 0
	while a.shield() > 0.0 and n < 600:
		await ticks(1)
		n += 1
	say("it is gone after 6 s", absf((n + 5) / 60.0 - 6.0) < 0.15 and a.health == full, (n + 5) / 60.0)
	say("and only now it recharges", a.cooldowns[5] > 7.8, a.cooldowns[5])
	for how: String in ["stunned", "launched", "grabbed"]:
		await anew(6.0)
		press(5)
		await ticks(20)
		arena.report_hit(v, a, {"stunned": {"dmg": 5.0, "knock": 9.0, "stun": 1.0}, "launched": {"dmg": 5.0, "knock": 30.0}, "grabbed": {"dmg": 5.0, "knock": 0.0, "hold": 1.0}}[how], Vector3.RIGHT, 1)
		await ticks(3)
		say("%s while he poses: it hurts and he goes on" % how, a.health == full - 5.0 and a.state == Fighter.S.FREE and a.cast != null, a.state)
		await ticks(50)
		say("  and gets his shield", a.shield() == 33.0 and not a.flag("anchored"))
	await anew(6.0)
	press(5)
	await ticks(20)
	a.intent.move = Vector3.RIGHT
	a._buffer[Intent.DODGE] = 0.16
	a.intent.set_buttons(Intent.DODGE)
	await ticks(50)
	a.intent.set_buttons(0)
	a.intent.move = Vector3.ZERO
	say("he can't dodge out of it, and gets his shield", a.shield() == 33.0, a.shield())
	for how: String in ["knocked out"]:
		await anew(6.0)
		press(5)
		await ticks(20)
		match how:
			_: arena.harm(a, 999.0)
		await ticks(70)
		say("%s: no shield" % how, a.shield() == 0.0 and not a.has_buff("posing"), a.buffs.keys())


## Up, level in the air, down, and along the floor; with somebody in the way and without.
func _rush() -> void:
	for t: Array in [["up", 0.0, 60.0], ["straight up", 0.0, 85.0], ["level in the air", 6.0, 0.0], ["down", 9.0, -50.0], ["along the floor", 0.0, 0.0], ["on the floor, aiming down", 0.0, -40.0]]:
		for there: bool in [false, true]:
			await anew(30.0)
			var way := Vector3(0, sin(deg_to_rad(t[2])), -cos(deg_to_rad(t[2])))
			var from := Vector3(0, 0.1 + t[1], 4.0)
			a.global_position = from
			a.velocity = Vector3(0, -6.0 if t[1] > 0.0 else 0.0, 0)
			a.intent.yaw = 0.0
			a.intent.pitch = deg_to_rad(t[2])
			a.target = null
			if there:
				await ticks(1) # Without it he still believes that he stands on the floor, as when it ends under him.
			from = a.global_position
			var goal := way if t[1] > 0.0 or t[2] > 0.0 else Vector3.FORWARD
			if there:
				v.buff("still", 9.0, {"gravity": 0.0})
				v.velocity = Vector3.ZERO
				v.global_position = from + goal * 6.0
			arena.cast_move.rpc(0, 1, 0, a.global_position, 0.0, a.intent.pitch, -1, 5)
			var fell := 0.0
			for i in 29:
				await ticks(1)
				fell = maxf(fell, absf(a.global_position.y - from.y))
			var caught := false
			var far := 0.0
			var top := a.global_position
			for i in 230:
				await ticks(1)
				if i < 24:
					far = maxf(far, (a.global_position - from).dot(goal))
				if i == 100:
					caught = v.state == Fighter.S.HELD and v.held_by == a
					top = a.global_position
				if i > 40 and i < 100 and v.state == Fighter.S.HELD:
					top = a.global_position
			if there:
				say("rush %s: catches them, and does it all" % t[0], caught and v.def.max_health() - v.health > 25.0, "%.1f damage, at %.1f m up" % [v.def.max_health() - v.health, top.y])
			else:
				say("rush %s: he doesn't fall before it (%.2f m), then goes that way" % [t[0], fell], fell < 0.12 and far > (6.0 if t[1] > 0.0 and t[2] < 0.0 else 9.5) and far < 13.5, "%.1f m" % far)
	await anew(6.0)
	for f: Fighter in [a, v]: # High over the map, where nothing is between them.
		f.buff("still", 9.0, {"gravity": 0.0})
		f.velocity = Vector3.ZERO
		f.global_position = Vector3(0, 40.0, 30.0 if f == a else -30.0)
	await ticks(3)
	a.intent.look_toward(v.center() - arena.sight(a)[0], 1.0)
	press(2)
	await ticks(6)
	say("the finger from %.0f m away" % a.global_position.distance_to(v.global_position), label() == "Time Skip" and v.health < v.def.max_health(), v.health)
