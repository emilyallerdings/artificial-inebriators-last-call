extends Node3D
## Dedede's hammer and Gordo: swings and jet on the attack button, that a short press is a hammer swing and a long one the jet; damage, launch and distance; and how the Gordo hops. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/jet_hammer.tscn -- --nosteam
## With pictures instead:  godot --path . res://tools/check/jet_hammer.tscn -- --windowed --shy --nosteam --out=folder [--back seen from behind] [--map=...]

const JetHammer := preload("res://src/roster/parts/jet_hammer.gd")

var arena: Arena
var me: Fighter
var foe: Fighter
var home: Vector3
var way: Vector3
var cam: Camera3D
var bad := 0
var casts := 70


func _ready() -> void:
	var a: Dictionary = Game.args
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": a.get("map", "square_one"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "dedede"), Game.seat(Game.Kind.BOT, "miku"), Game.seat(Game.Kind.BOT, "jotaro")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	me = arena.fighters[0]
	foe = arena.fighters[1]
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 50
	cam.make_current()
	await _wait(1.2)
	home = me.global_position
	way = (-home * Vector3(1, 0, 1)).normalized()
	home += way * 3.0
	if a.has("out"):
		await _pictures(a)
	else:
		await _numbers()
		print("%d wrong" % bad)
	get_tree().quit()


func _wait(secs: float) -> void:
	for i in int(secs * 60.0):
		await get_tree().physics_frame


func _set_up(far: float) -> void:
	me.global_position = home
	foe.global_position = home + way * far + Vector3.UP * 0.05
	arena.fighters[2].global_position = home - way * 9.0 + way.cross(Vector3.UP) * 9.0
	for v in arena.fighters:
		v.velocity = Vector3.ZERO
		v.state = Fighter.S.FREE
		v.stun = 0.0
		v.safe = 0.0
		v.health = v.def.max_health()
	me.intent.yaw = atan2(-way.x, -way.z)
	me.intent.pitch = 0.0
	me.facing = me.intent.yaw


func _go(slot: int, step := 0) -> void:
	casts += 1
	me.intent.held = Intent.SLOTS[slot]
	arena.cast_move.rpc(0, slot, step, me.global_position, me.intent.yaw, 0.0, 1, casts)


func say(what: String, good: bool, more := "") -> void:
	bad += int(not good)
	print("%s  %s  %s" % ["OK " if good else "BAD", what, more])


func _numbers() -> void:
	# Let go before half a second: a hammer swing, at its usual speed. After it: the jet, hotter the longer.
	for step in 2:
		for held: float in [0.02, 0.3, 0.45]:
			_set_up(2.4)
			await _wait(0.3)
			_go(0, step)
			var jet := false
			var secs := 0.0
			var hit := 0.0
			while me.cast and secs < 3.0:
				if secs >= held:
					me.intent.held = 0
				jet = jet or me.cast.move.icon == "JET"
				await get_tree().physics_frame
				secs += 1.0 / 60.0
				if hit == 0.0 and foe.health < foe.def.max_health():
					hit = secs
			say("swing %d, held for %.2f s: no jet" % [step + 1, held], not jet and hit > 0.0, "%.1f damage after %.2f s, over after %.2f s" % [foe.def.max_health() - foe.health, hit, secs])
			await _wait(0.6)
	for h: Array in [["just over half a second", 0.56, 0], ["half hot", 1.3, 1], ["full", 1.9, 2]]:
		_set_up(2.4 + 1.2 * h[1])
		await _wait(0.3)
		_go(0)
		await _wait(h[1])
		var jet := me.cast != null and me.cast.move.icon == "JET"
		var stage := me.def.stage(me, 0).x - 1
		me.intent.held = 0
		var t := 0.0
		while me.cast and t < 3.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		var moved := me.global_position.distance_to(home)
		await _wait(0.2)
		say("%s: jet, stage %d" % [h[0], h[2] + 1], jet and stage == h[2] and foe.health < foe.def.max_health() and foe.global_position.distance_to(home) > 6.0, "%.1f damage, carried him %.1f m, over %.2f s after letting go, they are %.1f m away" % [foe.def.max_health() - foe.health, moved, t, foe.global_position.distance_to(me.global_position)])
		await _wait(1.6)
	for h: Array in [["winding up", 0.2, false], ["charging", 1.2, false], ["after letting go", 1.2, true]]: # The dodge button in the middle of it.
		_set_up(12.0)
		me.dodge_wait = 0.0
		await _wait(0.3)
		_go(0)
		await _wait(h[1])
		if h[2]:
			me.intent.held = 0
			await _wait(0.1)
		me.intent.pressed = Intent.DODGE
		var dodged := false
		for i in 20:
			await get_tree().physics_frame
			me.intent.pressed = 0
			dodged = dodged or me.dodge_t > 0.0
		say("dodge %s: %s" % [h[0], "yes" if h[2] else "no"], dodged == h[2] and (h[2] or me.cast != null))
		me.intent.held = 0
		await _wait(1.8)
	_set_up(6.0)
	await _wait(0.3)
	_go(1)
	me.intent.held = 0
	await _wait(0.35)
	arena.report_hit(foe, me, {"dmg": 5.0, "knock": 17.0}, way, 1)
	await _wait(0.6)
	say("knocked out of it: no Gordo", arena.shots.is_empty())
	for h: Array in [["winding up", 0.3], ["charging", 0.9], ["full", 2.2]]: # Hit hard, and grabbed, in the middle of it.
		for what: Dictionary in [{"dmg": 5.0, "knock": 30.0}, {"dmg": 5.0, "knock": 0.0, "hold": 1.0}]:
			_set_up(12.0)
			await _wait(0.5)
			_go(0)
			await _wait(h[1])
			var was := me.global_position
			arena.report_hit(foe, me, what, way, 1)
			await _wait(0.15)
			say("%s while %s: goes on, but hurt" % ["grabbed" if what.has("hold") else "hit", h[0]], me.cast != null and not me.cast.released and me.state == Fighter.S.FREE and me.health < me.def.max_health() and me.global_position.distance_to(was) < 0.3)
			me.intent.held = 0
			await _wait(1.0)
	say("no longer once it is over", not me.has_buff("charging"))
	_set_up(2.4)
	await _wait(0.3)
	_go(0)
	await _wait(5.0)
	say("never let go: swings by itself, once", me.cast == null and foe.health < foe.def.max_health())
	me.intent.held = 0
	await _wait(0.4)
	say("shut again, fire out", not me.get_meta("jet")._jet.visible and me.get_meta("jet").level < 0.01)
	_set_up(12.0)
	foe.global_position += way.cross(Vector3.UP) * 6.0
	await _wait(0.3)
	_go(1)
	me.intent.held = 0
	await _wait(0.3)
	say("a Gordo in the air first", arena.shots.is_empty() and me.cast != null and is_instance_valid(me.cast.data.get("gordo")))
	await _wait(0.33)
	var s: Shot = arena.shots.values()[0] if not arena.shots.is_empty() else null
	var from := s.global_position if s else Vector3.ZERO
	var tops: Array[float] = []
	var speed := 0.0
	var last := 0.0
	var t2 := 0.0
	var forward := true
	while is_instance_valid(s) and not s._over and t2 < 2.4:
		if last > 0.0 and s.velocity.y <= 0.0:
			tops.append(s.global_position.y - home.y)
		last = s.velocity.y
		forward = forward and s.velocity.dot(way) > 5.0
		await get_tree().physics_frame
		t2 += 1.0 / 60.0
		if is_instance_valid(s):
			speed = from.distance_to(s.global_position) / t2
	say("Gordo hops on ahead", tops.size() >= 3 and forward, "%.1f m/s, tops of its hops %s" % [speed, tops])
	await _wait(3.0)
	_set_up(9.0)
	await _wait(0.3)
	_go(1)
	me.intent.held = 0
	await _wait(2.0)
	say("Gordo hits", foe.health < foe.def.max_health(), "%.1f damage, thrown to %.1f m" % [foe.def.max_health() - foe.health, foe.global_position.distance_to(me.global_position)])


