extends Node
## Chests, shops and items (src/arena/loot.gd) and Titanic Plains' geysers. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/loot.tscn -- --nosteam [--part=boxes|items|kills|geysers|spots|bots]   (the parts can run side by side)

var arena: Arena
var loot: Loot
var bad := 0


func say(what: String, good: bool, more: Variant = "") -> void:
	bad += int(not good)
	print("%s  %s  %s" % ["OK " if good else "BAD", what, more])


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	var part: String = Game.args.get("part", "")
	var bots := part == "bots"
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "titanic_plains", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats.assign(["jotaro", "miku", "dedede", "spy"].map(func(id: String) -> Dictionary: return Game.seat(Game.Kind.BOT, id, {"level": 4})))
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	loot = arena.loot
	for i in 30:
		await get_tree().physics_frame
	arena.begin()
	if not bots:
		loot._wait = INF
		for f in arena.fighters:
			f.bot = null
			f.intent.set_buttons(0)
			f.intent.move = Vector3.ZERO
	for p: String in ["spots", "boxes", "items", "kills", "geysers", "bots", "look"]:
		if part == p or (part == "" and p not in ["bots", "look"]):
			await call("_" + p)
	print("LOOT %s: %d wrong" % [part, bad])
	get_tree().quit(mini(bad, 1))


func stand(i: int, at: Vector3) -> Fighter:
	var f := arena.fighters[i]
	f.stop_cast()
	f.state = Fighter.S.FREE
	f.velocity = Vector3.ZERO
	f.global_position = at
	f.health = f.def.max_health()
	f.safe = 0.0
	return f


func bare() -> void:
	for f in arena.fighters:
		loot.bags[f.seat].clear()
		f.unbuff("loot")
	loot._spent.clear()


func give(i: int, id: String, n := 1) -> void:
	for k in n:
		loot._give(i, id, Vector3.ZERO)


## Everywhere something can turn up: floor, a way there.
func _spots() -> void:
	var nav := arena.get_world_3d().navigation_map
	for i in 200:
		if NavigationServer3D.map_get_iteration_id(nav) > 0:
			break
		await get_tree().physics_frame
	await ticks(10)
	for i in arena.map.loot_spots.size():
		var p := arena.map.loot_spots[i]
		var down := arena.ray(p + Vector3.UP * 3.0, p + Vector3.DOWN)
		var way := arena.path(arena.map.spawns[0], p)
		var why := "no floor" if down.is_empty() else "something on it, %.1f m" % (down.position.y - p.y) if absf(down.position.y - p.y) > 0.4 else "steep" if down.normal.y < 0.85 \
			else "under water" if p.y < -1.3 else "no way there, ends %.1f m off at %.1v" % [way[-1].distance_to(p), way[-1]] if way.is_empty() or way[-1].distance_to(p) > 2.5 else ""
		say("spot %d %.1v" % [i, p], why == "" or (i in [3, 4] and why.begins_with("no way")), why) # Those two are on ledges only geysers reach.
	for p: Vector3 in arena.map.king_spots + arena.map.drink_spots:
		var way := arena.path(arena.map.spawns[0], p)
		say("spotlight or drink %.1v" % p, not way.is_empty() and way[-1].distance_to(p) < 1.5, way[-1].distance_to(p))


