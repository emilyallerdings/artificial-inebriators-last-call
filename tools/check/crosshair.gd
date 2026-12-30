extends Node3D
## Whether whatever flies goes where the reticle is. A pretend player aims every move of every fighter at a point and this measures how far beside that point,
## seen along the reticle, it passes. Homing, scattering and rolling things are listed, but only straight and thrown ones can be BAD.
##   --headless --fixed-fps 60 res://tools/check/crosshair.tscn -- --nosteam [--who=frank,yani] [--slot=4] (or in a window, with --windowed --shy --out=folder: pictures as the player sees it) [--part=0/5] [--ults]

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Dist := 10.0
const NEAR_ENOUGH := 0.2 ## Metres.
const FANS := ["Tofu Delivery", "Starbow Break"] ## The one in the middle counts.
const FLOOR := ["Gordo Throw", "Bowling Night", "Ievan Polkka", "Rat Pack", "Olive Oil", "Red Lines", "Chalice Toss"] ## Can't get to somebody high up in the air.
const OTHERWISE := ["Red Lines", "Noob Tube", "Rune Crossbow"] ## Lines round a place on the floor; lobbed onto the floor under somebody; and the PKer, who is left alone.

var arena: Arena
var a: Fighter
var v: Fighter
var view: View
var wall: StaticBody3D
var bad := 0
var _stand := Vector3.ZERO
var good := 0


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	var who := Array(str(Game.args.who).split(",")) if Game.args.has("who") else Array(Game.FIGHTERS).filter(func(id: String) -> bool: return ResourceLoader.exists("res://src/roster/%s.gd" % id))
	if Game.args.has("part"):
		var p := str(Game.args.part).split("/")
		who = range(who.size()).filter(func(i: int) -> bool: return i % int(p[1]) == int(p[0])).map(func(i: int) -> String: return who[i])
	for id: String in who:
		await _one(id)
	print("crosshair: %d good, %d bad" % [good, bad])
	get_tree().quit()


func _one(id: String) -> void:
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "square_one", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, id), Game.seat(Game.Kind.BOT, "miku")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	a = arena.fighters[0]
	v = arena.fighters[1]
	a.bot = null
	v.bot = null
	a.pad = Pad.new(7) # A controller that isn't there.
	a.intent = a.pad.intent
	view = View.new()
	view.size = Vector2(1280, 720)
	add_child(view)
	view.setup(arena, a)
	view.hud.set_process(Game.args.has("out"))
	view.hud.visible = Game.args.has("out")
	arena.phase = Arena.Phase.FIGHT
	wall = StaticBody3D.new()
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(40, 30, 1)
	wall.add_child(box)
	arena.add_child(wall)
	await ticks(20)
	await _lines(id)
	for slot in 6:
		if Game.args.has("slot") and slot != int(Game.args.slot) or slot == 3 and not Game.args.has("ults"):
			continue
		for scene: String in ["wall", "person, sky behind", "person, wall behind", "person, close", "person, up high", "person, their head"]:
			await _try(id, slot, scene)
	view.queue_free()
	arena.queue_free()
	await ticks(3)


## What other machines take for the middle of this player's picture, and where moves for the floor go.
func _lines(id: String) -> void:
	_place("wall")
	wall.position.y = -80.0
	await ticks(12)
	for goal: Vector3 in [Vector3(1, 0, 0), Vector3(-3, 0, -5), Vector3(2, 3, -12)]:
		await _look_at(goal)
		var real := arena.sight(a)
		var pad := a.pad
		var kind: int = Game.seats[0].kind
		a.pad = null
		Game.seats[0].kind = Game.Kind.HUMAN
		var told := arena.sight(a)
		a.pad = pad
		Game.seats[0].kind = kind
		var off: float = (told[0] - real[0]).slide(real[1]).length() + 10.0 * (told[1] as Vector3).angle_to(real[1])
		var c := Cast.new()
		c.f = a
		c.arena = arena
		var floor_off: float = Kit.aim_floor(c, 30.0).distance_to(goal) if goal.y == 0.0 else 0.0
		var ok := off < 0.2 and floor_off < 0.2 or id == "pker"
		good += int(ok)
		bad += int(not ok)
		print("%s %-15s at %s: other machines are %.2f off, floor moves %.2f" % ["OK  " if ok else "BAD ", id, goal, off, floor_off])


