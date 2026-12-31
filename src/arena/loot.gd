class_name Loot
extends Node3D
## Chests and shops that turn up during a match, and the items in them. Everything is free, and everybody keeps what they pick up until they are
## knocked out. For any map that fills in ArenaMap.loot_spots. Always at Arena/Loot, so machines can call each other.
## The host decides where what appears, who takes it and what it does; everybody else is told and shows it.
## What only changes numbers is a buff called "loot" (see _wear). What happens on a hit or a knockout is sharpen(), landed() and killed().

signal got(who: Fighter, item: String)

enum Tier { COMMON, UNCOMMON, LEGENDARY }

const DIR := "res://assets/maps/titanic_plains/"
const COLORS: Array[Color] = [Color("eef2ff"), Color("73f266"), Color("ff5a48")]
const BLUE := Color("8cccff")
const FIRE := Color("ff8a2a")
## id (also its picture in items/): [name, what it does, tier]
const ITEMS := {
	"syringe": ["Soldier's Syringe", "Basic attacks 15% faster", Tier.COMMON],
	"hoof": ["Paul's Goat Hoof", "Run 14% faster", Tier.COMMON],
	"glasses": ["Lens-Maker's Glasses", "10% of hits do double damage", Tier.COMMON],
	"crowbar": ["Crowbar", "50% more damage to anybody above 90% health", Tier.COMMON],
	"gasoline": ["Gasoline", "Knockouts set everybody close by on fire", Tier.COMMON],
	"feather": ["Hopoo Feather", "One more jump in the air", Tier.UNCOMMON],
	"ukulele": ["Ukulele", "Hits can jump over to others as lightning", Tier.UNCOMMON],
	"missile_launcher": ["AtG Missile Mk. 1", "Hits can launch a homing missile", Tier.UNCOMMON],
	"bandolier": ["Bandolier", "Knockouts make all your moves ready again", Tier.UNCOMMON],
	"behemoth": ["Brilliant Behemoth", "Your hits explode", Tier.LEGENDARY],
	"dagger": ["Ceremonial Dagger", "Knockouts release three homing daggers", Tier.LEGENDARY],
	"tesla_coil": ["Unstable Tesla Coil", "Shocks whoever is near you, on and off", Tier.LEGENDARY],
	"meathook": ["Sentient Meat Hook", "Hits can drag others in", Tier.LEGENDARY],
}
## How likely each tier is.
const ODDS := {"chest": [0.68, 0.28, 0.04], "chest_large": [0.0, 0.78, 0.22], "shop": [0.65, 0.29, 0.06]}
const APART := 9.0 ## Metres between two of them.
const LASTS := 35.0 ## Seconds an item lies on the ground.
const POP := 0.75 ## Seconds after a chest is opened until its item comes out...
const FLIES := 0.6 ## ...and how long that then flies.
const BROWSE := 0.45 ## Seconds one has to stand at an item in a shop to take it, so nobody does in passing.

var arena: Arena
var bags: Array[Dictionary] = [] ## For each seat: item -> how many.
var boxes := {} ## Number -> LootBox. The three of a shop have numbers in a row.
var drops := {} ## Number -> {item, from, to, age, node}

var _dice := RandomNumberGenerator.new() ## Host.
var _next := 1
var _wait := 2.0
var _at := {} ## Host: seat -> [the shop's box they stand at, for how long]
var _spent := {} ## Host: "seat item" -> [second, how often in it], see _allow.
var _burning: Array[Dictionary] = [] ## Host: {v, by, left, wait}
var _flying: Array[Dictionary] = [] ## Missiles and daggers: {kind, by, on, dmg, v, age, node}
var _shock := {} ## Host: seat -> seconds until the coil's next one.


func setup(arena_: Arena) -> void:
	arena = arena_
	for f in arena.fighters:
		bags.append({})
	_dice.randomize()
	for id: String in ITEMS: # Not in the middle of a fight.
		picture(id)


static func picture(id: String) -> Texture2D:
	return Keep.file(DIR + "items/%s.png" % id)


func count(seat: int, id: String) -> int:
	return bags[seat].get(id, 0) if seat >= 0 and seat < bags.size() else 0


# --- What turns up ---------------------------------------------------------------------------------------------------

func _most() -> int:
	return clampi(3 + arena.fighters.size() / 2, 4, 7)


func _every() -> float:
	return clampf(13.0 - arena.fighters.size() * 0.75, 7.0, 12.0)