func _boxes() -> void:
	var far := arena.map.spawns
	for i in 4:
		stand(i, far[i])
	var spot := 0
	loot.put(100, "chest", spot, 0.0, [])
	await ticks(60)
	say("a chest stands there and waits", loot.boxes.has(100) and not loot.boxes[100].used)
	var chest: LootBox = loot.boxes[100]
	var f := stand(0, chest.global_position + chest.global_basis.z * 1.1 + Vector3.UP * 0.2)
	await ticks(5)
	say("walking up opens it", chest.used and loot.drops.size() == 1)
	var d: Dictionary = loot.drops.values()[0]
	stand(0, far[0])
	await ticks(150)
	say("its item lies there", loot.drops.size() == 1 and d.node != null, d.item)
	stand(0, d.to + Vector3.UP * 0.2)
	await ticks(5)
	say("walking over it takes it", loot.drops.is_empty() and loot.count(0, d.item) == 1)
	await ticks(260)
	say("the chest is gone afterwards", not loot.boxes.has(100))
	loot.put(200, "shop", spot, 0.4, ["syringe", "hoof", "glasses"])
	await ticks(60)
	var mid: LootBox = loot.boxes[201]
	bare()
	var at := mid.global_position + mid.global_basis.z * 1.0 + Vector3.UP * 0.2
	stand(0, at)
	await ticks(12)
	stand(0, far[0])
	await ticks(10)
	say("running past a shop takes nothing", not mid.used)
	stand(0, at)
	await ticks(45)
	say("standing there takes that one", loot.bags[0] == {"hoof": 1}, loot.bags[0])
	say("and closes the other two", loot.boxes[200].used and loot.boxes[202].used)
	say("goat hoof: 14 % faster", is_equal_approx(f.stat("speed"), 1.14), f.stat("speed"))
	give(0, "feather", 2)
	say("two feathers: two more jumps", f.air_jumps() == f.def.air_jumps + 2)
	arena.punish(f)
	await ticks(3)
	say("knocked out: all gone", loot.bags[0].is_empty())
	await ticks(200)
	say("back again without anything", f.alive() and is_equal_approx(f.stat("speed"), 1.0) and f.air_jumps() == f.def.air_jumps)
	stand(0, far[0])
	loot._wait = 0.0
	var most := 0
	var kinds := {}
	for i in 60 * 60:
		await get_tree().physics_frame
		most = maxi(most, loot._standing())
		for b: LootBox in loot.boxes.values():
			kinds[b.kind] = true
	loot._wait = INF
	say("they turn up over time, up to the limit", most == loot._most(), "%d, kinds %s" % [most, kinds.keys()])
	for b: LootBox in loot.boxes.values():
		b.close(false)


## v's health after one hit of 20 by the first fighter.
func hit(v: Fighter, dmg := 20.0) -> float:
	var before := v.health
	arena.report_hit(arena.fighters[0], v, {"dmg": dmg, "knock": 2.0}, Vector3.RIGHT, 0, 7)
	return before - v.health


func _items() -> void:
	var c := arena.map.spawns[0] + Vector3.UP * 0.1
	var set_up := func() -> void:
		bare()
		stand(0, c)
		stand(1, c + Vector3(3, 0, 0))
		stand(2, c + Vector3(5, 0.2, 0))
		stand(3, arena.map.spawns[1])
	set_up.call()
	var v := arena.fighters[1]
	var w := arena.fighters[2]
	await ticks(2)
	var plain := hit(v)
	set_up.call()
	give(0, "crowbar")
	say("crowbar: half as much again on full health", is_equal_approx(hit(v), plain * 1.5), "%.1f, plain %.1f" % [plain * 1.5, plain])
	say("and as usual after that", is_equal_approx(hit(v), plain))
	set_up.call()
	give(0, "glasses", 10)
	say("ten glasses: always double", is_equal_approx(hit(v), plain * 2.0))
	set_up.call()
	give(0, "behemoth")
	var got := hit(v)
	say("behemoth: more on the one hit, and on whoever is beside them", got > plain * 1.2 and w.health < w.def.max_health(), "%.1f, beside %.1f" % [got, w.def.max_health() - w.health])
	for id: String in ["ukulele", "meathook", "missile_launcher"]:
		var went := 0
		var hurt := 0.0
		for i in 60:
			set_up.call()
			give(0, id)
			hit(v, 9.0)
			await ticks(70 if id == "missile_launcher" else 1)
			var lost := w.def.max_health() - w.health if id != "missile_launcher" else v.def.max_health() - v.health - plain * 0.45
			if lost > 0.5:
				went += 1
				hurt = lost
		say("%s goes off now and then" % id, went > 1 and went < 35, "%d of 60, %.1f damage" % [went, hurt])
	set_up.call()
	give(0, "tesla_coil")
	arena.clock = 24.0
	await ticks(60 * 6)
	var on := v.def.max_health() - v.health
	say("tesla coil shocks who is near", on > 8.0, "%.1f in 6 s" % on)
	var h := v.health
	await ticks(60 * 5)
	say("and then rests", is_equal_approx(v.health, h))
	bare()


