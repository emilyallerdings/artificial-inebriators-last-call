extends Node3D
## Frank's three selves and Chin. Prints OK or BAD for each rule.
##   godot --headless --path . res://tools/check/frank.tscn -- --nosteam --test=swaps
##   ... --test=chin --foes=5 [--dies  Frank is knocked out meanwhile] [--dodge  they dodge] [--ends  the match ends meanwhile]
##   godot --path . res://tools/check/frank.tscn -- --windowed --shy --nosteam --test=film --foes=3 --map=meme_kit --out=folder

var arena: Arena
var a: Fighter
var args: Dictionary


func say(what: String, good: bool, more: Variant = "") -> void:
	print("%s  %s  %s" % ["OK " if good else "BAD", what, more])


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _hold(buttons: int) -> void:
	a.intent.set_buttons(buttons)
	a.intent.pressed = 0


func start(slot: int) -> void:
	arena.cast_move.rpc(0, slot, 0, a.global_position, a.intent.yaw, 0.0, 1, 5)


func _ready() -> void:
	args = Game.args
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": args.get("map", "square_one"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "frank")]
	for i in int(args.get("foes", 1)):
		Game.seats.append(Game.seat(Game.Kind.BOT, ["miku", "zangief", "jotaro", "suika", "cyborg", "harambe"][i]))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	a = arena.fighters[0]
	await ticks(60)
	for f in arena.fighters:
		f.safe = 0.0
	match args.get("test", "swaps"):
		"swaps": await _swaps()
		"chin": await _chin()
		"voices": await _voices()
		"film": await _film()
		"close": await _close()
	get_tree().quit()


## What he says, and when.
func _voices() -> void:
	var says := func(what: String, file: String) -> void:
		var p: Variant = Sfx._voices.get(a)
		var got: String = p.stream.resource_path.get_file() if is_instance_valid(p) and not p.is_queued_for_deletion() else ""
		say(what, got == file, got)
	for go: Array in [[5, "to_pink_1.ogg"], [4, "to_salamander_1.ogg"], [2, "to_frank_1.ogg"], [5, "to_pink_1.ogg"]]:
		start(go[0])
		await ticks(25)
		says.call("turning, slot %d" % go[0], go[1])
	for slot: int in [5, 4, 2]:
		if a.def.ready(a, slot):
			start(slot)
		await ticks(200)
		a.safe = 0.0
		a.health = 1.0
		arena.map_hit(a, 99.0, Vector3.UP * 5.0)
		await ticks(4)
		says.call("knocked out as %s" % a.def.FORMS[a.def.who(a)], "pink_death_1.ogg" if slot == 5 else "")
		while not a.alive():
			await ticks(1)
		await ticks(2)
		says.call("comes in", "spawn_1.ogg")