## Host, each tick of the fight.
func host_tick(dt: float) -> void:
	_wait -= dt
	if _wait <= 0.0:
		_wait = _every() if arena.clock > 6.0 else 1.0 # A few at once at the start.
		if _standing() < _most():
			_stock()
	_touch(dt)
	_burn(dt)
	_coils(dt)


## A shop counts as one.
func _standing() -> int:
	return boxes.values().filter(func(b: LootBox) -> bool: return not b.used and b.which == 0).size()


func _stock() -> void:
	var free: Array = range(arena.map.loot_spots.size()).filter(func(i: int) -> bool:
		var p := arena.map.loot_spots[i]
		return boxes.values().all(func(b: LootBox) -> bool: return b.global_position.distance_to(p) > APART) \
			and arena.fighters.all(func(f: Fighter) -> bool: return f.global_position.distance_to(p) > 4.0))
	if free.is_empty():
		return
	var spot: int = free[_dice.randi() % free.size()]
	var r := _dice.randf()
	var kind := "chest" if r < 0.6 else "chest_large" if r < 0.75 else "shop"
	var items: Array[String] = []
	if kind == "shop": # Three different ones, equally good.
		var pool := _of(_tier(kind))
		while items.size() < 3:
			items.append(pool.pop_at(_dice.randi() % pool.size()))
	put.rpc(_next, kind, spot, _dice.randf() * TAU, items)


func _tier(kind: String) -> Tier:
	var r := _dice.randf()
	for t: int in 3:
		r -= ODDS[kind][t]
		if r < 0.0:
			return t as Tier
	return Tier.COMMON


static func _of(tier: Tier) -> Array:
	return ITEMS.keys().filter(func(id: String) -> bool: return ITEMS[id][2] == tier)


@rpc("authority", "call_local", "reliable")
func put(n: int, kind: String, spot: int, yaw: float, items: Array) -> void:
	var at := arena.map.loot_spots[spot]
	var many := 3 if kind == "shop" else 1
	_next = n + many
	for i in many:
		var b := LootBox.new()
		b.kind = kind
		b.which = i
		b.item = items[i] if i < items.size() else ""
		b.shop = n
		boxes[n + i] = b
		add_child(b)
		var turn := yaw + TAU * i / 3.0
		var p := at + (Vector3(sin(turn), 0, cos(turn)) * 1.5 if many > 1 else Vector3.ZERO)
		b.global_position = _floor(p, at.y)
		b.rotation.y = turn
	var color := boxes[n].color() as Color
	arena.fx.beam(at, at + Vector3.UP * 26.0, color, 0.7, 0.9)
	arena.fx.ring(at + Vector3.UP * 0.1, 2.6, color)
	Sfx.at("sfx/titanic/item_spawn1", at, -4.0)


func _floor(p: Vector3, or_else: float) -> Vector3:
	var hit := arena.ray(p + Vector3.UP * 1.6, p + Vector3.DOWN * 2.5)
	return hit.position if not hit.is_empty() else Vector3(p.x, or_else, p.z)


# --- Taking it -------------------------------------------------------------------------------------------------------

## Host: who stands at what.
func _touch(dt: float) -> void:
	for f in arena.fighters:
		if not f.alive() or f.state in [Fighter.S.LAUNCHED, Fighter.S.HELD] or f.noclip:
			_at.erase(f.seat)
			continue
		for n: int in drops.keys():
			var d: Dictionary = drops[n]
			if d.age > POP + FLIES and _near(f, d.to, 1.3):
				take.rpc(f.seat, n)
		var best := -1
		var least := INF
		for n: int in boxes:
			var b: LootBox = boxes[n]
			var far := b.global_position.distance_to(f.global_position)
			if b.open_for_business() and far < least and _near(f, b.global_position, b.reach()):
				best = n
				least = far
		if best < 0:
			_at.erase(f.seat)
		elif boxes[best].kind != "shop":
			_open(best)
		else:
			var was: Array = _at.get(f.seat, [-1, 0.0])
			_at[f.seat] = [best, was[1] + dt if was[0] == best else 0.0]
			if _at[f.seat][1] >= BROWSE:
				_at.erase(f.seat)
				buy.rpc(f.seat, best)


static func _near(f: Fighter, p: Vector3, r: float) -> bool:
	var d := f.global_position - p
	return Vector2(d.x, d.z).length() < r + f.radius() and d.y > -2.0 and d.y < 2.2


