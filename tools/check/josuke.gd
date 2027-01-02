extends Node3D
## Josuke's moves, counted: each on somebody who stands at a fitting distance, and where that somebody is afterwards. Then whether a hurt friend is healed.
##   godot --headless --path . --fixed-fps 60 res://tools/check/josuke.tscn -- --nosteam [--only=N]

const LINES := [ # button, metres away, least and most damage, seconds
	[0, 2.2, 9.5, 9.5, 1.2], [1, 2.4, 14.0, 16.0, 2.2], [2, 8.0, 9.0, 16.0, 2.5], [2, 40.0, 0.0, 0.0, 2.5], [4, 11.0, 13.0, 13.0, 5.5], [5, 2.2, 9.0, 9.0, 2.2], [3, 3.0, 18.0, 18.0, 2.5], [3, 9.0, 0.0, 0.0, 1.5]]

var arena: Arena
var casts := 5
var bad := 0


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.TEAMS, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "josuke", {"team": 0}), Game.seat(Game.Kind.BOT, "sandbag", {"team": 1}), Game.seat(Game.Kind.BOT, "jotaro", {"team": 0})]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	for i in 60:
		await get_tree().physics_frame
	for i in LINES.size():
		if int(Game.args.get("only", i)) == i:
			await _line(LINES[i])
	await _friend()
	print("JOSUKE %d wrong" % bad)
	get_tree().quit(bad)


func _place(apart: float) -> void:
	for k in 3:
		var f := arena.fighters[k]
		f.stop_cast()
		f.velocity = Vector3.ZERO
		f.buffs.clear()
		f.state = Fighter.S.FREE
		f.safe = 0.0 # Somebody who has just been thrown can't be hit for a moment.
		f.health = f.def.max_health()
		f.global_position = [Vector3(0, 0.1, 14), Vector3(0, 0.1, 14.0 - apart), Vector3(25, 0.1, 25)][k]
		f.cooldowns.fill(0.0)
	arena.fighters[0].intent.yaw = 0.0
	arena.fighters[0].intent.pitch = 0.0


func _say(what: String, ok: bool) -> void:
	bad += 0 if ok else 1
	print("%s %s" % ["ok " if ok else "BAD", what])


func _cast(slot: int, at: Fighter) -> void:
	casts += 1
	var me := arena.fighters[0]
	_aim(at)
	arena.cast_move.rpc(0, slot, me.def.version(me, slot, 0), me.global_position, me.intent.yaw, me.intent.pitch, at.seat, casts)


## The reticle onto the middle of somebody.
func _aim(at: Fighter) -> void:
	var it := arena.fighters[0].intent
	for i in 8:
		var line := arena.sight(arena.fighters[0])
		var want := (at.center() - line[0] as Vector3).normalized()
		var have: Vector3 = line[1].normalized()
		it.yaw += wrapf(atan2(-want.x, -want.z) - atan2(-have.x, -have.z), -PI, PI)
		it.pitch += asin(want.y) - asin(have.y)


func _line(t: Array) -> void:
	_place(t[1])
	for i in 3:
		await get_tree().physics_frame
	var v := arena.fighters[1]
	var before: float = arena.dealt[0]
	var last := before
	var hits: PackedStringArray = []
	var furthest := 0.0
	var sealed := 0.0
	_cast(t[0], v)
	for i in int(t[4] * 60):
		await get_tree().physics_frame
		furthest = maxf(furthest, v.global_position.distance_to(arena.fighters[0].global_position))
		sealed += 1.0 / 60.0 if v.has_buff("sealed") else 0.0
		if Game.args.has("trace") and i % 3 == 0:
			for s: Shot in arena.shots.values():
				print("   %.2f shot %s, them %s" % [i / 60.0, s.global_position, v.center()])
		if arena.dealt[0] > last + 0.001:
			hits.append("%.2f:%.1f" % [i / 60.0, arena.dealt[0] - last])
			last = arena.dealt[0]
	var sum := last - before
	_say("button %d from %.0f m: %.1f damage, up to %.1f m away, %.1f m at the end, sealed %.2f s  [%s]" % [t[0], t[1], sum, furthest, v.global_position.distance_to(arena.fighters[0].global_position), sealed, " ".join(hits)],
		sum >= t[2] - 0.01 and sum <= t[3] + 0.01 and (t[0] != 5 or absf(sealed - 1.2) < 0.1))


func _friend() -> void:
	_place(30.0)
	var me := arena.fighters[0]
	var pal := arena.fighters[2]
	pal.global_position = Vector3(0, 0.1, 7)
	pal.health = 40.0
	for i in 3:
		await get_tree().physics_frame
	_aim(pal)
	_say("sees the hurt friend", me.def.version(me, 4, 0) == 1002)
	_cast(4, pal)
	for i in 50:
		await get_tree().physics_frame
	_say("friend healed from 40 to %.0f" % pal.health, absf(pal.health - 65.0) < 0.1)
	pal.health = pal.whole()
	_say("leaves a healthy friend alone", me.def.version(me, 4, 0) == 500)
