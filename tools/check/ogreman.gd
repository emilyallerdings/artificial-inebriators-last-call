extends Node3D
## Shrek's onion and swamp, counted: every hit on somebody who stands at different distances, and each layer the onion sheds.
##   godot --headless --path . --fixed-fps 60 res://tools/check/ogreman.tscn -- --nosteam

const Ogre := preload("res://src/roster/ogreman.gd")

var casts := 5


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "ogreman"), Game.seat(Game.Kind.BOT, "sandbag")]
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	for i in 60:
		await get_tree().physics_frame
	var bad := 0
	# [button, how far away, pitch in degrees, least and most damage, least number of layers shed]
	for t: Array in [[1, 5.0, 0.0, 14.0, 14.0, 0], [1, 11.0, -28.0, 14.0, 22.0, 1], [1, 60.0, -14.0, 0.0, 0.0, 2], [3, 3.0, 0.0, 34.0, 45.0, 0], [3, 7.0, 0.0, 34.0, 45.0, 0], [5, 2.5, 0.0, 10.0, 15.0, 0]]:
		var me := arena.fighters[0]
		var v := arena.fighters[1]
		me.stop_cast()
		me.global_position = Vector3(0, 0.1, 14)
		me.velocity = Vector3.ZERO
		v.global_position = Vector3(0, 0.1, 14.0 - minf(t[1], 40.0)) if t[1] < 50.0 else Vector3(25, 0.1, 25)
		v.velocity = Vector3.ZERO
		v.buffs.clear()
		v.health = v.def.max_health()
		me.intent.yaw = 0.0
		me.intent.pitch = deg_to_rad(t[2])
		casts += 1
		var before: float = arena.dealt[0]
		var last := before
		var hits: PackedStringArray = []
		var shed := 0
		arena.cast_move.rpc(0, t[0], 0, me.global_position, 0.0, me.intent.pitch, -1, casts)
		for i in 440:
			await get_tree().physics_frame
			for s: Shot in arena.shots.values():
				shed = maxi(shed, 2 - int(s.get_meta("layers", 2)))
			if arena.dealt[0] > last + 0.001:
				hits.append("%.2f:%.1f" % [i / 60.0, arena.dealt[0] - last])
				last = arena.dealt[0]
		var sum := last - before
		var ok: bool = sum >= t[3] - 0.01 and sum <= t[4] + 0.01 and shed >= t[5]
		bad += 0 if ok else 1
		print("%s button %d from %.1f m: %.1f damage, %d layers shed  [%s]" % ["ok " if ok else "BAD", t[0], t[1], sum, shed, " ".join(hits)])
	bad += await _lines(arena)
	print("SHREK %d wrong" % bad)
	get_tree().quit(bad)


## Whether he says the right thing.
func _lines(arena: Arena) -> int:
	var bad := 0
	var me := arena.fighters[0]
	var wants := {"spawn": func() -> void: me.spawn(Vector3(0, 0.1, 14), 0.0)}
	for b: Array in [["onion", 1], ["roar", 4], ["swamp", 3]]:
		wants[b[0]] = func() -> void:
			casts += 1
			arena.cast_move.rpc(0, b[1], 0, me.global_position, 0.0, 0.0, -1, casts)
	wants["death"] = func() -> void: me.die(Vector3.ZERO)
	for line: String in wants:
		me.stop_cast()
		var old: Variant = Sfx._voices.get(me)
		if is_instance_valid(old):
			old.free()
		wants[line].call()
		for i in 27:
			await get_tree().physics_frame
		var p: Variant = Sfx._voices.get(me)
		var got: String = p.stream.resource_path.get_file() if is_instance_valid(p) else "nothing"
		var ok := got == line + "_1.ogg"
		bad += 0 if ok else 1
		print("%s says %s: %s" % ["ok " if ok else "BAD", line, got])
	return bad
