extends "res://tools/check/flow.gd"
## The 360 noscoper: pistols, rifle (tap, hold, let go early, heads, a turn in the air), tomahawk, launcher, Dew, and every streak. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/trickshot.tscn -- --nosteam      add --out=folder without --headless for pictures
##   --part=1 guns, 2 streaks on the ground, 3 streaks from the sky, 4 nuke, 5 the lightning gun

const Shot_ := preload("res://src/arena/shot.gd")
const Trick := preload("res://src/roster/trickshot.gd")
const Streaks := preload("res://src/roster/parts/trickshot_streaks.gd")

var out := ""
var part := 0
var third: Fighter
var view: View


func _ready() -> void:
	var map := "square_one"
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="):
			out = x.trim_prefix("--out=")
		elif x.begins_with("--part="):
			part = x.trim_prefix("--part=").to_int()
		elif x.begins_with("--map="):
			map = x.trim_prefix("--map=")
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": map, "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "trickshot"), Game.seat(Game.Kind.BOT, "zangief"), Game.seat(Game.Kind.BOT, "miku")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	a = arena.fighters[0]
	v = arena.fighters[1]
	third = arena.fighters[2]
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	if out != "":
		var layer := CanvasLayer.new()
		add_child(layer)
		view = View.new()
		layer.add_child(view)
		view.setup(arena, a)
		view.size = view.get_viewport_rect().size
		view.hud.size = view.size
	await ticks(60)
	if part in [0, 1]:
		await _guns()
		await _standing()
	if part in [0, 2]:
		await _ground()
	if part in [0, 3]:
		await _sky()
	if part in [0, 4]:
		await _nuke()
	if part in [0, 5]:
		await _lightning()
		await _triple()
	print("DONE")
	get_tree().quit()


func shot(name_: String) -> void:
	if out == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/%s.jpg" % name_)


func ready_(far := 8.0) -> void:
	for k in 2:
		for f in arena.fighters:
			f.intent.set_buttons(0)
			if f.state == Fighter.S.DEAD or not f.alive():
				f.spawn(Vector3(0, 0.1, 0), 0.0)
		await fresh()
	a.mem.clear()
	a.mem.dead_on = true
	a.ult = 0.0
	arena._back.clear()
	a.global_position = Vector3(0, 0.1, far * 0.5)
	v.global_position = Vector3(0, 0.1, -far * 0.5)
	third.global_position = Vector3(9, 0.1, 9)
	a.velocity = Vector3.ZERO
	a.intent.move = Vector3.ZERO
	await ticks(12)
	aim(v.center())


func aim(at: Vector3) -> void:
	var d := at - (a.global_position + Vector3.UP * a.def.height * 0.93)
	a.intent.yaw = atan2(-d.x, -d.z)
	a.intent.pitch = atan2(d.y, Vector2(d.x, d.z).length())


func lost(f: Fighter) -> float:
	return f.def.max_health() - f.health


## A hand on the button for so many ticks.
func press(slot: int, held: int) -> void:
	a.intent.held = Intent.SLOTS[slot]
	start(a, slot)
	await ticks(held)
	a.intent.held = 0
	arena.release.rpc(0)


func start(f: Fighter, slot: int) -> void:
	arena.cast_move.rpc(f.seat, slot, 0, f.global_position, f.intent.yaw, f.intent.pitch, v.seat, 5)