func _swaps() -> void:
	var shown := func() -> int: return (a.get_meta("forms") as Array).find(a.body)
	say("starts as Frank", shown.call() == 0 and a.def.pick(a, 1, 0).name == "Spread Shot")
	say("can't turn into Frank", not a.def.ready(a, 2))
	start(1)
	await ticks(60)
	say("Frank's right button recharges", a.cooldowns[1] > 4.0, a.cooldowns[1])
	for go: Array in [[5, 1, "Breakdance"], [4, 2, "NYYYESSSSS"], [2, 0, "Spread Shot"], [4, 2, "NYYYESSSSS"], [5, 1, "Breakdance"]]:
		start(1)
		await ticks(10)
		var waits: float = a.cooldowns[1]
		start(go[0])
		await ticks(30)
		say("both buttons are ready after a change", waits > 2.0 and a.cooldowns[0] == 0.0 and a.cooldowns[1] == 0.0, [waits, a.cooldowns[1]])
		var seen := (a.get_meta("forms") as Array).filter(func(b: Body) -> bool: return b.visible)
		say("slot %d turns him into %s" % [go[0], a.def.FORMS[go[1]]], shown.call() == go[1] and seen.size() == 1 and a.def.pick(a, 1, 0).name == go[2], a.cooldowns[1])
	start(2)
	await ticks(30)
	# What is on him goes along: effects, what drips off him, what sticks to him, the star over his head.
	var marks := {}
	arena.fighters[1].mem.marks = marks
	preload("res://src/roster/parts/star_mark.gd").put(arena.fighters[1], a)
	a.buff("oiled up", 20.0, {"grip": 0.5})
	a.buff("drenched", 20.0, {"speed": 0.9})
	arena.cast_move.rpc(1, 1, 0, arena.fighters[1].global_position, 0.0, 0.0, 0, 6)
	var bomb: Shot = arena.add_shot(arena.fighters[1].cast, "test", {"fuse": 30.0, "speed": 1.0, "ghost": true})
	bomb.cling("f0", a.body.turner.global_transform.affine_inverse() * a.center(), Vector3.UP)
	await ticks(3)
	for slot: int in [5, 4, 2]:
		start(slot)
		await ticks(30)
		const Oil := preload("res://src/roster/parts/oil.gd")
		const Milk := preload("res://src/roster/parts/milk.gd")
		Oil.show_on(a)
		Milk.show_on(a)
		say("effects go along, slot %d" % slot, a.has_buff("oiled up") and a.has_buff("drenched") and a.body.materials[0].clearcoat_enabled and a.body.is_ancestor_of(a.get_meta("blobs")[0]), a.buffs.keys())
		say("what sticks to him goes along, slot %d" % slot, is_instance_valid(bomb) and a.body.is_ancestor_of(bomb.host) and a.body.is_ancestor_of(bomb._look) and bomb._look.is_visible_in_tree(), bomb.host)
	say("the others are clean again", not a.get_meta("forms")[1].materials[0].clearcoat_enabled and not a.get_meta("forms")[2].materials[0].clearcoat_enabled)
	# Swapping in the middle of somebody else's basic attack.
	start(5)
	await ticks(12)
	for slot: int in [0, 4, 0, 5, 1, 2, 1]:
		start(slot)
		await ticks(9)
	await ticks(60)
	say("nothing left over after a hurry", shown.call() == a.def.who(a))
	start(4)
	await ticks(30)
	arena.fighters[0].health = 1.0
	arena.map_hit(a, 99.0, Vector3.UP * 5.0)
	await get_tree().create_timer(5.0).timeout
	say("comes back as Frank", a.alive() and shown.call() == 0, a.health)
	say("and nothing is on him any more", a.buffs.is_empty() and not is_instance_valid(bomb) and a.body.visible, a.buffs.keys())
	# The dance: whoever is near is held to the end, whoever isn't has nothing to fear.
	var v := arena.fighters[1]
	for far: float in [1.6, 7.0]:
		await _face(v, 5, far)
		start(1)
		var held := 0
		for i in 200:
			await get_tree().physics_frame
			held += int(v.state == Fighter.S.HELD)
		say("dance from %.1f m" % far, (held > 90 and v.def.max_health() - v.health > 28.0) if far < 3.0 else (held == 0 and v.health >= v.def.max_health()), "held %d ticks, hurt %.1f" % [held, v.def.max_health() - v.health])
	# Somebody who keeps walking into them meanwhile doesn't lose them.
	await _face(v, 5, 1.6)
	start(1)
	a.intent.move = Vector3(0, 0, -1)
	await ticks(200)
	a.intent.move = Vector3.ZERO
	say("dance while walking at them", v.def.max_health() - v.health > 28.0, v.def.max_health() - v.health)
	# Pulled away in the middle of it: free again.
	await _face(v, 5, 1.6)
	start(1)
	await ticks(50)
	var was := v.state
	a.global_position += Vector3(0, 0, 9)
	await ticks(45)
	say("he has to stay close", was == Fighter.S.HELD and v.state != Fighter.S.HELD, v.state)
	# The lullaby: slow and drowsy in front of him, nothing behind him, and it wears off.
	for far: float in [8.0, -8.0]:
		await _face(v, 4, far)
		v.buffs.clear()
		_hold(Intent.ATTACK)
		start(0)
		await ticks(120)
		say("serenade from %.0f m" % far, v.has_buff("drowsy") == (far > 0.0) and (v.stat("speed") < 0.6) == (far > 0.0) and v.state == Fighter.S.FREE, [v.def.max_health() - v.health, v.stat("speed")])
		a.intent.set_buttons(0)
	await _face(v, 4, 8.0)
	_hold(Intent.ATTACK)
	start(0)
	await ticks(400)
	say("he plays for as long as the button is held", a.cast != null and a.cast.slot == 0 and v.has_buff("drowsy"), v.def.max_health() - v.health)
	var noise: Variant = a.cast.data.get("noise") if a.cast else null
	say("the solo plays", is_instance_valid(noise) and noise.playing)
	a.intent.set_buttons(0)
	await ticks(20)
	say("and stops when it is let go", a.cast == null and (not is_instance_valid(noise) or not noise.playing))
	await ticks(200)
	say("and wide awake again", not v.has_buff("drowsy"))
	# The buff goes with him into the others.
	await _face(v, 4, 5.0)
	start(1)
	await ticks(100)
	say("the right button has to recharge", a.cooldowns[1] > 5.0, a.cooldowns[1])
	for go: Array in [[4, 2], [2, 0], [5, 1]]:
		if a.def.who(a) != go[1]:
			start(go[0])
			await ticks(25)
		say("better as %s" % a.def.FORMS[go[1]], a.def.who(a) == go[1] and a.stat("damage") > 1.2 and a.stat("speed") > 1.1, a.buffs.nyes.left)
	await ticks(480)
	say("and as before again", is_equal_approx(a.stat("damage"), 1.0))


