extends Node
## Chests, shops and items (src/arena/loot.gd) and Titanic Plains' geysers. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/loot.tscn -- --nosteam [--part=boxes|items|hits|guard|health|kills|dio|geysers|spots|bots]   (the parts can run side by side)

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
	for p: String in ["spots", "boxes", "items", "hits", "guard", "health", "kills", "dio", "geysers", "bots", "look"]:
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
		loot.lose(f.seat)
		for b: String in ["loot", "loot_slow60", "loot_slow80", "stealthkit"]:
			f.unbuff(b)
		f.last_hit_time = arena.clock
	loot._dots.clear()
	loot._bombs.clear()
	loot._storms.clear()
	loot._rockets.clear()
	for m in loot._flying:
		m.node.queue_free()
	loot._flying.clear()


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
	await ticks(2)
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


## Everybody in place, nobody with anything. The third stands two metres behind the second, the fourth far away.
func fresh() -> void:
	bare()
	var c := arena.map.spawns[0] + Vector3.UP * 0.1
	stand(0, c)
	stand(1, c + Vector3(3, 0, 0))
	stand(2, c + Vector3(5, 0.2, 0))
	stand(3, arena.map.spawns[1])
	await ticks(2)


func near(x: float, y: float, by := 0.06) -> bool:
	return absf(x - y) <= by


func lost(f: Fighter) -> float:
	return f.whole() - f.health


## With this many second tries every chance comes off.
func sure() -> void:
	give(0, "clover", 300)


func _items() -> void:
	say("51 items, each with a picture", Loot.ITEMS.size() == 51 and Loot.ITEMS.keys().all(func(id: String) -> bool: return Loot.picture(id) != null))
	var v := arena.fighters[1]
	var w := arena.fighters[2]
	await fresh()
	var plain := hit(v)
	await fresh()
	give(0, "crowbar")
	say("crowbar: 75% more on full health", near(hit(v), plain * 1.75))
	say("and as usual after that", near(hit(v), plain))
	await fresh()
	give(0, "glasses", 10)
	say("ten glasses: always double", near(hit(v), plain * 2.0))
	give(0, "laser_scope")
	v.health = 100.0
	say("laser scope: three times", near(hit(v), plain * 3.0))
	await fresh()
	give(0, "focus_crystal")
	give(0, "watch")
	say("focus crystal and watch: a fifth more each", near(hit(v), plain * 1.44))
	arena.fighters[0].global_position += Vector3(-12, 0, 0)
	v.health = 100.0
	say("...the crystal not from far away", near(hit(v), plain * 1.2))
	await fresh()
	give(0, "behemoth")
	var got := hit(v)
	say("behemoth: 60% more, for whoever is beside them too", near(got, plain * 1.6) and near(lost(w), 12.0 * w.stat("taken") * plain / 20.0, 1.5), "%.1f, beside %.1f" % [got, lost(w)])
	await fresh()
	sure()
	give(0, "ukulele")
	say("ukulele: not more on the one hit", near(hit(v), plain))
	say("...80% on the other", near(lost(w), 16.0, 1.5), lost(w))
	await fresh()
	sure()
	give(0, "meathook")
	hit(v)
	say("meat hook: all of it on the other", near(lost(w), 20.0, 2.0), lost(w))
	await fresh()
	sure()
	give(0, "missile_launcher")
	hit(v, 9.0)
	await ticks(90)
	say("missile: three times the hit", near(lost(v), 36.0 * plain / 20.0, 1.0), lost(v))
	await fresh()
	give(0, "tesla_coil")
	await ticks(60 * 9)
	say("tesla coil: off for ten seconds", lost(v) == 0.0)
	await ticks(60 * 3)
	say("then 8 every half second", lost(v) >= 16.0, lost(v))
	await fresh()
	give(0, "syringe", 2)
	give(0, "mocha")
	give(0, "hoof")
	give(0, "alien_head")
	await ticks(2)
	var f := arena.fighters[0]
	say("numbers add up: 37.5% quicker, 21% faster, 25% less waiting", near(f.stat("quick"), 1.375, 0.001) and near(f.stat("speed"), 1.21, 0.001) and near(f.stat("haste"), 4.0 / 3.0, 0.001))
	give(0, "whip")
	await ticks(2)
	say("red whip: not in a fight", near(f.stat("speed"), 1.21, 0.001))
	f.last_hit_time = -99.0
	loot._fought.clear()
	await ticks(2)
	say("...only out of it", near(f.stat("speed"), 1.51, 0.001), f.stat("speed"))
	await fresh()