func _guns() -> void:
	await ready_(6.0)
	a.intent.held = Intent.ATTACK
	a.intent.pressed = Intent.ATTACK
	await ticks(30)
	await shot("pistols")
	await ticks(30)
	var left: int = a.mem.rounds
	say("pistols: %d shots in a second, %.1f damage" % [40 - left, lost(v)], 40 - left >= 12 and absf(fmod(lost(v) + 0.01, 1.1)) < 0.05 and lost(v) > 6.6)
	await ticks(130)
	say("they reload when empty", a.mem.get("reload", 0.0) > 0.0 or a.mem.rounds > 30, a.mem.rounds)
	await shot("reload")
	a.intent.held = 0
	a.intent.pressed = 0
	await ticks(190)
	say("and are full again", a.mem.rounds == 40, a.mem.rounds)
	for head: bool in [false, true]:
		await ready_(10.0)
		aim(v.head_point() if head else v.global_position + Vector3.UP * 0.95)
		press(1, 4)
		await ticks(12)
		await shot("hip")
		await ticks(21)
		await shot("zooming")
		say("a tap doesn't fire before he is in first person", lost(v) == 0.0)
		if head:
			aim(v.head_point())
		await ticks(9)
		await shot("scope")
		await ticks(8)
		say("a tap: %.1f damage to the %s, ult %.0f" % [lost(v), "head" if head else "body", a.ult], absf(lost(v) - (35.0 if head else 15.0)) < 0.1 and (a.ult > 30.0) == head)
		await ticks(60)
		say("the next one has to wait", a.cooldowns[1] > 1.0, a.cooldowns[1])
	await ready_(10.0)
	aim(v.global_position + Vector3.UP * 0.95)
	press(1, 150)
	await ticks(140)
	say("held: it waits", lost(v) == 0.0)
	await shot("held")
	await ticks(16)
	say("let go: it fires, %.1f" % lost(v), absf(lost(v) - 15.0) < 0.1)
	var hits := 0
	for i in 12:
		await ready_(16.0)
		a.mem.erase("dead_on")
		aim(v.global_position + Vector3.UP * 0.95)
		arena.cast_move.rpc(0, 1, 0, a.global_position, a.intent.yaw, a.intent.pitch, 1, i * 77)
		a.intent.held = Intent.SPECIAL
		await ticks(20)
		a.intent.held = 0
		arena.release.rpc(0)
		await ticks(6)
		if i == 0:
			say("let go early: it still waits", not a.cast.data.has("shot"))
		await ticks(72)
		hits += int(lost(v) > 0.0)
	say("never scoped: hits %d of 12 at 16 m" % hits, hits > 0 and hits < 12)
	for slot: int in [1, 2]:
		for head: bool in [false, true]:
			await ready_(10.0)
			v.health = v.def.max_health()
			aim(v.head_point() if head else v.global_position + Vector3.UP * 0.95)
			var yaw := a.intent.yaw
			if slot == 1:
				start(a, 1)
				a.cast.released = true
				await ticks(11)
			a.velocity.y = 11.2
			await ticks(3)
			for i in 26:
				a.intent.yaw = wrapf(yaw + TAU * (i + 1) / 26.0, -PI, PI)
				await ticks(1)
			a.intent.yaw = yaw
			say("a turn in the air counts", a.mem.get("spun", false))
			if slot == 2:
				start(a, 2)
			for i in 9 if slot == 2 else 1000:
				aim(v.head_point() if head else v.global_position + Vector3.UP * 0.95)
				if slot == 2: # It falls on its way.
					a.intent.pitch += 0.01
				await ticks(1)
				if lost(v) > 0.0 or i > 60:
					break
			await ticks(4 if slot == 1 else 26)
			var want: float = {1: [54.0, 126.0], 2: [43.2, 72.0]}[slot][int(head)]
			say("360 with move %d to the %s: %.1f damage" % [slot, "head" if head else "body", lost(v)], absf(lost(v) - minf(want, v.def.max_health())) < 0.2, want)
	for head: bool in [false, true]:
		await ready_(8.0)
		aim(v.head_point() if head else v.global_position + Vector3.UP * 0.95)
		start(a, 2)
		await ticks(45)
		say("tomahawk to the %s: %.1f" % ["head" if head else "body", lost(v)], absf(lost(v) - (20.0 if head else 12.0)) < 0.1)
	await ready_(12.0)
	start(a, 5)
	await ticks(50)
	await shot("m16")
	say("the launcher takes a second", arena.shots.is_empty())
	await ticks(14)
	await shot("m16_fires")
	say("then it fires", not arena.shots.is_empty())
	await ticks(70)
	say("tube: %.1f" % lost(v), absf(lost(v) - 14.5) < 0.1)
	await ready_(12.0)
	start(a, 4)
	await ticks(40)
	say("Smonk: twice as fast", a.has_buff("Smonk") and a.stat("speed") == 2.0)
	await shot("dew")
	start(a, 5)
	await ticks(6)
	say("Smonk: the tube at once", not arena.shots.is_empty())
	await ticks(30)
	v.health = 125.0
	aim(v.global_position + Vector3.UP * 0.95)
	start(a, 1)
	await ticks(8)
	say("Smonk: the rifle at once", a.cast.data.has("shot"))
	await shot("dew_noscope")
	await ready_(10.0)
	v.health = 30.0
	a.velocity.y = 11.0
	arena.report_hit(a, v, {"dmg": 108.0, "knock": 12.0, "melee": false, "tag": "snipe_head_360"}, Vector3(0, 0, -1), 1)
	await ticks(45)
	say("a 360 headshot that kills: a party and the Dew", a.mem.get("party", 0.0) > 2.0 and a.has_buff("Smonk") and not v.alive())
	await shot("party")
	await ticks(50)
	await shot("party2")