func _open(n: int) -> void:
	var b: LootBox = boxes[n]
	var pool := _of(_tier(b.kind))
	var from := b.global_position
	var to := from + b.global_basis.z * 2.0
	for i in 12: # Somewhere it can be reached.
		var way := b.global_basis.z.rotated(Vector3.UP, i * TAU / 12.0 * (1 if i % 2 == 0 else -1)) * 2.2
		var hit := arena.ray(from + way + Vector3.UP * 1.5, from + way + Vector3.DOWN * 1.5)
		if not hit.is_empty() and hit.normal.y > 0.75 and not arena.wall_between(from + Vector3.UP * 1.9, from + way + Vector3.UP * 1.2):
			to = hit.position
			break
	open.rpc(n, pool[_dice.randi() % pool.size()], to)


@rpc("authority", "call_local", "reliable")
func open(n: int, item: String, to: Vector3) -> void:
	if not boxes.has(n):
		return
	var b: LootBox = boxes[n]
	b.close(true)
	Sfx.at("sfx/titanic/chest_open", b.global_position)
	drops[n] = {"item": item, "from": b.global_position + Vector3.UP * b.tall() * 0.7, "to": to, "age": 0.0, "node": null}


## Somebody took one of a shop's three; the other two are gone.
@rpc("authority", "call_local", "reliable")
func buy(seat: int, n: int) -> void:
	if not boxes.has(n):
		return
	var b: LootBox = boxes[n]
	for o: LootBox in boxes.values():
		if o.shop == b.shop:
			o.close(o == b)
	Sfx.at("sfx/titanic/shutter", b.global_position)
	_give(seat, b.item, b.global_position + Vector3.UP * b.tall())


@rpc("authority", "call_local", "reliable")
func take(seat: int, n: int) -> void:
	if drops.has(n):
		var d: Dictionary = drops[n]
		drops.erase(n)
		if is_instance_valid(d.node):
			d.node.queue_free()
		_give(seat, d.item, d.to + Vector3.UP * 0.9)


func _give(seat: int, item: String, from: Vector3) -> void:
	var f := arena.by_seat(seat)
	if f == null or not f.alive() or not ITEMS.has(item):
		return
	bags[seat][item] = count(seat, item) + 1
	_wear(f)
	var c := COLORS[ITEMS[item][2]]
	arena.fx.word(ITEMS[item][0].to_upper(), f.top() + Vector3.UP * 0.4, c, 0.9, 1.1)
	arena.fx.burst(from, {"count": 16, "speed": 5.0, "color": c, "size": 0.1, "life": 0.4, "gravity": 0.0})
	f.body.flash(c)
	Sfx.at("sfx/titanic/pickup", f.center())
	got.emit(f, item)


## What only changes numbers.
func _wear(f: Fighter) -> void:
	f.buff("loot", INF, {"quick": pow(1.15, count(f.seat, "syringe")), "speed": pow(1.14, count(f.seat, "hoof"))})


## Every machine: knocked out, and everything with it.
func lose(seat: int) -> void:
	bags[seat].clear()
	_shock.erase(seat)
	_burning = _burning.filter(func(b: Dictionary) -> bool: return b.v != seat)


## The stand of a shop somebody is closest to, if they are nearly at it.
func browsing(f: Fighter) -> LootBox:
	var best: LootBox = null
	var least := 2.6
	for b: LootBox in boxes.values():
		var far := b.global_position.distance_to(f.global_position)
		if b.kind == "shop" and b.open_for_business() and far < least:
			least = far
			best = b
	return best


## Where a computer player would go for something. INF: nowhere.
func lure(f: Fighter) -> Vector3:
	var best := Vector3.INF
	var least := 34.0
	for p: Vector3 in drops.values().map(func(d: Dictionary) -> Vector3: return d.to) \
			+ boxes.values().filter(func(b: LootBox) -> bool: return b.open_for_business()).map(func(b: LootBox) -> Vector3: return b.global_position):
		var far := p.distance_to(f.global_position) + absf(p.y - f.global_position.y) * 2.0
		if far < least and absf(p.y - f.global_position.y) < 5.0: # Not up on a ledge only a geyser reaches.
			least = far
			best = p
	return best


# --- What it does ----------------------------------------------------------------------------------------------------

## So much of the chance to set something off does a hit of this damage have: many small ones are not better than a big one.
static func _weight(d: float) -> float:
	return clampf(d / 9.0, 0.15, 1.6)


