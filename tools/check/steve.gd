extends "res://tools/check/flow.gd"
## Steve's moves, one rule after another. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/steve.tscn -- --nosteam      add --out=folder without --headless for pictures

var out := ""
var cam: Camera3D


func shot(what: String, from := Vector3(3.0, 1.7, -3.4), high := 0.9) -> void:
	if out == "":
		return
	cam.look_at_from_position(a.global_position + from, a.global_position + Vector3(0, high, 0))
	cam.reset_physics_interpolation()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/steve_%s.png" % [out, what])


func clean() -> void:
	for t: Thing in arena.things.values():
		t.call_off()
	for f in arena.fighters:
		f.mem.clear()
	for m in ["ablaze", "raider", "blocks"]:
		if a.has_meta(m):
			a.remove_meta(m)
	await fresh()
	a.intent.yaw = 0.0
	a.facing = 0.0
	v.intent.yaw = PI


func cut(step: int) -> float:
	var was := v.health
	v.safe = 0.0
	arena.cast_move.rpc(0, 0, step, a.global_position, 0.0, 0.0, 1, 5)
	await ticks(26)
	return was - v.health


func hit_him(from: Vector3, melee: bool, dmg := 10.0) -> float:
	var was := a.health
	v.global_position = a.global_position + from
	arena.report_hit(v, a, {"dmg": dmg, "knock": 12.0, "melee": melee}, -from, 1)
	await ticks(2)
	return was - a.health


func dash(f: Fighter) -> void:
	f.dodge_wait = 0.0
	arena.show_dodge.rpc(f.seat, Vector3.RIGHT)


## How many of a sound are playing in the match just now.
func heard(what: String) -> int:
	return arena.find_children("*", "AudioStreamPlayer3D", true, false).filter(func(p: AudioStreamPlayer3D) -> bool:
		return not p.is_queued_for_deletion() and what in [p.stream.resource_path, _where(p.stream)]).size()


## A sound that was unpacked beforehand has no path of its own: found by its length instead.
func _where(s: AudioStream) -> String:
	for e: String in ["sfx/steve/hurt", "music/ult_steve", "voice/steve/fire", "voice/steve/jockey"]:
		if is_equal_approx(snappedf(s.get_length(), 0.01), snappedf(Sfx.clip(e).get_length(), 0.01)):
			return e
	return ""


## Sounds last as long as they do in real time, however fast the check runs.
func quiet() -> void:
	for p in arena.find_children("*", "AudioStreamPlayer3D", true, false):
		p.free()


## How many of this event's recordings are on.
func noises(event: String) -> int:
	var long: Array = Sfx.index["sfx/steve/" + event].files.map(func(p: String) -> float: return (load("res://assets/audio/" + p) as AudioStream).get_length())
	return arena.find_children("*", "AudioStreamPlayer3D", true, false).filter(func(p: AudioStreamPlayer3D) -> bool: return not p.is_queued_for_deletion() and long.any(func(l: float) -> bool: return absf(l - p.stream.get_length()) < 0.01)).size() # Unpacked ones are a hair longer or shorter.


func _minecraft() -> void:
	await clean()
	quiet()
	v.global_position = Vector3(0, 0.1, 30)
	arena.cast_move.rpc(0, 1, 0, a.global_position, 0.0, 0.0, 1, 5)
	a.intent.held = Intent.SPECIAL
	await ticks(20)
	quiet()
	await hit_him(Vector3(0, 0, -2), true)
	say("the shield's own sound when it stops a hit", noises("block") == 1, noises("block"))
	quiet()
	arena.tell.rpc(0, "raided", Vector3(0, 0, 11), Vector3(8, 0, 0))
	await ticks(2)
	say("...and when the jockey runs into it", noises("block") == 1 and a.health == a.def.most(a), [noises("block"), a.health])
	a.intent.held = 0
	await clean()
	quiet()
	v.global_position = Vector3(0, 0.1, 30)
	arena.cast_move.rpc(0, 3, 0, a.global_position, 0.0, 0.0, 1, 5)
	var ate := 0
	for i in 80:
		await ticks(1)
		ate = maxi(ate, noises("eat"))
	say("orange swirls while he is fed", (a.get_meta("swirls") as GPUParticles3D).emitting)
	say("he eats", ate >= 1 and noises("burp") >= 1, [ate, noises("burp")])
	await clean()
	quiet()
	a.unbuff("feast")
	await ticks(3)
	say("...and not any longer", not (a.get_meta("swirls") as GPUParticles3D).emitting)
	arena.cast_move.rpc(0, 4, 0, a.global_position, 0.0, 0.0, 1, 5)
	await ticks(3)
	say("flint, then the fire itself", noises("ignite") == 1 and noises("burning") == 1)
	await clean()
	quiet()
	arena.cast_move.rpc(0, 5, 0, a.global_position, 0.0, 0.0, 1, 6)
	await ticks(22)
	var t: Thing = a.get_meta("raider")
	say("the chicken when it comes", noises("chicken") >= 1)
	t.mem.rest = 99.0 # Stays where it is.
	quiet()
	var zombie := 0
	for i in 400:
		await ticks(1)
		zombie = maxi(zombie, noises("zombie"))
	say("the zombie on it", zombie >= 1)
	quiet()
	arena.hurt_thing.rpc(t.key, 5.0)
	await ticks(2)
	say("a hit hurts the chicken", noises("chicken_hurt") >= 1)
	quiet()
	arena.hurt_thing.rpc(t.key, 25.0)
	await ticks(2)
	say("off it: both", noises("chicken_hurt") >= 1 and noises("zombie_hurt") >= 1)
	t = a.get_meta("raider")
	quiet()
	arena.hurt_thing.rpc(t.key, 25.0)
	await ticks(2)
	say("the zombie's end", noises("zombie_death") >= 1)
	await clean()