func crate(what: int, far := 10.0) -> void:
	await ready_(far)
	a.mem.in_the_crate = what
	aim(v.center())
	start(a, 3)
	await ticks(2)
	say("in the crate: " + Streaks.NAMES[what], a.cast != null and a.cast.move.name != "Care Package")


func _ground() -> void:
	seed(4)
	for indoors: bool in [false, true]:
		var rng := RandomNumberGenerator.new()
		var got := {}
		arena.map.indoors = indoors
		for i in 400:
			await fresh() if i == 0 else await ticks(1)
			a.stop_cast()
			a.mem.clear()
			rng.seed = i
			arena.cast_move.rpc(0, 3, 0, a.global_position, 0.0, 0.0, -1, i * 991 + 3)
			await ticks(2)
			got[a.cast.data.streak] = got.get(a.cast.data.streak, 0) + 1
		say("the nuke is in %.1f%% of them" % (got.get(5, 0) / 4.0), got.get(5, 0) in range(2, 19))
		say("crates %s: %s" % ["indoors" if indoors else "outdoors", got], got.size() == (4 if indoors else 6) and not (indoors and (got.has(1) or got.has(2))))
	arena.map.indoors = false
	for t: Thing in arena.things.values(): # Nukes on their way.
		t.call_off()
	await crate(Streaks.SENTRY)
	await ticks(50)
	await shot("sentry_ghost")
	a.intent.held = Intent.ATTACK
	await ticks(3)
	a.intent.held = 0
	say("placed", a.cast == null and arena.things.size() == 1)
	a.global_position += Vector3(-2.5, 0, 3)
	await ticks(100)
	await shot("sentry")
	await ticks(60)
	say("the sentry gun shoots: %.1f" % lost(v), lost(v) > 20.0)
	var had := v.health
	v.global_position = Vector3(0, 0.1, 12)
	v.health = had
	await ticks(60)
	say("but not behind it", absf(v.health - had) < 6.1, had - v.health)
	a.health = 0.0
	arena.call_off(a) # What a knockout does.
	await ticks(2)
	a.health = 100.0
	say("it stays when he is knocked out", arena.things.size() == 1)
	arena.hurt_thing.rpc(arena.things.keys()[0], 140.0)
	await ticks(2)
	say("140 damage don't break it", arena.things.size() == 1)
	arena.hurt_thing.rpc(arena.things.keys()[0], 15.0)
	await ticks(2)
	say("and it can be broken", arena.things.is_empty())
	await crate(Streaks.CAR, 9.0)
	a.intent.move = Vector3(0, 0, -1)
	await ticks(50)
	await shot("car")
	var car: Thing = a.cast.data.get("car")
	var well := a.health
	arena.report_hit(v, a, {"dmg": 20.0, "knock": 9.0, "melee": false}, Vector3(0, 0, 1), 1)
	await ticks(2)
	say("nobody can target or hurt him at the wheel", a.health == well and a.cast != null and not arena.enemies(v).has(a) and not arena.targets(v).has(a))
	say("the car drives", car != null and car.global_position.z < 2.0, car.global_position if car else null)
	await ticks(12)
	a.intent.held = Intent.ATTACK
	await ticks(3)
	await shot("car_boom")
	say("the car: %.1f" % lost(v), absf(lost(v) - 80.0) < 0.1)
	a.intent.held = 0
	a.intent.move = Vector3.ZERO
	await ticks(4)
	say("his own eyes again, and he can be hit again", a.cast == null and arena.enemies(v).has(a))
	await crate(Streaks.CAR, 9.0)
	await ticks(40)
	v.global_position = a.cast.data.car.global_position + Vector3(0, 0, -2)
	arena.hurt_thing.rpc(a.cast.data.car.key, 10.0)
	await ticks(3)
	say("a broken car goes off: %.1f" % lost(v), absf(lost(v) - 80.0) < 0.1)


## What is in his hands, from his left and from his right.
func sides(name_: String) -> void:
	if out == "" or view == null:
		return
	for side: float in [-1.0, 1.0]:
		var eye := Camera3D.new()
		view.port.add_child(eye)
		eye.fov = 40.0
		eye.look_at_from_position(a.global_position + Vector3(side * 2.1, 1.7, -1.5), a.global_position + Vector3(0, 1.3, -0.5))
		eye.make_current()
		await shot(name_ + ("_left" if side < 0.0 else "_right"))
		view.cam.make_current()
		eye.queue_free()


