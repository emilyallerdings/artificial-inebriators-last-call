extends Node3D
## Sonic.exe, measured: his speed, the string and what breaks it, the three stages of the spin, the spring, the ghost, the bite and the munch.
##   godot --headless --path . --fixed-fps 60 res://tools/check/rewrite_sonic.tscn -- --nosteam

const Exe := preload("res://src/roster/rewrite_sonic.gd")

var arena: Arena
var me: Fighter
var foe: Fighter
var bad := 0


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(what: String, got: float, least: float, most: float) -> void:
	var ok := got >= least and got <= most
	bad += 0 if ok else 1
	print("%s %s: %.2f (%.2f to %.2f)" % ["ok " if ok else "BAD", what, got, least, most])


func fresh(gap: float) -> void:
	me.intent.set_buttons(0)
	me.intent.move = Vector3.ZERO
	for v: Fighter in [me, foe]:
		if not v.alive():
			arena._back.erase(v.seat)
		v.spawn(Vector3(0, 0.05, 14.0 if v == me else 14.0 - gap), 0.0)
		v.intent.pitch = 0.0
		v.safe = 0.0
	await ticks(20)
	foe.safe = 0.0
	me.ult = 100.0


## Presses a button for some ticks.
func press(slot: int, n := 1) -> void:
	me.intent.set_buttons(Intent.SLOTS[slot])
	await ticks(n)
	me.intent.set_buttons(0)


func hurt() -> float:
	return foe.def.max_health() - foe.health


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "rewrite_sonic"), Game.seat(Game.Kind.BOT, "sandbag")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	me = arena.fighters[0]
	foe = arena.fighters[1]
	await ticks(30)
	await _speed()
	await _string()
	await _spins()
	await _pads()
	await _others()
	await _beast()
	print("REWRITE SONIC %d wrong" % bad)
	get_tree().quit(bad)


func _speed() -> void:
	await fresh(40.0)
	me.global_position = Vector3(0, 0.05, 28)
	me.intent.move = Vector3.FORWARD
	await ticks(120)
	check("speed after 2 s", me.velocity.length(), 6.9, 7.5)
	await ticks(125)
	check("speed after 4 s", me.velocity.length(), 9.1, 9.3)
	me.intent.move = Vector3.ZERO
	await ticks(2)
	check("speed two ticks after letting go", me.velocity.length(), 0.0, 0.01)


func _string() -> void:
	await fresh(3.5)
	var was := 0.0
	for want: float in [3.45, 3.45, 11.5, 3.45]:
		foe.global_position = Vector3(0, 0.05, 10.5)
		await press(0)
		await ticks(40)
		check("blow of the string", hurt() - was, want - 0.01, want + 0.01)
		was = hurt()
	await fresh(3.5)
	await press(0)
	await ticks(28)
	foe.global_position.z = -20.0 # The second one misses.
	await press(0)
	await ticks(28)
	foe.global_position = Vector3(0, 0.05, 10.5)
	was = hurt()
	for want: float in [3.45, 3.45]:
		await press(0)
		await ticks(28)
		check("after a miss", hurt() - was, want - 0.01, want + 0.01)
		was = hurt()
		foe.global_position = Vector3(0, 0.05, 10.5)
	arena.report_hit(foe, me, {"dmg": 1.0, "knock": 0.0}, Vector3.FORWARD, 1)
	await ticks(4)
	await press(0)
	await ticks(28)
	check("after he was hurt", hurt() - was, 3.44, 3.46)
	await fresh(4.4 + 0.42 + 0.7)
	await press(0)
	await ticks(28)
	check("from too far away", hurt(), 0.0, 0.0)


func _spins() -> void:
	# [seconds held, least and most damage, least and most metres, metres a second]
	for t: Array in [[0.0, 5.0, 5.2, 9.0, 11.0], [0.55, 6.7, 7.0, 9.0, 11.0], [0.87, 10.0, 12.0, 16.0, 18.0], [1.45, 19.0, 21.0, 23.0, 25.5], [2.0, 25.0, 25.0, 23.0, 25.5]]:
		await fresh(40.0)
		me.global_position = Vector3(0, 0.05, 25)
		foe.global_position = Vector3(0, 0.05, 18)
		await ticks(3)
		await press(1, maxi(int((t[0] + 0.1) * 60.0), 1))
		var top := 0.0
		for i in 130:
			await ticks(1)
			top = maxf(top, Vector2(me.velocity.x, me.velocity.z).length())
		check("spin held %.2f s, damage" % t[0], hurt(), t[1], t[2])
		check("  metres at %.1f m/s" % top, 25.0 - me.global_position.z, t[3], t[4])
	await fresh(6.0)
	me.intent.set_buttons(Intent.SPECIAL)
	await ticks(30)
	for knock: float in [0.0, 12.0, 30.0]: # A scratch, a stagger, and one that would send him flying.
		var had := me.health
		arena._judge({"a": foe.seat, "v": me.seat, "d": 5.0, "k": Vector3(1, 0.4, 0).normalized() * knock, "st": 0.5, "melee": true, "n": 1})
		await ticks(3)
		check("still winding up after a blow of %d" % knock, 1.0 if me.cast and not me.cast.released else 0.0, 1.0, 1.0)
		check("  which hurt him", had - me.health, 5.0, 5.0)
	foe.global_position = Vector3(9, 0.05, 0)
	await ticks(75)
	me.intent.set_buttons(0)
	await ticks(20)
	var there := me.global_position
	arena._judge({"a": foe.seat, "v": me.seat, "d": 5.0, "k": Vector3(1, 0.4, 0).normalized() * 30.0, "st": 0.5, "melee": true, "n": 1})
	await ticks(20)
	check("rolls on after a blow, metres in a third of a second", me.global_position.distance_to(there), 6.0, 7.0)
	await ticks(100)
	check("nothing left of it", 1.0 if me.has_buff("spinning") else 0.0, 0.0, 0.0)


