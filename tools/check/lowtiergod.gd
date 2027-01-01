extends Node3D
## LowTierGod, counted: the lightning and how far it goes, the controller, the fear and the sadness, the shield for a friend, the game he changes, and
## the ultimate on somebody happy, somebody sad, and cut short.
##   godot --headless --path . --fixed-fps 60 res://tools/check/lowtiergod.tscn -- --nosteam
## Or filmed:  godot --path . --fixed-fps 60 res://tools/check/lowtiergod.tscn -- --nosteam --windowed --film=folder [--only=0,1,2,3,4,love] [--victim=miku]

const Sad := "Sadness"

var casts := 5
var arena: Arena
var bad := 0


func _ready() -> void:
	var film: String = Game.args.get("film", "")
	if film != "":
		await _film(film)
		get_tree().quit()
		return
	await _open(["lowtiergod", "sandbag"])
	for part in str(Game.args.get("part", "bolts,pad,now,patch,dance,deny,love,bots")).split(","): # Any of them alone, to run side by side.
		await call("_" + part)
	print("LOWTIERGOD %d wrong" % bad)
	get_tree().quit(mini(bad, 99))


func _open(who: Array, mode := Game.Mode.BRAWL) -> void:
	if arena:
		arena.queue_free()
		await get_tree().physics_frame
	Game.rules.merge({"mode": mode, "map": Game.args.get("map", "square_one"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats.assign(who.map(func(id: String) -> Variant: return Game.seat(Game.Kind.BOT, id)))
	if mode == Game.Mode.TEAMS:
		for i in who.size():
			Game.seats[i].team = 0 if i < 2 else 1
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	await _wait(30)
	arena.phase = Arena.Phase.FIGHT


func _wait(ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame


func _say(ok: bool, what: String) -> void:
	bad += 0 if ok else 1
	print("%s %s" % ["ok " if ok else "BAD", what])


func _place(far: float) -> void:
	var me := arena.fighters[0]
	me.stop_cast()
	me.cooldowns.fill(0.0)
	me.global_position = Vector3(0, 0.1, 14) if Game.rules.map == "square_one" else Vector3(0, -0.5, 4)
	arena.fighters[1].global_position = me.global_position + Vector3(0, 0, -far)
	for f in arena.fighters:
		f.velocity = Vector3.ZERO
		f.buffs.clear()
		f.state = Fighter.S.FREE
		f.intent.move = Vector3.ZERO # Without anybody playing them, nobody else takes back what the fear said last.
		f.stun = 0.0
		f.safe = 0.0
		f.health = f.def.max_health()
	me.intent.yaw = 0.0
	me.intent.pitch = 0.0
	me.facing = 0.0
	arena.fighters[1].facing = PI


func _cast(slot: int, step := 0) -> void:
	var me := arena.fighters[0]
	casts += 1
	me.intent.look_toward(arena.fighters[1].center() - (me.global_position + Vector3.UP * (me.def.height * 0.95 + 0.25)), 1.0)
	me.intent.yaw = 0.0
	arena.cast_move.rpc(0, slot, me.def.version(me, slot, step), me.global_position, 0.0, me.intent.pitch, 1, casts)


func _sum(ticks: int) -> float:
	var before: float = arena.dealt[0]
	await _wait(ticks)
	return arena.dealt[0] - before


func _bolts() -> void:
	for t: Array in [[0, 8.0, 5.0], [1, 18.0, 5.0], [2, 8.0, 9.0], [0, 24.0, 0.0], [2, 24.0, 0.0], [2, 18.0, 9.0]]:
		_place(t[1])
		await _wait(5)
		_cast(0, t[0])
		var d := await _sum(50)
		_say(absf(d - t[2]) < 0.01, "bolt %d from %.0f m: %.1f" % [t[0] + 1, t[1], d])


func _pad() -> void:
	for t: Array in [[8.0, 0.0, true], [8.0, 1.2, true], [8.0, 2.6, false]]: # Straight on, a metre beside them, and past them.
		_place(t[0])
		await _wait(5)
		_cast(1)
		arena.fighters[1].global_position.x += t[1]
		var me := arena.fighters[0]
		me.target = null
		var d := await _sum(110)
		_say((absf(d - 18.0) < 0.01) == t[2], "controller, %.1f m beside: %.1f" % [t[1], d])


func _now() -> void:
	var v := arena.fighters[1]
	for far: float in [6.0, 11.5]:
		_place(far)
		await _wait(5)
		_cast(2)
		var ran := 0
		var sad := 0
		for i in 500:
			await get_tree().physics_frame
			ran += 1 if v.flag("afraid") else 0
			sad += 1 if v.has_buff(Sad) else 0
			if ran == 60:
				_say(v.global_position.distance_to(arena.fighters[0].global_position) > far + 3.0 and not v.can_use(0) or v.intent.held == 0, "scared: %.1f m away after a second, was %.1f" % [v.global_position.distance_to(arena.fighters[0].global_position), far])
		_say(absf(ran / 60.0 - (1.6 if far < 9.0 else 0.0)) < 0.1 and absf(sad / 60.0 - (6.0 if far < 9.0 else 0.0)) < 0.1 and not v.has_node("SadCloud"), "from %.1f m: runs %.2f s, sad %.2f s, the cloud is gone again" % [far, ran / 60.0, sad / 60.0])


func _patch() -> void:
	var me := arena.fighters[0]
	_place(9.0)
	for i in 4:
		_cast(4)
		await _wait(100)
	_say(absf(me.stat("damage") - 1.36) < 0.01 and absf(me.stat("speed") - 1.18) < 0.01 and absf(me.stat("taken") - 0.82) < 0.01, "four times: damage x%.2f, speed x%.2f, taken x%.2f" % [me.stat("damage"), me.stat("speed"), me.stat("taken")])
	_say(me.cooldowns[4] > 38.0, "recharges for %.0f s" % me.def.pick(me, 4, 0).cooldown)
	arena._ko(0, 1, Vector3.UP, "")
	await _wait(5)
	_say(not me.has_buff("Patched"), "gone with his life")
	await _wait(300)
	_say(me.alive() and me.stat("damage") == 1.0 and not me.has_node("Patched"), "the next one begins as always")


func _dance() -> void:
	var me := arena.fighters[0]
	_place(6.0)
	await _wait(20)
	me.cooldowns[4] = 40.0
	me.cooldowns[2] = 12.0
	_cast(5)
	await _wait(120)
	_say(absf(me.cooldowns[4] - 34.0) < 0.2 and absf(me.cooldowns[2] - 10.0) < 0.1, "two seconds of dancing: THIS GAME SUCKS 40 -> %.1f, another move 12 -> %.1f" % [me.cooldowns[4], me.cooldowns[2]])
	me.intent.move = Vector3(0, 0, 1)
	await _wait(10)
	me.intent.move = Vector3.ZERO
	var left: float = me.cooldowns[4]
	await _wait(60)
	_say(me.cast == null and absf(left - me.cooldowns[4] - 1.0) < 0.05, "stopped: as fast as always again, %.2f in a second" % (left - me.cooldowns[4]))
	me.cooldowns.fill(0.0)
	for how: String in ["all of it", "walks", "jumps", "attacks", "hit"]:
		_place(6.0)
		await _wait(20)
		_cast(5)
		await _wait(60)
		var on := me.cast != null and me.cast.slot == 5 and Sfx._over == 1
		match how:
			"walks": me.intent.move = Vector3(0, 0, 1)
			"jumps": me.velocity.y = 8.0
			"attacks": _cast(0)
			"hit": arena._judge({"a": 1, "v": 0, "d": 5.0, "k": Vector3.BACK * 3.0, "st": 0.3, "melee": true, "n": 0, "r": true, "snd": "", "own": true})
		if how == "all of it":
			await _wait(790)
			on = on and me.cast != null
			await _wait(60)
		else:
			await _wait(30)
		me.intent.move = Vector3.ZERO
		_say(on and (me.cast == null or me.cast.slot == 0) and Sfx._over == 0, "dance, %s: over, and so is the song" % how)
		_say(arena.fighters[1].health == arena.fighters[1].def.max_health() or how == "attacks", "nobody hurt")


func _deny() -> void:
	var me := arena.fighters[0]
	var v := arena.fighters[1]
	for how: String in ["happy", "sad", "weak", "cut short", "too far"]:
		_place(9.0 if how != "too far" else 20.0)
		await _wait(40)
		if how == "sad":
			v.buff(Sad, 6.0, {"damage": 0.85})
		if how == "weak":
			v.health = 15.0
		var there := v.global_position
		_say(me.def.ready(me, 3) == (how != "too far"), "%s: ready %s" % [how, me.def.ready(me, 3)])
		_cast(3)
		if how == "cut short":
			await _wait(150)
			var held := v.state == Fighter.S.HELD
			me.stop_cast()
			await _wait(20)
			_say(held and v.state != Fighter.S.HELD and not v.has_buff("denied") and not me.has_buff("denied"), "cut short: free again")
			continue
		var moved := 0.0
		var stages := 0
		var d := 0.0
		for i in 105:
			d += await _sum(4)
			if v.state == Fighter.S.HELD:
				moved = maxf(moved, v.global_position.distance_to(there))
			stages = maxi(stages, arena.get_children().filter(func(n: Node) -> bool: return n.get_script() == load("res://src/roster/parts/absent_dad.gd")).size())
			if i == 40 and how == "weak":
				_say(v.alive(), "weak: still there in the middle of it")
		await _wait(40)
		match how:
			"happy": _say(absf(d - 46.0) < 0.6 and v.has_buff(Sad), "ultimate: %.1f, sad afterwards" % d)
			"sad": _say(absf(d - 68.5) < 0.6, "on somebody sad: %.1f" % d)
			"weak": _say(not v.alive(), "and out at the end")
			"too far": _say(d == 0.0 and not me.has_buff("denied") and me.cast == null, "nobody within reach: %.1f" % d)
		if how != "too far":
			_say(stages == 1 and moved < 0.6 and arena.get_children().all(func(n: Node) -> bool: return n.get_script() != load("res://src/roster/parts/absent_dad.gd")), "one childhood, gone again, moved %.2f m" % moved)
		await _wait(200)


func _love() -> void:
	await _open(["lowtiergod", "jotaro", "sandbag"], Game.Mode.TEAMS)
	var me := arena.fighters[0]
	var v := arena.fighters[1]
	arena.fighters[2].global_position = Vector3(0, 0.1, -12)
	_place(8.0)
	arena.fighters[2].global_position = v.global_position + Vector3(3, 0, 0)
	await _wait(3)
	me.intent.look_toward(v.center() - (me.global_position + Vector3.UP * (me.def.height * 0.95 + 0.25)), 1.0)
	_say(me.def.pick(me, 2, 0).name.contains("Love"), "a friend in the crosshair: %s" % me.def.pick(me, 2, 0).name)
	_cast(2)
	await _wait(60)
	_say(v.has_buff("shield") and v.buffs.shield.shield == 30.0 and not v.has_buff(Sad) and v.health == v.def.max_health(), "the friend has a shield")
	_say(not arena.fighters[2].has_buff(Sad), "and the enemy next to them is left alone")
	v.global_position = me.global_position + Vector3(6, 0, 3)
	arena.fighters[2].global_position = me.global_position + Vector3(0, 0, -6)
	await _wait(60)
	_say(me.def.pick(me, 2, 0) == me.def.trick, "nobody of his in it: %s" % me.def.pick(me, 2, 0).name)


## The childhood of everybody there is. --share=0/3: a third of them.
func _everybody() -> void:
	var share := str(Game.args.get("share", "0/1")).split("/")
	var all := Game.all_fighters()
	for i in all.size():
		if i % int(share[1]) != int(share[0]):
			continue
		await _open(["lowtiergod", all[i]])
		_place(6.0)
		await _wait(10)
		_cast(3)
		var d := await _sum(410)
		_say(absf(d - 46.0) < 14.0 and arena.fighters[1].state != Fighter.S.HELD, "%s grows up without him: %.1f" % [all[i], d])


## A whole minute of real ones.
func _bots() -> void:
	await _open(["lowtiergod", "jotaro", "lowtiergod", "spy"])
	var used := {}
	for f in arena.fighters:
		f.bot = Bot.new(f, 5)
	for i in 3600:
		await get_tree().physics_frame
		for f in arena.fighters:
			if f.def.id == "lowtiergod":
				f.ult = maxf(f.ult, 100.0) if i % 900 == 0 else f.ult
				if f.cast:
					used[f.cast.slot] = used.get(f.cast.slot, 0) + 1
	_say([0, 1, 2, 3, 4].all(func(s: int) -> bool: return used.has(s)), "as a computer player he uses %s, dealt %s" % [used.keys(), arena.dealt])


# --- Pictures --------------------------------------------------------------------------------------------------------

func _film(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var only: PackedStringArray = str(Game.args.get("only", "0,1,2,4,love,3")).split(",")
	var cam := Camera3D.new()
	cam.fov = 50
	add_child(cam)
	for what in only:
		var love := what == "love"
		await _open(["lowtiergod", str(Game.args.get("victim", "miku"))], Game.Mode.TEAMS if love else Game.Mode.BRAWL)
		if love:
			arena.fighters[1].team = arena.fighters[0].team
		cam.current = true
		_place({"0": 5.0, "1": 6.0, "3": 6.0}.get(what, 4.0))
		await _wait(20)
		var slot := 2 if love else int(what)
		var secs: float = arena.fighters[0].def.pick(arena.fighters[0], slot, 0).duration + 0.3
		var view: View = null
		if slot == 3:
			view = View.new()
		for step in (3 if slot == 0 else 1):
			_cast(slot, step)
			var n := 0
			for i in int((0.45 if slot == 0 else secs) * 60):
				var at := arena.fighters[0].global_position
				if slot == 3 and i > 20 and i < 372:
					_as_view(cam)
				else:
					cam.environment = null
					cam.cull_mask = Body.eyes(-1)
					cam.fov = 50
					var mid := at + (Vector3(0, 1.2, -1.8) if slot != 4 else Vector3(0, 1.2, -0.3))
					cam.global_position = mid + (Vector3(4.6, 0.9, -1.2) if slot != 4 else Vector3(1.6, 0.7, 3.4)) * (1.0 if slot != 0 else 1.2)
					if slot == 2:
						cam.global_position = mid + Vector3(1.6, 0.6, -4.6)
					if Game.args.has("close"):
						mid = at + Vector3(0, 1.35, 0)
						cam.global_position = mid + Vector3(1.0, 0.1, -2.3)
					if slot == 5:
						mid = at + Vector3(0, 0.95, 0)
						cam.global_position = mid + Vector3(0.4, 0.3, -3.6) * (0.65 if Game.args.has("close") else 1.0)
					if slot == 4: # As whoever plays him sees it.
						cam.global_position = at + Vector3(0.62, 2.2, 4.6)
						mid = cam.global_position + Vector3(0, -0.08, -1)
					cam.look_at(mid)
				await get_tree().physics_frame
				if i % (10 if slot in [3, 5] else 3) == 1:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/%s_%d_%03d.png" % [out, what, step, i])
					n += 1


## What the two of them see.
func _as_view(cam: Camera3D) -> void:
	for n in arena.get_children():
		if n.get_script() == load("res://src/roster/parts/absent_dad.gd"):
			var i: int = n._shot()
			var shot: Array = n.SHOTS[i]
			var ends: float = n.SHOTS[i + 1][0] if i + 1 < n.SHOTS.size() else n.OVER
			var x := clampf((n.c.t - maxf(shot[0], 0.3)) / (ends - maxf(shot[0], 0.3)), 0.0, 1.0)
			cam.global_position = n.to_global(shot[2] + shot[5] * x)
			cam.look_at(n.to_global(shot[3]))
			cam.fov = shot[4]
			cam.cull_mask = 1 << (Body.PRIVATE + mini(arena.fighters[0].seat, 7))
			cam.environment = n._env
