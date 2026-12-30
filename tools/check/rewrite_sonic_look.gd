extends Node3D
## Pictures of everything about Sonic.exe that strip.gd cannot show: standing, his pose, running, the ball, the spring, the beast and its meal, the ghost, the screens.
##   godot --path . res://tools/check/rewrite_sonic_look.tscn -- --windowed --shy --nosteam --out=folder [--only=stand,run]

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
	me.intent.set_buttons(0)


func _ready() -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": Game.args.get("map", "square_one"), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "rewrite_sonic"), Game.seat(Game.Kind.BOT, "miku")]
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
	for what: String in str(Game.args.get("only", "stand,pose,run,ball,spring,scratch,under,spin,chomp,goner,beast,eat,pad")).split(","):
		me.stop_cast()
		me.buffs.clear()
		for t: Thing in arena.things.values():
			t.finish()
		me.mem.erase("sprung")
		me.state = Fighter.S.FREE
		foe.state = Fighter.S.FREE
		foe.health = 100.0
		me.intent.move = Vector3.ZERO
		me.global_position = Vector3(0, 0.05, 12)
		me.velocity = Vector3.ZERO
		foe.global_position = Vector3(0, 0.05, -12)
		me.intent.yaw = PI
		me.facing = PI
		await secs(0.4)
		await call("_" + what)
	get_tree().quit()


func _mid() -> Vector3:
	return me.global_position + Vector3.UP * 0.9


func _stand() -> void:
	await snap("front", _mid(), Vector3(0.6, 0.3, 3.0))
	await snap("back", _mid(), Vector3(1.0, 1.0, -4.5))
	if Game.args.has("marks"): # What the pixel filter goes by.
		var s := Shader.new()
		s.code = "shader_type spatial; render_mode unshaded, cull_front, depth_test_disabled; uniform sampler2D m : hint_normal_roughness_texture, filter_nearest; void fragment() { vec4 v = texture(m, SCREEN_UV); ALBEDO = pow(FRAGCOORD.x > 1280.0 ? vec3(v.a) : v.xyz, vec3(2.2)); }"
		(me.body.box.material_override as ShaderMaterial).shader = s
		await snap("marks", _mid(), Vector3(0.0, 0.3, 3.0))


func _pose() -> void:
	await secs(6.0)
	await snap("pose", _mid(), Vector3(0.3, 0.2, 3.0))
	await snap("hand", _mid() + Vector3(0.45, 0.25, 0.1), Vector3(0.2, 0.1, 1.2))
	await snap("hand_side", _mid() + Vector3(0.45, 0.25, 0.1), Vector3(1.4, 0.1, 0.1))
	me.body.play(me.def.cheer())
	for i in 3:
		await secs(0.28)
		await snap("wag", _mid(), Vector3(0.0, 0.2, 3.0))


func _run() -> void:
	me.global_position.z = -20
	me.intent.move = Vector3(0, 0, 1)
	for i in 5:
		await secs(0.6)
		await snap("run_%.1f" % me.velocity.length(), _mid(), Vector3(3.2, 0.2, 0.6))


func _ball() -> void:
	me.velocity.y = Fighter.JUMP
	for i in 4:
		await secs(0.07)
		await snap("ball", _mid(), Vector3(1.6, 0.2, 2.4))


func _spring() -> void:
	await use(2)
	for i in 4:
		await secs(0.12)
		await snap("spring_%.1f" % me.global_position.y, _mid(), Vector3(1.5, -0.3, 4.0))


func _pad() -> void:
	await use(2)
	await secs(0.6)
	await snap("pad", Vector3(0, 0.3, 12), Vector3(1.2, 1.0, 2.2))


func _scratch() -> void:
	foe.global_position = Vector3(0, 0.05, 15.5)
	for k in 3:
		await use(0)
		for i in 4:
			await secs(0.07)
			await snap("scratch%d" % k, _mid() + Vector3(0, 0, 1.4), Vector3(5.0, 1.6, 3.0) if k == 2 else Vector3(3.0, 3.4, 4.5))
		await secs(0.35)