func _lightning() -> void:
	await crate(Streaks.WONDER)
	third.global_position = Vector3(0, 0.1, -9)
	await ticks(110)
	aim(v.center())
	await sides("wonder_low")
	for i in 2:
		start(a, 0)
		await ticks(5)
		if i == 0:
			await sides("wonder")
			await shot("wonder")
		await ticks(55)
	say("lightning goes through: %.1f and %.1f" % [lost(v), lost(third)], absf(lost(v) - 30.0) < 0.1 and absf(lost(third) - 30.0) < 0.1)
	a.mem.wonder = 7
	for air: bool in [false, true]:
		for x: Fighter in [v, third]:
			x.health = x.def.max_health()
		if air:
			third.global_position = v.global_position + Vector3(0, 0, -1.3) # Close behind: from up there the bolt soon meets the floor.
			a.velocity.y = 11.2
			await ticks(3)
		await _round(26, 1.0)
		aim(v.center())
		start(a, 0)
		await ticks(5)
		say("after a turn %s: %.1f and %.1f" % ["in the air" if air else "on his feet", lost(v), lost(third)], absf(lost(v) - 54.0) < 0.1 and absf(lost(third) - 54.0) < 0.1)
		await ticks(170)
		a.mem.wonder = 7
	start(a, 0)
	await ticks(20)
	say("three, then a reload", a.mem.wonder == 6 and not a.def.ready(a, 0))
	for n in 2:
		await ticks(110)
		for i in 3:
			v.health = 100.0
			third.health = 100.0
			start(a, 0)
			await ticks(60)
	say("then the pistols are back", a.mem.wonder == 0 and a.def.pick(a, 0, 0).name == "Akimbo Scorpions")


func _sky() -> void:
	for far: float in [0.0, 5.0]:
		await crate(Streaks.MISSILE, 14.0)
		third.global_position = Vector3(18, 0.1, 18)
		for i in 400:
			await ticks(1)
			if a.cast == null:
				break
			var m: Variant = a.cast.data.get("missile")
			if is_instance_valid(m):
				var d: Vector3 = v.global_position + Vector3(far + (v.radius() if far > 0.0 else 0.0), 0, 0) - m.global_position
				a.intent.yaw = atan2(-d.x, -d.z)
				a.intent.pitch = atan2(d.y, Vector2(d.x, d.z).length())
				if i == 90:
					await shot("missile")
				if i == 170:
					await shot("missile_low")
		say("missile %.0f m away: %.1f" % [far, lost(v)], absf(lost(v) - (65.0 if far == 0.0 else 20.0)) < 0.1)
		await shot("missile_hit")
	await crate(Streaks.CHOPPER, 10.0)
	await ticks(30)
	await shot("chopper_first")
	await ticks(270)
	var th: Thing = a.cast.data.chopper
	say("up there: %.0f m" % th.global_position.y, absf(th.global_position.y - 35.0) < 3.0)
	say("he can't be hit", a.shut_in() == 0 and a not in arena.enemies(v))
	a.intent.held = Intent.ATTACK
	for i in 180:
		var d := v.center() - Streaks.gun_at(th)
		a.intent.yaw = atan2(-d.x, -d.z)
		a.intent.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await ticks(1)
		if i == 60:
			await shot("chopper")
	say("the cannon: %.1f in 3 s" % lost(v), lost(v) > 40.0)
	a.intent.held = 0
	if view:
		view.f = v
		v.intent.pitch = 0.9
		var d := th.global_position - v.global_position
		v.intent.yaw = atan2(-d.x, -d.z)
		await ticks(4)
		await shot("chopper_seen")
		view.f = a
	arena.whack(v, th.global_position + Vector3(3, 0, 0), 0.6, {"dmg": 10.0, "dir": Vector3.UP, "from_shot": true})
	await ticks(2)
	say("somebody hits it", is_instance_valid(th) and absf(th.health - (Streaks.CHOPPER_LIFE - 10.0)) < 0.1)
	arena.hurt_thing.rpc(th.key, 40.0)
	await ticks(3)
	say("shot down: he is back", a.cast == null and not a.flag("unseen") and a.shut_in() < 0)
	await shot("chopper_down")
	await ticks(180)


