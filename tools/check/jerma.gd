extends "res://tools/check/flow.gd"
## Jerma's dork cube with each of the four things in it, the horror with people looking and looking away, his voice, his gas. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/jerma.tscn -- --nosteam      add --out=folder without --headless for pictures

var third: Fighter
var out := ""
var cam: Camera3D


func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="):
			out = x.trim_prefix("--out=")
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "training_ring", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "jerma"), Game.seat(Game.Kind.BOT, "zangief"), Game.seat(Game.Kind.BOT, "miku")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	a = arena.fighters[0]
	v = arena.fighters[1]
	third = arena.fighters[2]
	for f in arena.fighters:
		f.bot = null
		f.set_physics_process(true)
	arena.phase = Arena.Phase.FIGHT
	var view := Control.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(view)
	arena.views.append(view)
	view.set_script(preload("res://tools/check/jerma_view.gd"))
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 48
	cam.look_at_from_position(Vector3(5.6, 2.5, 5.2), Vector3(0, 1.0, 1.0))
	cam.make_current()
	for what: String in ["coffee", "cheetos", "chicken", "blood"]:
		await ready_()
		a.health = 60.0
		start(a, 4)
		await ticks(1)
		a.cast.data.loot = what
		await ticks(70 if what != "blood" else 44)
		await shot(what)
		await ticks(80)
		if what != "blood":
			await shot("power_" + what)
		say("%s: buffs %s, him %.0f, others %.0f and %.0f" % [what, a.buffs.keys() if a.buffs is Dictionary else a.buffs.size(), a.health, v.health - v.def.max_health(), third.health - third.def.max_health()],
				a.health < 60.0 and v.health < v.def.max_health() and third.health < third.def.max_health() if what == "blood" else a.has_buff(what.capitalize()) and v.health == v.def.max_health())
		if what == "blood":
			await shot("blood_after")
		var left := arena.get_children().filter(func(n: Node) -> bool: return n is Node3D and n.has_node("Lid"))
		say("the cube is gone", left.is_empty())
		say("he says what it is: " + what, Sfx.has("sfx/jerma/" + what))
	for who: int in [0, 1, 2, 3, 4]: # Who it picks. 3: only one of them looks. 4: nobody does.
		await ready_()
		v.intent.yaw = 0.0 if who >= 3 else _toward(v)
		third.intent.yaw = 0.0 if who == 4 else _toward(third)
		start(a, 5)
		await ticks(1)
		a.cast.data.poor = [0, 1, 2, 2, 0][who]
		await ticks(75)
		await shot("horror_%d" % who)
		var laughing := arena.fighters.map(func(f: Fighter) -> bool: return f.has_buff("Laughing"))
		say("horror %d: laughing %s" % [who, laughing], laughing == [false, who < 3, who < 4])
		await ticks(35)
		var lost := arena.fighters.map(func(f: Fighter) -> int: return roundi(f.def.max_health() - f.health))
		say("horror %d: lost %s" % [who, lost], lost == [[50, 0, 0], [0, 50, 0], [0, 0, 50], [0, 0, 50], [0, 0, 0]][who])
		await ticks(130)
		say("everybody has got over it", arena.fighters.all(func(f: Fighter) -> bool: return not f.has_buff("Laughing") and f.state == Fighter.S.FREE and f.cast == null and not (f.body.clip and f.body.clip.loop)))
	for far: float in [2.0, 7.5]: # A third one stands off to the side.
		await ready_()
		a.global_position = Vector3(0, 0.1, far * 0.5)
		v.global_position = Vector3(0, 0.1, -far * 0.5)
		third.global_position = Vector3(5.0, 0.1, far * 0.5)
		for i in 3:
			arena.cast_move.rpc(a.seat, 0, i, a.global_position, a.intent.yaw, 0.0, -1, 5)
			await ticks(1)
			a.cast.data.jungle = false
			await ticks(16)
			await shot("voice_%d_%d" % [far, i])
			_behind(true)
			await ticks(1)
			await shot("behind_%d_%d" % [far, i])
			_behind(false)
			await ticks(19)
		await ticks(30)
		say("voice at %.1f m: %.1f damage, beside him %.1f" % [far, v.def.max_health() - v.health, third.def.max_health() - third.health], v.def.max_health() - v.health > 13.0 and third.health == third.def.max_health())
	await ready_()
	a.global_position = Vector3(0, 0.1, 5.0)
	v.global_position = Vector3(0, 0.1, -5.0)
	start(a, 0)
	await ticks(1)
	a.cast.data.jungle = true
	await ticks(19)
	await shot("jungle")
	_behind(true)
	await ticks(1)
	await shot("jungle_behind")
	_behind(false)
	await ticks(60)
	say("audio jungle at 10 m: %.1f damage" % (v.def.max_health() - v.health), v.def.max_health() - v.health > 14.0)
	await ready_()
	v.global_position = Vector3(0, 0.1, -5.5)
	start(a, 1)
	await ticks(100)
	await shot("gas")
	await ticks(280)
	say("gas: him %.1f, inside %.1f, outside %.1f" % [a.def.max_health() - a.health, third.def.max_health() - third.health, v.def.max_health() - v.health],
			a.health < a.def.max_health() - 15.0 and third.health < third.def.max_health() - 15.0 and v.health == v.def.max_health())
	say("the gas is gone", get_tree().get_nodes_in_group("things").is_empty())
	for e in ["voice/jerma/death", "sfx/jerma/gas", "sfx/jerma/hiss", "sfx/jerma/grunt", "sfx/jerma/hup", "sfx/jerma/cough", "sfx/jerma/byeah", "sfx/jerma/jungle", "sfx/jerma/peep"]:
		say("sound " + e, Sfx.has(e))
	await ready_()
	start(a, 2)
	for i in 3:
		await ticks(12)
		await shot("wheel_%d" % i)
	await ticks(60)
	say("cartwheel: %.1f damage, he went %.1f m" % [v.def.max_health() - v.health, a.global_position.distance_to(Vector3(0, 0.1, 2))], v.def.max_health() - v.health > 10.0)
	await ready_()
	a.global_position = Vector3(0, 0.1, 5.2)
	start(a, 3)
	await ticks(75)
	await shot("985")
	await ticks(120)
	say("985 of him: %.0f and %.0f damage" % [v.def.max_health() - v.health, third.def.max_health() - third.health], v.def.max_health() - v.health >= 30.0)
	get_tree().quit()


## What whoever plays him sees, more or less, or the view from the side.
func _behind(yes: bool) -> void:
	if yes:
		cam.look_at_from_position(a.global_position + Vector3(0.7, 2.1, 4.2), a.global_position + Vector3(0.5, 1.5, -6.0))
	else:
		cam.look_at_from_position(Vector3(5.6, 2.5, 5.2), Vector3(0, 1.0, 1.0))


func _toward(f: Fighter) -> float:
	var d := a.global_position - f.global_position
	return atan2(-d.x, -d.z)


func ready_() -> void:
	await fresh()
	third.global_position = Vector3(1.6, 0.1, 0.4)
	a.intent.yaw = 0.0
	v.intent.yaw = PI
	third.intent.yaw = PI
	await ticks(12)


func shot(name_: String) -> void:
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name_])
