extends "res://tools/check/flow.gd"
## Kled losing Skaarl, winning her back, and each of his moves with her and without. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/kled.tscn -- --nosteam      add --out=folder without --headless for pictures of him on foot

var out := ""
var cam: Camera3D


func shot(what: String) -> void:
	if out == "":
		return
	cam.look_at_from_position(a.global_position + Vector3(3.2, 1.8, -3.2), a.global_position + Vector3(0, 0.8, 0))
	cam.reset_physics_interpolation()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/kled_%s.png" % [out, what])


func anew() -> void:
	arena._back.clear() # Nobody else brings anybody back.
	arena.respawn(0, Vector3(0, 0.1, 2), 0.0)
	arena.respawn(1, Vector3(0, 0.1, 0), PI)
	await ticks(3)
	await fresh()


func hurt(dmg: float, knock := 3.0) -> void:
	arena.report_hit(v, a, {"dmg": dmg, "knock": knock}, a.global_position - v.global_position, 1)


## Off the lizard, and past the moment in which nothing counts.
func on_foot() -> void:
	await anew()
	hurt(500.0)
	await ticks(60)


func go(slot: int) -> void:
	arena.cast_move.rpc(0, slot, a.def.version(a, slot, 0), a.global_position, a.intent.yaw, 0.0, 1, 5)