func _pads() -> void:
	await fresh(30.0)
	await press(2)
	var top := 0.0
	for i in 60:
		await ticks(1)
		top = maxf(top, me.global_position.y)
	check("spring, metres up", top, 9.5, 10.5)
	await fresh(30.0)
	foe.global_position = me.global_position + Vector3(1.2, 0, 0)
	await press(2)
	await ticks(30)
	foe.global_position = Vector3(0, 0.05, 14)
	me.global_position.x = 6.0
	top = 0.0
	for i in 150:
		await ticks(1)
		top = maxf(top, foe.global_position.y)
	check("enemy on the pad, metres up", top, 9.0, 10.6)
	check("  damage when they land", hurt(), 12.0, 12.0)
	for slot: int in [0, 1]:
		await fresh(30.0)
		await press(2)
		await ticks(24 if slot == 0 else 40)
		foe.global_position = Vector3(0.6, 0.05, 14) if slot == 1 else me.global_position + Vector3.DOWN * 3.0
		await press(slot)
		await ticks(80)
		check(["claw from above", "slam from above"][slot], hurt(), [3.44, 15.0][slot], [3.46, 15.0][slot])


func _others() -> void:
	await fresh(28.0)
	await press(4)
	var gap := 0.0
	for i in 400:
		await ticks(1)
		for t: Thing in arena.things.values():
			if t.mem.has("goner") and gap == 0.0:
				gap = t.global_position.distance_to(foe.global_position)
	check("ghost begins this far away", gap, 14.5, 15.2)
	check("ghost, damage", hurt(), 18.0, 18.0)
	await fresh(3.6)
	await press(5)
	var out := 0
	for i in 150:
		await ticks(1)
		out += 1 if foe.has_buff("chomped") else 0
	check("chomp, damage", hurt(), 10.0, 10.0)
	check("  seconds of stun", out / 60.0, 1.45, 1.6)
	check("seconds until his ult is full", me.def.ult_time, 49.49, 49.51)
	await fresh(3.0)
	me.intent.yaw = PI
	await press(5)
	await ticks(50)
	check("chomp the other way", hurt(), 0.0, 0.0)


func _beast() -> void:
	await fresh(30.0)
	await press(3)
	var secs := 0
	var top := 0.0
	me.intent.move = Vector3.FORWARD
	for i in 1000:
		await ticks(1)
		if me.has_buff("beast"):
			secs += 1
		if i > 250:
			me.intent.move = Vector3.ZERO
		top = maxf(top, Vector2(me.velocity.x, me.velocity.z).length())
	check("beast, seconds", secs / 60.0, 11.9, 12.7)
	check("  top speed", top, 7.5, 9.1)
	await fresh(12.0)
	await press(3)
	await ticks(80)
	foe.global_position = me.global_position + Vector3(0, 0, -3)
	await press(0)
	await ticks(30)
	check("grabbed", 1.0 if foe.state == Fighter.S.HELD else 0.0, 1.0, 1.0)
	var was := foe.health
	await ticks(60)
	check("  damage in a second", was - foe.health, 22.5, 37.5)
	var t := 0
	while foe.state == Fighter.S.HELD and t < 200: # Seven presses a second.
		foe.intent.set_buttons(Intent.JUMP if t % 9 < 4 else 0)
		await ticks(1)
		t += 1
	check("  seconds of hammering until free", t / 60.0, 0.6, 1.2)
	foe.intent.set_buttons(0)
	await fresh(12.0)
	foe.health = 40.0
	await press(3)
	await ticks(80)
	foe.global_position = me.global_position + Vector3(0, 0, -3)
	await press(0)
	await ticks(120)
	check("eaten alive", 0.0 if foe.alive() else 1.0, 1.0, 1.0)
	check("  thrown away", foe.velocity.length(), 0.0, 6.0)
	await fresh(12.0)
	for beast in [false, true]:
		if beast:
			await press(3)
			await ticks(80)
		for from in [foe.seat, -1]: # Somebody else, and the map.
			var had := me.health
			arena._judge({"a": from, "v": me.seat, "d": 20.0, "k": Vector3.UP, "st": 0.0, "melee": false, "r": true})
			await ticks(5)
			check("%s hit for 20 by %s" % ["beast" if beast else "himself", "somebody" if from >= 0 else "the map"], had - me.health, 4.9 if beast and from >= 0 else 19.9, 5.1 if beast and from >= 0 else 20.1)
	me.die(Vector3.ZERO)
	await ticks(5)
	check("himself again when he dies", 1.0 if me.body.beast or me.buffs.size() > 0 else 0.0, 0.0, 0.0)
