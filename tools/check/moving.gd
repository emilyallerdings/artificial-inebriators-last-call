extends Node3D
## How far things carry people, in numbers: every fighter's dash, Epic Gamer's throw, slam and bag, Foxtrot's hook.
##   godot --headless --fixed-fps 60 --path . res://tools/check/moving.tscn -- --nosteam

var arena: Arena


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats.assign(["epic_gamer", "foxtrot", "jotaro", "miku", "tyler1", "suika", "pker", "zangief"].map(func(id: String) -> Dictionary: return Game.seat(Game.Kind.BOT, id)))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	for i in arena.fighters.size():
		arena.fighters[i].global_position = Vector3(-21 + i * 6, 0.1, 24)
	await ticks(60)
	for f in arena.fighters:
		var from := f.global_position
		arena.show_dodge.rpc(f.seat, Vector3.FORWARD)
		await ticks(15)
		var during := f.global_position.distance_to(from)
		await ticks(30)
		print("dash  %-12s %s  %.1f m, %.1f m until he stands" % [f.def.name, "close" if f.def.melee() else "far  ", during, f.global_position.distance_to(from)])
	var e := arena.fighters[0]
	for turn: float in [0.0, 1.0, -1.0]:
		await _start(e, 4, Vector3(-26, 0.1, 26), 0.0)
		e.intent.move = Vector3(turn, 0, 0)
		var air := 0
		var from := e.global_position
		await ticks(3)
		while not e.is_on_floor() and air < 200:
			air += 1
			await ticks(1)
		var d := e.global_position - from
		print("dead weight, stick %+.0f: lands %.1f m ahead, %.1f m aside after %.2f s, limp %s" % [turn, -d.z, d.x, air / 60.0, e.flag("limp")])
		await ticks(90)
		print("   and lies %.1f m ahead, %.1f m aside" % [from.z - e.global_position.z, e.global_position.x - from.x])
		e.intent.move = Vector3.ZERO
	await _start(e, 5, Vector3(-26, 0.1, 26), 0.0)
	var was := e.global_position
	await ticks(100)
	print("belly slam: %.1f m ahead" % was.distance_to(e.global_position))
	await _start(e, 1, Vector3(-26, 0.1, 26), 0.0)
	var bag: Shot = null
	for i in 40:
		await ticks(1)
		if bag == null and not arena.shots.is_empty():
			bag = arena.shots.values()[0]
			was = bag.global_position
	if bag:
		print("chips after %.2f s: %.1f m away, %.2f m lower" % [1.3 - bag.life, was.distance_to(bag.global_position), was.y - bag.global_position.y])
	var x := arena.fighters[1]
	for v in arena.fighters:
		if v != x:
			v.global_position = Vector3(25, 0.1, -20 + v.seat * 3)
	arena.map.unseen(Vector3(-20, 0, -28), Vector3(6, 14, 1))
	await _start(x, 1, Vector3(-20, 0.1, 28), 0.08)
	x.intent.held |= Intent.SPECIAL
	was = x.global_position
	for i in 300:
		await ticks(1)
		if x.cast == null or x.cast.released:
			print("hook: %.1f m in %.1f s" % [was.distance_to(x.global_position), i / 60.0])
			break
	await ticks(5)
	print("its cooldown: %.1f s" % x.cooldowns[1])
	get_tree().quit()


func _start(f: Fighter, slot: int, at: Vector3, pitch: float) -> void:
	f.stop_cast()
	f.state = Fighter.S.FREE
	f.velocity = Vector3.ZERO
	f.global_position = at
	f.cooldowns.fill(0.0)
	f.intent.yaw = 0.0
	f.intent.pitch = pitch
	await ticks(10)
	arena.cast_move.rpc(f.seat, slot, 0, f.global_position, 0.0, pitch, -1, 5)
