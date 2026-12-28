extends Node3D
## Flowery's ultimate: half his health back if he has less, and blows throw him less far as long as it lasts.
##   godot --headless --path . --fixed-fps 60 res://tools/check/flower_ult.tscn -- --nosteam

var bad := 0


func say(what: String, ok: bool, more: Variant = "") -> void:
	bad += int(not ok)
	print("%s  %s  %s" % ["ok  " if ok else "BAD ", what, more])


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "flowery"), Game.seat(Game.Kind.BOT, "sandbag")]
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
	a.global_position = home + Vector3.UP * 0.1 - home.normalized() * 20.0
	var most := me.def.max_health()
	var blow := func(dmg: float) -> float: # How fast it sends him off.
		me.state = Fighter.S.FREE
		me.velocity = Vector3.ZERO
		me.global_position = home
		me.safe = 0.0
		arena.report_hit(a, me, {"dmg": dmg, "knock": 24.0}, -home, 1)
		return me.velocity.length()
	me.health = most * 0.4 # The same before and after, since missing health adds knockback.
	var before: float = blow.call(0.01)
	for i in 90:
		await get_tree().physics_frame
	for k: Array in [[0.1, 0.5], [0.8, 0.8]]:
		me.stop_cast()
		me.buffs.clear()
		me.state = Fighter.S.FREE
		me.velocity = Vector3.ZERO
		me.global_position = home
		me.health = most * k[0]
		arena.cast_move.rpc(0, 3, 0, home, 0.0, 0.0, -1, 5)
		for i in 5:
			await get_tree().physics_frame
		say("from %d %% health" % (k[0] * 100), absf(me.health - most * k[1]) < 0.1, "to %d %%" % roundi(me.health / most * 100))
	for i in 200:
		await get_tree().physics_frame
	say("has the power", me.has_buff("flower_power"))
	me.health = most * 0.4
	var during: float = blow.call(0.01)
	say("thrown less far", absf(during / before - 0.4) < 0.03, "%.1f m/s, otherwise %.1f" % [during, before])
	me.health = 1.0
	var last: float = blow.call(50.0)
	say("but not by the last blow", last > before, "%.1f m/s" % last)
	print("FLOWER ULT %d wrong" % bad)
	get_tree().quit(bad)
