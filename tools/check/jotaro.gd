extends "res://tools/check/flow.gd"
## Star Finger that comes back as Time Skip, and JoJo Pose with its shield. Prints OK or BAD; with --out in a window it also takes pictures.
##   godot --headless --path . --fixed-fps 60 res://tools/check/jotaro.tscn -- --nosteam
##   godot --path . --fixed-fps 60 res://tools/check/jotaro.tscn -- --nosteam --windowed --shy --out=folder

const EXACT := 1000000
var cam: Camera3D


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "training_ring", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "jotaro"), Game.seat(Game.Kind.BOT, "miku"), Game.seat(Game.Kind.BOT, "frank")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	a = arena.fighters[0]
	v = arena.fighters[1]
	arena.phase = Arena.Phase.FIGHT
	if Game.args.has("out"):
		cam = Camera3D.new()
		add_child(cam)
		cam.fov = 45
		cam.make_current()
	await _finger()
	await _pose()
	print("DONE")
	get_tree().quit()


func anew(gap: float) -> void:
	for i in 3:
		arena._back.clear()
		arena.respawn(i, [Vector3(0, 0.1, 4.0), Vector3(0, 0.1, 4.0 - gap), Vector3(5.5, 0.1, 5.0)][i], 0.0)
	await ticks(40)
	for f in arena.fighters:
		f.safe = 0.0
		f.cooldowns.fill(0.0)


## As if the button were pressed.
func press(slot: int) -> bool:
	if not a.can_use(slot):
		return false
	arena.cast_move.rpc(0, slot, a.def.version(a, slot, 0), a.global_position, a.intent.yaw, 0.0, 1, 5)
	return true


func label() -> String:
	return a.def.pick(a, 2, 0).name


func shot(name_: String) -> void:
	if cam == null:
		return
	var way := Basis(Vector3.UP, a.facing) * Vector3.FORWARD
	for from: String in ["front", "side", "back"]:
		var at := a.global_position + (way * 4.2 + way.cross(Vector3.UP) * 1.6 if from == "front" else way.cross(Vector3.UP) * 4.6 if from == "side" else way * -4.0 + way.cross(Vector3.UP) * 0.8) + Vector3.UP * 1.7
		cam.look_at_from_position(at, a.global_position + Vector3.UP * 1.25)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [Game.args.out, name_, from])


func _finger() -> void:
	await anew(8.0)
	say("at first it is the finger", label() == "Star Finger" and a.def.gadget.name == "JoJo Pose", label())
	v.global_position.x += 4.0
	press(2)
	await ticks(30)
	say("a miss: still the finger, recharging", label() == "Star Finger" and a.cooldowns[2] > 2.0, a.cooldowns[2])
	await anew(8.0)
	press(2)
	await ticks(5)
	say("a hit turns the button into Time Skip", label() == "Time Skip" and v.health < v.def.max_health(), [label(), v.health])
	await ticks(18)
	say("which can be used at once", a.can_use(2), a.cooldowns[2])
	var health := v.health
	var far := a.global_position.distance_to(v.global_position)
	press(2)
	await ticks(12)
	await shot("skip")
	var there := a.global_position.z < v.global_position.z
	await ticks(20)
	say("he is behind them and hits", there and v.health < health - 9.0, [far, health - v.health])
	say("then it is the finger again, recharging", label() == "Star Finger" and a.cooldowns[2] > 7.0, a.cooldowns[2])
	await anew(8.0)
	press(2)
	await ticks(60 * 8 + 20)
	say("the mark runs out: the finger, ready", label() == "Star Finger" and a.can_use(2), label())
	await anew(8.0)
	press(2)
	await ticks(6)
	arena.harm(v, 999.0)
	await ticks(25)
	say("the marked one is knocked out: the finger", label() == "Star Finger", label())


func _pose() -> void:
	var blow := func(dmg: float, knock := 4.0) -> void:
		arena.report_hit(v, a, {"dmg": dmg, "knock": knock, "stun": 0.3, "lift": 0.5}, Vector3.RIGHT, 1)
		await ticks(3)
	await anew(6.0)
	var full := a.def.max_health()
	var n := 0
	press(5)
	await ticks(30)
	await shot("pose")
	await blow.call(10.0)
	say("while he poses a blow of 10 does 10, and he goes on", a.health == full - 10.0 and a.cast != null and a.shield() == 0.0, [a.health, a.shield()])
	await ticks(45)
	say("after a second: the shield", a.shield() == 33.0, a.shield())
	await shot("shield")
	await blow.call(20.0)
	say("a blow of 20 goes into it", a.health == full - 10.0 and a.shield() == 13.0 and not press(5) and a.cooldowns[5] >= 11.9, [a.health, a.shield()])
	await blow.call(28.0)
	say("one of 28 breaks it, and the other 15 get through", a.health == full - 25.0 and a.shield() == 0.0 and not a.has_buff("shield"), [a.health, a.shield()])
	n = 0
	while not a.can_use(5) and n < 900:
		await ticks(1)
		n += 1
	say("then it recharges for 12 s", absf(n / 60.0 - 12.0) < 0.6, n / 60.0)
	await anew(6.0)
	press(5)
	await ticks(65)
	n = 0
	while a.shield() > 0.0 and n < 600:
		await ticks(1)
		n += 1
	say("it is gone after 6 s", absf((n + 5) / 60.0 - 6.0) < 0.15 and a.health == full, (n + 5) / 60.0)
	say("and only now it recharges", a.cooldowns[5] > 11.8, a.cooldowns[5])
	for how: String in ["dodge", "launch", "knocked out"]:
		await anew(6.0)
		press(5)
		await ticks(20)
		match how:
			"dodge": arena.show_dodge.rpc(0, Vector3.RIGHT)
			"launch": await blow.call(5.0, 30.0)
			_: arena.harm(a, 999.0)
		await ticks(70)
		say("%s: no shield" % how, a.shield() == 0.0 and not a.has_buff("posing"), a.buffs.keys())
