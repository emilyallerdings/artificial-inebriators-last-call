extends "res://tools/check/vengeance.gd"
## A show: every fighter knocks somebody out with every attack they have, and the caption says whether the body drops or flies ("drops" in Cast).
## The show: godot --path . res://tools/check/killshots.tscn -- --nosteam --windowed [--only=a,b] [--out=folder]
##   Space: pause. Right arrow: next fighter. Escape: enough.
## It needs to know from where each attack hits and how much health its last hit takes: killshots_plan.json. When attacks have changed, find out
## again without a picture (in parts at the same time, with --only), and show it with --plan=folder:
##   godot --headless --path . --fixed-fps 60 res://tools/check/killshots.tscn -- --nosteam --learn=folder [--only=a,b]

const CRATE := {"SENTRY GUN": 0, "PREDATOR MISSILE": 1, "CHOPPER GUNNER": 2, "RC BOMB BUGGY": 3, "TACTICAL NUKE": 5}
const NOT_THESE := ["Belly Shield"]

var plan := {}
var learning := false
var paused := false
var skip := false
var brain: Bot
var ds: Array[float] = []
var refill := false
var sent := 0
var dropped := 0


func on_hit(h: Dictionary) -> void:
	if h.has("held") or h.v != 1 or h.a != 0:
		return
	if h.d > 0.0:
		ds.append(h.d)
	if refill and pk.alive():
		pk.health = pk.def.max_health()


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match (e as InputEventKey).physical_keycode:
			KEY_SPACE:
				paused = not paused
				get_tree().paused = paused
			KEY_RIGHT: skip = true
			KEY_ESCAPE: get_tree().quit()


func _tick() -> void:
	await get_tree().physics_frame
	while paused:
		await get_tree().physics_frame


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	learning = Game.args.has("learn")
	show = not learning
	add_child(cam)
	cam.fov = 50.0
	cam.cull_mask = Body.eyes()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if show:
		_board()
		if not Game.args.has("plan"):
			plan = JSON.parse_string(FileAccess.get_file_as_string("res://tools/check/killshots_plan.json"))
		for file in DirAccess.get_files_at(Game.args.plan) if Game.args.has("plan") else PackedStringArray():
			plan.merge(JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [Game.args.plan, file])))
	var all: Array[String] = Game.all_fighters()
	for n in all.size():
		var id := all[n]
		if Game.args.has("only") and not id in str(Game.args.only).split(","):
			continue
		skip = false
		_meet(id, all[(n + 1) % all.size()])
		for i in 30:
			await _tick()
		for a: Dictionary in _attacks(id):
			if skip:
				break
			if learning:
				await _learn(id, a)
			else:
				await _play(id, a, n, all.size())
	if learning:
		FileAccess.open("%s/%s.json" % [Game.args.learn, str(Game.args.get("only", "all")).left(30).replace(",", "_")], FileAccess.WRITE).store_string(JSON.stringify(plan))
		print("LEARNT %d, never killed: %s" % [plan.size(), ", ".join(none)])
	else:
		print("SHOWN %d dropped, %d flew, not killed: %s" % [dropped, sent, ", ".join(none)])
		title.text = "THAT WAS EVERYBODY"
		under.modulate = Color.WHITE
		under.text = "%d attacks drop the body, %d send it flying. This window closes by itself." % [dropped, sent]
		for i in 480:
			await _tick()
	get_tree().quit()


func _meet(id: String, other: String) -> void:
	if arena:
		remove_child(arena)
		arena.free()
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, id), Game.seat(Game.Kind.BOT, other)]
	arena = Arena.new()
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)
	arena.setup()
	arena.views.append(self)
	him = arena.fighters[0]
	pk = arena.fighters[1]
	brain = him.bot
	him.bot = null
	pk.bot = null
	arena.phase = Arena.Phase.FIGHT
	_eye = Vector3.ZERO


## Everything on their buttons that may hurt somebody: {way (what they have to remember for it), slot, name}.
func _attacks(id: String) -> Array:
	var ways := [{}]
	match id:
		"kled": ways = [{}, {"foot": true}]
		"frank": ways = [{}, {"who": 1}, {"who": 2}]
		"yandere_dev": ways = [{}, {"free": true}]
		"trickshot":
			ways = [{}, {"wonder": 9}]
			for what: String in CRATE:
				ways.append({"in_the_crate": CRATE[what], "label": what})
	var out := []
	for way: Dictionary in ways:
		him.spawn(HOME, 0.0)
		_is(way)
		for slot in 6:
			if way and slot not in ([3] if way.has("label") else [0] if way.has("wonder") or way.has("free") else [0, 1]):
				continue
			var blows: Array = him.def.string(him) if slot == 0 else []
			var step := maxi(blows.size() - 1, 0) # Of a string the last blow.
			var m := him.def.pick(him, slot, step)
			if m == null or (m.name in HARMLESS and not way.has("label")) or m.name in NOT_THESE:
				continue
			out.append({"way": way, "slot": slot, "step": step, "name": way.get("label", m.name)})
	return out


func _is(way: Dictionary) -> void:
	him.mem.merge(way, true)
	if way.has("free"):
		him.buff("free", 60.0, {})


