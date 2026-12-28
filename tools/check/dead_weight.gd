extends Node3D
## Epic Gamer: how long he stays limp (alone, and hit all the time), what a blow does to him meanwhile, how long his heart holds and how long it takes to charge.
##   godot --headless --path . --fixed-fps 60 res://tools/check/dead_weight.tscn -- --nosteam


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "epic_gamer"), Game.seat(Game.Kind.BOT, "sandbag")]
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	for i in 60:
		await get_tree().physics_frame
	var me := arena.fighters[0]
	var a := arena.fighters[1]
	var home := me.global_position
	var bad := 0
	for every: int in [0, 30, 60, 100, 200]: # Ticks between blows, 0: none.
		me.stop_cast()
		me.state = Fighter.S.FREE
		me.velocity = Vector3.ZERO
		me.global_position = home * Vector3(0, 1, 0)
		me.health = me.def.max_health()
		me.safe = 0.0
		me.buffs.clear()
		arena.cast_move.rpc(0, 4, 0, me.global_position, 0.0, 0.0, -1, 5)
		var n := 0
		var took := 0.0
		while (me.flag("limp") or n < 3) and n < 1500:
			await get_tree().physics_frame
			n += 1
			if every > 0 and n % every == 0 and me.flag("limp"):
				me.health = me.def.max_health()
				arena.report_hit(a, me, {"dmg": 10.0, "knock": 12.0}, Vector3.LEFT if me.global_position.x > 0 else Vector3.RIGHT)
				took = me.def.max_health() - me.health
		bad += int(n > 60 * 8 + 12) # The last hit-stop comes on top.
		print("limp, a blow every %.1f s: %.2f s, a blow of 10 did %.1f" % [every / 60.0, n / 60.0, took])
	me.stop_cast()
	me.buffs.clear()
	me.state = Fighter.S.FREE
	me.global_position = home
	me.velocity = Vector3.ZERO
	me.ult = 100.0
	arena.report_hit(a, me, {"dmg": 90.0, "knock": 3.0}, Vector3.LEFT)
	arena.report_hit(a, me, {"dmg": 90.0, "knock": 3.0}, Vector3.LEFT)
	var t := 0
	while me.alive() and t < 900:
		await get_tree().physics_frame
		t += 1
	print("heart attack: %.2f s, charges in %.0f s" % [t / 60.0, me.def.ult_time])
	bad += int(absf(t / 60.0 - 5.0) > 0.5)
	print("DEAD WEIGHT %d wrong" % bad)
	get_tree().quit(bad)