func _sounds() -> void:
	await _minecraft()
	await clean()
	await ticks(60)
	say("sounds: three lines to spawn with, none for being hurt", Sfx.count("voice/steve/spawn") == 3 and Sfx.count("voice/steve/hurt") == 0)
	await hit_him(Vector3(0, 0, 2), true, 2.0)
	say("the hit sound, for a small hit too", heard("sfx/steve/hurt") == 1, heard("sfx/steve/hurt"))
	await hit_him(Vector3(0, 0, 2), true, 2.0)
	say("...once for two at a time", heard("sfx/steve/hurt") == 1, heard("sfx/steve/hurt"))
	await clean()
	quiet()
	await ticks(60)
	arena.cast_move.rpc(0, 1, 0, a.global_position, 0.0, 0.0, 1, 5)
	a.intent.held = Intent.SPECIAL
	await ticks(20)
	await hit_him(Vector3(0, 0, -2), true)
	say("...and not for one that the shield stops", heard("sfx/steve/hurt") == 0, heard("sfx/steve/hurt"))
	a.intent.held = 0
	await clean()
	v.global_position = Vector3(0, 0.1, 30)
	arena.cast_move.rpc(0, 4, 0, a.global_position, 0.0, 0.0, 1, 5)
	await ticks(6)
	say("flint and steel is said", heard("voice/steve/fire") == 1)
	await clean()
	quiet()
	arena.cast_move.rpc(0, 5, 0, a.global_position, 0.0, 0.0, 1, 5)
	await ticks(10)
	say("chicken jockey isn't said before it is there", heard("voice/steve/jockey") == 0 and not a.has_meta("raider"))
	a.stop_cast()
	await ticks(30)
	say("...nor when he is stopped before that", heard("voice/steve/jockey") == 0 and not a.has_meta("raider"))
	await clean()
	quiet()
	arena.cast_move.rpc(0, 5, 0, a.global_position, 0.0, 0.0, 1, 6)
	await ticks(22)
	say("chicken jockey is said when it comes", heard("voice/steve/jockey") == 1 and a.has_meta("raider"))
	await clean()
	v.global_position = Vector3(0, 0.1, 30)
	var over: int = Sfx._over
	arena.cast_move.rpc(0, 3, 0, a.global_position, 0.0, 0.0, 1, 5)
	await ticks(660)
	say("the song is still on when the feast is over", heard("music/ult_steve") == 1 and Sfx._over == over + 1, [heard("music/ult_steve"), Sfx._over, over, a.has_meta("song")])
	arena.cast_move.rpc(0, 3, 0, a.global_position, 0.0, 0.0, 1, 6)
	await ticks(40)
	say("a second ult starts it anew, not twice", heard("music/ult_steve") == 1 and Sfx._over == over + 1, heard("music/ult_steve"))
	a.die(Vector3.UP)
	await ticks(40)
	say("it ends with him, and the match music comes back", heard("music/ult_steve") == 0 and Sfx._over == over, Sfx._over)
	a.spawn(Vector3(0, 0.1, 0), 0.0)
	await ticks(5)
	arena.cast_move.rpc(0, 3, 0, a.global_position, 0.0, 0.0, 1, 7)
	await ticks(1040)
	say("left alone it ends by itself", heard("music/ult_steve") == 0 and Sfx._over == over, Sfx._over)


