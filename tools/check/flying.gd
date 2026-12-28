extends Node3D
## Suika as mist and the Noob Tube, in numbers: where she flies, who sees her, and where the grenade comes down.
##   godot --headless --fixed-fps 60 --path . res://tools/check/flying.tscn -- --nosteam

var arena: Arena


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats.assign(["suika", "trickshot", "koishi", "jotaro"].map(func(id: String) -> Dictionary: return Game.seat(Game.Kind.BOT, id)))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	for i in arena.fighters.size():
		arena.fighters[i].global_position = Vector3(-21 + i * 12, 0.1, 26)
	await ticks(200)
	var s := arena.fighters[0]
	var ground := s.global_position.y
	await _cast(s, 2)
	print("mist: seen by others %s, by herself %s" % [_seen(s, -1), _seen(s, 0)])
	s.intent.set_buttons(Intent.JUMP)
	await ticks(40)
	print("jump held 0.7 s: %.1f m up" % (s.global_position.y - ground))
	s.intent.set_buttons(0)
	await ticks(12)
	var was := s.global_position
	await ticks(15)
	print("let go: moves %.2f m in 0.25 s" % s.global_position.distance_to(was))
	was = s.global_position
	s.intent.pitch = 0.9
	s.intent.move = Vector3.FORWARD
	await ticks(15)
	print("forward, looking up: %.1f m ahead, %.1f m higher" % [was.z - s.global_position.z, s.global_position.y - was.y])
	s.intent.move = Vector3.ZERO
	s.intent.pitch = 0.0
	await ticks(150)
	print("mist over: seen by others %s, %.1f m above the ground" % [_seen(s, -1), s.global_position.y - ground])
	s.cooldowns.fill(0.0)
	await _cast(s, 2)
	s.intent.set_buttons(Intent.JUMP)
	await ticks(110)
	print("jump held 1.8 s: %.1f m up" % (s.global_position.y - ground))
	s.intent.set_buttons(0)
	var k := arena.fighters[2]
	await _cast(k, 2)
	print("koishi: seen by others %s, by herself %s" % [_seen(k, -1), _seen(k, 2)])
	k.die(Vector3.ZERO)
	print("koishi knocked out: seen by others %s" % _seen(k, -1))
	k.global_position = Vector3(26, 0, -26)
	s.global_position = Vector3(-26, 0.1, -26)
	var t := arena.fighters[1]
	var j := arena.fighters[3]
	for far: float in [6.0, 14.0, 25.0, 40.0]:
		t.global_position = Vector3(4, 0.1, 24)
		j.global_position = Vector3(4, 0.1, 24 - far)
		j.velocity = Vector3.ZERO
		t.cooldowns.fill(0.0)
		await ticks(20)
		var full := j.health
		t.intent.look_toward(j.center() - (t.global_position + Vector3.UP * (t.def.height * 0.95 + 0.25)), 1.0)
		await _cast(t, 5)
		var top := 0.0
		var last := Vector3.ZERO
		var secs := 0
		while not arena.shots.is_empty() and secs < 400:
			last = arena.shots.values()[0].global_position
			top = maxf(top, last.y)
			secs += 1
			await ticks(1)
		print("noob tube at %2.0f m: %.1f m high, %.2f s, ends %.1f m from him, %.0f damage" % [far, top, secs / 60.0, last.distance_to(j.center()), full - j.health])
		await ticks(120)
	get_tree().quit()


func _cast(f: Fighter, slot: int) -> void:
	arena.cast_move.rpc(f.seat, slot, 0, f.global_position, f.intent.yaw, f.intent.pitch, 1, 7)
	await ticks(14)


func _seen(f: Fighter, seat: int) -> bool:
	return f.body.find_children("*", "GeometryInstance3D", true, false).any(func(g: GeometryInstance3D) -> bool: return g.layers & Body.eyes(seat) != 0)