func _nuke() -> void:
	var news := [0]
	arena.announced.connect(func(t: String, _c: Color) -> void: news[0] += int("NUKE" in t))
	var line := func() -> Array: return arena.find_children("*", "AudioStreamPlayer", true, false).filter(func(p: AudioStreamPlayer) -> bool: return p.stream and "voice/trickshot/ult" in p.stream.resource_path)
	await crate(Streaks.NUKE)
	await ticks(420)
	say("waits for the trigger, in silence", a.alive() and v.alive() and a.cast != null and news[0] == 0 and line.call().is_empty())
	a.intent.held = Intent.ATTACK
	await ticks(3)
	a.intent.held = 0
	say("then everybody hears it, wherever they are", news[0] == 1 and line.call().size() == 1 and a.cast == null)
	var score := arena.scores[0]
	await ticks(290)
	say("not yet", a.alive() and v.alive())
	await ticks(20)
	say("everybody", not a.alive() and not v.alive() and not third.alive())
	say("for him %d" % (arena.scores[0] - score), arena.scores[0] - score == 2)
	say("slow", Engine.time_scale < 0.3 or DisplayServer.get_name() == "headless" and Engine.time_scale < 1.0, Engine.time_scale)
	await shot("nuke_0")
	await ticks(12)
	await shot("nuke_1")
	await ticks(20)
	await shot("nuke_2")
	for i in 200:
		await ticks(1)
	await ticks(200)
	say("as fast as before", Engine.time_scale == 1.0, Engine.time_scale)


## "Oh baby, a triple": at the third kill of one life, not before, not after, and not for what his things do once he is gone.
func _triple() -> void:
	await ready_(8.0)
	arena.streak.fill(0)
	var said: Array = []
	var kill := func(by: int, who: Fighter) -> void:
		Sfx._voices.erase(a)
		arena._ko(who.seat, by, Vector3.ZERO, "")
		if by == 0:
			said.append(Sfx.talking(a))
		if who != a:
			who.spawn(Vector3(0, 0.1, -4), 0.0)
	for i in 4:
		kill.call(0, v if i % 2 == 0 else third)
	say("only the third", said == [false, false, true, false], said)
	said.clear()
	kill.call(1, a)
	kill.call(0, v) # His sentry gun, say.
	a.spawn(Vector3(0, 0.1, 4), 0.0)
	for i in 3:
		kill.call(0, v)
	say("and again in the next life", said == [false, false, false, true], said)


## A turn on his feet counts if it is quick, and for a while. And he always faces where he looks.
func _standing() -> void:
	for slot: int in [1, 2]:
		await ready_(10.0)
		v.health = v.def.max_health()
		aim(v.global_position + Vector3.UP * 0.95)
		await _round(30, 1.0)
		say("a turn on his feet counts", a.grounded() and a.mem.get("spun", false))
		start(a, slot)
		if slot == 1:
			a.cast.released = true
		for i in 70:
			aim(v.global_position + Vector3.UP * 0.95)
			if slot == 2:
				a.intent.pitch += 0.01
			await ticks(1)
		var want: float = [54.0, 43.2][slot - 1]
		say("...with move %d: %.1f damage" % [slot, lost(v)], absf(lost(v) - want) < 0.2, want)
	await ready_(10.0)
	await _round(30, 1.0)
	await ticks(75)
	say("still after 1.25 s", a.mem.get("spun", false))
	await ticks(25)
	say("not after 1.7 s", not a.mem.get("spun", false))
	await ready_(10.0)
	await _round(240, 2.0)
	say("twice round slowly is none", not a.mem.get("spun", false))
	await ready_(10.0)
	await _round(15, 0.5)
	await _round(15, -0.5)
	say("half there and half back is none", not a.mem.get("spun", false))
	await ready_(10.0)
	await _round(15, 0.5)
	await ticks(30)
	await _round(15, 0.5)
	say("nor two halves with a pause", not a.mem.get("spun", false))
	await ready_(10.0)
	var off := 0.0
	for i in 60: # On the spot.
		a.intent.yaw = wrapf(i * 0.09, -PI, PI)
		await ticks(1)
		off = maxf(off, absf(angle_difference(a.body.global_rotation.y, a.intent.yaw)) if i > 1 else 0.0)
	say("stands and looks round: off by %.1f degrees" % rad_to_deg(off), off < 0.02 and a.grounded())
	off = 0.0
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]:
		a.intent.yaw = 0.7
		a.intent.move = way
		for i in 30:
			await ticks(1)
			if i > 1:
				off = maxf(off, absf(angle_difference(a.facing, a.intent.yaw)))
		a.begin_dodge(way)
		for i in 20:
			await ticks(1)
			off = maxf(off, absf(angle_difference(a.facing, a.intent.yaw)))
	a.intent.move = Vector3.ZERO
	say("runs and dashes any way, faces where he looks: off by %.1f degrees" % rad_to_deg(off), off < 0.02)


func _round(frames: int, times: float) -> void:
	var yaw := a.intent.yaw
	for i in frames:
		a.intent.yaw = wrapf(yaw + TAU * times * (i + 1) / frames, -PI, PI)
		await ticks(1)
