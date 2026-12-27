extends Node3D
## Do the rolling things keep to the floor and to a straight line? And does Flowery's kick go where he looks?
##   godot --headless --path . res://tools/check/rolling.tscn -- --nosteam --on=valhalla

var arena: Arena


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	var on := "valhalla"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--on="):
			on = a.trim_prefix("--on=")
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": on, "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "grand_dad"), Game.seat(Game.Kind.BOT, "tyler1"), Game.seat(Game.Kind.BOT, "flowery")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	await ticks(60)
	var starts := arena.map.spawns.slice(0, 4)
	for n in starts.size():
		for who in 2:
			await _roll(arena.fighters[who], starts[n], 0 if who == 0 else 3)
	var k := arena.fighters[2]
	for pitch: float in [0.0, 0.5, 1.0, -0.5]:
		k.stop_cast()
		k.cooldowns.fill(0.0)
		k.velocity = Vector3.ZERO
		k.global_position = starts[0] + Vector3.UP * (0.0 if pitch >= 0.0 else 9.0)
		k.intent.yaw = 0.7
		k.intent.pitch = pitch
		arena.cast_move.rpc(k.seat, 1, 0, k.global_position, 0.7, pitch, -1, 5)
		var from := Vector3.INF
		var to := Vector3.ZERO
		for i in 70:
			await ticks(1)
			if k.cast and k.cast.data.has("until") and k.cast.t <= k.cast.data.until:
				if from == Vector3.INF:
					from = k.global_position
				to = k.global_position
		await ticks(60)
		var d := (to - from) if from != Vector3.INF else Vector3.ZERO
		print("kick looking %4.0f deg: went %.1f m at %.0f deg, now %.1f m above the start" % [rad_to_deg(pitch), d.length(), rad_to_deg(asin(d.normalized().y)), k.global_position.y - starts[0].y])
	get_tree().quit()


func _roll(f: Fighter, at: Vector3, slot: int) -> void:
	f.stop_cast()
	f.cooldowns.fill(0.0)
	f.velocity = Vector3.ZERO
	f.global_position = at
	var way := (Vector3.ZERO - at) * Vector3(1, 0, 1)
	var yaw := atan2(-way.x, -way.z)
	f.intent.yaw = yaw
	f.intent.pitch = 0.0
	await ticks(20)
	arena.cast_move.rpc(f.seat, slot, 0, f.global_position, yaw, 0.0, -1, 5)
	var s: Shot = null
	for i in 200:
		await ticks(1)
		if not arena.shots.is_empty():
			s = arena.shots.values()[0]
			break
	if s == null:
		print("BAD nothing was thrown by ", f.def.name)
		return
	var high := 1.3 if slot == 3 else 0.13 * 2.3
	var start := s.global_position
	var line := s.velocity * Vector3(1, 0, 1)
	line = line.normalized()
	var off := 0.0
	var low := INF
	var top := -INF
	var on_floor := 0
	var n := 0
	var under := 0
	var worst := 0.0
	var last := start
	var secs := 0.0
	while is_instance_valid(s) and not s._over and secs < 14.0:
		last = s.global_position
		var d := last - start
		if not s.has_meta("back"):
			off = maxf(off, absf(d.dot(line.cross(Vector3.UP))))
		low = minf(low, last.y - high)
		top = maxf(top, last.y - high)
		var h := arena.ray(last + Vector3.UP * 0.1, last + Vector3.DOWN * 30.0)
		n += 1
		if h.is_empty():
			under += 1
		else:
			var gap: float = last.y - high - h.position.y
			worst = minf(worst, gap)
			on_floor += int(absf(gap) < 0.25)
		await ticks(1)
		secs += 1.0 / 60.0
	print("%-10s from %s: %.1f s, %.0f m away at the end, floor heights %.1f to %.1f, on the floor %d%%, deepest in it %.2f, off the line %.2f, over nothing %d%%, home %.1f m" % [f.def.name, at.round(), secs, Vector2(last.x - start.x, last.z - start.z).length(), low, top, 100 * on_floor / n, worst, off, 100 * under / n, last.distance_to(f.center())])
	for x: Shot in arena.shots.values():
		x.end(x.global_position, Vector3.UP)
	await ticks(3)
