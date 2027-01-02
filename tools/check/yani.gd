extends "res://tools/check/flow.gd"
## Each of Yani's moves does what it does in the first game. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/yani.tscn -- --nosteam      add --out=folder in a window for pictures

var out := ""
var cam: Camera3D


func shot(what: String, back := Vector3(4.5, 1.8, -2.5)) -> void:
	if out == "":
		return
	cam.look_at_from_position(a.global_position + back, a.global_position + Vector3(0, 0.6, 0))
	cam.reset_physics_interpolation()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/yani_%s.png" % [out, what])


## Milliseconds the graphics card needs for a picture from where she stands.
func takes() -> float:
	if out == "":
		return 0.0
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	cam.look_at_from_position(a.global_position + Vector3(0, 1.5, 0), v.global_position + Vector3(0, 1, 0))
	var sum := 0.0
	for i in 30:
		await RenderingServer.frame_post_draw
		sum += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	await get_tree().physics_frame # Or the next button is set twice before anybody looks at it.
	await get_tree().physics_frame
	return sum / 30.0


## The button of this slot down for so many ticks.
func hold(slot: int, n: int) -> void:
	for i in n:
		a.intent.set_buttons(Intent.SLOTS[slot])
		await get_tree().physics_frame
	a.intent.set_buttons(0)
	await get_tree().physics_frame


func place(far: float, side := 0.0) -> void:
	Jet_end()
	a.mem.clear()
	await fresh()
	a.ult = 100.0
	for t: Thing in arena.things.values():
		t.call_off()
	a.global_position = Vector3(0, 0.1, 6)
	a.intent.yaw = 0.0
	a.intent.pitch = 0.0
	a.intent.move = Vector3.ZERO
	v.global_position = Vector3(side, 0.1, 6 - far)
	await ticks(6)


func Jet_end() -> void:
	a.def.wiped(a)


func lost() -> float:
	return v.def.max_health() - v.health