func _hits() -> void:
	var f := arena.fighters[0]
	var v := arena.fighters[1]
	var w := arena.fighters[2]
	await fresh()
	var plain := hit(v)
	await fresh()
	sure()
	give(0, "tritip")
	hit(v, 9.0)
	await ticks(60 * 4)
	say("tri-tip: bleeds for 9.6", near(lost(v), 9.0 * plain / 20.0 + 9.6 * v.stat("taken"), 0.5), lost(v))
	await fresh()
	sure()
	give(0, "sticky_bomb")
	hit(v, 9.0)
	await ticks(60)
	say("sticky bomb: waits", near(lost(v), 9.0 * plain / 20.0, 0.1))
	await ticks(45)
	say("...then 180%", near(lost(v), 9.0 * 2.8 * plain / 20.0, 0.5), lost(v))
	await fresh()
	sure()
	give(0, "stun_grenade")
	hit(v, 9.0)
	await ticks(90)
	say("stun grenade: still stunned after a second and a half", v.state == Fighter.S.HURT)
	await ticks(50)
	say("...not after two", v.state == Fighter.S.FREE)
	await fresh()
	give(0, "chronobauble")
	hit(v, 9.0)
	await ticks(60)
	say("chronobauble slows", near(v.stat("speed"), 1.0 / 1.6, 0.01))
	await ticks(75)
	say("...for two seconds", near(v.stat("speed"), 1.0, 0.01))
	await fresh()
	give(0, "seed", 2)
	f.health = 50.0
	hit(v)
	say("two seeds: 2 back", near(f.health, 52.0))
	await fresh()
	give(0, "scythe")
	give(0, "predatory")
	sure()
	f.health = 50.0
	for i in 5:
		v.health = 100.0
		hit(v, 9.0)
		await ticks(2)
	say("five crits: 8 back each, 36% quicker at most", near(f.health, 90.0) and near(f.stat("quick"), 1.36, 0.001), [f.health, f.stat("quick")])
	await fresh()
	give(0, "justice")
	for i in 5:
		v.health = 100.0
		hit(v, 9.0)
	v.health = 100.0
	say("justice: 37.5% more after five hits", near(hit(v), plain * 1.375, 0.1))
	await fresh()
	give(0, "scorpion")
	for i in 10:
		v.health = 100.0
		hit(v, 9.0)
	v.health = 100.0
	say("scorpion: ten stings are 20 armor", near(hit(v), plain * (2.0 - 100.0 / 120.0), 0.1))
	await fresh()
	give(0, "runald")
	hit(v, 10.0)
	say("runald: not on a light hit", near(lost(v), 10.0 * plain / 20.0, 0.1))
	v.health = 100.0
	say("...on a heavy one: 250% more and slow", near(hit(v), plain * 3.5, 0.1) and v.has_buff("loot_slow80"))
	v.health = 100.0
	say("...then not for ten seconds", near(hit(v), plain, 0.1))
	await fresh()
	give(0, "kjaro")
	v.health = 100.0
	hit(v)
	for i in 230:
		v.global_position = arena.map.spawns[0] + Vector3(3, 0.1, 0)
		await get_tree().physics_frame
	say("kjaro: 300% over three seconds", near(100.0 - v.health, plain * 4.0, 1.0), 100.0 - v.health)
	await fresh()
	sure()
	for id: String in Loot.ITEMS:
		give(0, id)
	hit(v, 9.0)
	await ticks(200)
	say("everything at once comes to an end", loot._flying.size() < 30 and loot._bombs.size() < 30, [loot._flying.size(), loot._bombs.size()])
	await fresh()
	give(1, "razorwire")
	give(0, "razorwire")
	hit(v, 9.0)
	say("razorwire: 6.4 back, and that sets off nothing", near(lost(f), 6.4, 0.1) and near(lost(v), 9.0 * plain / 20.0, 0.1), [lost(f), lost(v)])
	await fresh()