func _face(v: Fighter, slot: int, far: float) -> void:
	await ticks(150)
	for f in arena.fighters:
		f.stop_cast()
		f.state = Fighter.S.FREE
		f.velocity = Vector3.ZERO
		f.stun = 0.0
		f.health = f.def.max_health()
		f.safe = 0.0
	a.global_position = Vector3(0, 0.1, 6)
	v.global_position = Vector3(0, 0.1, 6.0 - far)
	a.intent.yaw = 0.0
	a.facing = 0.0
	a.intent.pitch = 0.0
	start(slot)
	await ticks(30)
	a.cooldowns.fill(0.0)


func _chin() -> void:
	var foes := arena.fighters.slice(1)
	var full := {}
	for v: Fighter in foes:
		full[v.seat] = v.health
	start(3)
	var held := {}
	var t := 0.0
	var dark := false
	var gone := -1.0
	var died := false
	var chin: Node3D
	var ever := {}
	while t < 26.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if is_instance_valid(a.get_meta("chin") if a.has_meta("chin") else null):
			chin = a.get_meta("chin")
		dark = dark or (is_instance_valid(Darkness._now) and Darkness._now._reach > 100.0)
		for v: Fighter in foes:
			if v.health < full[v.seat]:
				ever[v.seat] = true
			if v.state == Fighter.S.HELD:
				held[v.seat] = held.get(v.seat, 0) + 1
			if args.has("dodge") and Engine.get_physics_frames() % 40 == v.seat * 7 and v.state == Fighter.S.FREE:
				arena.show_dodge.rpc(v.seat, Vector3.RIGHT)
		if args.has("dies") and not died and t > 5.5:
			died = true
			arena.map_hit(a, 999.0, Vector3.UP * 5.0)
		if args.has("ends") and not died and t > 5.5:
			died = true
			arena.phase = Arena.Phase.OVER
		if t > 2.0 and not is_instance_valid(chin):
			gone = t
			break
	var hurt := foes.filter(func(v: Fighter) -> bool: return ever.has(v.seat)) # Some fall off the edge and come back whole.
	var most := mini(3, foes.size())
	say("foes %d: hurt %d, held %s" % [foes.size(), hurt.size(), held], hurt.size() == most or args.has("ends") or args.has("dies"), hurt.map(func(v: Fighter) -> float: return snappedf(full[v.seat] - v.health, 0.1)))
	say("it got dark and he left", dark and gone > 0.0, gone)
	await ticks(75)
	say("the dark is gone", not is_instance_valid(Darkness._now))
	say("nobody is still held", foes.all(func(v: Fighter) -> bool: return v.state != Fighter.S.HELD))
	say("nothing is left of him", arena.things.is_empty(), arena.things.size())


