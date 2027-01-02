extends Node3D
## The RX-7 of Tsukuba Circuit: does it kill whoever it touches, send them off, spare the rest, hit no wall, and park again?
##   godot --headless --fixed-fps 60 --path . res://tools/check/rx7.tscn -- --nosteam [--part=kill | lap]   (--part=sound without --headless --fixed-fps)
##   godot --path . --fixed-fps 60 res://tools/check/rx7.tscn -- --nosteam --windowed --out=folder --at=12,30,60 [--eye=x,y,z]      pictures that many seconds into its lap
##   godot --path . res://tools/check/rx7.tscn -- --nosteam --windowed --demo      the whole lap to watch, with people in its way

var arena: Arena
var map: ArenaMap
var car: DriftCar
var bad := 0


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func say(good: bool, what: String) -> void:
	bad += int(not good)
	print("%s  %s" % ["OK " if good else "BAD", what])


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "tsukuba", "minutes": 9999, "drinks": false, "hazards": true}, true)
	Game.seats.assign(["jotaro", "epic_gamer", "kled", "zangief", "dedede", "miku", "suika", "josuke"].map(func(id: String) -> Dictionary: return Game.seat(Game.Kind.BOT, id)))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	map = arena.map
	car = map.car
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	await ticks(10)
	if Game.args.has("demo"):
		await _demo()
		get_tree().quit()
		return
	if Game.args.has("out"):
		await _pictures()
	else:
		var part := str(Game.args.get("part", ""))
		if part == "sound":
			await _sound()
		elif part != "lap":
			await _kill()
		if part != "kill" and part != "sound":
			await _lap()
	print("RX-7: %d wrong" % bad)
	get_tree().quit(mini(bad, 1))


## Everybody out of the way, on the far side of the straight.
func _away() -> void:
	for f in arena.fighters:
		f.spawn(Vector3(-60.0 + f.seat * 4.0, 0.3, -20.0), 0.0)
		f.safe = 0.0
		f.health = f.def.max_health()


func _spot(t: float) -> Vector3:
	return Vector3(car._at(t, 0), car._at(t, 1), car._at(t, 2))


func _kill() -> void:
	_away()
	map.time = 2.0
	await ticks(5)
	var f := arena.fighters[0]
	f.spawn(car.global_position + Vector3(0, 0.2, 2.2), 0.0)
	f.safe = 0.0
	await ticks(60)
	say(f.alive() and car._solid.disabled == false, "parked it is only solid and kills nobody")
	for i in arena.fighters.size():
		_away()
		f = arena.fighters[i]
		var t := 18.0 + i * 9.0
		f.spawn(_spot(t) + Vector3.UP * 0.1, 0.0)
		f.safe = 0.0
		f.health = f.def.max_health()
		map.time = map.FIRST + t - 1.0
		var fast := 0.0
		var died := -1.0
		for n in 120:
			await ticks(1)
			if died < 0.0 and not f.alive():
				died = n / 60.0
			if died >= 0.0:
				fast = maxf(fast, f.velocity.length())
		say(died >= 0.0, "%s is dead at once (after %.2f s, full health)" % [f.def.name, died])
		say(fast > 150.0, "   and leaves at %.0f m/s" % fast)
		say(arena.fighters.filter(func(o: Fighter) -> bool: return o != f and not o.alive()).is_empty(), "   nobody else")
		await ticks(1)
	_away()
	f = arena.fighters[0]
	map.time = map.FIRST + 29.0
	f.spawn(_spot(30.0) + Vector3.UP * 0.1, 0.0)
	f.safe = 5.0
	await ticks(90)
	say(f.alive(), "somebody who has just come back is spared")


## The whole lap in steps: what it goes through, whether it is smooth, and that it ends where it began.
func _lap() -> void:
	_away()
	var home := _spot(0.0)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.7, 0.8, 4.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	var through := {}
	var off := 0.0
	var jump := 0.0
	var turn := 0.0
	var steps := int(car.length * 60.0)
	for i in steps:
		var was := car.transform
		car.go(i / 60.0, 1.0 / 60.0)
		if i > 0:
			jump = maxf(jump, was.origin.distance_to(car.transform.origin) * 60.0)
			turn = maxf(turn, was.basis.z.angle_to(car.transform.basis.z) * 60.0)
		q.transform = car.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0))
		for h in get_world_3d().direct_space_state.intersect_shape(q, 4):
			if h.collider is StaticBody3D and not car.is_ancestor_of(h.collider):
				through[i / 30] = car.transform.origin
		for w in 4:
			var p: Vector3 = car.transform * car._hubs[w].position
			var g := arena.ray(p + Vector3.UP * 0.5, p + Vector3.DOWN * 3.0)
			off = maxf(off, 9.0 if g.is_empty() else absf(g.position.y - (p.y - DriftCar.TYRE)))
	say(through.is_empty(), "goes through nothing %s" % [through])
	say(off < 0.3, "wheels at most %.2f m off the ground" % off)
	say(jump < 50.0 and turn < 4.0, "no jerk: %.0f km/h and %.0f degrees a second at most" % [jump * 3.6, rad_to_deg(turn)])
	# One turn of each wheel: how far its tyre sways from side to side, and up and down.
	car.go(20.0, 1.0 / 60.0)
	for w in 4:
		var tyre := car._spins[w].find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var points := tyre.mesh.get_faces()
		var side := Vector2(INF, -INF)
		var tall := Vector2(INF, -INF)
		for turn_ in 24:
			car._spins[w].basis = Basis(Vector3.RIGHT, TAU * turn_ / 24.0)
			var on := car._spins[w].transform * car._spins[w].global_transform.affine_inverse() * tyre.global_transform
			var most := Vector2(-INF, -INF)
			for p in points:
				var q2 := on * p
				most = Vector2(maxf(most.x, q2.x), maxf(most.y, q2.y))
			side = Vector2(minf(side.x, most.x), maxf(side.y, most.x))
			tall = Vector2(minf(tall.x, most.y), maxf(tall.y, most.y))
		say(side.y - side.x < 0.002 and tall.y - tall.x < 0.004, "%s runs true: %.1f mm sideways, %.1f mm up and down" % [DriftCar.WHEELS[w], (side.y - side.x) * 1000.0, (tall.y - tall.x) * 1000.0])
	# One slide to a bend: it never stops sliding for a moment and starts again the same way.
	var ended := -9.0
	var was_way := 0.0
	for i in steps / 2:
		var t2 := i / 30.0
		var go := _spot(t2 + 0.05) - _spot(t2 - 0.05)
		var s2 := wrapf(car._at(t2, 3) - atan2(go.z, go.x), -PI, PI) if go.length() > 0.3 else 0.0
		if absf(s2) > 0.17:
			if t2 - ended > 0.1 and t2 - ended < 2.5 and signf(s2) == was_way:
				say(false, "lets go of a slide and starts again at %.1f s" % t2)
			ended = t2
			was_way = signf(s2)
	map.time = map.FIRST + car.length - 2.0
	await ticks(10)
	say(car.moving, "on its way in two seconds before the end")
	await ticks(150)
	say(not car.moving and not car._solid.disabled and car.global_position.distance_to(home) < 0.05, "parked again in its box")
	map.time = map.FIRST + map.EVERY - 1.0
	await ticks(150)
	say(car.moving, "goes again %d s after the first time" % map.EVERY)