func _guard() -> void:
	var v := arena.fighters[1]
	await fresh()
	var plain := hit(v)
	await fresh()
	give(1, "bear", 3)
	var blocked := 0
	for i in 600:
		v.health = 100.0
		blocked += int(hit(v, 5.0) == 0.0)
	say("three bears: 31% blocked", blocked > 140 and blocked < 235, "%.0f%%" % (blocked / 6.0))
	await fresh()
	give(1, "opal")
	v.last_hit_time = -99.0
	say("opal: half of the first hit", near(hit(v), plain * 0.5))
	say("...and all of the next", near(hit(v), plain))
	await fresh()
	give(1, "shield_generator", 2)
	say("a shield starts empty", v.cover() == 0.0)
	v.last_hit_time = -99.0
	await ticks(150)
	say("...fills up to 16%", near(v.cover(), v.whole() * 0.16, 0.1), v.cover())
	say("...and goes first", hit(v, 10.0) == 0.0 and near(v.cover(), v.whole() * 0.16 - plain * 0.5, 0.1), v.cover())
	await fresh()
	give(1, "steak", 2)
	say("two steaks: 50 more", v.whole() == v.def.max_health() + 50.0 and v.health == v.whole(), [v.whole(), v.health])
	await fresh()


func _health() -> void:
	var f := arena.fighters[0]
	var v := arena.fighters[1]
	await fresh()
	give(1, "medkit")
	hit(v, 40.0)
	var h := v.health
	await ticks(110)
	say("medkit: waits two seconds", near(v.health, h))
	await ticks(20)
	say("...then 20 and 5%", near(v.health, h + 20.0 + v.whole() * 0.05, 0.1), v.health - h)
	await fresh()
	give(0, "slug")
	give(0, "rack")
	f.health = 50.0
	await ticks(60)
	say("slug: nothing in danger", f.health == 50.0)
	f.last_hit_time = -99.0
	await ticks(120)
	say("...3 a second out of it, twice that with a rack", near(f.health, 62.0, 1.6), f.health)
	await fresh()
	give(0, "fungus")
	f.health = 50.0
	await ticks(60 * 3)
	say("fungus: standing still heals 4.5 a second", near(f.health, 59.0, 2.0), f.health)
	await fresh()
	give(1, "elixir")
	v.health = 30.0
	hit(v)
	say("elixir: drunk below a quarter, 75 back", loot.count(1, "elixir") == 0 and v.health > 80.0, v.health)
	await fresh()
	give(1, "watch", 2)
	give(1, "stealthkit")
	v.health = 30.0
	hit(v)
	say("watches break, the stealth kit hides", loot.count(1, "watch") == 0 and v.flag("unseen"))
	await fresh()
	give(0, "aegis")
	give(0, "seed", 40)
	hit(v)
	say("aegis: half of what is too much", near(loot.guards[0].y, 20.0, 0.5), loot.guards[0])
	await ticks(60)
	say("...and it wears off", near(loot.guards[0].y, 16.7, 0.6), loot.guards[0])
	await fresh()
	give(0, "nkuhana")
	give(0, "seed", 10)
	f.health = 50.0
	hit(v, 9.0)
	h = v.health
	await ticks(20)
	say("n'kuhana: a skull of 18 for 10 healed", near(h - v.health, 18.3 * v.stat("taken"), 0.3), h - v.health)
	await fresh()