func _place(scene: String) -> Vector3:
	for f: Fighter in [a, v]:
		f.velocity = Vector3.ZERO
		f.health = 100.0
		f.safe = 0.0
		f.buffs.clear()
	a.cooldowns.fill(0.0)
	a.global_position = Vector3(0, 0.05, 8)
	var there := scene.begins_with("person")
	_stand = Vector3(0, 5.0 if scene.ends_with("high") else 0.05, 8.0 - (3.5 if scene.ends_with("close") else Dist))
	v.global_position = _stand if there else Vector3(-25, 0.05, 25)
	wall.position = Vector3(0, 10, 8 - (24.0 if there else Dist) - 0.5) if scene in ["wall", "person, wall behind"] else Vector3(0, -80, 0)
	if scene.ends_with("head"):
		return v.head_point()
	return v.center() + Vector3(0.12, 0.3, 0) if there else Vector3(0.6, 1.9, 8 - Dist)


## Turns until the middle of the picture is on it.
func _look_at(goal: Vector3) -> void:
	for i in 6:
		var to := goal - view.cam.global_position
		a.pad.intent.yaw = atan2(-to.x, -to.z)
		a.pad.intent.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		a.pad.intent.assist = 2.0 # A mouse.
		await ticks(1)
		await get_tree().process_frame


