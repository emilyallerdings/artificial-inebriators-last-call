extends Node3D
## The AE86 as a car: gas, brakes, steering, drift, nitro, hop and boost, walls, stairs and edges, the bumper, its four buttons, the king and
## the wreck. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/ae86.tscn -- --nosteam [--only=drive,bumper,moves,end] and [--only=bots --on=pier]
## With pictures instead:  ... res://tools/check/ae86.tscn -- --windowed --shy --nosteam --out=folder

const Driving := preload("res://src/roster/parts/ae86_driving.gd")

var arena: Arena
var me: Fighter
var foe: Fighter
var other: Fighter
var bad := 0
var cam: Camera3D
var ground: StaticBody3D
const HOME := Vector3(0, 60.05, 0) ## On a slab of its own over the map, where nothing is in the way.
const HALF := 45.0


func _ready() -> void:
	var a: Dictionary = Game.args
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": a.get("map", "square_one"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "ae86"), Game.seat(Game.Kind.BOT, "miku"), Game.seat(Game.Kind.BOT, "jotaro")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	me = arena.fighters[0]
	foe = arena.fighters[1]
	other = arena.fighters[2]
	ground = _block(HOME + Vector3.DOWN * 0.55, Vector3(HALF * 2, 1, HALF * 2))
	await _wait(0.3)
	if a.has("out"):
		await _pictures(a)
	else:
		var only: PackedStringArray = str(a.get("only", "drive,run,bumper,moves,end")).split(",")
		for part in only:
			await call("_" + part)
		print("%d wrong" % bad)
	get_tree().quit()