func _kills() -> void:
	var c := arena.map.spawns[0] + Vector3.UP * 0.1
	var f := arena.fighters[0]
	var set_up := func(id: String, n := 1) -> void:
		for i in 200:
			if arena.fighters.all(func(x: Fighter) -> bool: return x.alive()):
				break
			await ticks(1)
		await fresh()
		stand(3, c + Vector3(3, 0.2, 3))
		give(0, id, n)
		arena.fighters[1].health = 1.0
	var a := arena.fighters[2]
	var b := arena.fighters[3]
	await set_up.call("bandolier")
	sure()
	f.cooldowns.fill(9.0)
	hit(arena.fighters[1])
	await ticks(3)
	say("bandolier: leaves a pack", loot.orbs.size() == 1 and f.cooldowns[1] > 1.0)
	f.global_position = loot.orbs.values()[0].node.global_position
	await ticks(3)
	say("...that makes everything ready", f.cooldowns[1] < 0.1 and loot.orbs.is_empty())
	await set_up.call("tooth")
	f.health = 50.0
	hit(arena.fighters[1])
	await ticks(3)
	f.global_position = loot.orbs.values()[0].node.global_position
	await ticks(3)
	say("tooth: an orb of 10", near(f.health, 60.0), f.health)
	await set_up.call("gasoline")
	hit(arena.fighters[1])
	await ticks(60 * 4)
	say("gasoline: 6 and 6 more from burning", near(lost(a), 12.0, 1.5) and near(lost(b), 12.0, 3.0), [lost(a), lost(b)])
	await set_up.call("gasoline")
	give(0, "ignition_tank")
	hit(arena.fighters[1])
	await ticks(60 * 4)
	say("ignition tank: burns for 24", near(lost(a), 30.0, 3.5), lost(a))
	await set_up.call("wisp")
	hit(arena.fighters[1])
	await ticks(10)
	say("wisp: a moment later...", lost(a) == 0.0)
	await ticks(30)
	say("...14 close by", near(lost(a), 14.0, 1.5), lost(a))
	await set_up.call("dagger")
	hit(arena.fighters[1])
	say("three daggers", loot._flying.size() == 3)
	await ticks(200)
	say("...of 6 each", near(lost(a) + lost(b), 18.0, 4.0) and loot._flying.is_empty(), [lost(a), lost(b)])
	await set_up.call("brooch", 2)
	give(0, "harpoon")
	hit(arena.fighters[1])
	say("two brooches: a barrier of 30", near(loot.guards[0].y, 30.0, 1.5), loot.guards[0])
	await ticks(2)
	say("harpoon: 125% faster", near(f.stat("speed"), 2.25, 0.01), f.stat("speed"))
	await ticks(30)
	say("...fading", f.stat("speed") < 1.8 and f.stat("speed") > 1.3, f.stat("speed"))
	await ticks(35)
	say("...gone after a second", near(f.stat("speed"), 1.0, 0.01))
	await set_up.call("fireworks")
	arena.fighters[1].health = 100.0
	loot._celebrate(0, c)
	var most := 0
	for i in 240:
		await get_tree().physics_frame
		most = maxi(most, loot._flying.size())
	say("eight fireworks go up and find somebody", most >= 6 and loot._rockets.is_empty() and lost(a) + lost(b) + lost(arena.fighters[1]) >= 24.0, [most, lost(a), lost(b), lost(arena.fighters[1])])
	bare()


func _dio() -> void:
	var f := arena.fighters[0]
	var v := arena.fighters[1]
	await fresh()
	give(1, "dio", 2)
	give(1, "hoof")
	v.health = 5.0
	var score: int = arena.scores[0]
	hit(v)
	await ticks(3)
	say("dio: up again with everything, the friend is gone", v.alive() and v.health == v.whole() and v.safe > 2.5 and loot.bags[1] == {"dio": 1, "hoof": 1} and arena.scores[0] == score, [v.health, v.safe, loot.bags[1]])
	say("nothing hurts them at first", hit(v) == 0.0)
	v.safe = 0.0
	v.global_position = Vector3(0, arena.map.kill_y - 5.0, 0)
	await ticks(10)
	say("fallen off: back on the map", v.alive() and v.global_position.y > arena.map.kill_y + 3.0 and loot.count(1, "dio") == 0, v.global_position)
	v.safe = 0.0
	v.health = 5.0
	hit(v)
	await ticks(3)
	say("without one: out", not v.alive() and loot.bags[1].is_empty())
	say("and whoever did it is fine", f.alive())
	await ticks(200)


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
	loot.put(300, "shop", 15, 0.0, ["razorwire", "stealthkit", "kjaro"])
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
				for id: String in ["hoof", "hoof", "bear", "steak", "steak", "shield_generator", "sticky_bomb", "fireworks", "kjaro", "runald", "elixir", "watch", "dio", "clover", "scorpion"]:
					give(0, id)
			"fight":
				var p := arena.fighters[0].global_position
				stand(1, p + Vector3(0.6, 0.4, -4.0))
				stand(2, p + Vector3(-3.0, 0.4, -6.0))
				for id: String in ["ukulele", "dio", "nkuhana", "predatory", "wisp"]:
					give(1, id)
				loot.guard_is(0, Vector2(8, 15))
				loot.show_at("tornado", p + Vector3(3.5, 0, -7.0))
				loot.stick(1)
				loot._celebrate(0, p + Vector3(-4, 0, -8))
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
