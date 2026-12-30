extends "res://tools/check/flow.gd"
## Kill steals: who counts as robbed and what they get. How far an axe of Tyler1 leans, how wide Koishi's cords are, and that nothing gets
## her out of her ultimate.  Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/steal.tscn -- --nosteam

var w: Fighter
var told := []


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "training_ring", "minutes": 9, "drinks": false, "hazards": false}, true)
	for who: String in ["tyler1", "koishi"]:
		Game.seats = [Game.seat(Game.Kind.BOT, who), Game.seat(Game.Kind.BOT, "miku"), Game.seat(Game.Kind.BOT, "jotaro")]
		arena = Arena.new()
		add_child(arena)
		arena.setup()
		for f in arena.fighters:
			f.bot = null
		a = arena.fighters[0]
		v = arena.fighters[1]
		w = arena.fighters[2]
		arena.phase = Arena.Phase.FIGHT
		arena.stolen.connect(func(x: Fighter, y: Fighter, z: Fighter) -> void: told.append([x, y, z]))
		if who == "tyler1":
			await _steals()
			await _axes()
		else:
			await _cords()
			await _call()
		arena.free()
	print("DONE")
	get_tree().quit()


func anew(gap := 3.0, aside := 0.0) -> void:
	for i in 3:
		arena._back.clear()
		arena.respawn(i, [Vector3(0, 0.1, 5.0), Vector3(aside, 0.1, 5.0 - gap), Vector3(-7.0, 0.1, 6.0)][i], 0.0)
	await ticks(45)
	for f in arena.fighters:
		f.safe = 0.0
		f.cooldowns.fill(0.0)
		f.ult = 0.0
		f.mem.clear()
	arena._blows.clear()
	arena._low.clear()
	told.clear()


func hurts(by: Fighter, much: float, whom := v) -> void:
	arena.report_hit(by, whom, {"dmg": much, "knock": 0.0}, Vector3.RIGHT, 1)
	await ticks(3)


func cast(slot: int) -> void:
	arena.cast_move.rpc(0, slot, 0, a.global_position, 0.0, 0.0, -1, 5)


## a and v fight until v has this much of their health left.
func fight(left: float) -> void:
	await anew()
	await hurts(v, 10.0, a)
	await hurts(a, v.def.max_health() * 0.5)
	await hurts(v, 10.0, a)
	await hurts(a, v.health - v.def.max_health() * left)


func _steals() -> void:
	var all := v.def.max_health()
	await fight(0.1)
	a.ult = 50.0
	await hurts(w, all * 0.2)
	say("two fight, one is nearly beaten, somebody else ends it: stolen", told == [[w, a, v]] and absf(a.ult - 80.0) < 1.0 and w.ult < 5.0, [told.size(), a.ult])
	await fight(0.12)
	a.ult = 90.0
	await hurts(w, all * 0.05)
	await hurts(v, 5.0, w)
	await hurts(w, all * 0.2)
	say("in two blows, too; never more than full", told.size() == 1 and a.ult == 100.0, a.ult)
	await fight(0.1)
	await hurts(a, all * 0.2)
	say("his own knockout is no theft", told.is_empty() and not v.alive())
	await fight(0.35)
	await hurts(w, all * 0.4)
	say("they still had a third of their health: no theft", told.is_empty() and not v.alive())
	await fight(0.35)
	await hurts(w, all * 0.25)
	await hurts(w, all * 0.2)
	say("nor if the third one did the last third in two blows", told.is_empty() and not v.alive())
	await anew()
	await hurts(w, 5.0)
	await hurts(a, all * 0.9 - 5.0)
	await hurts(w, all * 0.2)
	say("part of the fight all along, however little: no theft", told.is_empty() and not v.alive())
	await anew()
	await hurts(w, 5.0, a)
	await hurts(a, all * 0.9)
	await hurts(w, all * 0.2)
	say("nor if they were fighting the other one", told.is_empty() and not v.alive())
	await fight(0.1)
	await hurts(v, 999.0, a)
	await hurts(w, all * 0.2)
	say("they had won and were hurt: no theft", told.is_empty() and not v.alive() and not a.alive())
	await fight(0.1)
	await hurts(v, 999.0, a)
	await ticks(200)
	await hurts(w, all * 0.2)
	say("nor once the loser is back", told.is_empty() and not v.alive() and a.alive())
	await fight(0.1)
	await ticks(330)
	await hurts(w, all * 0.2)
	say("nor when they have stopped fighting", told.is_empty() and not v.alive())
	await anew()
	v.health = all * 0.12
	await ticks(2)
	await hurts(a, all * 0.02)
	await hurts(w, all * 0.2)
	say("nor from somebody who had hardly begun", told.is_empty() and not v.alive())
	await anew()
	await hurts(w, 5.0)
	await ticks(630)
	await hurts(a, all * 0.9 - 5.0)
	await hurts(w, all * 0.2)
	say("whoever left long ago is an outsider again: stolen", told == [[w, a, v]], told.size())
	await anew()
	await hurts(a, all * 0.6)
	await ticks(400)
	await hurts(a, all * 0.3)
	await ticks(200)
	await hurts(v, 5.0, a)
	await hurts(w, all * 0.2)
	say("the victim still hits back: they are still fighting", told == [[w, a, v]], told.size())
	await fight(0.1)
	arena.harm(v, 99.0)
	await ticks(3)
	say("somebody's own doing is no theft", told.is_empty() and not v.alive())


