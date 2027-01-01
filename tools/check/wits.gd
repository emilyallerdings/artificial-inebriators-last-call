extends Node
## What the levels of the computer players are worth: how soon they notice something, how well a shooter's feet keep him from being hit, and how soon
## somebody who has to get close is there. One level at a time; run several side by side.
##   --headless --fixed-fps 60 res://tools/check/wits.tscn -- --nosteam --level=3

var arena: Arena


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func stage(me: String, foe: String, level: int, gap: float) -> Array[Fighter]:
	if arena:
		arena.queue_free()
		await ticks(3)
	Game.seats = [Game.seat(Game.Kind.BOT, me, {"level": level, "kit": 0}), Game.seat(Game.Kind.BOT, foe, {"level": 3, "kit": 0})]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	await ticks(20)
	arena.begin.rpc()
	arena.phase = Arena.Phase.FIGHT
	arena.fighters[1].bot = null
	place(gap)
	return arena.fighters


func place(gap: float) -> void:
	for i in 2:
		var f := arena.fighters[i]
		f.stop_cast()
		f.buffs.clear()
		f.state = Fighter.S.FREE
		f.health = f.def.max_health()
		f.safe = 0.0
		f.velocity = Vector3.ZERO
		f.dodge_wait = 0.0
		f.cooldowns.fill(0.0)
		f.global_position = Vector3(0, 0.05, gap * (0.5 - i))
		f.intent.yaw = PI * i
		f.intent.move = Vector3.ZERO
		f.intent.set_buttons(0)
		f.reset_physics_interpolation()


func _ready() -> void:
	var level := int(Game.args.get("level", "3"))
	seed(int(Game.args.get("seed", "1")))
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	# How long until it knows that somebody who stood still is running.
	var f := await stage("master_chief", "zangief", level, 12.0)
	f[0].bot.brain = f[0].bot.brain.duplicate()
	f[0].bot.brain.wait = [99.0, 99.0] # Only looks.
	f[0].bot._react = 99.0
	var took: Array[float] = []
	for i in 24:
		place(12.0)
		await ticks(40)
		f[1].velocity = Vector3(8, 0, 0)
		f[1].intent.move = Vector3.RIGHT
		for k in 60:
			await ticks(1)
			if (f[0].bot.seen(f[1])[2] as Vector3).length() > 3.0:
				took.append(k / 60.0)
				break
	took.sort()
	# A shooter against shots straight at where he is: how many of 120 get him.
	f = await stage("master_chief", "foxtrot", level, 14.0)
	f[0].bot.brain = f[0].bot.brain.duplicate()
	f[0].bot.brain.merge({"dodge": 0.0, "read": 0.0, "shots": 0.0, "idle": 0.0, "taken": 1.0, "speed": 1.0, "wait": [99.0, 99.0]}, true) # Only his feet.
	f[0].bot._react = 99.0
	var got := 0
	var c := Cast.new()
	c.f = f[1]
	c.arena = arena
	c.move = Move.new("x")
	for i in 120:
		f[0].health = f[0].def.max_health()
		f[1].global_position = Vector3(0, 0.05, -7)
		f[1].health = f[1].def.max_health()
		f[1].state = Fighter.S.FREE
		if absf(f[0].global_position.z - 7.0) > 5.0 or absf(f[0].global_position.x) > 9.0:
			f[0].global_position = Vector3(0, 0.05, 7)
		c.id = 5000 + i
		c._hit = {}
		arena.add_shot(c, "w:%d" % i, {"dmg": 5.0, "knock": 0.0, "stun": 0.0, "speed": 30.0, "from": f[1].center(), "dir": f[0].center() - f[1].center(), "radius": 0.15, "life": 1.0})
		await ticks(36)
		got += int(f[0].health < f[0].def.max_health() - 0.5)
	# From 18 m to the first blow on somebody who shoots and backs off.
	f = await stage("zangief", "master_chief", level, 18.0)
	f[0].bot.brain = f[0].bot.brain.duplicate()
	f[0].bot.brain.merge({"idle": 0.0, "speed": 1.0, "dodge": 0.0, "skill": 0.0, "ult": 0.0}, true) # Only how he gets there.
	var there: Array[float] = []
	var dashes := 0
	for i in 24:
		place(18.0)
		var on := 6.0
		for k in 360:
			var away := (f[1].global_position - f[0].global_position) * Vector3(1, 0, 1)
			f[1].intent.yaw = atan2(away.x, away.z)
			f[1].intent.move = (away.normalized() * 0.25 + Vector3.RIGHT * signf(sin(k * 0.06 + i))).limit_length(0.8)
			if Vector2(f[1].global_position.x, f[1].global_position.z).length() > 16.0:
				f[1].intent.move = -f[1].global_position.normalized()
			await ticks(1)
			dashes += int(f[0].dodge_t > Fighter.DODGE_TIME - 0.02)
			if f[1].health < f[1].def.max_health() - 0.5:
				on = k / 60.0
				break
		there.append(on)
	there.sort()
	print("WITS %d %s: notices after %.0f-%.0f ms | hit by %d%% of shots | first blow after %.1f s (middle), never in %d of 24, %d dashes" % [level, Game.LEVELS[level], took[0] * 1000.0, took[-1] * 1000.0, roundi(got / 1.2), there[12], there.count(6.0), dashes])
	get_tree().quit()
