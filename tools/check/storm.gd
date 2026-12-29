extends "res://tools/check/flow.gd"
## Zangief's ultimate: hit, miss, knockouts and leaving in the middle of it, others who try to join in. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/storm.tscn -- --nosteam
##   without --headless and with --out=folder [--who=id --map=id]: pictures instead, in his view (--view=0), theirs (1) or a third one's (2)

const Ring := preload("res://src/roster/parts/storm_stage.gd")
const TIMES := [0.2, 0.6, 0.95, 1.25, 1.5, 1.64, 1.85, 2.15, 2.35, 2.7, 3.0, 3.25, 3.6, 3.98, 4.2, 4.5, 4.75, 5.1, 5.45, 5.6, 5.8, 6.05, 6.3, 6.7]

var w: Fighter
var opts := {"out": "", "who": "jotaro", "map": "training_ring", "view": "0"}


func anew(gap := 1.7) -> void:
	for i in 3:
		arena._back.clear()
		arena.respawn(i, [Vector3(0, 0.1, 1.0), Vector3(0, 0.1, 1.0 - gap), Vector3(4.5, 0.1, 3.0)][i], [0.0, PI, PI * 0.31][i])
	await ticks(40)
	await fresh()
	for f in arena.fighters:
		f.safe = 0.0


func go() -> void:
	arena.cast_move.rpc(0, 3, a.def.version(a, 3, 0), a.global_position, 0.0, 0.0, 1, 5)


func till(t: float) -> void:
	for i in 900:
		if a.cast == null or a.cast.t >= t:
			return
		await ticks(1)


func tidy() -> bool:
	return Ring._all.is_empty() and a.seen_by == 0 and v.seen_by == 0 and not a.has_buff("ring") and not v.has_buff("ring") and a.body.position.length() < 0.05 and v.body.position.length() < 0.05


func state() -> Array:
	return [Ring._all.size(), a.cast.t if a.cast else -1.0, a.seen_by, v.seen_by, a.has_buff("ring"), v.has_buff("ring"), a.body.position, v.body.position, v.state]


func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		for k: String in opts:
			if x.begins_with("--%s=" % k):
				opts[k] = x.get_slice("=", 1)
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": opts.map, "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "zangief"), Game.seat(Game.Kind.BOT, opts.who), Game.seat(Game.Kind.BOT, "jotaro")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.begin()
	a = arena.fighters[0]
	v = arena.fighters[1]
	w = arena.fighters[2]
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	if opts.out != "":
		await film()
		get_tree().quit()
		return
	await anew()
	go()
	await till(0.5)
	say("caught", Ring._all.size() == 1 and v.state == Fighter.S.HELD, v.state)
	arena.report_hit(w, a, {"dmg": 10.0, "knock": 3.0}, Vector3.FORWARD, 1)
	var full := a.health
	await ticks(5)
	say("nobody can get at him", a.health == full, [a.health, full])
	var least := 999.0
	while a.cast and a.cast.t < 6.1:
		least = minf(least, float(v.state == Fighter.S.HELD))
		await ticks(1)
	say("held all the way", least == 1.0)
	await ticks(30)
	print("they have ", v.health, " of ", v.def.max_health(), " left")
	await ticks(60)
	say("tidy afterwards", tidy() and a.cast == null)

	await anew()
	arena.cast_move.rpc(0, 1, a.def.version(a, 1, 0), a.global_position, 0.0, 0.0, 1, 6)
	await ticks(150)
	print("after the Helicopter Slam: ", v.health)

	await anew()
	arena.respawn(1, Vector3(0, 0.1, -5.0), 0.0)
	await ticks(40)
	go()
	await ticks(50)
	say("thin air: over soon", a.cast == null and tidy(), state())

	await anew()
	v.health = 5.0
	go()
	await till(6.0)
	say("nobody dies halfway", v.alive() and v.health > 0.0, v.health)
	await ticks(60)
	say("but at the end", not v.alive())
	await ticks(40)
	say("tidy after a knockout", tidy())

	for t: float in [0.8, 2.4, 4.6]:
		await anew()
		go()
		await till(t)
		arena._back.clear()
		arena.respawn(1, Vector3(4, 0.1, 4), 0.0)
		await ticks(30) # A body glides home in a quarter of a second.
		say("they are gone at %.1f" % t, tidy() and a.cast == null, state())
		await anew()
		go()
		await till(t)
		arena._back.clear()
		arena.respawn(0, Vector3(4, 0.1, 4), 0.0)
		await ticks(30) # A body glides home in a quarter of a second.
		say("he is gone at %.1f" % t, tidy() and v.state != Fighter.S.HELD, state())
	get_tree().quit()


func film() -> void:
	var view := View.new()
	add_child(view)
	view.size = get_viewport().get_visible_rect().size
	view.setup(arena, arena.fighters[int(opts.view)])
	await anew()
	go()
	for t: float in TIMES:
		if t > 6.2:
			await ticks(20)
		else:
			await till(t)
		await RenderingServer.frame_post_draw
		var pic := get_viewport().get_texture().get_image()
		pic.resize(640, 360)
		pic.save_png("%s/%s_%s_%03d.png" % [opts.out, opts.who, opts.view, int(t * 100)])