func _pictures(a: Dictionary) -> void:
	var side := way.cross(Vector3.UP) * (-1.0 if a.has("left") else 1.0)
	var back := a.has("back")
	if not back:
		await _gordo_pictures(a, side)
	for h: Array in [["tap", 0.0], ["full", 1.9]]:
		_set_up(2.6 + h[1])
		await _wait(0.3)
		_go(0)
		var frames: Array[Image] = []
		var times: Array = [0.05, 0.1] if h[1] == 0.0 else [0.05, 0.1, 0.18]
		if h[1] > 0.0:
			times += [0.35, 0.48, 0.55, 0.7, 0.95, 1.45, 1.6, 1.9]
		var past := 0.0
		for x: float in times:
			await _wait(x - past)
			past = x
			frames.append(await _shot(side, back))
		me.intent.held = 0
		Engine.time_scale = 0.12 # Or the swing would be over between two pictures.
		for x: float in [0.225, 0.25, 0.27, 0.285, 0.3, 0.32, 0.34, 0.37, 0.42, 0.48, 0.55, 0.62, 0.7, 0.8, 0.9]:
			while me.cast and me.cast.t < x:
				await get_tree().process_frame
			frames.append(await _shot(side, back))
		Engine.time_scale = 1.0
		var sheet := Image.create_empty(480 * 4, 360 * ceili(frames.size() / 4.0), false, Image.FORMAT_RGB8)
		for i in frames.size():
			sheet.blit_rect(frames[i], Rect2i(0, 0, 480, 360), Vector2i(i % 4 * 480, i / 4 * 360))
		sheet.save_png("%s/jet_%s%s.png" % [a.out, h[0], "_back" if back else ""])
		await _wait(1.5)


## The Gordo on its way, from the side.
func _gordo_pictures(a: Dictionary, side: Vector3) -> void:
	_set_up(13.0)
	await _wait(0.3)
	_go(1)
	me.intent.held = 0
	var sheet := Image.create_empty(480 * 4, 360 * 3, false, Image.FORMAT_RGB8)
	for i in 12:
		await _wait(0.07)
		cam.look_at_from_position(home + way * 1.6 + side * 5.0 + Vector3.UP * 1.8, home + way * 0.8 + Vector3.UP * 1.5)
		sheet.blit_rect(await _shot(side, false, false), Rect2i(0, 0, 480, 360), Vector2i(i % 4 * 480, i / 4 * 360))
	sheet.save_png("%s/gordo.png" % a.out)


func _shot(side: Vector3, back: bool, follow := true) -> Image:
	var mid := me.global_position + way * 0.7
	if follow:
		cam.look_at_from_position(mid + side * 6.0 + way * 1.0 + Vector3.UP * 1.6, mid + Vector3.UP * 1.45)
	if back:
		cam.look_at_from_position(me.global_position - way * 3.8 + side * 0.8 + Vector3.UP * 2.3, me.global_position + way * 5.0 + Vector3.UP * 1.0)
	await RenderingServer.frame_post_draw
	var p := get_viewport().get_texture().get_image()
	p.convert(Image.FORMAT_RGB8)
	var wide := int(p.get_height() * 4.0 / 3.0)
	p = p.get_region(Rect2i((p.get_width() - wide) / 2, 0, wide, p.get_height()))
	p.resize(480, 360, Image.INTERPOLATE_LANCZOS)
	return p
