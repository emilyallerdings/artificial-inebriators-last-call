extends Node3D
## Gorilla World's child: does every fighter's every move that reaches him cost its owner a life, is he otherwise left alone, does the right one
## get the knockout, and what does he look like?
##   godot --headless --fixed-fps 60 --path . res://tools/check/child.tscn -- --nosteam [--only=a,b]    (every move of every fighter, close by)
##   godot --path . res://tools/check/child.tscn -- --nosteam --windowed --pictures=folder
##   godot --path . --fixed-fps 30 res://tools/check/child.tscn -- --nosteam --windowed --film=folder [--step=0.25 --from=0 --to=16 --at=0..7 --others] [--live]
##       what follows, through the camera of whoever did it (--others: of somebody else), a picture every so often
##   --live with any of these: the rule "cutscene" off
##   ... -- --nosteam --wrath    (the whole of it from every start, without a picture: who is out, when, how, and is everything as before afterwards?)
##   godot --path . --disable-vsync res://tools/check/child.tscn -- --nosteam --windowed --rate    (how long the pictures take meanwhile)
##   ... -- --nosteam --match=60 --seats=a,b,c,d    (bots by themselves)

var arena: Arena
var child: ZooChild
var ended := []


func _ready() -> void:
	if Game.args.has("pictures"):
		await _pictures(str(Game.args.pictures))
	elif Game.args.has("film"):
		await _film(str(Game.args.film))
	elif Game.args.has("paid"):
		await _pays()
	elif Game.args.has("wrath"):
		await _wrath()
	elif Game.args.has("rate"):
		await _rate()
	elif Game.args.has("match"):
		await _match(float(Game.args.match))
	else:
		await _moves()
	get_tree().quit()


func _start(ids: Array, level := 0) -> void:
	if arena:
		arena.free()
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "gorilla_world", "minutes": 9999, "drinks": false, "hazards": true, "cutscene": not Game.args.has("live")}, true)
	Game.seats.assign(ids.map(func(id: String) -> Dictionary: return Game.seat(Game.Kind.BOT, id, {"level": level})))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.begin()
	child = arena.bystander
	ended = []
	arena.knocked_out.connect(func(v: Fighter, a: Fighter, how: String) -> void: ended.append([v.seat, a.seat if a else -1, how]))


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## He stands two metres before them, and they press one button for a while. "-": it doesn't hit anybody else standing there either.
func _moves() -> void:
	var only: PackedStringArray = str(Game.args.get("only", "")).split(",", false)
	for id: String in Game.all_fighters():
		if not only.is_empty() and id not in only:
			continue
		var said := []
		for slot in 6:
			var got := await _press(id, slot, true)
			if got == "" and await _press(id, slot, false) != "":
				got = "MISSED"
			said.append("-" if got == "" else got)
		print("CHILD %-16s %s" % [id, "  ".join(said)])


func _press(id: String, slot: int, him: bool) -> String:
	_start([id, "sandbag"], Game.VEGETABLE)
	await _ticks(3)
	var f := arena.fighters[0]
	var other := arena.fighters[1]
	f.bot = null
	f.spawn(arena.map.on(36.0, -10.6, 0.1), -PI / 2.0)
	other.spawn(arena.map.on(12, -26, 0.1) if him else arena.map.on(38.0, -10.6, 0.1), 0.0)
	f.safe = 0.0
	other.safe = 0.0
	f.ult = 100.0
	f.last_hit_by = 1
	child._wait = 999.0
	if him:
		child._come(["door", "main way", "door"] as PackedStringArray)
		child.set_physics_process(false)
		child.global_position = arena.map.on(38.0, -10.6, 0.1)
		child.look.at = child.global_position
	await _ticks(3)
	var full := other.health
	for i in 240:
		f.intent.yaw = -PI / 2.0
		f.intent.pitch = -atan2(f.def.height * 0.95 + 0.25 - (child.def.height if him else other.def.height) * 0.55, 2.0)
		f.intent.set_buttons(Intent.SLOTS[slot] if i % 30 < 22 else 0)
		await get_tree().physics_frame
		if child.wrath.on:
			return "OUT" if child.wrath.seats == [0] else str(child.wrath.seats)
		if not him and other.health < full:
			return "hurt"
	return ""