func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="):
			out = x.trim_prefix("--out=")
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "training_ring", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "kled"), Game.seat(Game.Kind.BOT, "zangief")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.begin()
	a = arena.fighters[0]
	v = arena.fighters[1]
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 45
	cam.make_current()
	await ticks(30)
	await anew()
	say("he rides", not a.mem.has("foot") and a.health == 90.0 and a.def.pool(a).is_empty())
	hurt(500.0, 30.0)
	await ticks(8)
	await shot("bail")
	say("a deadly hit only costs him the lizard", a.alive() and a.mem.has("foot") and arena.falls[0] == 0)
	await ticks(50)
	say("on foot: small, with his own health", a.health == 45.0 and is_equal_approx(a.size(), 0.62) and (a.body as KledBody).on_foot, [a.health, a.size()])
	say("no joust and no charge without her", not a.can_use(2) and not a.def.ready(a, 3))
	await shot("stands")
	a.intent.move = Vector3.LEFT
	for i in 4:
		await ticks(9)
		await shot("runs_%d" % i)
	say("he runs", a.velocity.length() > 7.0, a.velocity.length())
	a.intent.move = Vector3.ZERO
	a._buffer[Intent.JUMP] = 0.16
	await ticks(10)
	await shot("jumps")
	await ticks(50)
	hurt(500.0)
	await ticks(3)
	await shot("dead")
	say("the next one is the end of him", not a.alive() and arena.falls[0] == 1)
	await anew()
	say("back in the saddle for the next life", not a.mem.has("foot") and not a.has_buff("foot") and not (a.body as KledBody).on_foot and a.health == 90.0)

	await on_foot()
	var lost := v.health
	var n := 0
	while a.mem.has("foot") and not a.mem.has("comes") and n < 60:
		a.global_position = v.global_position + Vector3(0, 0.05, 1.5)
		a.intent.yaw = 0.0
		if a.cast == null:
			arena.cast_move.rpc(0, 0, n % 2, a.global_position, 0.0, 0.0, 1, n)
			n += 1
		if n == 3:
			await shot("chops")
		await ticks(1)
		v.health = maxf(v.health, 60.0)
		v.state = Fighter.S.FREE
	say("chopping brings her back", a.mem.has("comes") and n in range(11, 17), "%d chops" % n)
	await ticks(15)
	await shot("whistle")
	hurt(30.0)
	await ticks(45)
	await shot("back")
	say("she is back, with health of her own", not a.mem.has("foot") and a.health == 55.0 and is_equal_approx(a.size(), 1.0), a.health)
	await ticks(40)
	hurt(500.0)
	await ticks(60)
	say("his own health was not healed by it", a.mem.has("foot") and a.health == 15.0, a.health)

	await anew()
	a.global_position = Vector3(0, arena.map.kill_y - 1.0, 40)
	await ticks(5)
	say("falling out is falling out", not a.alive())

	await anew()
	a.global_position = Vector3(0, 0.1, 7)
	await ticks(3)
	go(1)
	await ticks(35)
	await shot("trap")
	var hit := v.def.max_health() - v.health
	say("the trap snaps shut", absf(hit - 5.0) < 0.1 and v.has_buff("trapped") and a.mem.has("caught"), hit)
	var top := 0.0
	var gap := a.global_position.distance_to(v.global_position)
	for i in 90:
		await ticks(1)
		top = maxf(top, v.velocity.z)
	say("then the yank", absf(v.def.max_health() - v.health - 14.0) < 2.1 and top > 8.0 and a.global_position.distance_to(v.global_position) < gap - 2.0 and not a.mem.has("caught"), [v.def.max_health() - v.health, top, a.global_position.distance_to(v.global_position)])
	await anew()
	a.global_position = Vector3(0, 0.1, 7)
	await ticks(3)
	go(1)
	await ticks(35)
	a.global_position = v.global_position + Vector3(0, 0, 13.5)
	await ticks(100)
	say("too far away and the rope gives", absf(v.def.max_health() - v.health - 5.0) < 0.1 and not a.mem.has("caught"), v.def.max_health() - v.health)
	await anew()
	a.global_position = Vector3(0, 0.1, 7)
	await ticks(3)
	go(1)
	await ticks(35)
	hurt(500.0)
	await ticks(3)
	say("no yank without her", not a.mem.has("caught"))

	await anew()
	a.global_position = Vector3(0, 0.1, 4)
	await ticks(3)
	go(2)
	await ticks(16)
	await shot("joust")
	await ticks(26)
	say("jousts right through", absf(v.def.max_health() - v.health - 6.0) < 0.1 and a.global_position.z < v.global_position.z - 1.0 and a.mem.has("again") and a.can_use(2), [v.def.max_health() - v.health, a.global_position.z])
	go(2)
	await ticks(45)
	say("and back, whichever way he looks", absf(v.def.max_health() - v.health - 12.0) < 0.1 and a.global_position.z > v.global_position.z and not a.can_use(2) and a.cooldowns[2] > 5.0, [v.def.max_health() - v.health, a.cooldowns[2]])
	await anew()
	a.global_position = Vector3(0, 0.1, -3)
	await ticks(3)
	go(2)
	await ticks(45)
	say("a miss has to recharge", not a.mem.has("again") and a.cooldowns[2] > 5.0)

	for foot: bool in [false, true]:
		if foot:
			await on_foot()
		else:
			await anew()
		a.global_position = v.global_position + Vector3(0, 0, 1.6)
		a.intent.yaw = 0.0
		await ticks(2)
		var where := "on foot" if foot else "mounted"
		var base := 4.2 if foot else 7.0
		a.cooldowns[4] = 0.0
		say("violent tendencies %s: the button does nothing" % where, not a.can_use(4) and not a.mem.has("wild"))
		a.global_position = v.global_position + Vector3(0, 0, 9.0)
		go(0)
		await ticks(26)
		say("  a miss doesn't set it off", not a.mem.has("wild") and a.cooldowns[4] == 0.0)
		var took := []
		var began := 0
		var flew := false
		for i in 6: # The one that sets it off, two wild ones, a miss, the other two.
			a.global_position = v.global_position + Vector3(0, 0, 9.0 if i == 3 else 1.6)
			a.intent.yaw = 0.0
			var was := v.health
			var next := a.def.pick(a, 0, 0)
			if i == 1:
				began = Engine.get_physics_frames()
			go(0)
			for tick in 60:
				await ticks(1)
				flew = flew or (i == 5 and v.state == Fighter.S.LAUNCHED)
				if foot and tick == 9:
					await shot("wild_%d" % i)
				if a.cast == null or a.cast.t >= next.cancel:
					break
			if i == 0:
				say("  the first hit does", a.mem.has("wild") and a.has_buff("wild") and a.def.stage(a, 4) == Vector2i(4, 4))
			took.append(snappedf(was - v.health, 0.01))
		var all := (Engine.get_physics_frames() - began) / 60.0
		say("  then four hits, and a miss doesn't count", str(took) == str([base, base, base, 0.0, base, snappedf(base + 8.0, 0.01)]), took)
		say("  the last one launches, and it is over", flew and not a.mem.has("wild") and not a.has_buff("wild") and a.cooldowns[4] > 7.0, [flew, a.cooldowns[4]])
		say("  quick: seconds for five swings", all < 1.9, all)
		await ticks(20)
		a.cooldowns[4] = 0.0
		v.state = Fighter.S.FREE
		v.global_position = Vector3(0, 0.1, 0)
		v.velocity = Vector3.ZERO
		a.global_position = Vector3(0, 0.1, 1.6)
		go(0)
		await ticks(30)
		var on: bool = a.mem.has("wild")
		await ticks(250)
		say("  and over after 4 s without it", on and not a.mem.has("wild") and a.cooldowns[4] > 6.0, [on, a.cooldowns[4]])
	await on_foot()
	a.global_position = v.global_position + Vector3(0, 0, 3.0)
	a.intent.yaw = 0.0
	a.intent.pitch = 0.0
	await ticks(2)
	go(1)
	await ticks(13)
	await shot("pistol")
	await ticks(30)
	say("the pistol hits and throws him back", v.def.max_health() - v.health >= 9.0 and a.global_position.z > v.global_position.z + 4.0 and float(a.mem.brave) > 0.1, [v.def.max_health() - v.health, a.global_position.z, a.mem.brave])
	var had: float = a.mem.brave
	go(5)
	await ticks(36)
	await shot("drinks_foot")
	await ticks(40)
	say("the juice makes him quick and her brave", a.has_buff("juice") and absf(float(a.mem.brave) - had - 0.3) < 0.01 and not (a.get_meta("jug") as Node3D).visible)
	await anew()
	go(5)
	await ticks(36)
	await shot("drinks")

	for far: float in [3.0, 14.0]:
		await anew()
		v.global_position = Vector3(0, 0.1, -7)
		a.global_position = Vector3(0, 0.1, -7 + far)
		await ticks(3)
		var fast := 0.0
		go(3)
		for i in 170:
			await ticks(1)
			fast = maxf(fast, Vector2(a.velocity.x, a.velocity.z).length())
			if i == 45:
				await shot("charge_%d" % far)
			if v.health < v.def.max_health():
				break
		say("the charge from %.0f m" % far, v.state == Fighter.S.LAUNCHED and (v.def.max_health() - v.health > 29.0 if far > 5.0 else v.def.max_health() - v.health < 27.0), [v.def.max_health() - v.health, fast])
	await anew()
	v.global_position = Vector3(40, 0.1, 40)
	a.global_position = Vector3(0, 0.1, 8)
	a.intent.yaw = 0.0
	await ticks(3)
	go(3)
	await ticks(30)
	a.intent.yaw = PI * 0.5
	var long := 0
	var turning := 0
	var best := 0.0
	while a.cast and long < 400: # Round and round.
		a.intent.yaw += 0.2
		var faced := a.velocity
		await ticks(1)
		long += 1
		best = maxf(best, Vector2(a.velocity.x, a.velocity.z).length())
		if long == 100:
			turning = int(rad_to_deg(absf((faced * Vector3(1, 0, 1)).angle_to(a.velocity * Vector3(1, 0, 1)))) * 60.0)
		a.global_position = Vector3(0, a.global_position.y, 0)
	say("a charge without anybody: how long, how fast, degrees a second", long > 240 and long < 330 and best > 19.0 and best < 20.6 and turning > 175 and turning < 195, [(long + 30) / 60.0, best, turning])
	await anew()
	for e: String in ["spawn", "kill", "taunt", "hurt", "flee", "alone", "back", "trap", "frenzy", "juice", "charge", "death"]:
		if not Sfx.has("voice/kled/" + e):
			say("has a voice for " + e, false)
	get_tree().quit()