func _block(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = size
	s.shape = x
	b.add_child(s)
	var m := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = size
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("6d7078")
	m.material_override = mat
	b.add_child(m)
	add_child(b)
	b.global_position = at
	return b


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await get_tree().physics_frame


func say(what: String, ok: bool, got: Variant = "") -> void:
	if not ok:
		bad += 1
	print("%s  %s  %s" % ["OK " if ok else "BAD", what, got])


func _set_up(far := 30.0) -> void:
	for v in arena.fighters:
		if not v.alive():
			arena._back.erase(v.seat)
			v.spawn(HOME, 0.0)
		if v.cast:
			v.cast.finish()
		v.velocity = Vector3.ZERO
		v.state = Fighter.S.FREE
		v.stun = 0.0
		v.safe = 0.0
		v.freeze = 0.0
		v.buffs.clear()
		v.mem.clear()
		v._buffer.clear()
		v._dash_left = 0.0
		v._apply_size()
		v.cooldowns.fill(0.0)
		v.health = v.def.max_health()
		v.intent.move = Vector3.ZERO
		v.intent.yaw = 0.0
		v.intent.set_buttons(0)
	arena._steady.clear()
	me.global_position = HOME
	me.facing = 0.0
	me.mem.stick = true
	foe.global_position = HOME + Vector3(0, 0, -far)
	other.global_position = HOME + Vector3(20, 0, 20)
	await _wait(0.15)


## Stick and buttons for so long.
func _hold(stick: Vector2, buttons: int, secs: float, each := Callable()) -> void:
	for i in int(secs * 60.0):
		me.intent.move = Basis(Vector3.UP, me.intent.yaw) * Vector3(stick.x, 0, -stick.y)
		me.intent.set_buttons(buttons)
		await get_tree().physics_frame
		if each.is_valid():
			each.call()
	me.intent.move = Vector3.ZERO
	me.intent.set_buttons(0)


func _cast(f: Fighter, slot: int) -> void:
	arena.cast_move.rpc(f.seat, slot, 0, f.global_position, f.intent.yaw, 0.0, -1, randi())


func _drive() -> void:
	foe.global_position = HOME
	await _set_up(-40.0)
	me.global_position = HOME + Vector3(0, 0, 30)
	await _hold(Vector2(0, 1), 0, 1.0)
	say("full gas for a second: 17 m/s, and a little more by now", Driving.along(me) > 17.0 and Driving.along(me) < 19.5, "%.1f" % Driving.along(me))
	say("and straight ahead", absf(me.global_position.x) < 0.1 and me.global_position.z < 25.0, me.global_position)
	await _hold(Vector2(0, -1), 0, 0.42)
	say("the brakes stop it in under half a second", absf(Driving.along(me)) < 2.5, "%.1f" % Driving.along(me))
	await _hold(Vector2(0, -1), 0, 1.0)
	say("then it backs up at 42 percent", absf(Driving.along(me) + 7.1) < 0.6, "%.1f" % Driving.along(me))
	await _set_up(-40.0)
	me.facing = 0.0
	await _hold(Vector2(1, 0), 0, 0.6)
	say("standing still it can't turn or sidestep", absf(me.facing) < 0.02 and me.global_position.distance_to(HOME) < 0.2, "%.2f %s" % [me.facing, me.global_position - HOME])
	await _hold(Vector2(1, 0), Intent.DODGE, 0.3)
	say("and there is no dodge", me.dodge_t <= 0.0 and me.dodge_wait <= 0.0 and me.global_position.distance_to(HOME) < 0.2)
	await _hold(Vector2(0, 1), 0, 0.7)
	await _hold(Vector2(1, 1), 0, 0.5)
	say("right on the stick turns it right", me.facing < -0.8 and me.facing > -2.4, "%.2f rad" % me.facing)
	say("with grip it goes where its nose points", absf(Driving.slip(me)) < 4.0, "%.1f m/s sideways" % Driving.slip(me))
	# Drift.
	await _set_up(-40.0)
	me.global_position = HOME + Vector3(0, 0, 25)
	me.mem.n2o = 20.0
	await _hold(Vector2(0, 1), 0, 0.9)
	var most := [0.0, 0.0]
	await _hold(Vector2(0.8, 1), Intent.DODGE, 1.2, func() -> void: most[0] = maxf(most[0], absf(Driving.slip(me))))
	var tank := Driving.tank(me)
	var before := Driving.along(me)
	await _hold(Vector2(0, 1), 0, 0.1)
	say("the handbrake lets the tail go", most[0] > 6.0, "%.1f m/s sideways" % most[0])
	say("a drift fills the nitro", tank > 32.0, "20 -> %.0f" % tank)
	say("and letting go kicks it on", Driving.along(me) > before + 2.0 and me.mem.drift == 0.0, "%.1f -> %.1f" % [before, Driving.along(me)])
	await _set_up(-40.0)
	await _hold(Vector2(0, 1), Intent.POWER, 0.3)
	say("only the dodge button is the handbrake, not F", not me.mem.get("brake", false))
	# Nitro.
	await _set_up(-40.0)
	me.global_position = HOME + Vector3(0, 0, 40)
	await _hold(Vector2(0, 1), Intent.ATTACK, 1.0)
	say("nitro: up to 23 m/s and a little more", Driving.along(me) > 21.0 and Driving.along(me) < 26.5, "%.1f" % Driving.along(me))
	say("a second of it takes 22 out of the tank", absf(Driving.tank(me) - 78.0) < 2.0, "%.0f" % Driving.tank(me))
	me.mem.n2o = 1.0
	await _hold(Vector2(0, 0), Intent.ATTACK, 0.3)
	say("empty it stops, until the button is let go", not me.mem.nitro and Driving.tank(me) < 3.0, "%.1f %s" % [Driving.tank(me), me.mem.nitro])
	# Jumps.
	await _set_up(-40.0)
	me.global_position = HOME + Vector3(0, 0, 25)
	await _hold(Vector2(0, 1), 0, 0.6)
	var top := [0.0]
	await _hold(Vector2(0, 1), Intent.JUMP, 0.05)
	await _hold(Vector2(0, 1), 0, 0.25, func() -> void: top[0] = maxf(top[0], me.global_position.y - HOME.y))
	var fast := Driving.along(me)
	say("jump: a hop", top[0] > 1.5, "%.2f m" % top[0])
	await _hold(Vector2(0, 1), Intent.JUMP, 0.05)
	say("again in the air: a boost and a flip", Driving.along(me) > fast + 6.0 and float(me.mem.get("flip", -1.0)) >= 0.0 and me.mem.flip_round.x < 0.0, "%.1f -> %.1f" % [fast, Driving.along(me)])
	var up := me.velocity.y
	await _hold(Vector2(0, 0), 0, 0.05)
	await _hold(Vector2(0, 0), Intent.JUMP, 0.03)
	say("only once", me.velocity.y < up, "%.1f" % me.velocity.y)
	# A wall, stairs, an edge.
	await _set_up(-40.0)
	var wall := _block(HOME + Vector3(0, 1.5, -14), Vector3(20, 4, 1))
	await _hold(Vector2(0, 1), 0, 0.75)
	var back := [0.0]
	await _hold(Vector2(0, 1), 0, 0.5, func() -> void: back[0] = minf(back[0], Driving.along(me)))
	say("fast into a wall it bounces off", back[0] < -2.0 and me.global_position.z > HOME.z - 13.0, "%.1f m/s, %.2f m from the middle" % [back[0], me.global_position.z + 13.5])
	wall.free()
	var steps := []
	for i in 12:
		steps.append(_block(HOME + Vector3(0, 0.1 + i * 0.18 - 0.5, -8.0 - i * 0.32 - 5.0), Vector3(8, 1.0, 10.0)))
	await _set_up(-40.0)
	await _hold(Vector2(0, 1), 0, 0.95)
	say("it drives up stairs", me.global_position.y > HOME.y + 1.2, "%.2f m up, %.1f m/s" % [me.global_position.y - HOME.y, Driving.along(me)])
	for s: Node in steps:
		s.free()


func _bumper() -> void:
	for fast: float in [27.0, 17.0, 9.0]:
		await _set_up(9.0)
		me.velocity = Vector3(0, 0, -fast)
		me.mem.run = 50.0 if fast > 20.0 else 0.0
		var seen := [0.0, 0.0, false]
		await _hold(Vector2(0, minf(fast / 17.0, 1.0)), 0, 1.1, func() -> void:
			if foe.health < foe.def.max_health() and not seen[2]:
				seen[2] = true
				seen[0] = 1.0 - foe.health / foe.def.max_health()
				seen[1] = Driving.along(me))
		say("run into at %d m/s: %d percent of their health" % [fast, roundi(100.0 * Driving.share(fast))], absf(seen[0] - Driving.share(fast)) < 0.03, "%.0f%%, car then %.1f m/s" % [seen[0] * 100.0, seen[1]])
		say("  it goes on slower, through them", seen[1] < fast * 0.75 and seen[1] > fast * 0.5 and me.global_position.z < HOME.z - 9.0)
	await _set_up(9.0)
	_cast(me, 5)
	await _hold(Vector2(0, 1), 0, 0.75)
	say("overclocked: faster, and not slowed by it", Driving.along(me) > 20.0 and foe.health < foe.def.max_health() * 0.8, "%.1f m/s, health %.0f" % [Driving.along(me), foe.health])
	await _set_up(3.4)
	foe.global_position.x += 0.3
	await _hold(Vector2(0, 0.25), 0, 1.4)
	say("slowly it only pushes them aside", foe.health > foe.def.max_health() - 9.0 and foe.health < foe.def.max_health() and absf(foe.global_position.x) > 1.2, "health %.0f, %.1f m aside" % [foe.health, foe.global_position.x])


## How fast it is after so many metres.
func _run() -> void:
	for how: Array in [["gas only", 0, false, 27.0], ["gas and nitro", Intent.ATTACK, false, 33.0], ["all of it", Intent.ATTACK, true, 36.0]]:
		await _set_up(-40.0)
		foe.global_position = HOME + Vector3(30, 0, 0)
		if how[2]:
			_cast(me, 5)
		var far := [0.0, 0.0]
		var at := {}
		me.global_position = HOME + Vector3(0, 0, 40)
		await _hold(Vector2(0, 1), how[1], 4.2, func() -> void:
			me.mem.n2o = 100.0
			if me.global_position.z < HOME.z - 30.0: # Round again, on a slab that has an end.
				me.global_position.z += 60.0
			far[0] += Driving.along(me) / 60.0
			far[1] = maxf(far[1], Driving.along(me))
			for m: int in [5, 15, 30, 60]:
				if far[0] >= m and not at.has(m):
					at[m] = snappedf(Driving.along(me), 0.1))
		say("%s: faster and faster" % how[0], absf(far[1] - float(how[3])) < 0.8 and at[15] < at[30] and (at[30] < at[60] or how[2]), "m/s after metres: %s, most %.1f" % [at, far[1]])
	await _hold(Vector2(1, 1), 0, 0.8)
	var turning: float = me.mem.run
	await _hold(Vector2(0, -1), 0, 0.5)
	say("braking takes the run-up away", me.mem.run < 1.0 and turning > 1.0, "%.0f -> %.0f m" % [turning, me.mem.run])


func _moves() -> void:
	await _set_up(5.0)
	other.global_position = HOME + Vector3(0, 0, 11.0)
	_cast(me, 1)
	await _wait(0.25)
	say("horn: hurts a little, pushes and slows who is close", foe.health > foe.def.max_health() - 3.2 and foe.health < foe.def.max_health() and foe.has_buff("startled") and foe.global_position.z < HOME.z - 5.4, "%.1f, at %.1f m" % [foe.def.max_health() - foe.health, -foe.global_position.z])
	say("  and nobody 11 m away", other.health == other.def.max_health())
	await _set_up(2.6)
	_cast(me, 2)
	await _wait(0.6)
	say("oil: half as fast in it, and it does nothing to the car", foe.has_buff("slipping") and absf(foe.stat("speed") - 0.5) < 0.01 and me.stat("speed") == 1.0)
	foe.global_position = HOME + Vector3(12, 0, 0)
	await _wait(1.4)
	say("  over a second after they are out of it", not foe.has_buff("slipping"))
	await _wait(5.3)
	say("  gone after 7 seconds", arena.things.is_empty())
	await _set_up(14.0)
	other.global_position = HOME + Vector3(-12, 0, 8)
	_cast(me, 3)
	var flat := [false, false, false, 0.0]
	for i in 8 * 60 + 20:
		await get_tree().physics_frame
		if not foe.alive():
			foe.spawn(HOME + Vector3(10, 0, -10), 0.0)
		flat[0] = flat[0] or (foe.has_buff("run_over") and foe.state == Fighter.S.HURT and foe.stat("tall") < 0.2)
		flat[1] = flat[1] or other.has_buff("run_over")
		flat[2] = flat[2] or (me.get_meta("chassis").king.visible and i > 5)
		flat[3] = maxf(flat[3], Driving.along(me))
	say("the king runs over both by himself and leaves them flat", flat[0] and flat[1], flat)
	say("  he sits in the car, at up to 27 m/s, for 8 seconds", flat[2] and flat[3] > 22.0 and flat[3] < 28.0 and not Driving.king(me) and not me.get_meta("chassis").king.visible)


func _end() -> void:
	await _set_up(4.0)
	arena.scores.fill(0)
	other.global_position = HOME + Vector3(14, 0, 0)
	foe.health = 20.0
	me.last_hit_by = 2
	arena.map_hit(me, 500.0, Vector3(0, 3, 0))
	var went := me._death != null
	await _wait(0.75)
	say("the wreck stays and rolls over", went and not me.alive() and foe.alive() and me.global_position.distance_to(HOME) < 4.0 and me.get_meta("chassis").wreck > 0.6, me.global_position - HOME)
	await _wait(0.4)
	say("then it blows up, and that counts for the driver", not foe.alive() and arena.scores[0] == 1, arena.scores)
	say("  not 14 m away", other.health == other.def.max_health())
	await _wait(1.8)
	say("in the next life it is whole again", me.alive() and me.body.model.visible and me.get_meta("chassis").wreck < 0.0 and me.body.visible)


## Three of them by themselves: they have to get somewhere, hit people, and stay on the map.
func _bots() -> void:
	arena.queue_free()
	await _wait(0.1)
	var map: String = Game.args.get("on", "last_call")
	Game.rules.merge({"map": map, "minutes": 3}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "ae86"), Game.seat(Game.Kind.BOT, "miku"), Game.seat(Game.Kind.BOT, "ae86"), Game.seat(Game.Kind.BOT, "jotaro")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.phase = Arena.Phase.FIGHT
	var car := arena.fighters[0]
	var fell := [0, 0, 0] ## Cars by themselves, cars that were hit, the other two.
	arena.knocked_out.connect(func(v: Fighter, _a: Fighter, how: String) -> void: if how == "fall": fell[2 if v.def.id != "ae86" else 0 if arena.clock - v.last_hit_time > 2.0 else 1] += 1)
	var gone := 0.0
	var slow := 0.0
	var alive := 0.0
	var where := {}
	for i in 40 * 60:
		await get_tree().physics_frame
		if car.alive():
			alive += 1.0
			gone += car.velocity.length() / 60.0
			if car.velocity.length() < 1.5:
				slow += 1.0
				where[Vector3i(car.global_position / 2.0) * 2] = where.get(Vector3i(car.global_position / 2.0) * 2, 0) + 1
	say("bots on %s: %.0f m in 40 s, %d%% of the time at a halt, %d and %d kos, damage %.0f and %.0f, falls %s" % [map, gone, slow / alive * 100.0, arena.scores[0], arena.scores[2], arena.dealt[0], arena.dealt[2], fell],
		gone > 150.0 and slow / alive < 0.3 and arena.dealt[0] + arena.dealt[2] > 100.0 and fell[0] <= 2, where if slow / alive > 0.2 else "")


func _pictures(a: Dictionary) -> void:
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 50
	cam.make_current()
	var shot := func(name_: String, off: Vector3, who: Fighter = me) -> void:
		var stay := func() -> void: # It moves on while the picture is taken.
			var at := who.get_global_transform_interpolated().origin
			cam.global_position = at + off
			cam.look_at(at + Vector3(0, 0.6, 0))
		get_tree().process_frame.connect(stay)
		for i in 2:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a.out, name_])
		get_tree().process_frame.disconnect(stay)
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	await _set_up(-40.0)
	me.global_position = HOME + Vector3(0, 0, 25)
	await _hold(Vector2(0, 1), Intent.ATTACK, 0.7)
	await shot.call("nitro", Vector3(4, 1.8, 5))
	await _hold(Vector2(1, 1), Intent.DODGE, 0.6)
	await shot.call("drift", Vector3(5, 2.6, 5))
	await _set_up(-40.0)
	await _hold(Vector2(0, 1), 0, 0.5)
	await _hold(Vector2(0, 1), Intent.JUMP, 0.05)
	await _hold(Vector2(0, 1), 0, 0.2)
	await _hold(Vector2(0, 1), Intent.JUMP, 0.05)
	await _hold(Vector2(0, 1), 0, 0.1)
	await shot.call("flip", Vector3(7, 1.0, 1))
	await _set_up(5.0)
	_cast(me, 1)
	await _wait(0.12)
	await shot.call("horn", Vector3(7, 4, 6))
	await _wait(0.8)
	await _set_up(2.6)
	_cast(me, 2)
	await _wait(0.6)
	await shot.call("oil", Vector3(6, 5, 5))
	await _set_up(9.0)
	_cast(me, 3)
	await _wait(0.4)
	await shot.call("king", Vector3(3.4, 1.8, -4))
	for i in 200:
		await get_tree().physics_frame
		if foe.has_buff("run_over") and foe.buffs.run_over.left < 2.2:
			break
	await shot.call("flat", Vector3(3, 2, 3), foe)
	await _set_up(9.0)
	arena.map_hit(me, 500.0, Vector3(0, 3, 0))
	for i in 4:
		await _wait([0.2, 0.4, 0.33, 0.25][i])
		await shot.call("wreck_%d" % i, Vector3(5, 2.5, 5))