## So that nothing goes off more often than this in a second, whatever the attack.
func _allow(seat: int, id: String, often: int) -> bool:
	var key := "%d %s" % [seat, id]
	var now := int(arena.clock)
	var s: Array = _spent.get(key, [now, 0])
	if s[0] != now:
		s = [now, 0]
	s[1] += 1
	_spent[key] = s
	return s[1] <= often


## Only what a person did themselves sets anything off; what an item does never does.
static func _own(h: Dictionary) -> bool:
	return h.a >= 0 and h.a != h.v and h.get("how", "") != "map" and not h.get("t", "") in ["loot", "venged", "parried"]


## Host: before a hit counts.
func sharpen(h: Dictionary, v: Fighter) -> void:
	if not _own(h) or bags[h.a].is_empty():
		return
	var bars := count(h.a, "crowbar")
	if bars > 0 and v.health >= v.def.max_health() * 0.9:
		h.d *= 1.0 + 0.5 * bars
		if h.d > 4.0:
			show_at.rpc("crowbar", v.center())
	if _dice.randf() < 0.1 * count(h.a, "glasses"):
		h.d *= 2.0
		if h.d > 6.0 and not h.has("w"):
			h.w = "CRIT!"


## Host: after it did.
func landed(h: Dictionary, v: Fighter, d: float) -> void:
	if not _own(h) or d <= 0.0 or bags[h.a].is_empty():
		return
	var a := arena.by_seat(h.a)
	var at := v.center()
	var w := _weight(d)
	var n := count(h.a, "ukulele")
	if n > 0 and _dice.randf() < 0.3 * w and _allow(h.a, "ukulele", 3):
		var hit: Array[Fighter] = [v]
		var line := PackedVector3Array([at])
		for i in 1 + 2 * n:
			var x := _closest(a, line[-1], 11.0 + 2.0 * n, hit)
			if x == null:
				break
			hit.append(x)
			line.append(x.center())
		if line.size() > 1:
			zap.rpc(line)
			for x: Fighter in hit.slice(1):
				_hurt(h.a, x, maxf(d * 0.7, 2.0))
	n = count(h.a, "missile_launcher")
	if n > 0 and _dice.randf() < 0.14 * w and _allow(h.a, "missile_launcher", 2):
		launch.rpc("missile", h.a, v.seat, a.top(), Vector3.UP * 11.0, clampf(d * 1.5, 7.0, 16.0) * n)
	n = count(h.a, "meathook")
	if n > 0 and _dice.randf() < 0.22 * w and _allow(h.a, "meathook", 1):
		for x in arena.enemies(a):
			var gap := at - x.center()
			if x != v and gap.length() < 9.0 + 2.0 * n and gap.length() > 1.5 and not arena.wall_between(at, x.center()):
				zap.rpc(PackedVector3Array([at, x.center()]), Color("e0503c"))
				_hurt(h.a, x, 5.0 * n, gap.normalized() * 9.0 + Vector3.UP * 3.0)
	n = count(h.a, "behemoth")
	if n > 0 and d >= 2.0 and _allow(h.a, "behemoth", 4):
		var r := 1.8 + 1.4 * n
		show_at.rpc("behemoth", at, r)
		for x in arena.enemies(a):
			if x.center().distance_to(at) < r + x.radius():
				_hurt(h.a, x, minf(d * 0.35, 14.0))


## Host: somebody knocked somebody out.
func killed(by: int, v: Fighter) -> void:
	var a := arena.by_seat(by)
	if a == null or a == v or bags[by].is_empty():
		return
	var at := v.center()
	var n := count(by, "gasoline")
	if n > 0:
		var r := 5.0 + 2.0 * n
		show_at.rpc("gasoline", at, r)
		for x in arena.enemies(a):
			if x != v and x.center().distance_to(at) < r:
				_burning.append({"v": x.seat, "by": by, "left": 3 + 2 * n, "wait": 0.4})
				_hurt(by, x, 6.0)
	n = count(by, "dagger")
	if n > 0:
		for i in 3:
			var way := Vector3.UP.rotated(Vector3.RIGHT, 0.5).rotated(Vector3.UP, TAU * i / 3.0)
			launch.rpc("dagger", by, -1, at + Vector3.UP * 0.8, way * 9.0, 11.0 * n)
	if count(by, "bandolier") > 0 and a.alive():
		reload.rpc(by)