func _match(secs: float) -> void:
	_start(Array(str(Game.args.seats).split(",")), 3)
	child._wait = 1.0
	var how := {}
	arena.knocked_out.connect(func(_v: Fighter, _a: Fighter, h: String) -> void: how[h] = how.get(h, 0) + 1)
	var seen := 0
	var came := 0
	var was := false
	var low := INF
	var jump := 0.0
	var last := Vector3.ZERO
	for i in int(secs * 60):
		await get_tree().physics_frame
		if child.here:
			seen += 1
			low = minf(low, child.global_position.y - arena.map.h(child.global_position.x, child.global_position.z))
			if was:
				jump = maxf(jump, last.distance_to(child.global_position))
			else:
				came += 1
			last = child.global_position
		was = child.here
	print("MATCH came %d times, there %.0f %% of the time, lowest %.2f m over the ground, farthest step %.2f m, knockouts %s, scores %s" % [came, seen / (secs * 0.6), low, jump, how, arena.scores])


func _pictures(to: String) -> void:
	_start(["jotaro", "miku"], Game.VEGETABLE)
	for f in arena.fighters:
		f.bot = null
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 50.0
	cam.make_current()
	child._come(["door", "main way", "north", "door"] as PackedStringArray)
	var n := 0
	var f := arena.fighters[0]
	arena.fighters[0].last_hit_by = 1
	for i in 1500:
		await get_tree().physics_frame
		var p := child.look.at
		cam.look_at_from_position(p + Basis(Vector3.UP, child.look.yaw + 0.7) * Vector3(0, 1.1, -3.2), p + Vector3.UP * 0.6)
		if i in [40, 60, 67, 74, 81] or (child._hop > 0.9 and child._hop < 0.92) or i in [420, 460, 640]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/child_%02d.png" % [to, n])
			n += 1
		if i == 380:
			f.spawn(p + Vector3(1.4, 0.1, 0), PI / 2.0)
			f.safe = 0.0
			arena.report_hit(f, child, {"dmg": 1.0}, Vector3.RIGHT)
		if i > 700:
			break
	print("PICTURES ", n, " ", ended)


## Whoever did it stands at one of the places people start from, the child five metres before them.
func _set_up(at: int) -> void:
	var f := arena.fighters[0]
	for g in arena.fighters:
		g.bot = null
		g.safe = 0.0
	f.spawn(arena.map.spawns[at], arena._yaw_in(arena.map.spawns[at]))
	arena.fighters[1].spawn(arena.map.spawns[(at + 4) % arena.map.spawns.size()], 0.0)
	f.last_hit_by = 1
	child._come(["door", "main way", "door"] as PackedStringArray)
	var sat := arena.map.spawns[at] as Vector3
	for i in 16: # Somewhere next to them, on the same level.
		var p: Vector3 = sat + Vector3.FORWARD.rotated(Vector3.UP, i * 0.8) * 3.5
		p = arena.map.on(p.x, p.z)
		if absf(p.y - sat.y) < 0.6 and not arena.wall_between(p + Vector3.UP, sat + Vector3.UP):
			sat = p
			break
	child._line = PackedVector3Array([sat, sat + Vector3(0.1, 0, 0)])
	child._along = PackedFloat32Array([0.0, 0.1])
	child._gone = 0.0
	child._stand()
	child.set_physics_process(false)


func _film(to: String) -> void:
	_start(["jotaro", "miku"], Game.VEGETABLE)
	_set_up(int(Game.args.get("at", "0")))
	var layer := CanvasLayer.new()
	add_child(layer)
	var w := View.new()
	w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(w)
	w.setup(arena, arena.fighters[1 if Game.args.has("others") else 0])
	await _ticks(20)
	child.set_physics_process(true)
	arena.report_hit(arena.fighters[0], child, {"dmg": 1.0}, Vector3.RIGHT)
	var step := float(Game.args.get("step", "0.25"))
	var next := float(Game.args.get("from", "0"))
	var last := float(Game.args.get("to", "16"))
	var clock := 0.0
	var n := 0
	while clock <= last:
		await get_tree().process_frame
		clock += get_process_delta_time()
		if clock >= next:
			next += step
			await RenderingServer.frame_post_draw
			var pic := get_viewport().get_texture().get_image()
			pic.save_jpg("%s/f_%03d.jpg" % [to, n], 0.9)
			n += 1
	print("FILM ", n, " pictures, ended ", ended, ", demon at ", child.wrath._foot, ", he at ", arena.map.spawns[int(Game.args.get("at", "0"))])