func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="):
			out = x.trim_prefix("--out=")
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "training_ring", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, "steve"), Game.seat(Game.Kind.BOT, "zangief")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.begin()
	a = arena.fighters[0]
	v = arena.fighters[1]
	for f in arena.fighters:
		f.bot = null
	arena.phase = Arena.Phase.FIGHT
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 45
	if out != "":
		cam.make_current()
	await ticks(60)
	await clean()
	await shot("stands")
	await shot("face", Vector3(0.5, 1.75, -1.3), 1.6)
	await shot("back", Vector3(-2.4, 1.8, 3.0))
	# --- sword
	a.mem.calm = 5.0
	arena.cast_move.rpc(0, 0, 0, a.global_position, 0.0, 0.0, 1, 5)
	await ticks(10)
	await shot("cut")
	await ticks(30)
	await clean()
	a.mem.calm = 5.0
	var one := await cut(0)
	v.global_position = Vector3(0, 0.1, 0)
	var two := await cut(1)
	v.global_position = Vector3(0, 0.1, 0)
	var three := await cut(2)
	say("rested first cut 15, then 7, then 10", is_equal_approx(one, 15.0) and is_equal_approx(two, 7.0) and is_equal_approx(three, 10.0), [one, two, three])
	await clean()
	a.mem.calm = 5.0
	v.global_position = Vector3(0, 0.1, 30)
	await cut(0)
	v.global_position = Vector3(0, 0.1, 0)
	say("a miss uses the bonus up", is_equal_approx(await cut(0), 7.0))
	# --- shield
	await clean()
	arena.cast_move.rpc(0, 1, 0, a.global_position, 0.0, 0.0, 1, 5)
	a.intent.held = Intent.SPECIAL
	await ticks(20)
	await shot("shield")
	var at := a.global_position
	var f1 := await hit_him(Vector3(0, 0, -2), true)
	var f2 := await hit_him(Vector3(1.4, 0, -1.4), false)
	say("shield: nothing gets through from in front", f1 == 0.0 and f2 == 0.0, [f1, f2])
	await ticks(10)
	say("...and it doesn't move him or end it", a.global_position.distance_to(at) < 0.3 and a.cast != null, a.global_position.distance_to(at))
	var b1 := await hit_him(Vector3(0, 0, 2), true)
	say("...but from behind", is_equal_approx(b1, 10.0), b1)
	a.intent.held = 0
	await ticks(20)
	say("let go: down again, no cooldown", a.cast == null and not a.flag("guarding") and a.cooldowns[1] <= 0.0, a.cooldowns[1])
	# --- blocks
	await clean()
	v.global_position = Vector3(0, 0.1, 30)
	for i in 3:
		arena.cast_move.rpc(0, 2, 0, a.global_position, 0.0, 0.0, 1, i * 7 + 1)
		await ticks(30)
	var blocks := arena.things.values().filter(func(t: Thing) -> bool: return t.o.has("solid"))
	say("three blocks, on top of or beside each other", blocks.size() == 3 and blocks[0].global_position.distance_to(blocks[1].global_position) > 1.1 and blocks[1].global_position.distance_to(blocks[2].global_position) > 1.1, blocks.map(func(t: Thing) -> Vector3: return t.global_position))
	await shot("blocks", Vector3(4.5, 2.6, 2.6), 1.0)
	var b: Thing = blocks[0]
	await ticks(600)
	say("still there after ten seconds, and solid", is_instance_valid(b) and not arena.ray(b.global_position + Vector3(0, 0.5, 3), b.global_position + Vector3(0, 0.5, -3)).is_empty())
	arena.whack(v, b.global_position, 0.1, {"dmg": 19.0})
	await ticks(2)
	var held_out := is_instance_valid(b) and not b._over
	arena.whack(a, b.global_position, 0.1, {"dmg": 1.0})
	await ticks(3)
	say("gone at 20 damage, not at 19; his own hits count", held_out and not is_instance_valid(b))
	# --- fire
	await clean()
	say("flint and steel: from the ground", a.can_use(4))
	a.global_position.y += 3.0
	await ticks(2)
	say("...but not in the air", not a.grounded() and not a.can_use(4))
	await ticks(60)
	await clean()
	var lit := arena.things.size()
	arena.cast_move.rpc(0, 4, 0, a.global_position, 0.0, 0.0, 1, 5)
	await ticks(2)
	say("...and at once", arena.things.size() == lit + 1, arena.things.size() - lit)
	await clean()
	v.global_position = Vector3(0, 0.1, 0)
	var was := v.health
	arena.cast_move.rpc(0, 4, 0, a.global_position, 0.0, 0.0, 1, 5)
	await ticks(10)
	await shot("striker")
	await ticks(40)
	await shot("fire", Vector3(4.0, 2.4, 2.4), 0.6)
	say("on fire, nothing lost in the first moment", v.has_buff("ablaze") and v.health == was, was - v.health)
	v.global_position = Vector3(12, 0.1, 0)
	var log: Array = []
	for i in 10:
		await ticks(60)
		log.append(was - v.health)
	say("3 a second, 24 in all, then out", log[-1] == 24.0 and log[1] - log[0] == 3.0 and not v.has_buff("ablaze"), log)
	v.global_position = Vector3(0, 0.1, 0)
	await ticks(30)
	say("the floor has gone out", not v.has_buff("ablaze"))
	# --- raider
	await clean()
	v.global_position = Vector3(0, 0.1, -9)
	arena.cast_move.rpc(0, 5, 0, a.global_position, 0.0, 0.0, 1, 5)
	await ticks(50)
	await shot("raider", Vector3(3.4, 1.9, -5.4), 0.8)
	var t: Thing = a.get_meta("raider")
	var mine := a.health
	var gone := 0
	while a.health == mine and gone < 240:
		gone += 1
		await ticks(1)
	await ticks(4)
	say("it rams Steve himself when he is nearest, and both fly back", a.health < mine and a.velocity.length() > 2.0 and t.velocity.length() > 3.0, [mine - a.health, a.velocity.length(), t.velocity.length()])
	a.global_position = Vector3(0, 0.1, 30)
	v.global_position = t.global_position + Vector3(0, 0, -3)
	var his := v.health
	await ticks(200)
	say("it rams others too", v.health < his, his - v.health)
	arena.whack(a, t.global_position, 0.1, {"dmg": 25.0})
	await ticks(4)
	var imp: Thing = a.get_meta("raider")
	await ticks(30)
	if out != "":
		var steve := a.global_position
		a.global_position = imp.global_position + Vector3(0, 0, 3)
		await shot("on_foot", Vector3(1.8, 1.4, -6.0), 0.5)
		a.global_position = steve
	say("25 damage: off the chicken, 25 of its own left", imp != t and is_instance_valid(imp) and imp.health == 25.0)
	v.stop_cast()
	v.state = Fighter.S.FREE
	v.global_position = imp.global_position + Vector3(0, 0, -2)
	for i in 300:
		await ticks(1)
		if imp.mem.get("on") != null:
			break
	say("the zombie hangs on", imp.mem.get("on") == v)
	a.global_position = v.global_position + Vector3(0, 0, 4)
	his = v.health
	await ticks(100)
	cam.current = out != ""
	if out != "":
		var keep := a
		a = v
		await shot("imp", Vector3(2.4, 1.9, 2.6), 1.1)
		a = keep
	say("...and bites", his - v.health >= 6.0, his - v.health)
	arena.whack(v, v.global_position, 3.0, {"dmg": 50.0})
	say("whoever it hangs on to can't hit it", imp.health == 25.0)
	dash(v)
	await ticks(180)
	dash(v)
	await ticks(20)
	say("two slow dashes don't help", imp.mem.get("on") == v)
	await ticks(150)
	dash(v)
	await ticks(77)
	dash(v)
	await ticks(4)
	say("two quick ones do", imp.mem.get("on") == null)
	arena.hurt_thing.rpc(imp.key, 25.0)
	await ticks(3)
	say("and 25 more are the end of it", not is_instance_valid(imp))
	# --- feast
	await clean()
	v.global_position = Vector3(0, 0.1, 30)
	a.health = 1.0
	arena.cast_move.rpc(0, 3, 0, a.global_position, 0.0, 0.0, 1, 5)
	await ticks(22)
	await shot("feast")
	await ticks(50)
	var from := a.health
	say("fed: half as fast again", is_equal_approx(a.stat("speed"), 1.5) and a.stat("damage") == 1.0)
	await ticks(90)
	await shot("swirls", Vector3(1.9, 1.5, -2.4), 1.0)
	await ticks(210)
	var half := a.health
	await ticks(320)
	say("all of his health in ten seconds, evenly", a.health >= 99.0 and absf(half - 50.0) < 7.0 and not a.has_buff("feast"), [from, half, a.health])
	await clean()
	a.buff("feast", 5.0, {"speed": 1.5})
	a.mem.calm = 0.0
	say("his sword does half as much again", is_equal_approx(await cut(0), 10.5))
	await _sounds()
	print("DONE")
	get_tree().quit()