func _kills() -> void:
	var c := arena.map.spawns[0] + Vector3.UP * 0.1
	stand(0, c)
	stand(1, c + Vector3(3, 0, 0))
	stand(2, c + Vector3(5, 0.2, 0))
	stand(3, c + Vector3(3, 0.2, 3))
	await ticks(2)
	for id: String in ["gasoline", "dagger", "bandolier"]:
		give(0, id)
	arena.fighters[0].cooldowns.fill(9.0)
	arena.fighters[1].health = 1.0
	hit(arena.fighters[1])
	say("bandolier: ready again", arena.fighters[0].cooldowns[1] < 0.1)
	say("gasoline burns those beside", loot._burning.size() == 2)
	say("three daggers", loot._flying.size() == 3)
	await ticks(200)
	var a := arena.fighters[2]
	var b := arena.fighters[3]
	say("fire and daggers hurt them", a.def.max_health() - a.health + b.def.max_health() - b.health > 40.0, "%.0f and %.0f" % [a.def.max_health() - a.health, b.def.max_health() - b.health])
	say("nothing left over", loot._flying.is_empty() and loot._burning.is_empty())
	bare()


func _geysers() -> void:
	for p in arena.map.get_children().filter(func(n: Node) -> bool: return n is JumpPad):
		var f := stand(0, p.global_position + Vector3.UP * 0.3)
		f.mem.erase("pad_t")
		var top := -99.0
		for i in 260:
			await get_tree().physics_frame
			top = maxf(top, f.global_position.y)
			if i > 40 and f.is_on_floor():
				break
		var off := f.global_position.distance_to(p.to)
		say("geyser at %.0v" % p.global_position, off < 3.0, "lands %.1f m off its goal, %.1f m higher than the vent" % [off, f.global_position.y - p.global_position.y])
		await ticks(50)


## Pictures, in a window: --windowed --shy --part=look --out=folder
func _look() -> void:
	var v := View.new()
	var grid := GridContainer.new()
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(grid)
	grid.add_child(v)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.setup(arena, arena.fighters[0])
	var at := arena.map.loot_spots[15]
	for i in 3:
		stand(i + 1, arena.map.spawns[i + 3])
	loot.put(300, "shop", 15, 0.0, ["ukulele", "missile_launcher", "bandolier"])
	loot.put(400, "chest", 11, 0.0, [])
	loot.put(500, "chest_large", 17, 0.0, [])
	for shot: Array in [["shop", at + Vector3(0.3, 0.3, 3.35)], ["chest", arena.map.loot_spots[11] + Vector3(0.8, 0.3, 4.2)], ["ledge", arena.map.loot_spots[18] + Vector3(0.8, 0.3, 4.6)], ["large", arena.map.loot_spots[17] + Vector3(-2.0, 0.3, 4.0)], ["opened", Vector3.ZERO], ["found", Vector3.ZERO], ["fight", Vector3.ZERO]]:
		if shot[1] != Vector3.ZERO:
			var f := stand(0, shot[1])
			f.intent.yaw = 0.0
			f.intent.pitch = -0.2
			f.facing = 0.0
		match shot[0]:
			"opened": loot.open(500, "tesla_coil", arena.map.loot_spots[17] + Vector3(-1.0, 0.1, 1.6))
			"found":
				for id: String in ["hoof", "hoof", "crowbar", "gasoline", "feather", "ukulele", "missile_launcher", "behemoth", "meathook", "tesla_coil"]:
					give(0, id)
			"fight":
				var p := arena.fighters[0].global_position
				stand(1, p + Vector3(0.6, 0.4, -4.0))
				stand(2, p + Vector3(-3.0, 0.4, -6.0))
				for id: String in ["ukulele", "dagger", "hoof"]:
					give(1, id)
				await ticks(50)
				loot.launch("missile", 0, 2, arena.fighters[0].top(), Vector3.UP * 11.0, 10.0)
				await ticks(28)
				loot.zap(PackedVector3Array([arena.fighters[1].center(), arena.fighters[2].center()]))
		await ticks(4 if shot[0] == "fight" else 110)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [Game.args.out, shot[0]], 0.9)


## Computer players for a minute and a half.
func _bots() -> void:
	var found := [0, 0, 0, 0]
	var kinds := {}
	loot.got.connect(func(f: Fighter, id: String) -> void:
		found[f.seat] += 1
		kinds[id] = kinds.get(id, 0) + 1)
	await ticks(60 * 90)
	print("found ", found, "  ", kinds)
	print("knockouts ", arena.scores, "  damage ", arena.dealt.map(func(d: float) -> int: return int(d)))
	say("every bot finds something", found.min() > 0)
