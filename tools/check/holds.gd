extends "res://tools/check/flow.gd"
## Nobody gets Zangief or Jotaro out of a grab that has somebody, Iron Muscle, and what waits while time stands still. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/holds.tscn -- --nosteam

var w: Fighter


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "training_ring", "minutes": 4, "drinks": false, "hazards": false}, true)
	for who: String in ["zangief", "two of him", "jotaro"]:
		Game.seats = [Game.seat(Game.Kind.BOT, "jotaro" if who == "jotaro" else "zangief"), Game.seat(Game.Kind.BOT, "zangief" if who == "two of him" else "miku"), Game.seat(Game.Kind.BOT, "frank")]
		arena = Arena.new()
		add_child(arena)
		arena.setup()
		for f in arena.fighters:
			f.bot = null
		a = arena.fighters[0]
		v = arena.fighters[1]
		w = arena.fighters[2]
		arena.phase = Arena.Phase.FIGHT
		if who == "zangief":
			await _zangief()
		elif who == "two of him":
			await _grabbed()
		else:
			await _jotaro()
		arena.free()
	print("DONE")
	get_tree().quit()


func anew(gap := 1.7) -> void:
	for i in 3:
		arena._back.clear()
		arena.respawn(i, [Vector3(0, 0.1, 1.0), Vector3(0, 0.1, 1.0 - gap), Vector3(4.5, 0.1, 3.0)][i], 0.0)
	await ticks(40)
	for f in arena.fighters:
		f.safe = 0.0
		f.cooldowns.fill(0.0)
		f.ult = 0.0


func hard(slot := 1, more := {}) -> void:
	arena.report_hit(w, a, {"dmg": 5.0, "knock": 30.0, "stun": 0.6, "lift": 0.5}.merged(more, true), Vector3.RIGHT, slot)


func cast(slot: int) -> void:
	arena.cast_move.rpc(0, slot, 0, a.global_position, 0.0, 0.0, 1, 5)


func _zangief() -> void:
	say("health", a.def.max_health() == 150.0, a.def.max_health())
	await anew()
	cast(1)
	await ticks(4)
	hard()
	await ticks(3)
	say("before he has anybody he can still be sent flying", a.state == Fighter.S.LAUNCHED)
	await anew()
	cast(1)
	await ticks(24)
	var c := a.cast
	var had := v.health
	hard()
	hard(3)
	await ticks(3)
	hard(1, {"hold": 1.0, "knock": 0.0})
	await ticks(3)
	say("holding somebody: hurt, but he goes on", a.cast == c and c != null and a.health < 140.0 and a.state == Fighter.S.FREE and v.state == Fighter.S.HELD, a.health)
	await ticks(110)
	say("and throws them: %.1f" % (had - v.health), had - v.health > 8.0 and a.buffs.is_empty(), a.buffs.keys())
	hard()
	await ticks(3)
	say("after it he flies again", a.state == Fighter.S.LAUNCHED)
	await anew()
	cast(5)
	await ticks(15)
	var stood := a.global_position
	hard(3)
	await ticks(2)
	hard(1)
	await ticks(8)
	say("Iron Muscle: 75% of the damage, not moved", a.state == Fighter.S.FREE and absf(a.health - 142.5) < 0.1 and a.global_position.distance_to(stood) < 0.2, [a.health, a.state])
	await anew()
	cast(5)
	await ticks(23)
	await ticks(180)
	hard()
	await ticks(3)
	say("for three seconds", a.state == Fighter.S.LAUNCHED)
	await anew()
	v.health = 130.0
	cast(3)
	await ticks(388) # Before the floor or a wall gets its share.
	say("Storm Buster: %.1f" % (130.0 - v.health), absf(130.0 - v.health - 80.0) < 1.0)


## Another Zangief gets hold of him while he is made of iron, and throws him.
func _grabbed() -> void:
	for iron: bool in [false, true]:
		await anew()
		if iron:
			arena.cast_move.rpc(1, 5, 0, v.global_position, 0.0, 0.0, -1, 5)
			await ticks(20)
		var had := v.has_buff("Iron Muscle")
		var held := false
		var high := 0.0
		cast(1)
		for i in 110:
			await ticks(1)
			held = held or v.state == Fighter.S.HELD
			high = maxf(high, v.global_position.y)
		say("%s: a Helicopter Slam grabs him, lifts him and hurts him" % ("Iron Muscle" if iron else "without it"), had == iron and held and high > 2.0 and v.health < 142.0, [held, high, 150.0 - v.health])


func _jotaro() -> void:
	await anew(5.0)
	cast(1)
	await ticks(70)
	var c := a.cast
	say("Ora Rush has them", c != null and c.data.has("got") and v.state == Fighter.S.HELD)
	for i in 4:
		hard([1, 3, 2, 4][i])
		await ticks(12)
	say("and nobody gets him out of it", a.cast == c and c != null and a.state == Fighter.S.FREE and a.health < 90.0, a.health)
	await ticks(150)
	say("free of it afterwards", not a.flag("anchored"), a.buffs.keys())
	await anew(5.0)
	arena.harm(w, 999.0)
	await ticks(20)
	var wait: float = arena._back.get(2, -1.0)
	cast(3)
	await ticks(20)
	var left := arena.left
	var back: float = arena._back.get(2, -1.0)
	await ticks(300)
	say("time stands still: the clock waits, and so does the dead one", wait > 0.0 and arena.left == left and arena._back.get(2, -2.0) == back and not w.alive(), [left - arena.left, back, arena._back])
	await ticks(200)
	say("and then both go on", arena.left < left - 0.3 and (w.alive() or arena._back[2] < back), [left - arena.left, arena._back])
	var was := arena.left
	arena.respawn(0, Vector3(0, 0.1, 1.0), 0.0)
	await ticks(30)
	cast(3)
	await ticks(60)
	arena.harm(a, 999.0)
	was = arena.left
	await ticks(30)
	say("not after he has been knocked out", arena.left < was - 0.4, was - arena.left)