func _try(id: String, slot: int, scene: String) -> void:
	while not a.alive() or not v.alive(): # Drove off the edge a moment ago.
		await ticks(1)
	a.stop_cast()
	a._dash_left = 0.0 # He may still be driving.
	for s: Shot in arena.shots.values():
		s.queue_free()
	arena.shots.clear()
	for t: Thing in arena.things.values():
		t.call_off()
	var goal := _place(scene)
	await ticks(12)
	await _look_at(goal)
	var seen := {}
	var ends := []
	arena.cast_move.rpc(0, slot, 0, a.global_position, a.intent.yaw, a.intent.pitch, 1 if scene != "wall" else -1, randi() % 99999)
	var c := a.cast
	if c == null:
		return
	var move: String = c.move.name
	var last: Variant = null
	var tips := []
	var hurt := false
	for i in 240:
		await ticks(1)
		if Game.args.has("out") and i % 3 == 0 and i < 90:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%d_%s_%02d.jpg" % [Game.args.out, id, slot, scene.replace(", ", "_").replace(" ", "_"), i])
		if v.alive():
			hurt = hurt or v.health < 99.9 or v.state != Fighter.S.FREE
			v.health = 100.0
			v.safe = 0.0
			v.velocity = Vector3.ZERO
			if scene != "wall":
				v.global_position = _stand
		a.pad.intent.assist = 2.0
		if slot != 2: # Where he aimed from.
			a.global_position = Vector3(0, a.global_position.y, 8)
		for k: String in arena.shots:
			var s: Shot = arena.shots[k]
			if s.owner_f != a or s.stuck:
				continue
			var had: Dictionary = seen.get_or_add(k, {"at": s.global_position, "v": s.velocity, "s": s, "o": s.o, "off": INF, "line": arena.sight(a), "goal": goal})
			if had.off < INF:
				continue
			var ahead: Vector3 = had.line[1]
			var left := (goal - s.global_position).dot(ahead)
			had.at = s.global_position
			had.v = s.velocity
			had.left = left
			var step := s.velocity.dot(ahead) / 60.0
			if left <= step + 0.001 and step > 0.0 or left <= 1.3 and step > 0.0:
				_pass(had, goal)
		if is_instance_valid(c) and c.data.has("line_end") and c.data.line_end != last and not c.done:
			last = c.data.line_end
			if scene == "wall":
				var line := arena.sight(a)
				ends.append(((last - goal) as Vector3).slide(line[1]).length())
		var tip: Variant = _tip(c, goal, arena.sight(a)[1]) if is_instance_valid(c) and not c.done else null
		if tip != null and (scene != "person, close" or slot == 5): # So near, a cord is still on its way there, and a vine goes on along the floor behind them.
			var line := arena.sight(a)
			tips = [((tip - line[0]) as Vector3).dot(line[1]), ((tip - line[0]) as Vector3).slide(line[1]).length()] if tips.is_empty() or (tip - line[0]).dot(line[1]) >= tips[0] else tips
		if c.done and seen.values().all(func(h: Dictionary) -> bool: return h.off < INF or not is_instance_valid(h.s)) and i > 50 and (hurt or scene == "wall" or slot == 3):
			break
	for h: Dictionary in seen.values():
		if h.off == INF and h.get("left", 99.0) < 2.5:
			_pass(h, goal)
	if not tips.is_empty():
		var close: bool = tips[1] < NEAR_ENOUGH + 0.1
		good += int(close)
		bad += int(not close)
		print("%s %-15s %d %-26s %-20s tip %.1f m ahead, %.2f beside the reticle" % ["OK  " if close else "BAD ", id, slot, move, scene, tips[0], tips[1]])
	if scene != "wall" and slot != 3 and not hurt and (not seen.is_empty() or not tips.is_empty() or last != null):
		if not (scene.ends_with("high") and move in FLOOR) and not (id == "koishi" and scene != "person, close"): # Her first cord is too short for the others.
			print("BAD  %-15s %d %-26s %-20s MISSES" % [id, slot, move, scene])
			bad += 1
	elif scene != "wall" and slot != 3 and last != null:
		print("OK   %-15s %d %-26s %-20s hits" % [id, slot, move, scene])
		good += 1
	if seen.is_empty() and ends.is_empty():
		return
	var offs: Array = ends + seen.values().map(func(h: Dictionary) -> float: return h.off)
	var o: Dictionary = seen.values()[0].o if not seen.is_empty() else {}
	var loose: Array = ["by design"] if move in OTHERWISE or move == "Akimbo Scorpions" else []
	for w: String in ["homing", "spread", "on_tick", "hop"]:
		if o.has(w) and (not o[w] is float or o[w] > 0.0):
			loose.append(w)
	var reached := offs.filter(func(x: float) -> bool: return x < INF)
	var worst: float = (reached.min() if move in FANS else reached.max()) if not reached.is_empty() else INF
	var ok := worst < NEAR_ENOUGH
	if ok:
		good += 1
	elif loose.is_empty():
		bad += 1
	print("%s %-15s %d %-26s %-20s %s%s" % ["OK  " if ok else ("BAD " if loose.is_empty() else "look"), id, slot, move, scene, " ".join(offs.slice(0, 8).map(func(x: float) -> String: return "%.2f" % x if x < INF else "-")), "   (%s)" % ", ".join(loose) if loose else ""])


## The end of a beam, a cord or a vine.
static func _tip(c: Cast, goal: Vector3, ahead: Vector3) -> Variant:
	if c.data.get("path") is PackedVector3Array:
		var from: Vector3 = c.data.path[0]
		var way: Vector3 = c.data.path[1] - from
		return from + way * minf(1.0, (goal - from).dot(ahead) / maxf(way.dot(ahead), 0.1)) # A beam goes on behind them.
	for k: String in ["cords", "vine"]:
		var n: Variant = c.data.get(k)
		if is_instance_valid(n) and n is Node3D:
			return n.tip() if n.has_method("tip") else n.tip
	return null


## Where it crosses the depth of the point, going on as it went.
static func _pass(h: Dictionary, goal: Vector3) -> void:
	var ahead: Vector3 = h.line[1]
	var fast: float = (h.v as Vector3).dot(ahead)
	if fast < 1.0:
		return
	var t: float = (goal - h.at).dot(ahead) / fast
	h.off = ((h.at + h.v * t + Vector3.DOWN * 0.5 * float(h.o.get("gravity", 0.0)) * t * t - goal) as Vector3).slide(ahead).length()