@rpc("authority", "call_local", "reliable")
func reload(seat: int) -> void:
	var f := arena.by_seat(seat)
	f.cooldowns.fill(0.0)
	arena.fx.word("RELOADED", f.top() + Vector3.UP * 0.4, COLORS[Tier.UNCOMMON], 0.9)
	Sfx.at("sfx/titanic/pickup", f.center(), 0.0, 1.3)


func _burn(dt: float) -> void:
	for b in _burning.duplicate():
		b.wait -= dt
		if b.wait > 0.0:
			continue
		b.wait = 0.5
		b.left -= 1
		var v := arena.by_seat(b.v)
		if b.left < 0 or not v.alive():
			_burning.erase(b)
			continue
		show_at.rpc("fire", v.center())
		_hurt(b.by, v, 2.0, Vector3.ZERO, true)


## Six seconds on, six off.
func _coils(dt: float) -> void:
	if fmod(arena.clock, 12.0) > 6.0:
		return
	for f in arena.fighters:
		var n := count(f.seat, "tesla_coil")
		if n == 0 or not f.alive():
			continue
		_shock[f.seat] = float(_shock.get(f.seat, 0.0)) - dt
		if _shock[f.seat] > 0.0:
			continue
		_shock[f.seat] = 0.75
		var hit: Array[Fighter] = []
		for i in 1 + n:
			var x := _closest(f, f.center(), 8.0, hit)
			if x == null:
				break
			hit.append(x)
			zap.rpc(PackedVector3Array([f.top(), x.center()]))
			_hurt(f.seat, x, 4.0)


## The nearest enemy of somebody around a place, with nothing in between.
func _closest(a: Fighter, at: Vector3, reach: float, but: Array[Fighter] = []) -> Fighter:
	var best: Fighter = null
	for v in arena.enemies(a):
		var far := v.center().distance_to(at)
		if far < reach and v not in but and not v.flag("unseen") and not v.untouchable() and not arena.wall_between(at, v.center()):
			reach = far
			best = v
	return best


## Only takes health, unless it pulls at them: nobody flinches from an item.
func _hurt(by: int, v: Fighter, d: float, pull := Vector3.ZERO, fire := false) -> void:
	if arena.phase != Arena.Phase.FIGHT or not v.alive():
		return
	var h := {"a": by, "v": v.seat, "d": d, "k": pull if pull != Vector3.ZERO else Vector3.UP, "st": 0.36, "melee": false, "n": -1, "r": pull == Vector3.ZERO, "t": "loot", "c": 0, "m": 0, "f": fire}
	if pull == Vector3.ZERO:
		h.q = true
	arena._judge(h)


# --- What it looks like ----------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "unreliable")
func zap(line: PackedVector3Array, color := BLUE) -> void:
	for i in range(1, line.size()):
		var from := line[i - 1]
		var steps := clampi(int(from.distance_to(line[i]) / 1.5), 2, 7)
		var last := from
		for k in range(1, steps + 1):
			var p := from.lerp(line[i], float(k) / steps)
			if k < steps:
				p += Vector3(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4), randf_range(-0.4, 0.4))
			arena.fx.beam(last, p, color, 0.09, 0.16)
			last = p
		arena.fx.sparks(line[i], Vector3.UP, color, 6)
	Sfx.at("sfx/titanic/ukulele", line[0], -7.0)


@rpc("authority", "call_local", "unreliable")
func show_at(what: String, at: Vector3, r := 1.0) -> void:
	match what:
		"crowbar":
			arena.fx.sparks(at, Vector3.UP, Color("ffd9a0"), 10)
			Sfx.at("sfx/titanic/crowbar", at, -7.0)
		"behemoth":
			arena.fx.explosion(at, r * 0.6, Color("ffa640"))
			Sfx.at("sfx/titanic/behemoth", at, -8.0)
		"gasoline":
			arena.fx.explosion(at, r * 0.45, FIRE)
			arena.fx.ring(at, r, FIRE, 0.45)
		"fire":
			arena.fx.burst(at, {"count": 10, "speed": 2.5, "color": FIRE, "size": 0.22, "life": 0.45, "gravity": -5.0, "box": 0.35})


