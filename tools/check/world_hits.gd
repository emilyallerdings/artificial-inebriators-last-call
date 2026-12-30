extends Node3D
## Jotaro hits somebody while time stands still for them: every blow is seen, heard and marked, and the damage still waits. Also how far his punch, Star Finger and Star Grab reach, and how fast.
##   godot --headless --path . --fixed-fps 60 res://tools/check/world_hits.tscn -- --nosteam     (--out=folder in a window: a picture of each blow)

var arena: Arena
var bad := 0
var seen: Array[Dictionary] = []
var heard: PackedStringArray = []


func say(what: String, ok: bool, more: Variant = "") -> void:
	bad += int(not ok)
	print("%s  %s  %s" % ["ok  " if ok else "BAD ", what, more])


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Stands in for a View.
func on_hit(h: Dictionary) -> void:
	seen.append(h)


func shake_at(_at: Vector3, _much: float) -> void:
	pass


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "jotaro"), Game.seat(Game.Kind.BOT, "sandbag")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.views.append(self)
	arena.child_entered_tree.connect(func(n: Node) -> void:
		if n is AudioStreamPlayer3D:
			heard.append((n.stream.resource_path as String).get_file().get_basename()))
	var cam := Camera3D.new()
	cam.fov = 60
	add_child(cam)
	cam.make_current()
	arena.phase = Arena.Phase.FIGHT
	await ticks(60)
	var me := arena.fighters[0]
	var a := arena.fighters[1]
	var home := me.global_position
	var way := (-home * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP)
	cam.look_at_from_position(home + way * 3.0 + side * 8.0 + Vector3.UP * 2.5, home + way * 3.5 + Vector3.UP)
	var use := func(slot: int, step := 0) -> void:
		arena.cast_move.rpc(0, slot, step, me.global_position, atan2(-way.x, -way.z), 0.0, 1, 5)
	var again := func(far: float) -> void:
		me.stop_cast()
		me.velocity = Vector3.ZERO
		me.global_position = home
		me.intent.yaw = atan2(-way.x, -way.z)
		me.facing = me.intent.yaw
		a.global_position = home + way * far
	for far: float in [3.0, 7.0, 8.6, 11.0]:
		again.call(far)
		a.health = a.def.max_health()
		await ticks(50)
		again.call(far)
		use.call(0)
		await ticks(66)
		print("     punch from %.1f m: %.1f damage" % [far, a.def.max_health() - a.health])
	for wide: float in [0.0, 1.3, 2.2]: # Star Finger past somebody. The place beside them is aimed at.
		again.call(12.0)
		a.health = a.def.max_health()
		await ticks(30)
		again.call(12.0)
		a.global_position += side * wide
		me.intent.pitch = 0.0
		arena.cast_move.rpc(0, 2, 1000000, me.global_position, atan2(-way.x, -way.z), 0.0, -1, 5)
		var hit_at := 0
		for i in 20:
			await ticks(1)
			if hit_at == 0 and a.health < a.def.max_health():
				hit_at = i + 1
		print("     finger, %.1f m to the side: hit after %.2f s (0: missed)" % [wide, hit_at / 60.0])
	for far: float in [5.0, 11.0, 13.0, 17.0]:
		again.call(far)
		a.health = a.def.max_health()
		await ticks(50)
		again.call(far)
		arena.cast_move.rpc(0, 4, 0, me.global_position, atan2(-way.x, -way.z), 0.0, 1, 5)
		var touched := 0
		var here := 0
		for i in 130:
			await ticks(1)
			if touched == 0 and a.health < a.def.max_health():
				touched = i + 1
			if here == 0 and touched > 0 and a.global_position.distance_to(me.global_position) < 2.2:
				here = i + 1
		print("     grab from %.1f m: touched after %.2f s, in front of him after %.2f s (0: never), now %.1f m away" % [far, touched / 60.0, here / 60.0, a.global_position.distance_to(me.global_position)])
	again.call(3.0)
	a.state = Fighter.S.FREE
	a.health = a.def.max_health()
	await ticks(60)
	again.call(3.0)
	use.call(3)
	await ticks(40)
	say("time stands still for them", a.flag("stopped"))
	for k in 3: # Two of the big punches, then the rush.
		again.call(3.0)
		seen.clear()
		heard.clear()
		use.call(1 if k == 2 else 0, k % 2)
		var n := 0
		while n < (215 if k == 2 else 60):
			await ticks(1)
			n += 1
			if Game.args.has("out") and seen.size() == (1 if k < 2 else 20) and not Game.args.has("s%d" % k):
				Game.args["s%d" % k] = 1
				await ticks(2)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/world_%d.png" % [Game.args.out, k])
		var blow := "rush_blow" if k == 2 else "impact"
		say("rush" if k == 2 else "punch", seen.size() >= (30 if k == 2 else 1) and Array(heard).any(func(s: String) -> bool: return s.begins_with(blow)), "%d hits shown, heard: %s" % [seen.size(), ", ".join(heard)])
		say("still waits", a.health == a.def.max_health() and a.flag("stopped"))
	seen.clear()
	for i in 400:
		await ticks(1)
		if not a.flag("stopped"):
			break
	await ticks(3)
	say("lands at once afterwards", seen.size() == 1 and a.health < a.def.max_health(), "%.1f damage" % (a.def.max_health() - a.health))
	print("WORLD HITS %d wrong" % bad)
	get_tree().quit(bad)
