extends Node3D
## Master Yoda, measured: his speeds and jumps, the strikes, what the deflecting sends back and what it doesn't, the push and its walls, the pull, the
## ketamine's debts, the shield out of pain, and the Civic with and without a wall.
##   godot --headless --path . --fixed-fps 60 res://tools/check/yoda.tscn -- --nosteam [--only=moves,strikes,deflect,push,ketamine,pain,civic]

const Yoda := preload("res://src/roster/yoda.gd")

var arena: Arena
var me: Fighter
var foe: Fighter
var bad := 0


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(what: String, got: float, least: float, most: float) -> void:
	var ok := got >= least - 0.001 and got <= most + 0.001
	bad += 0 if ok else 1
	print("%s %s: %.2f (%.2f to %.2f)" % ["ok " if ok else "BAD", what, got, least, most])


## Both on the floor, he at z = 14, looking at the other one `gap` metres away.
func fresh(gap: float, at := 14.0) -> void:
	for v: Fighter in [me, foe]:
		v.intent.set_buttons(0)
		v.intent.move = Vector3.ZERO
		if not v.alive():
			arena._back.erase(v.seat)
		v.spawn(Vector3(0, 0.05, at if v == me else at - gap), 0.0 if v == me else PI)
		v.intent.pitch = 0.0
		v.safe = 0.0
	arena._steady.clear()
	await ticks(20)
	for v: Fighter in [me, foe]:
		v.safe = 0.0
		v.ult = 100.0


func press(slot: int, n := 1, who: Fighter = null) -> void:
	var f := who if who else me
	f.intent.set_buttons(Intent.SLOTS[slot])
	await ticks(n)
	f.intent.set_buttons(0)


func lost(v: Fighter) -> float:
	return v.def.max_health() - v.health


## A wall across the way.
func build_wall(z: float) -> float:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(20, 8, 1)
	b.add_child(c)
	add_child(b)
	b.global_position = Vector3(0, 4, z - 0.5)
	return z


func strike(d: float, knock := 0.0, slot := 1) -> void:
	arena._judge({"a": foe.seat, "v": me.seat, "d": d, "k": Vector3(0, 0.3, 1).normalized() * knock, "st": 0.2, "melee": true, "n": slot})


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "yoda"), Game.seat(Game.Kind.BOT, Game.args.get("foe", "spy"))]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	me = arena.fighters[0]
	foe = arena.fighters[1]
	await ticks(30)
	for what: String in str(Game.args.get("only", "moves,strikes,deflect,push,ketamine,pain,civic")).split(","):
		await call("_" + what)
	print("YODA %d wrong" % bad)
	get_tree().quit(bad)


func _moves() -> void:
	check("health", me.def.max_health(), 80.0, 80.0)
	await fresh(40.0, 24.0)
	me.intent.move = Vector3.FORWARD
	await ticks(40)
	check("speed on the ground", Vector2(me.velocity.x, me.velocity.z).length(), 5.5, 5.7)
	var jumps := 0
	var top := 0.0
	for i in 5: # Five presses, three jumps.
		var up := me.velocity.y
		me.intent.set_buttons(Intent.JUMP)
		await ticks(2)
		me.intent.set_buttons(0)
		jumps += 1 if me.velocity.y > up + 3.0 else 0
		for k in 20:
			await ticks(1)
			top = maxf(top, me.global_position.y)
		if i == 1:
			check("speed in the air", Vector2(me.velocity.x, me.velocity.z).length(), 12.8, 13.4)
	check("jumps without touching the floor", jumps, 3, 3)
	check("  metres up", top, 4.5, 8.0)


