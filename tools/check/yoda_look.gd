extends Node3D
## Pictures of everything about Master Yoda that strip.gd cannot show: standing, running, jumping, his strikes, each ability, and the drive.
##   godot --path . res://tools/check/yoda_look.tscn -- --windowed --shy --nosteam --out=folder [--only=stand,civic]

var arena: Arena
var cam := Camera3D.new()
var me: Fighter
var foe: Fighter
var n := 0


func secs(t: float) -> void:
	for i in int(t * 60.0):
		await get_tree().physics_frame


func snap(what: String, at: Vector3, from: Vector3) -> void:
	cam.look_at_from_position(at + from, at)
	cam.reset_physics_interpolation()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [Game.args.get("out", "user://"), n, what])
	n += 1


func use(slot: int, held := 0.0) -> void:
	me.stop_cast()
	me.cooldowns.fill(0.0)
	me.ult = 100.0
	me.intent.set_buttons(0)
	me.intent.set_buttons(Intent.SLOTS[slot])
	await get_tree().physics_frame
	await secs(held)
	if held == 0.0:
		me.intent.set_buttons(0)


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": Game.args.get("map", "square_one"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "yoda"), Game.seat(Game.Kind.BOT, "miku")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	add_child(cam)
	cam.fov = 45
	cam.make_current()
	me = arena.fighters[0]
	foe = arena.fighters[1]
	await secs(1.0)
	for what: String in str(Game.args.get("only", "stand,run,jump,strike,spin,wheel,deflect,push,pull,needle,pain,civic,death")).split(","):
		me.stop_cast()
		me.buffs.clear()
		me.state = Fighter.S.FREE
		me.intent.set_buttons(0)
		me.intent.move = Vector3.ZERO
		me.velocity = Vector3.ZERO
		foe.spawn(Vector3(0, 0.05, -8), 0.0)
		foe.safe = 0.0
		me.global_position = Vector3(0, 0.05, 12)
		me.intent.yaw = 0.0
		me.facing = 0.0
		await secs(0.4)
		await call("_" + what)
	get_tree().quit()


func _mid() -> Vector3:
	return me.global_position + Vector3.UP * 0.6


func _stand() -> void:
	await snap("front", _mid(), Vector3(0.5, 0.25, -2.4))
	await snap("back", _mid(), Vector3(-0.9, 0.7, 2.4))
	await snap("side", _mid(), Vector3(2.4, 0.3, 0.3))


func _run() -> void:
	me.global_position.z = 20
	me.intent.move = Vector3(0, 0, -1)
	await secs(0.6)
	for i in 6:
		await secs(0.035)
		await snap("run", _mid(), Vector3(1.9, 0.1, -0.9))


func _jump() -> void:
	for k in 2:
		me.intent.set_buttons(Intent.JUMP)
		await secs(0.04)
		me.intent.set_buttons(0)
		for i in 3:
			await secs(0.09)
			await snap("jump%d" % k, _mid(), Vector3(2.6, 0.1, -1.2))


func _strike() -> void:
	foe.global_position = Vector3(0, 0.05, 9.8)
	for k in 4:
		me.intent.set_buttons(Intent.ATTACK)
		await secs(0.12)
		me.intent.set_buttons(0)
		await snap("strike%d" % k, _mid() + Vector3(0, 0, -0.8), Vector3(2.4, 1.0, -1.6) if k == 3 else Vector3(1.6, 1.6, 2.6))
		await secs(0.13 if k < 3 else 0.3)


func _wheel() -> void:
	me.velocity.y = Fighter.JUMP
	await secs(0.12)
	me.intent.move = Vector3(0, 0, -1)
	me.intent.set_buttons(Intent.ATTACK)
	for i in 6:
		await secs(0.07)
		await snap("wheel", _mid(), Vector3(2.6, 0.5, -0.4))


func _pull() -> void:
	foe.global_position.z = 6
	me.intent.move = Vector3(0, 0, -1)
	await use(2)
	me.intent.move = Vector3.ZERO
	await secs(0.1)
	for i in 4:
		await secs(0.08)
		await snap("pull", _mid() + Vector3(0, 0, -1.5), Vector3(4.0, 1.4, 3.0))


func _death() -> void:
	arena.report_hit(foe, me, {"dmg": 500.0, "knock": 0.0, "drops": true}, Vector3.BACK, 0)
	for i in 7:
		await secs(0.12)
		await snap("death", me.global_position + Vector3.UP * 0.4, Vector3(1.6, 0.9, -2.6))


func _spin() -> void:
	me.velocity.y = Fighter.JUMP
	me.intent.move = Vector3.RIGHT
	await secs(0.15)
	me.intent.set_buttons(Intent.ATTACK)
	for i in 3:
		await secs(0.07)
		await snap("spin", _mid(), Vector3(2.4, 0.8, 1.8))


func _deflect() -> void:
	await use(1, 0.2)
	for i in 4:
		await secs(0.06)
		await snap("deflect", _mid(), Vector3(0.9, 0.5, -2.8))


func _push() -> void:
	await use(2)
	await secs(0.18)
	for i in 3:
		await secs(0.06)
		await snap("push", _mid() + Vector3(0, 0, -1.5), Vector3(4.0, 1.4, 3.0))


func _needle() -> void:
	await use(4)
	for i in 3:
		await secs(0.12)
		await snap("needle", _mid() + Vector3.UP * 0.2, Vector3(-0.6, 0.2, -1.7))


func _pain() -> void:
	await use(5)
	await secs(0.2)
	await snap("pain", _mid(), Vector3(0.6, 0.3, -2.6))


func _civic() -> void:
	me.global_position.z = 26
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(14, 5, 1)
	wall.add_child(shape)
	var look := MeshInstance3D.new()
	look.mesh = BoxMesh.new()
	look.mesh.size = shape.shape.size
	wall.add_child(look)
	add_child(wall)
	wall.global_position = Vector3(0, 2.5, -8)
	foe.global_position.z = 13
	await use(3)
	await secs(0.35)
	await snap("calls", _mid(), Vector3(0.9, 0.4, -2.9))
	await secs(0.35)
	await snap("lands", _mid(), Vector3(5.0, 1.6, -4.0))
	await secs(0.35)
	await snap("sits", _mid() + Vector3.UP * 0.4, Vector3(-2.6, 0.7, -1.6))
	await snap("in_front", _mid(), Vector3(2.0, 0.9, -5.6))
	await snap("behind", _mid(), Vector3(-1.4, 1.8, 6.2))
	await secs(0.55)
	await snap("carries", _mid(), Vector3(4.6, 1.8, -3.6))
	await snap("carries_near", _mid() + Vector3(0, 0.4, -1.6), Vector3(-3.4, 1.6, -3.4))
	while me.cast and not me.cast.data.has("dead") and me.cast.t < 2.9:
		await secs(0.02)
	for i in 3:
		await secs(0.05)
		await snap("crash", _mid(), Vector3(5.6, 2.2, 3.0))
