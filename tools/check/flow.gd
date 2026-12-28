extends Node3D
## The rules of being hit and of moving while attacking, one after another. Prints OK or BAD for each.
##   godot --headless --path . res://tools/check/flow.tscn -- --nosteam

var arena: Arena
var a: Fighter
var v: Fighter


func say(what: String, good: bool, more: Variant = "") -> void:
	print("%s  %s  %s" % ["OK " if good else "BAD", what, more])


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func fresh() -> void:
	await ticks(2)
	for f in arena.fighters:
		f.stop_cast()
		f.state = Fighter.S.FREE
		f.health = f.def.max_health()
		f.velocity = Vector3.ZERO
		f.freeze = 0.0
		f.safe = 0.0
		f.stun = 0.0
		f.dodge_t = 0.0
		f.dodge_wait = 0.0
		f.buffs.clear()
		f.cooldowns.fill(0.0)
	arena._steady.clear()
	a.global_position = Vector3(0, 0.1, 2)
	v.global_position = Vector3(0, 0.1, 0)
	await ticks(12)


func start(f: Fighter, slot: int) -> void:
	arena.cast_move.rpc(f.seat, slot, 0, f.global_position, f.intent.yaw, 0.0, -1, 5)


func strike(slot: int, o: Dictionary) -> void:
	arena.report_hit(a, v, o, v.global_position - a.global_position, slot)


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "jotaro"), Game.seat(Game.Kind.BOT, "miku")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	a = arena.fighters[0]
	v = arena.fighters[1]
	await ticks(60)
	var shot := {"dmg": 4.0, "knock": 16.0, "melee": false}
	await fresh()
	start(v, 1)
	for i in 6:
		strike(0, shot)
		await ticks(3)
	say("six basic shots don't stop a special", v.cast != null and v.state == Fighter.S.FREE and v.freeze <= 0.0)
	say("they do hurt", v.health < v.def.max_health() - 20.0, v.health)
	await fresh()
	for i in 5:
		strike(0, {"dmg": 5.0, "knock": 3.0})
		await ticks(4)
	say("five quick blows don't launch or stun", v.state == Fighter.S.FREE)
	await fresh()
	strike(0, {"dmg": 9.0, "knock": 14.0})
	say("the last blow of a string staggers", v.state == Fighter.S.HURT, v.velocity.length())
	v.state = Fighter.S.FREE
	strike(0, {"dmg": 9.0, "knock": 14.0})
	say("not twice in a row", v.state == Fighter.S.FREE)
	await fresh()
	strike(1, {"dmg": 12.0, "knock": 13.0})
	say("a small special only staggers", v.state == Fighter.S.HURT)
	await fresh()
	strike(1, {"dmg": 12.0, "knock": 21.0})
	say("the biggest specials still launch", v.state == Fighter.S.LAUNCHED)
	await fresh()
	start(v, 3)
	await ticks(20)
	strike(0, shot)
	strike(1, {"dmg": 12.0, "knock": 25.0})
	strike(2, {"dmg": 2.0, "knock": 0.0, "hold": 1.0})
	strike(3, {"dmg": 9.0, "knock": 26.0})
	say("an ultimate goes on through shots, launches, grabs and ultimates", v.ulting() and v.state == Fighter.S.FREE)
	await fresh()
	strike(1, {"dmg": 2.0, "knock": 0.0, "hold": 1.0, "flurry": true})
	say("grabs still hold", v.state == Fighter.S.HELD)
	strike(1, {"dmg": 12.0, "knock": 15.0})
	say("throws out of a grab still launch", v.state == Fighter.S.LAUNCHED)
	await fresh()
	v.health = 2.0
	strike(0, shot)
	say("a killing shot still sends them flying", not v.alive() and v.velocity.length() >= 27.0, v.velocity.length())
	await get_tree().create_timer(4.5).timeout
	await fresh()
	# Moving. The stick and the buttons are pressed by hand here.
	for slot: int in [0, 2]:
		await fresh()
		start(a, slot)
		await ticks(3)
		a._buffer[Intent.JUMP] = 0.16
		await ticks(3)
		say("jumping in the middle of move %d keeps it going" % slot, a.velocity.y > 3.0 and a.cast != null and a.cast.slot == slot, a.velocity.y)
		await fresh()
		start(a, slot)
		await ticks(3)
		arena.show_dodge.rpc(0, Vector3.RIGHT)
		await ticks(3)
		say("dashing in the middle of move %d keeps it going" % slot, a.dodge_t > 0.0 and a.cast != null and a.cast.slot == slot)
	await fresh()
	start(v, 3)
	await ticks(20)
	v._buffer[Intent.JUMP] = 0.16
	v._buffer[Intent.DODGE] = 0.16
	await ticks(4)
	say("Miku can't jump or dash out of her beam", v.ulting() and v.dodge_t <= 0.0 and v.velocity.y < 3.0)
	await fresh()
	start(a, 0)
	await ticks(ceili(a.def.attack[0].cancel * 0.6 * 60.0) + 3) # However slow the punch is.
	say("a missed swing flows into a special", a.can_use(1) and not a.can_use(0), a.cast.t if a.cast else -1)
	await fresh()
	a.ult = 0.0
	v.ult = 0.0
	strike(1, {"dmg": 30.0, "knock": 3.0})
	say("damage gives no ultimate", a.ult < 1.0 and v.ult < 1.0)
	await ticks(120)
	say("time does", absf(a.ult - 200.0 / a.def.ult_time) < 0.6, a.ult)
	get_tree().quit()