func _strikes() -> void:
	await fresh(1.9)
	var was := 0.0
	for want: float in Yoda.STRIKES:
		foe.global_position = me.global_position + Vector3.FORWARD * 1.9
		await press(0)
		await ticks(15 if want < 5.0 else 24)
		check("strike", lost(foe) - was, want, want)
		was = lost(foe)
	# Which way he flies, how far ahead the other one is, damage, which step it is.
	for t: Array in [[Vector3.ZERO, -1.6, 5.0, 100], [Vector3.RIGHT, 1.6, 5.0, 100], [Vector3.LEFT, -1.6, 5.0, 100], [Vector3.RIGHT, 2.6, 0.0, 100], [Vector3.FORWARD, 1.6, 10.0, 102], [Vector3.BACK, 1.6, 10.0, 103], [Vector3.FORWARD, -1.8, 0.0, 102]]:
		await fresh(1.8)
		me._step_left = 0.0
		me.velocity.y = Fighter.JUMP
		await ticks(6)
		foe.global_position = me.global_position + Vector3.FORWARD * t[1]
		me.intent.move = t[0]
		me.intent.set_buttons(Intent.ATTACK)
		await ticks(1)
		me.intent.set_buttons(0)
		var step := me.cast.step if me.cast else -1
		for i in 32: # Side by side all the way.
			foe.global_position = me.global_position + Vector3.FORWARD * t[1]
			foe.velocity = Vector3.ZERO
			await ticks(1)
		check("strike in the air going %s, somebody %.1f m ahead" % [t[0], t[1]], lost(foe), t[2], t[2])
		check("  which one", step, t[3], t[3])
	check("  he stands straight again", me.body.model.basis.y.y, 0.99, 1.01)
	# How soon the next one comes.
	for air: bool in [false, true]:
		await fresh(20.0)
		var began := 0
		me.intent.set_buttons(Intent.ATTACK)
		await ticks(2)
		var id := me.cast.id
		if air:
			me.global_position.y = 6.0
			me.velocity.y = 8.0
			while me.cast and me.cast.id == id:
				await ticks(1)
			id = me.cast.id if me.cast else 0
		while me.cast == null or me.cast.id == id:
			await ticks(1)
			began += 1
		me.intent.set_buttons(0)
		check("ticks from one strike to the next %s" % ("in the air" if air else "on the ground"), began, 10, 15)


## A shot of the other one's.
func shoot(o: Dictionary) -> void:
	var c := Cast.new()
	c.f = foe
	c.arena = arena
	c.move = Move.new("test")
	c.slot = 1
	c.id = randi()
	c.target = me
	c.shoot({"from": foe.center(), "dir": me.center() - foe.center(), "speed": 40.0, "life": 2.0, "knock": 2.0}.merged(o, true))


func _deflect() -> void:
	var kinds := {"shot": {"dmg": 10.0}, "homing shot": {"dmg": 10.0, "homing": 300.0, "speed": 20.0}, "rocket": {"blast": {"radius": 3.0, "dmg": 10.0, "knock": 5.0}, "speed": 30.0}, "lob": {"dmg": 10.0, "gravity": 14.0, "up": 1.6, "speed": 30.0}}
	for kind: String in kinds:
		await fresh(9.0)
		me.intent.set_buttons(Intent.SPECIAL)
		await ticks(12)
		shoot(kinds[kind])
		await ticks(90)
		check("%s, damage to him" % kind, lost(me), 0.0, 0.0)
		check("  to whoever fired it", lost(foe), 9.9, 12.1)
	await fresh(9.0)
	await press(1, 12)
	await ticks(20)
	shoot({"dmg": 10.0})
	await ticks(40)
	check("shot, not deflecting any more", lost(me), 10.0, 10.0)
	await fresh(9.0)
	me.intent.set_buttons(Intent.SPECIAL)
	await ticks(12)
	arena.report_hit(foe, me, {"dmg": 10.0, "knock": 3.0, "melee": false, "bullet": true}, Vector3.BACK, 0)
	await ticks(3)
	check("bullet, damage to him", lost(me), 0.0, 0.0)
	check("  to whoever fired it", lost(foe), 12.0, 12.0)
	arena.report_hit(foe, me, {"dmg": 10.0, "knock": 3.0}, Vector3.BACK, 0)
	await ticks(3)
	check("a blow gets through", lost(me), 10.0, 10.0)
	me.intent.set_buttons(Intent.SPECIAL | Intent.JUMP)
	await ticks(4)
	check("jumps while deflecting, m/s", me.velocity.y, 5.0, 12.0)
	check("  and goes on", 1.0 if me.has_buff("deflecting") else 0.0, 1.0, 1.0)
	me.intent.set_buttons(Intent.SPECIAL)
	await ticks(200)
	check("  but not for ever", 1.0 if me.has_buff("deflecting") else 0.0, 0.0, 0.0)
	await fresh(1.6)
	me.intent.set_buttons(Intent.SPECIAL)
	await ticks(62)
	check("deflecting next to somebody for a second", lost(foe), 8.0, 12.0)
	me.intent.set_buttons(0)
	await fresh(3.2)
	me.intent.set_buttons(Intent.SPECIAL)
	await ticks(60)
	check("  out of reach", lost(foe), 0.0, 0.0)
	me.intent.set_buttons(0)
	# A real gun: the Spy's.
	if foe.def.id == "spy":
		await fresh(9.0)
		me.intent.set_buttons(Intent.SPECIAL)
		await ticks(10)
		foe.intent.pitch = asin((me.center() - foe.global_position - Vector3.UP * foe.def.height * 0.93).normalized().y)
		await press(0, 1, foe)
		await ticks(14)
		check("the Spy's revolver, damage to him", lost(me), 0.0, 0.0)
		check("  to the Spy", lost(foe), 1.0, 60.0)