## Big pictures: his hands on his chest, the serenade, and what somebody sees who hears it.
func _close() -> void:
	var c := Camera3D.new()
	add_child(c)
	c.fov = 40
	c.make_current()
	var v := arena.fighters[1]
	await _face(v, 4, 7.0)
	var at := a.global_position + Vector3.UP * 1.0
	start(1)
	for i in 4:
		c.look_at_from_position(at + [Vector3(0.5, 0.3, -2.3), Vector3(-2.2, 0.2, -0.6), Vector3(0.1, 0.1, -1.7), Vector3(1.4, 0.5, -1.7)][i], at + Vector3(0, 0.05, -0.1))
		await get_tree().create_timer([0.35, 0.2, 0.25, 0.25][i]).timeout
		await _picture("nyes%d" % i)
	for slot: int in [4, 2, 5]: # Powered up, as all three.
		if a.def.ready(a, slot):
			start(slot)
		await get_tree().create_timer(0.6).timeout
		c.look_at_from_position(at + Vector3(1.6, 0.8, -3.6), at + Vector3(0, 0.0, 0))
		await _picture("power%d" % slot)
	start(4)
	await ticks(60)
	c.look_at_from_position(at + Vector3(4.5, 3.2, 5.5), at + Vector3(0, -0.4, -4.0))
	_hold(Intent.ATTACK)
	start(0)
	for i in 2:
		await get_tree().create_timer(0.7).timeout
		await _picture("song%d" % i)
	a.intent.set_buttons(0)
	c.queue_free()
	var view := View.new()
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(view)
	view.setup(arena, v)
	view.size = get_viewport().get_visible_rect().size
	view.hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.buff("drowsy", 5.0, {"speed": 0.55, "by": 0})
	for i in 4:
		await get_tree().create_timer([1.2, 0.8, 0.5, 1.0][i]).timeout
		await _picture("drowsy%d" % i)


func _picture(what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.get("out", "user://"), what])


func _film() -> void:
	var c := Camera3D.new()
	add_child(c)
	c.fov = 65
	c.make_current()
	a.intent.yaw = atan2(a.global_position.x, a.global_position.z)
	start(3)
	await get_tree().create_timer(0.6).timeout
	var chin: Node3D = a.get_meta("chin")
	var side := Vector3(cos(a.intent.yaw), 0, -sin(a.intent.yaw))
	var sheet := Image.create_empty(480 * 5, 270 * 6, false, Image.FORMAT_RGB8)
	var t0 := Time.get_ticks_msec()
	var k := 0
	var when := [0.3, 1.2, 2.0, 2.5, 2.65, 2.8, 3.0, 3.35, 3.6, 3.75, 3.9, 4.1, 4.3, 4.5, 4.7, 4.85, 5.0, 5.15, 5.3, 5.5, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 12.3, 12.7, 14.0]
	var far := false
	while k < when.size():
		await get_tree().process_frame
		var mid := chin.get_global_transform_interpolated().origin + Vector3.UP if is_instance_valid(chin) else c.global_position + c.global_basis.z * -5.0
		if is_instance_valid(chin):
			var from := mid + (side * 5.0 + Vector3.UP * 0.8 if k < 3 or k > 9 else side * 9.0 + Vector3.UP * 3.0 - Vector3(sin(a.intent.yaw), 0, cos(a.intent.yaw)) * -4.0)
			var wall := arena.ray(mid, from)
			c.look_at_from_position(from if wall.is_empty() else wall.position.lerp(mid, 0.1), mid)
		if (Time.get_ticks_msec() - t0) / 1000.0 < when[k]:
			continue
		await RenderingServer.frame_post_draw
		var p := get_viewport().get_texture().get_image()
		p.convert(Image.FORMAT_RGB8)
		p.resize(480, 270, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(p, Rect2i(0, 0, 480, 270), Vector2i(k % 5 * 480, k / 5 * 270))
		k += 1
	sheet.save_png("%s/chin_%s.png" % [args.get("out", "user://"), args.get("map", "square_one")])