func _wrath() -> void:
	for at in 8:
		_start(["jotaro", "miku", "rat_chef"], Game.VEGETABLE)
		_set_up(at)
		var w := child.wrath
		var env: Environment = (arena.map.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
		var before := [env.fog_light_color, env.fog_density, env.ambient_light_color, env.adjustment_saturation]
		await _ticks(5)
		var f := arena.fighters[0]
		child.set_physics_process(true)
		arena.report_hit(f, child, {"dmg": 1.0}, Vector3.RIGHT)
		if at % 2: # Somebody else hits him as well.
			arena.report_hit(arena.fighters[2], child, {"dmg": 1.0}, Vector3.RIGHT)
		var out := -1.0
		var ran := 0.0
		var far := 0.0
		for i in 60 * 16:
			var was := f.global_position
			f.intent.move = Vector3.RIGHT.rotated(Vector3.UP, at)
			await get_tree().physics_frame
			if w.t > ChildWrath.FREE and f.alive():
				ran += minf(was.distance_to(f.global_position), 0.5)
			if out < 0.0 and not ended.is_empty():
				out = w.t
			if not f.alive():
				far = maxf(far, f.global_position.distance_to(arena.map.spawns[at]))
		var after := [env.fog_light_color, env.fog_density, env.ambient_light_color, env.adjustment_saturation]
		print("WRATH from %d: %s after %.2f s, had run %.1f m, flew %.0f m; demon %.0f m off; over: %s, sky as before: %s, child gone: %s" % [at, ended, out, ran, far, Vector2(w._foot.x - arena.map.spawns[at].x, w._foot.z - arena.map.spawns[at].z).length(), not w.on, before == after, not child.here])
	for how: String in ["the match ends", "the map closes"]: # In the middle of it.
		_start(["jotaro", "miku", "rat_chef"], Game.VEGETABLE)
		_set_up(0)
		var w := child.wrath
		var env: Environment = (arena.map.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
		var before := [env.fog_light_color, env.fog_density, env.ambient_light_color, env.adjustment_saturation]
		await _ticks(5)
		child.set_physics_process(true)
		arena.report_hit(arena.fighters[0], child, {"dmg": 1.0}, Vector3.RIGHT)
		await _ticks(60 * 8)
		var hell: bool = env.fog_light_color != before[0]
		if how == "the match ends":
			arena.phase = Arena.Phase.OVER
			await _ticks(10)
			print("WRATH, %s: was red %s, over %s, sky as before %s" % [how, hell, not w.on, before == [env.fog_light_color, env.fog_density, env.ambient_light_color, env.adjustment_saturation]])
		else:
			arena.free()
			arena = null
			await _ticks(10)
			print("WRATH, %s: was red %s, sky as before %s" % [how, hell, before == [env.fog_light_color, env.fog_density, env.ambient_light_color, env.adjustment_saturation]])


## Without the cutscene: are they left their legs, camera and enemies, and is a death in between enough?   -- --live --paid
func _pays() -> void:
	_start(["jotaro", "miku"], Game.VEGETABLE)
	_set_up(0)
	await _ticks(5)
	var f := arena.fighters[0]
	child.set_physics_process(true)
	arena.report_hit(f, child, {"dmg": 1.0}, Vector3.RIGHT)
	await _ticks(60)
	var from := f.global_position
	var hurt := f.health
	for i in 60:
		f.intent.move = Vector3.RIGHT
		await get_tree().physics_frame
	arena.report_hit(arena.fighters[1], f, {"dmg": 5.0}, Vector3.UP)
	await _ticks(3)
	print("LIVE wrath %s, helpless %s, moved %.1f m, can be hurt %s" % [child.wrath.on, f.flag("helpless"), from.distance_to(f.global_position), f.health < hurt])
	arena.punish(f) # Something else gets them first.
	await _ticks(60 * 14)
	print("LIVE died before the throw: knockouts %s (one is right), alive %s, over %s" % [ended, f.alive(), not child.wrath.on])


func _rate() -> void:
	_start(["jotaro", "miku", "rat_chef", "harambe"], Game.VEGETABLE)
	_set_up(0)
	var v := View.new()
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.setup(arena, arena.fighters[0])
	arena.views = [v]
	await get_tree().create_timer(3.0).timeout
	var last := Time.get_ticks_usec()
	var part := {}
	for i in 100000:
		if i == 200:
			child.set_physics_process(true)
			arena.report_hit(arena.fighters[0], child, {"dmg": 1.0}, Vector3.RIGHT)
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var k := "before" if not child.wrath.on and i <= 200 else "after" if not child.wrath.on else "%02d s" % int(child.wrath.t)
		part.get_or_add(k, []).append((now - last) / 1000.0)
		last = now
		if k == "after" and part.has("14 s") and part[k].size() > 300:
			break
	for k: String in part:
		var a: Array = part[k]
		a.sort()
		print("RATE %s: usual %.1f ms, worst %.1f ms (%d pictures)" % [k, a[a.size() / 2], a[-1], a.size()])