func _axes() -> void:
	var out := ""
	var least := 99.0
	for off: float in [0.0, 2.0, 4.0, 6.0, 8.0, 10.0, 12.0, 15.0, 20.0]:
		await anew(10.0, 10.0 * tan(deg_to_rad(off)))
		a.target = null
		a.intent.assist = 0.0
		a.intent.pitch = 0.0
		a.intent.yaw = 0.0
		cast(0)
		await ticks(40)
		var hit := v.health < v.def.max_health()
		out += "%d:%s " % [off, "hit" if hit else "-"]
		if not hit:
			least = minf(least, off)
	say("axes at 10 m, aimed so many degrees past them", least > 6.0 and least <= 15.0, out)


func _cords() -> void:
	var out := ""
	for aside: float in [0.0, 0.5, 0.9, 1.2, 1.5, 2.0, 2.5]:
		await anew(2.4, aside)
		a.intent.assist = 0.0
		cast(1)
		await ticks(26)
		out += "%.1f:%s " % [aside, "hit" if v.health < v.def.max_health() else "-"]
	say("cords, somebody so many metres beside them", "1.2:hit" in out and "2.5:-" in out, out)


func _call() -> void:
	var all := v.def.max_health()
	for t: Array in [[2.0, 0], [4.8, 0], [7.5, 40]]: # The last one runs into it later.
		await anew(t[0])
		cast(3)
		if t[1]:
			await ticks(t[1])
			v.global_position = a.global_position + Vector3(0, 0, -4.0)
		await ticks(260)
		say("the call gets somebody %.1f m away" % t[0], all - v.health > 40.0 or not v.alive(), all - v.health)
	await anew(2.0)
	v.buff("armour", 9.0, {"anchored": true})
	cast(3)
	await ticks(80)
	say("also in armour", all - v.health > 40.0, all - v.health)
	await anew(2.0)
	v.buff("armour", 0.6, {"anchored": true})
	cast(3)
	await ticks(270)
	say("or once it is gone", all - v.health > 40.0, all - v.health)
	await anew(3.0)
	a.health = 10.0
	cast(3)
	await ticks(1)
	var c := a.cast
	for i in 5:
		arena.report_hit(w, a, {"dmg": 30.0, "knock": 30.0, "stun": 0.6, "hold": 1.0 if i % 2 else 0.0}, Vector3.RIGHT, 1)
		arena._judge({"x": 1.0, "a": 2, "v": 0, "d": 5.0, "k": Vector3.RIGHT * 30.0, "st": 0.4, "melee": false, "r": true, "fl": true, "t": "venged"})
		await ticks(4)
	say("nothing knocks her out of it", a.cast == c and a.alive() and a.state == Fighter.S.FREE, [a.cast, a.alive(), a.state, a.health])
	await ticks(260)
	say("and it still lands", all - v.health > 40.0, all - v.health)
	await ticks(60)
	say("then she can be hurt again", not a.flag("deathless") and not a.flag("anchored"), a.buffs.keys())
	await anew(3.0)
	cast(3)
	await ticks(1)
	c = a.cast
	arena.cast_move.rpc(2, 3, 0, w.global_position, 0.0, 0.0, -1, 5)
	await ticks(60)
	say("time stops: it waits", a.flag("stopped") and a.cast == c, a.buffs.keys())
	await ticks(460 + 280)
	say("and goes on after it", all - v.health > 40.0 or not v.alive(), all - v.health)
	await anew(9.0)
	cast(3)
	await ticks(85)
	say("nobody there: over soon", a.cast == null and not a.flag("deathless"))