func _ready() -> void:
	out = Game.args.get("out", "")
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "yani"), Game.seat(Game.Kind.BOT, "zangief")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	cam = Camera3D.new()
	add_child(cam)
	cam.make_current()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	a = arena.fighters[0]
	v = arena.fighters[1]
	await ticks(60)
	# Smoke Puff
	await place(2.0)
	await hold(0, 2)
	await ticks(14)
	var tap := lost()
	say("a tap stings", tap > 3.0 and tap < 6.0, tap)
	say("but doesn't choke", not v.flag("coughing"))
	await place(6.5)
	await hold(0, 2)
	await ticks(14)
	say("and doesn't get to 6.5 m", lost() == 0.0, lost())
	for far: float in [2.0, 6.5]:
		await place(far)
		for i in 70:
			a.intent.set_buttons(Intent.ATTACK)
			await get_tree().physics_frame
			if i == 40 and far < 3.0:
				await shot("drag", Vector3(1.4, 1.3, -1.4))
		say("she keeps it in until she lets go", lost() == 0.0 and a.cast != null)
		a.intent.set_buttons(0)
		await ticks(9)
		await shot("puff", Vector3(6, 2.5, 1))
		await ticks(5)
		say("a full drag at %.1f m" % far, lost() > 9.0 and lost() < 16.0 and v.flag("coughing"), lost())
		var was := lost()
		await ticks(130)
		say("burns on for 2 s", absf(lost() - was - 3.6) < 0.2, lost() - was)
	await place(0.6, 4.0)
	await hold(0, 66)
	await ticks(14)
	say("not to the side", lost() == 0.0, lost())
	# Diarrhea Jump
	await place(1.0)
	await hold(1, 2)
	var top := 0.0
	var t := 0
	while a.mem.has("jet") and t < 200:
		top = maxf(top, a.global_position.y)
		v.global_position = Vector3(a.global_position.x, 0.1, a.global_position.z)
		await get_tree().physics_frame
		t += 1
		if t in [8, 45]:
			await shot("jet%d" % t, Vector3(6, 0.5, -5))
	say("up, and 1.6 s in the air", top > 3.5 and top < 5.5 and t > 88 and t < 100, [top, t])
	say("sprays and slows", lost() > 15.0 and lost() < 24.0 and absf(v.stat("speed") - 0.55) < 0.01, lost())
	await ticks(60)
	await shot("mess", Vector3(3, 2.5, -4))
	await place(6.0)
	await hold(1, 2)
	for i in 30:
		a.intent.move = Vector3(1, 0, 0)
		await get_tree().physics_frame
	say("steers, and can smoke up there", a.velocity.x > 5.0 and a.can_use(0) and a.mem.has("jet"), a.velocity)
	arena.show_dodge.rpc(0, Vector3.RIGHT)
	await ticks(2)
	say("a dash gets her out of it", not a.mem.has("jet"))
	a.intent.move = Vector3.ZERO
	# Smoke Bomb
	await place(7.0)
	await hold(4, 10)
	await ticks(70)
	say("the pack hits and the cloud chokes", lost() > 7.0 and v.flag("coughing") and arena.things.size() == 1, [lost(), arena.things.size()])
	await shot("bomb", Vector3(5, 3, 4))
	v.global_position = Vector3(20, 0.1, 6)
	await ticks(60)
	var then := lost()
	await ticks(60)
	say("not outside of it", lost() == then and not v.flag("coughing"))
	await ticks(260)
	say("gone after 6 s", arena.things.is_empty())
	var landed: Array[float] = []
	var ground := StaticBody3D.new() # The map ends before the long throw comes down.
	var slab := CollisionShape3D.new()
	slab.shape = BoxShape3D.new()
	slab.shape.size = Vector3(20, 1, 200)
	ground.add_child(slab)
	add_child(ground)
	ground.global_position.y = -0.55
	for held: int in [2, 60]:
		await place(40.0)
		a.intent.pitch = 0.02
		await hold(4, held)
		for i in 150:
			if not arena.things.is_empty():
				break
			await get_tree().physics_frame
		landed.append(absf((arena.things.values()[0] as Thing).global_position.z - 6.0) if not arena.things.is_empty() else -1.0)
	ground.queue_free()
	say("held, the pack flies much farther", landed[0] > 5.0 and landed[1] > landed[0] * 1.8, landed)
	# Nicotine Rush
	await place(9.0)
	await hold(2, 2)
	await ticks(60)
	a.intent.set_buttons(Intent.ATTACK)
	await ticks(50)
	say("still holds a drag in the rush", a.cast != null and a.cast.slot == 0 and float(a.cast.data.get("drag", 0.0)) > 0.9)
	a.intent.set_buttons(0)
	await ticks(20)
	say("faster", absf(a.stat("speed") - 1.3) < 0.01 and absf(a.stat("quick") - 1.5) < 0.01)
	await ticks(340)
	say("costs her 16", absf(a.def.max_health() - a.health - 15.6) < 1.5 and not a.has_buff("Nicotine Rush"), a.def.max_health() - a.health)
	# Cat Climb
	await place(9.0)
	var from := a.global_position
	await hold(5, 2)
	await ticks(10)
	say("pounces on open ground", a.mem.has("leaping") and a.global_position.y > 0.3, a.velocity)
	await shot("pounce")
	await ticks(50)
	say("about 4 m", from.distance_to(a.global_position) > 3.5 and from.distance_to(a.global_position) < 6.5, from.distance_to(a.global_position))
	say("ready 3.5 s after", a.cooldowns[5] > 2.0 and a.cooldowns[5] < 3.0, a.cooldowns[5])
	for high: float in [5.0, 40.0]:
		await place(9.0)
		var wall := StaticBody3D.new()
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		s.shape.size = Vector3(4, high, 2)
		wall.add_child(s)
		var look := MeshInstance3D.new()
		look.mesh = BoxMesh.new()
		look.mesh.size = s.shape.size
		wall.add_child(look)
		add_child(wall)
		wall.global_position = Vector3(0, high * 0.5, 4.0)
		await ticks(3)
		var most := 0.0
		for i in 150:
			a.intent.set_buttons(Intent.GADGET)
			await get_tree().physics_frame
			most = maxf(most, a.global_position.y)
			if i == 20 and high < 6.0:
				await shot("climb", Vector3(4.5, 1, 3))
		a.intent.set_buttons(0)
		if high < 6.0:
			say("up a wall of 5 m and over the top", most > 5.0 and a.global_position.z < 3.0 and a.global_position.y > -0.2, [most, a.global_position])
		else:
			say("2.2 s of an endless one", most > 14.0 and most < 18.5 and not a.climbing, most)
		await ticks(5)
		if high > 6.0:
			await place(9.0)
			await hold(5, 30)
			await ticks(3)
			say("lets go, off the wall with a jump", a.velocity.y > 4.0 and not a.climbing, a.velocity)
		wall.queue_free()
		await ticks(3)
	# Smoke Break
	await place(8.0)
	a.health = 60.0
	var before := await takes()
	await hold(3, 2)
	await ticks(150)
	await shot("break", Vector3(9, 6, 9))
	if out != "":
		print("the picture takes %.2f ms, in the middle of the smoke %.2f ms" % [before, await takes()])
	say("chokes at 8 m", v.flag("coughing") and absf(v.stat("speed") - 0.7) < 0.01, v.stat("speed"))
	await ticks(450)
	say("about 45 damage in 9 s", lost() > 38.0 and lost() < 52.0, lost())
	say("heals her by about 47", absf(a.health - 60.0 - 46.8) < 4.0, a.health)
	# It is over when she is.
	await place(6.0)
	await hold(1, 2)
	await ticks(10)
	arena.report_hit(v, a, {"dmg": 110.0, "knock": 3.0}, Vector3.FORWARD, 1)
	arena.report_hit(v, a, {"dmg": 110.0, "knock": 3.0}, Vector3.FORWARD, 1, 7)
	await ticks(3)
	say("nothing of it is left when she is knocked out", not a.alive() and not a.mem.has("jet") and a.body.hang.is_empty())
	get_tree().quit()