func _under() -> void:
	await use(2)
	await secs(0.35)
	await use(0)
	await secs(0.17)
	await snap("under", _mid() + Vector3.DOWN * 1.5, Vector3(6.0, 0.5, 2.0))


func _spin() -> void:
	me.intent.set_buttons(Intent.SPECIAL)
	await secs(1.0)
	await snap("charge", _mid(), Vector3(2.4, 0.6, 2.0))
	me.intent.set_buttons(0)
	await secs(0.25)
	await snap("roll", _mid(), Vector3(2.4, 0.6, 3.0))


func _chomp() -> void:
	foe.global_position = Vector3(0, 0.05, 15.5)
	await use(5)
	for i in 6:
		await secs(0.085)
		await snap("chomp", _mid(), Vector3(2.4, 0.5, 2.6))


func _goner() -> void:
	foe.global_position = Vector3(0, 0.05, 0)
	await use(4)
	await secs(1.1)
	for t: Thing in arena.things.values():
		if t.mem.has("goner"):
			await snap("goner", t.global_position + Vector3.UP * 0.9, t.velocity.normalized() * 3.0)
			await snap("goner_side", t.global_position + Vector3.UP * 0.9, t.velocity.normalized().cross(Vector3.UP) * 3.2)
			await snap("goner_top", t.global_position + Vector3.UP * 0.9, Vector3(0.1, 3.0, 0.0))


func _beast() -> void:
	await use(3)
	await secs(0.35)
	await snap("writhe", _mid(), Vector3(0.6, 0.3, 3.0))
	await secs(1.3)
	await snap("beast", _mid() + Vector3.UP * 0.5, Vector3(2.0, 0.5, 4.5))
	await snap("beast_front", _mid() + Vector3.UP * 0.6, Vector3(0.2, 0.0, 4.5))
	await snap("beast_back", _mid() + Vector3.UP * 0.8, Vector3(2.5, 1.2, -4.5))
	me.global_position.z = -20
	me.intent.move = Vector3(0, 0, 1)
	for i in 3:
		await secs(0.5)
		await snap("beast_run_%.1f" % me.velocity.length(), _mid() + Vector3.UP * 0.5, Vector3(5.0, 0.6, 1.0))


func _eat() -> void:
	await use(3)
	await secs(1.6)
	foe.global_position = me.global_position + Vector3(0, 0, 3.0)
	await use(0)
	for i in 3:
		await secs(0.3)
		await snap("eat_hp%d" % int(foe.health), _mid() + Vector3(0, 0.6, 0.8), Vector3(4.6, 0.6, 2.0))


## Two people on one screen, him on the left: only the right half may show the picture, the prompt and the film.
func _screens() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	for i in 2:
		var v := View.new()
		layer.add_child(v)
		v.position = Vector2(i * 1280, 0)
		v.setup(arena, arena.fighters[i])
		v.size = Vector2(1280, 1377)
	me.def.on_hit(me, foe, "goner")
	await secs(0.2)
	await snap("picture", _mid(), Vector3(0, 0, 3))
	await secs(0.5)
	await use(3)
	await secs(1.6)
	foe.global_position = me.global_position + Vector3(0, 0, 3.0)
	await use(0)
	await secs(0.6)
	foe.mash = 0.5
	await snap("mash", _mid(), Vector3(0, 0, 3))
	foe.health = 10.0
	await secs(1.2)
	await snap("film", _mid(), Vector3(0, 0, 3))
	await secs(4.0)
	await snap("after", _mid(), Vector3(0, 0, 3))
	me.stop_cast()
	me.buffs.clear()
	me.intent.set_buttons(Intent.SPECIAL)
	await secs(1.6)
	await snap("winds", _mid(), Vector3(0, 0, 3))
	layer.queue_free()