func _learn(id: String, a: Dictionary) -> void:
	var m := him.def.pick(him, a.slot, a.step)
	var key := "%s/%s/%d" % [id, a.name, a.slot]
	var fars := [1.2, 1.9] if m.reach < 1.7 else [2.2, 3.5, 6.0, 10.0] if m.reach < 7.0 else [6.0, 3.0, 10.0, 15.0]
	if a.way.has("label"):
		fars = [9.0]
	var best := {}
	var most := 0.0
	for roll: int in ([5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18] if id == "jerma" else [5]):
		for far: float in fars:
			refill = true
			var died: bool = await _kill(a, far, roll, 0.0)
			refill = false
			var sum := 0.0
			for d in ds:
				sum += d
			if sum > most * 1.15 + 0.1:
				var health := maxf(sum - ds[-1] * 0.5, 0.5)
				if died:
					health = INF
				if a.way.has("label"):
					health = 3.0
				if await _kill(a, far, roll, health):
					most = sum
					best = {"far": far, "roll": roll, "health": minf(health, 9999.0)}
				elif await _kill(a, far, roll, 0.5):
					most = sum
					best = {"far": far, "roll": roll, "health": 0.5}
		if not best.is_empty():
			break
	if best.is_empty() and a.name == "TACTICAL NUKE":
		best = {"far": 9.0, "roll": 5, "health": 9999.0}
	if best.is_empty():
		none.append(key)
	else:
		plan[key] = best


func _play(id: String, a: Dictionary, n: int, of: int) -> void:
	var key := "%s/%s/%d" % [id, a.name, a.slot]
	if not plan.has(key):
		print("NOT IN THE PLAN ", key)
		return
	var p: Dictionary = plan[key]
	title.text = ("%s: %s" % [him.def.name, a.name]).to_upper()
	under.text = ""
	score.text = "%s     fighter %d of %d     Space: pause   Right arrow: next fighter" % [["LEFT MOUSE", "RIGHT MOUSE", "E", "ULTIMATE", "F", "R"][a.slot], n + 1, of]
	var ok: bool = await _kill(a, p.far, int(p.roll), p.health)
	if not ok and not skip:
		ok = await _kill(a, p.far, int(p.roll), 0.5)
	print("KILLSHOT %-45s %s" % [key, under.text if ok else "NOBODY DIED"])
	if not ok:
		none.append(key)


## health 0: all of it. Whether that was the end of them.
func _kill(a: Dictionary, far: float, roll: int, health: float) -> bool:
	for again in 2:
		_reset(far, 0)
		_is(a.way)
		if pk.def.id == "kled": # Riding he only loses Skaarl.
			pk.mem.foot = true
		pk.ult = 0.0
		pk.health = pk.def.max_health() if health <= 0.0 else minf(health, pk.def.max_health())
		if again == 0:
			for i in (26 if show else 6):
				await _tick()
	ds = []
	him.ult = 100.0
	var m := him.def.pick(him, a.slot, a.step)
	var streak: bool = a.way.has("label")
	if m.passive and a.slot == 3: # Comes by itself, with the blow that should have been the end.
		him.health = 1.0
		arena.report_hit(pk, him, {"dmg": 9.0, "knock": 0.0}, Vector3.FORWARD)
	var t := 0.0
	var quiet := 0.0
	var dead := 0.0
	var ending := 1.25
	while t < 18.0 and quiet < 1.3 and dead < ending and not skip:
		if pk.alive() and not (streak and t > 0.0):
			_aim()
		if t == 0.0 and not m.passive:
			arena.cast_move.rpc(0, a.slot, a.step, him.global_position, him.intent.yaw, him.intent.pitch, 1, roll)
			if streak: # He knows how to use them.
				him.bot = brain
		if streak and him.bot and t > 0.3 and him.cast == null:
			him.bot = null
			him.intent.move = Vector3.ZERO
			him.intent.set_buttons(0)
		if not m.passive and not streak:
			var press := minf(maxf(m.hold_max if m.hold > 0.0 else 0.0, 1.2), 2.0)
			him.intent.held = Intent.SLOTS[a.slot] if t < press else 0
			if him.cast and him.intent.held == 0:
				him.cast.released = true
		await _tick()
		t += 1.0 / 60.0
		for f: Fighter in [him, pk]:
			if not f.alive():
				arena._back[f.seat] = 99.0
		if not pk.alive():
			if dead == 0.0 and show:
				_say()
			if dead == 0.0 and pk.velocity.length() > 80.0:
				ending = 2.4
			dead += 1.0 / 60.0
			if not show and dead > 0.1:
				break
			if show and Game.args.has("out") and absf(dead - 0.5) < 0.009:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [Game.args.out, him.def.id, Engine.get_physics_frames()])
		var busy := him.cast != null or not arena.things.is_empty() or not arena.shots.is_empty() or pk.state != Fighter.S.FREE or pk.flag("stopped")
		quiet = 0.0 if busy else quiet + 1.0 / 60.0
	him.bot = null
	him.intent.move = Vector3.ZERO
	him.intent.set_buttons(0)
	return not pk.alive()


func _say() -> void:
	var drops := pk._limp != null or pk._death != null
	dropped += int(drops)
	sent += int(not drops)
	under.text = "BODY DROPS" if drops else "SENT FLYING"
	under.modulate = Color("7dd8ff") if drops else Color("ffb04a")