func _pictures() -> void:
	_away()
	for f in arena.fighters:
		f.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 55.0
	cam.make_current()
	var eye := PackedFloat64Array(str(Game.args.get("eye", "3.2,2.6,-8")).split_floats(","))
	for s in str(Game.args.at).split(","):
		var t := float(s)
		map.time = map.FIRST + t - 3.5
		for n in 210:
			await ticks(1)
			var way := (_spot(t + 0.15) - _spot(t - 0.15)).normalized()
			if way.is_zero_approx():
				way = car.global_basis.z
			var b := Basis.looking_at(-way, Vector3.UP)
			cam.look_at_from_position(_spot(t) + b * Vector3(eye[0], eye[1], eye[2]), _spot(t) + Vector3.UP * 0.7)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/rx7_%s.png" % [Game.args.out, s])


## Seconds into the lap from which each view counts: where the camera is (right, up, back; seen along the way it goes) and how wide it sees.
const VIEWS := [[-9.0, Vector3(-3.5, 1.6, -7.0), 50.0], [3.0, Vector3(2.0, 2.4, 8.0), 60.0], [13.0, Vector3(-3.0, 1.3, -7.5), 55.0], [20.0, Vector3(1.5, 2.6, 8.5), 60.0], [33.0, Vector3(5.0, 1.2, -6.0), 55.0],
	[39.0, Vector3(0.0, 14.0, 14.0), 55.0], [46.0, Vector3(1.5, 2.2, 8.0), 62.0], [58.0, Vector3(-4.0, 1.4, -7.0), 55.0], [63.0, Vector3(0.0, 2.2, 8.5), 66.0], [75.0, Vector3(3.0, 1.4, -7.5), 55.0], [82.0, Vector3(-3.5, 3.0, 9.0), 58.0]]
const VICTIMS := [28.0, 42.0, 52.0, 66.0, 73.0]


func _demo() -> void:
	_away()
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var shots := str(Game.args.get("shots", "")).split(",", false)
	var t0 := float(Game.args.get("from", "-5"))
	map.time = map.FIRST + t0
	var placed := {}
	var which := -1
	var way := car.global_basis.z
	while map.time - map.FIRST < car.length + 4.0:
		await ticks(1)
		var t: float = map.time - map.FIRST
		for i in VICTIMS.size():
			if not placed.has(i) and t > VICTIMS[i] - 3.0 and t < VICTIMS[i]:
				placed[i] = true
				var f := arena.fighters[i]
				f.spawn(_spot(VICTIMS[i]) + Vector3.UP * 0.1, 0.0)
				f.safe = 0.0
				f.health = f.def.max_health()
		var k := 0
		while k + 1 < VIEWS.size() and VIEWS[k + 1][0] <= t:
			k += 1
		var at := car.global_position
		var on := _spot(t + 0.4) - _spot(t - 0.4)
		if on.length() > 0.5:
			way = way.slerp(on.normalized(), 0.08 if k == which else 1.0).normalized()
		which = k
		cam.fov = VIEWS[k][2]
		var eye: Vector3 = at + Basis.looking_at(way, Vector3.UP) * VIEWS[k][1]
		var h := arena.ray(at + Vector3.UP * 1.8, eye)
		if not h.is_empty():
			eye = h.position.lerp(at + Vector3.UP * 1.8, 0.08)
		cam.look_at_from_position(eye, at + Vector3.UP * 0.8)
		if not shots.is_empty() and t > float(shots[0]):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/d%s.png" % [Game.args.out, shots[0]])
			shots.remove_at(0)
			if shots.is_empty():
				return


## Real time only (not with --fixed-fps): the engine's sound stays with the car.
func _sound() -> void:
	map.time = map.FIRST - 2.0
	var most := 0.0
	for n in 60 * 14:
		await ticks(1)
		if n == 400:
			map.time += 30.0 # As when a clock is put right.
		if n > 30 and (n < 400 or n > 470):
			most = maxf(most, absf(car._motor.get_playback_position() - DriftCar.BEFORE - (map.time - map.FIRST)))
	say(car._motor.playing and most < 0.2, "the engine is at most %.2f s off" % most)