func _push() -> void:
	for t: Array in [[6.0, 0.0, 4.0], [6.0, 6.5, 0.0], [11.0, 0.0, 0.0]]: # How far ahead, how far aside, damage.
		await fresh(t[0])
		foe.global_position.x = t[1]
		await ticks(2)
		var from := foe.global_position
		await press(2)
		await ticks(40)
		check("push at %d m, %.1f aside" % [t[0], t[1]], lost(foe), t[2], t[2])
		check("  metres back", foe.global_position.distance_to(from), 9.0 if t[2] > 0.0 else 0.0, 25.0 if t[2] > 0.0 else 0.2)
	for gap: float in [3.0, 8.0]:
		var fast: Array[float] = []
		for way: Vector3 in [Vector3.BACK, Vector3.FORWARD]: # Going back it is the push, going forward the pull.
			await fresh(gap)
			me.intent.move = way
			await press(2)
			me.intent.move = Vector3.ZERO
			var top := 0.0
			var least := 99.0
			for i in 60:
				await ticks(1)
				top = maxf(top, Vector2(foe.velocity.x, foe.velocity.z).length())
				least = minf(least, foe.global_position.distance_to(me.global_position))
			fast.append(top)
			if way == Vector3.FORWARD:
				check("pull from %d m, damage" % gap, lost(foe), 4.0, 4.0)
				check("  ends that near", (foe.global_position - me.global_position).length(), 0.0, 3.6)
				check("  as fast as the push, m/s off", absf(fast[1] - fast[0]), 0.0, 1.5)
	await fresh(4.0)
	var wall := build_wall(-20.0)
	me.global_position.z = wall + 7.0
	foe.global_position.z = wall + 3.0
	await ticks(3)
	await press(2)
	await ticks(60)
	check("push into a wall", lost(foe), 22.0, 22.0)


func _ketamine() -> void:
	await fresh(9.0)
	await press(4)
	await ticks(30)
	var began := arena.clock
	var dealt: float = arena.dealt[foe.seat]
	strike(40.0)
	await ticks(2)
	check("on ketamine, damage at once", lost(me), 0.0, 1.0)
	await ticks(int((5.0 - arena.clock + began) * 60.0))
	check("  after 5 s", lost(me), 17.0, 21.0)
	check("  counts for whoever did it", arena.dealt[foe.seat] - dealt, 17.0, 21.0)
	await ticks(340)
	check("  after 10 s", lost(me), 39.9, 40.1)
	await ticks(60)
	check("  and no more", lost(me), 39.9, 40.1)
	strike(5.0)
	await ticks(2)
	check("sober again, damage at once", lost(me), 44.9, 45.1)
	await fresh(9.0)
	me.cooldowns.fill(0.0)
	var had: int = arena.scores[foe.seat]
	await press(4)
	await ticks(30)
	strike(100.0)
	await ticks(60)
	check("a deadly blow on ketamine: alive a second later", 1.0 if me.alive() else 0.0, 1.0, 1.0)
	for i in 600:
		if me.alive():
			await ticks(1)
	check("  dead of it in the end", 0.0 if me.alive() else 1.0, 1.0, 1.0)
	check("  and the knockout is for whoever dealt it", arena.scores[foe.seat] - had, 1.0, 1.0)
	await fresh(9.0)
	check("  nothing owed in the next life", Yoda._debt(me), 0.0, 0.0)