## A missile, or a dagger that looks for somebody itself. Every machine flies its own; the host says when it hits.
@rpc("authority", "call_local", "reliable")
func launch(kind: String, by: int, on: int, at: Vector3, v: Vector3, dmg: float) -> void:
	var n := (Keep.file(DIR + ("missile" if kind == "missile" else "dagger_proc") + ".glb") as PackedScene).instantiate() as Node3D
	add_child(n)
	n.global_position = at
	n.scale = Vector3.ONE * (1.5 if kind == "missile" else 1.0)
	n.add_child(Fx.trail(FIRE if kind == "missile" else Color("bfffd8"), 0.12))
	n.reset_physics_interpolation()
	_flying.append({"kind": kind, "by": by, "on": on, "dmg": dmg, "v": v, "age": 0.0, "node": n})
	Sfx.at("sfx/titanic/" + kind, at, -5.0)


## They turn slowly and need a clear way: stepping aside late, or behind something, loses them.
func _fly(dt: float) -> void:
	for m in _flying.duplicate():
		m.age += dt
		var n: Node3D = m.node
		var from := n.global_position
		var a := arena.by_seat(m.by)
		var v := arena.by_seat(m.on)
		if v == null and m.kind == "dagger" and m.age > 0.35 and a:
			v = _closest(a, from, 24.0)
			m.on = v.seat if v else -1
		if v and v.alive() and m.age > 0.35:
			var want := (v.center() - from).normalized() * 17.0
			m.v = (m.v as Vector3).lerp(want, minf(dt * 5.0, 1.0))
		var to := from + (m.v as Vector3) * dt
		var wall := arena.ray(from, to)
		var over: bool = m.age > 4.5 or not wall.is_empty() or (v != null and not v.alive() and m.age > 0.35)
		var near: bool = v != null and v.alive() and v.off_line(from, to) < v.radius() + 0.35
		if near and arena.host():
			_hurt(m.by, v, m.dmg)
		if near or over:
			if m.kind == "missile":
				arena.fx.explosion(from, 1.3, FIRE)
				Sfx.at("explosion", from, -7.0)
			else:
				arena.fx.sparks(from, Vector3.UP, Color("bfffd8"), 10)
			n.queue_free()
			_flying.erase(m)
			continue
		n.global_position = to
		if (m.v as Vector3).length() > 0.5:
			n.look_at(to + m.v, Vector3.UP if absf((m.v as Vector3).normalized().y) < 0.98 else Vector3.RIGHT, true)


func _physics_process(dt: float) -> void:
	if arena == null or arena.phase != Arena.Phase.FIGHT:
		return
	_fly(dt)
	for n: int in drops.keys():
		var d: Dictionary = drops[n]
		d.age += dt
		if d.node == null and d.age >= POP:
			d.node = _show(d.item)
			d.node.global_position = d.from
			d.node.reset_physics_interpolation()
			Sfx.at("sfx/titanic/item_spawn%d" % (3 if ITEMS[d.item][2] == Tier.LEGENDARY else 1), d.from, -3.0)
		if d.node:
			var k := minf((d.age - POP) / FLIES, 1.0)
			d.node.global_position = (d.from as Vector3).lerp(d.to + Vector3.UP * 0.9, k) + Vector3.UP * (sin(k * PI) * 2.0 + (sin(d.age * 2.4) * 0.08 if k >= 1.0 else 0.0))
			if k >= 1.0 and d.age - dt < POP + FLIES:
				arena.fx.ring(d.to + Vector3.UP * 0.1, 1.6, COLORS[ITEMS[d.item][2]])
				Sfx.at("sfx/titanic/item_land%d" % (ITEMS[d.item][2] + 1), d.to, -4.0)
			if d.age > LASTS - 4.0:
				d.node.visible = fmod(d.age, 0.3) < 0.2
		if d.age > LASTS:
			d.node.queue_free()
			drops.erase(n)
	for n: int in boxes.keys():
		if boxes[n].gone:
			boxes[n].queue_free()
			boxes.erase(n)


## An item in the world: its picture, its name and a light in the colour of its tier.
func _show(id: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var c := COLORS[ITEMS[id][2]]
	n.add_child(sprite(id, 0.95))
	n.add_child(caption(ITEMS[id][0], c, 0.75))
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 2.0
	l.omni_range = 4.0
	n.add_child(l)
	return n


static func sprite(id: String, tall: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = picture(id)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.pixel_size = tall / s.texture.get_height()
	return s


static func caption(text: String, c: Color, up: float, px := 0.0045) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Type.semi()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 64
	l.outline_size = 18
	l.outline_modulate = Color(0.04, 0.02, 0.07, 0.85)
	l.pixel_size = px
	l.modulate = c
	l.position.y = up
	l.visibility_range_end = 20.0
	return l