func _pain() -> void:
	await fresh(9.0)
	await press(5)
	await ticks(10)
	strike(20.0, 30.0)
	strike(15.0)
	await ticks(5)
	check("enduring, damage", lost(me), 0.0, 0.0)
	check("  is not thrown", 1.0 if me.state == Fighter.S.FREE else 0.0, 1.0, 1.0)
	check("  shield", me.shield(), 35.0, 35.0)
	await ticks(200)
	strike(30.0)
	await ticks(3)
	check("afterwards the shield takes it", me.shield(), 5.0, 5.0)
	check("  and he nothing", lost(me), 0.0, 0.0)
	strike(10.0)
	await ticks(3)
	check("until it is gone", lost(me), 5.0, 5.0)
	await fresh(9.0)
	me.cooldowns.fill(0.0)
	await press(4)
	await ticks(50)
	strike(40.0)
	await ticks(2)
	await press(5)
	await ticks(170)
	check("everything he owes becomes shield", me.shield(), 37.0, 40.5)
	check("  and he owes nothing", Yoda._debt(me), 0.0, 0.0)
	check("  nor lost more than had come due before", lost(me), 0.0, 3.0)


func _civic() -> void:
	await fresh(8.0, 26.0)
	var from := me.global_position
	await press(3)
	await ticks(24)
	check("no car yet", 1.0 if me.has_meta("civic") else 0.0, 0.0, 0.0)
	await ticks(12)
	check("  but now", 1.0 if me.has_meta("civic") else 0.0, 1.0, 1.0)
	await ticks(int(Yoda.GETS_IN * 60.0) - 1)
	check("on the bonnet", 1.0 if foe.state == Fighter.S.HELD else 0.0, 1.0, 1.0)
	check("  damage so far", lost(foe), Yoda.RUN_OVER, Yoda.RUN_OVER)
	me.intent.set_buttons(Intent.JUMP)
	await ticks(4)
	me.intent.set_buttons(0)
	check("jumps out: no car", 1.0 if me.has_meta("civic") else 0.0, 0.0, 0.0)
	await ticks(20)
	check("  metres driven", from.distance_to(me.global_position), 12.0, 22.0)
	check("  whoever was on it flies on", lost(foe), Yoda.RUN_OVER + Yoda.THROWN, Yoda.RUN_OVER + Yoda.THROWN)
	await fresh(8.0, 24.0)
	foe.global_position.x = 15.0
	await press(3)
	var far := 0.0
	for i in 320: # The map is too short for all of it: back to the start whenever he has come to its middle.
		var was := me.global_position
		await ticks(1)
		far += maxf(was.z - me.global_position.z, 0.0)
		if me.global_position.z < 0.0:
			me.global_position.z += 24.0
	check("all the way, metres", far, 84.0, 92.0)
	for aside: Array in [[1.35, 1.0], [1.65, 0.0]]:
		await fresh(12.0, 26.0)
		foe.global_position.x = aside[0]
		await press(3)
		await ticks(int(Yoda.GETS_IN * 60.0) + 40)
		check("somebody %.2f m to the side: caught" % aside[0], 1.0 if foe.state == Fighter.S.HELD else 0.0, aside[1], aside[1])
	await fresh(8.0)
	var wall := build_wall(-20.0)
	me.global_position.z = wall + 18.0
	foe.global_position.z = wall + 9.0
	foe.health = 100.0
	await ticks(3)
	var had := foe.health
	await press(3)
	await ticks(230)
	check("into a wall with somebody on it", had - foe.health, Yoda.RUN_OVER + Yoda.CRASHED, Yoda.RUN_OVER + Yoda.CRASHED + 6.0)
	check("  car gone, he is free", 1.0 if me.cast == null and not me.has_meta("civic") and me.body.position == Vector3.ZERO else 0.0, 1.0, 1.0)
	check("  and so are they", 1.0 if foe.state != Fighter.S.HELD else 0.0, 1.0, 1.0)
