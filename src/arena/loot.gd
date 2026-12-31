class_name Loot
extends Node3D
## Chests and shops that turn up during a match, and the items in them. Everything is free, and everybody keeps what they pick up until they are
## knocked out. For any map that fills in ArenaMap.loot_spots. Always at Arena/Loot, so machines can call each other.
## The host decides where what appears, who takes it and what it does; everybody else is told and shows it.
## What only changes numbers is a buff called "loot" (see _wear). What happens on a hit or a knockout is sharpen(), soak(), landed() and killed(),
## what goes on by itself _later().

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
	"glasses": ["Lens-Maker's Glasses", "10% chance to crit for double damage", Tier.COMMON],
	"crowbar": ["Crowbar", "75% more damage to anybody above 90% health", Tier.COMMON],
	"gasoline": ["Gasoline", "Knockouts set everybody close by on fire", Tier.COMMON],
	"bear": ["Tougher Times", "15% chance to block a hit", Tier.COMMON],
	"medkit": ["Medkit", "Two seconds after getting hurt, heals 20 and 5% of your health", Tier.COMMON],
	"steak": ["Bison Steak", "25 more health", Tier.COMMON],
	"slug": ["Cautious Slug", "Heals 3 a second while nobody hurts you", Tier.COMMON],
	"fungus": ["Bustling Fungus", "Stand still for a second: heals 4.5% of your health a second", Tier.COMMON],
	"shield_generator": ["Personal Shield Generator", "A shield of 8% of your health. Fills up again while nobody hurts you", Tier.COMMON],
	"focus_crystal": ["Focus Crystal", "20% more damage to anybody close to you", Tier.COMMON],
	"tritip": ["Tri-Tip Dagger", "10% chance to make them bleed", Tier.COMMON],
	"tooth": ["Monster Tooth", "Knockouts leave a healing orb behind", Tier.COMMON],
	"sticky_bomb": ["Sticky Bomb", "5% chance to stick a bomb on them", Tier.COMMON],
	"stun_grenade": ["Stun Grenade", "5% chance to stun them for 2 seconds", Tier.COMMON],
	"mocha": ["Mocha", "Basic attacks 7.5% faster, and run 7% faster", Tier.COMMON],
	"fireworks": ["Bundle of Fireworks", "Opening a chest or taking from a shop launches 8 homing fireworks", Tier.COMMON],
	"brooch": ["Topaz Brooch", "Knockouts give a barrier of 15 that wears off", Tier.COMMON],
	"elixir": ["Power Elixir", "Below 25% health it is drunk up and heals 75%", Tier.COMMON],
	"watch": ["Delicate Watch", "20% more damage. Breaks below 25% health", Tier.COMMON],
	"opal": ["Oddly-shaped Opal", "The first hit after a quiet while does half the damage", Tier.COMMON],
	"feather": ["Hopoo Feather", "One more jump in the air", Tier.UNCOMMON],
	"ukulele": ["Ukulele", "25% chance for lightning that jumps to up to 3 others", Tier.UNCOMMON],
	"missile_launcher": ["AtG Missile Mk. 1", "10% chance for a homing missile of three times the damage", Tier.UNCOMMON],
	"bandolier": ["Bandolier", "Knockouts can drop a pack that makes all your moves ready again", Tier.UNCOMMON],
	"wisp": ["Will-o'-the-wisp", "Whoever you knock out blows up in a pillar of lava", Tier.UNCOMMON],
	"predatory": ["Predatory Instincts", "5% to crit. Crits make basic attacks 12% faster, up to 36%", Tier.UNCOMMON],
	"scythe": ["Harvester's Scythe", "5% to crit. Crits heal you for 8", Tier.UNCOMMON],
	"seed": ["Leeching Seed", "Your hits heal you for 1", Tier.UNCOMMON],
	"chronobauble": ["Chronobauble", "Your hits slow people down for 2 seconds", Tier.UNCOMMON],
	"razorwire": ["Razorwire", "Getting hurt cuts up to 5 people around you", Tier.UNCOMMON],
	"whip": ["Red Whip", "Run 30% faster while you are out of the fight", Tier.UNCOMMON],
	"stealthkit": ["Old War Stealthkit", "Below 25% health: invisible and 40% faster for 5 seconds", Tier.UNCOMMON],
	"harpoon": ["Hunter's Harpoon", "Knockouts make you 125% faster, fading within a second", Tier.UNCOMMON],
	"runald": ["Runald's Band", "A heavy hit also strikes with ice for 250% and slows them. Every 10 seconds", Tier.UNCOMMON],
	"kjaro": ["Kjaro's Band", "A heavy hit also sets off a fire tornado for 300%. Every 10 seconds", Tier.UNCOMMON],
	"ignition_tank": ["Ignition Tank", "What your items set on fire burns four times as hot", Tier.UNCOMMON],
	"behemoth": ["Brilliant Behemoth", "Your hits explode", Tier.LEGENDARY],
	"dagger": ["Ceremonial Dagger", "Knockouts release three homing daggers", Tier.LEGENDARY],
	"tesla_coil": ["Unstable Tesla Coil", "Shocks up to 3 people near you, ten seconds on, ten off", Tier.LEGENDARY],
	"meathook": ["Sentient Meat Hook", "Hits can hook up to 10 others and drag them in", Tier.LEGENDARY],
	"dio": ["Dio's Best Friend", "Once, you get up again instead of being knocked out", Tier.LEGENDARY],
	"clover": ["57 Leaf Clover", "All your items' chances get a second try", Tier.LEGENDARY],
	"alien_head": ["Alien Head", "25% less time until your moves are ready again", Tier.LEGENDARY],
	"justice": ["Shattering Justice", "5 hits in a row crack their armor: 37% more damage for 8 seconds", Tier.LEGENDARY],
	"laser_scope": ["Laser Scope", "Crits do three times the damage", Tier.LEGENDARY],
	"nkuhana": ["N'kuhana's Opinion", "Healing builds up a skull that flies at somebody", Tier.LEGENDARY],
	"aegis": ["Aegis", "Healing you don't need becomes a barrier, half of it", Tier.LEGENDARY],
	"rack": ["Rejuvenation Rack", "Your items heal twice as much", Tier.LEGENDARY],
	"scorpion": ["Symbiotic Scorpion", "Every hit makes them take 2% more damage, until they are knocked out", Tier.LEGENDARY],
}
## What a "100% base damage" of the game is here. A Commando there has 12, and shoots at monsters with several times the health of anybody here.
const BASE := 4.0
const COMMANDO := 12.0
const METRE := 0.55 ## Titanic Plains is that much smaller here than there, and so is every reach.
const STEAK := 25.0
const DANGER := 7.0 ## Seconds without getting hurt until somebody is out of danger...
const QUIET := 5.0 ## ...and without a move until they are out of the fight.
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
var guards: Array[Vector2] = [] ## For each seat, on every machine: a personal shield (x) and a barrier (y).
var orbs := {} ## Number -> {kind, by, node, flat, share, left}

var _dots: Array[Dictionary] = [] ## Host: {v, by, left, dps, fire}
var _bombs: Array[Dictionary] = [] ## Host: {v, at, by, dmg, cr, left, r}
var _storms: Array[Dictionary] = [] ## Host: Kjaro's tornados: {at, by, dmg, cr, left, wait}
var _rockets: Array[Dictionary] = [] ## Host: fireworks still to go up: {by, at, left, wait, cr}
var _medkit := {} ## Host: seat -> seconds until it heals.
var _bands := {} ## Host: seat -> when they are ready again. So is _kit, for the stealth kit.
var _kit := {}
var _souls := {} ## Host: seat -> healing stored for N'kuhana.
var _still := {} ## Host: seat -> [where they stood a moment ago, for how long]
var _saved := {} ## Host: seat -> where Dio's friend lets them get up. INF: right there.
var _stung := {} ## Host: seat -> how often a scorpion has.
var _cracks := {} ## Host: seat -> when each of Justice's hits on them runs out...
var _cracked := {} ## ...and until when their armor is broken.
var _frenzy := {} ## Every machine: seat -> when each of a wolf's crits runs out.
var _dash := {} ## Every machine: seat -> [until when the harpoon makes them faster, how long in all]
var _fought := {} ## Every machine: seat -> when they last did something.
var _beat := 0.0
var _half := false
var _orb_next := 0
var _flying: Array[Dictionary] = [] ## Missiles, daggers and fireworks: {kind, by, on, dmg, v, age, node}, for the host more (see _hurt)
var _shock := {} ## Host: seat -> {age, wait, cr} of their coil.


func setup(arena_: Arena) -> void:
	arena = arena_
	for f in arena.fighters:
		bags.append({})
		guards.append(Vector2.ZERO)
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
	_later(dt)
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
			_celebrate(f.seat, boxes[best].global_position)
		else:
			var was: Array = _at.get(f.seat, [-1, 0.0])
			_at[f.seat] = [best, was[1] + dt if was[0] == best else 0.0]
			if _at[f.seat][1] >= BROWSE:
				_at.erase(f.seat)
				buy.rpc(f.seat, best)
				_celebrate(f.seat, boxes[best].global_position)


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
	if item == "steak":
		f.health = minf(f.health + STEAK, f.def.most(f))
	var c := COLORS[ITEMS[item][2]]
	arena.fx.word(ITEMS[item][0].to_upper(), f.top() + Vector3.UP * 0.4, c, 0.9, 1.1)
	arena.fx.burst(from, {"count": 16, "speed": 5.0, "color": c, "size": 0.1, "life": 0.4, "gravity": 0.0})
	f.body.flash(c)
	Sfx.at("sfx/titanic/pickup", f.center())
	got.emit(f, item)


## Health that somebody has on top of their own.
func bonus(seat: int) -> float:
	return STEAK * count(seat, "steak")


## Shield and barrier, for the bars.
func guard(seat: int) -> float:
	return guards[seat].x + guards[seat].y if seat >= 0 and seat < guards.size() else 0.0


## Every machine: knocked out, and everything with it.
func lose(seat: int) -> void:
	bags[seat].clear()
	guards[seat] = Vector2.ZERO
	for of: Dictionary in [_shock, _medkit, _bands, _kit, _souls, _still, _saved, _stung, _cracks, _cracked, _frenzy, _dash]:
		of.erase(seat)
	_dots = _dots.filter(func(x: Dictionary) -> bool: return x.v != seat)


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
# The rules and numbers are the game's own, read from its code (RoR2.dll: HealthComponent, GlobalEventManager, CharacterBody, the orbs) and
# the prefabs. "Total" damage is a share of the hit that set the item off, before crits and other extras; "base" damage is BASE.

## The proc coefficient of a hit. The game gives every attack one; here it follows from the damage: many small ones are not better than a
## big one. Items carry their own ("px").
static func _coef(h: Dictionary) -> float:
	return float(h.px) if h.has("px") else clampf(float(h.get("raw", h.d)) / 8.0, 0.1, 1.0)


## A chance, with another try for every clover.
func _roll(seat: int, chance: float) -> bool:
	for i in 1 + count(seat, "clover"):
		if _dice.randf() < chance:
			return true
	return false


## Many of these add up to less and less, and never to certainty.
static func _less(sum: float) -> float:
	return 1.0 - 1.0 / (1.0 + sum)


## Whose items a hit sets off: what a person did, and what their items did, but no item twice in one chain ("mask").
static func _own(h: Dictionary) -> bool:
	return h.a >= 0 and h.a != h.v and h.get("how", "") != "map" and not h.get("t", "") in ["venged", "parried"]


static func _in_mask(h: Dictionary, id: String) -> bool:
	return id in h.get("mask", [])


func _calm(f: Fighter) -> bool: # Out of danger.
	return arena.clock - f.last_hit_time > DANGER


## Host: before a hit counts. False: it doesn't.
func sharpen(h: Dictionary, v: Fighter) -> bool:
	h.raw = float(h.d)
	if h.d <= 0.0:
		return true
	var n := count(v.seat, "bear")
	if n > 0 and _dice.randf() < _less(0.15 * n): # The one chance no clover helps.
		show_at.rpc("bear", v.top())
		return false
	if _own(h) and not bags[h.a].is_empty() and not h.get("dot", false):
		_better(h, v)
	var armor := 100.0 * count(v.seat, "opal") if _calm(v) else 0.0
	armor -= 60.0 if _cracked.get(v.seat, -1.0) > arena.clock else 0.0
	armor -= 2.0 * _stung.get(v.seat, 0)
	h.d *= 100.0 / (100.0 + armor) if armor >= 0.0 else 2.0 - 100.0 / (100.0 - armor)
	return true


func _better(h: Dictionary, v: Fighter) -> void:
	if not h.has("cr"):
		h.cr = _crits(h.a)
	if h.cr:
		h.d *= 2.0 + count(h.a, "laser_scope")
		if h.d > 6.0 and not h.has("w"):
			h.w = "CRIT!"
	var n := count(h.a, "crowbar")
	if n > 0 and v.health + guards[v.seat].x >= (v.whole() + _shield_of(v)) * 0.9:
		h.d *= 1.0 + 0.75 * n
		if h.d > 4.0:
			show_at.rpc("crowbar", v.center())
	n = count(h.a, "focus_crystal")
	if n > 0 and v.center().distance_to(arena.by_seat(h.a).center()) <= 13.0 * METRE:
		h.d *= 1.0 + 0.2 * n
	h.d *= 1.0 + 0.2 * count(h.a, "watch")


func _crits(seat: int) -> bool:
	return _roll(seat, 0.1 * count(seat, "glasses") + (0.05 if count(seat, "predatory") > 0 else 0.0) + (0.05 if count(seat, "scythe") > 0 else 0.0))


## Host: what a barrier and a shield take of it. Gives back what is left for them.
func soak(v: Fighter, d: float) -> float:
	var g := guards[v.seat]
	if d <= 0.0 or g == Vector2.ZERO:
		return d
	var barrier := minf(g.y, d)
	var shield := minf(g.x, d - barrier)
	guard_is.rpc(v.seat, Vector2(g.x - shield, g.y - barrier))
	return d - barrier - shield


@rpc("authority", "call_local", "reliable")
func guard_is(seat: int, g: Vector2) -> void:
	guards[seat] = g


## Host: after it did.
func landed(h: Dictionary, v: Fighter, d: float) -> void:
	if d <= 0.0 or arena.phase != Arena.Phase.FIGHT:
		return
	if v.alive():
		_felt(h, v)
	if not _own(h) or bags[h.a].is_empty() or h.get("dot", false):
		return
	var c := _coef(h)
	if c <= 0.0:
		return
	var by: int = h.a
	var a := arena.by_seat(by)
	var at := v.center()
	var raw: float = h.raw
	var crit: bool = h.get("cr", false)
	var mask: Array = h.get("mask", [])
	if a.alive():
		if crit and count(by, "scythe") > 0:
			_heal(a, (4.0 + 4.0 * count(by, "scythe")) * c)
		if count(by, "seed") > 0:
			_heal(a, count(by, "seed") * c)
	if crit and count(by, "predatory") > 0:
		note.rpc(by, "frenzy", 3.0 * c)
	if v.alive():
		_mark(h, v, c)
	var n := count(by, "behemoth")
	if n > 0:
		var r := (1.5 + 2.5 * n) * c * METRE
		if d >= 2.0:
			show_at.rpc("behemoth", at, maxf(r, 0.8))
		for x in arena.enemies(a):
			if x.center().distance_to(at) < r + x.radius():
				_hurt(by, x, raw * 0.6, {"cr": crit, "mask": mask})
	n = count(by, "ukulele")
	if n > 0 and "ukulele" not in mask and _roll(by, 0.25 * c):
		var hit: Array[Fighter] = [v]
		var line := PackedVector3Array([at])
		for i in 1 + 2 * n:
			var x := _closest(a, line[-1], (20.0 + 2.0 * n) * METRE, hit)
			if x == null:
				break
			hit.append(x)
			line.append(x.center())
		if line.size() > 1:
			zap.rpc(line)
			for x: Fighter in hit.slice(1):
				_hurt(by, x, raw * 0.8, {"px": 0.2, "cr": crit, "mask": mask + ["ukulele"]})
	n = count(by, "missile_launcher")
	if n > 0 and "missile" not in mask and _roll(by, 0.1 * c):
		launch.rpc("missile", by, v.seat, a.top(), Vector3.UP * 11.0, raw * 3.0 * n)
		_flying[-1].more = {"px": 1.0, "cr": crit, "mask": mask + ["missile"]}
	n = count(by, "meathook")
	if n > 0 and "meathook" not in mask and _roll(by, _less(0.2 * n) * c):
		var hit: Array[Fighter] = [v]
		for i in 5 + 5 * n:
			var x := _closest(a, at, 30.0 * METRE, hit)
			if x == null:
				break
			hit.append(x)
			zap.rpc(PackedVector3Array([at, x.center()]), Color("e0503c"))
			_hurt(by, x, raw, {"px": 0.33, "cr": crit, "mask": mask + ["meathook"], "pull": (at - x.center()).normalized() * 9.0 + Vector3.UP * 3.0})
	n = count(by, "sticky_bomb")
	if n > 0 and v.alive() and _roll(by, 0.05 * n * c):
		stick.rpc(v.seat)
		_bombs.append({"v": v.seat, "at": at, "by": by, "dmg": raw * 1.8, "cr": crit, "left": 1.5})
	if raw >= 4.0 * BASE and "bands" not in mask and arena.clock >= _bands.get(by, 0.0) and (count(by, "runald") > 0 or count(by, "kjaro") > 0):
		_bands[by] = arena.clock + 10.0
		n = count(by, "kjaro")
		if n > 0:
			_storms.append({"at": v.global_position, "by": by, "dmg": raw * 3.0 * n / 11.0, "cr": crit, "left": 11, "wait": 0.3})
			show_at.rpc("tornado", v.global_position)
		n = count(by, "runald")
		if n > 0:
			show_at.rpc("ice", at)
			if v.alive():
				note.rpc(v.seat, "slow80", 3.0 * n)
				_hurt(by, v, raw * 2.5 * n, {"px": 1.0, "cr": crit, "mask": mask + ["bands"]})


## Host: what stays on somebody who was hit.
func _mark(h: Dictionary, v: Fighter, c: float) -> void:
	var by: int = h.a
	var n := count(by, "chronobauble")
	if n > 0:
		note.rpc(v.seat, "slow60", 2.0 * n)
	n = count(by, "tritip")
	if n > 0 and _roll(by, 0.1 * n * c):
		_dots.append({"v": v.seat, "by": by, "left": 3.0 * c, "dps": 0.8 * BASE, "fire": false})
	n = count(by, "stun_grenade")
	if n > 0 and not v.ulting() and not v.flag("anchored") and _roll(by, _less(0.05 * n) * c):
		note.rpc(v.seat, "stun", 2.0)
	for i in count(by, "scorpion"):
		if _roll(by, c):
			_stung[v.seat] = _stung.get(v.seat, 0) + 1
	n = count(by, "justice")
	if n > 0 and _cracked.get(v.seat, -1.0) <= arena.clock:
		var hits: Array = _cracks.get(v.seat, []).filter(func(t: float) -> bool: return t > arena.clock)
		hits.append(arena.clock + 2.0 * c)
		if hits.size() >= 5:
			hits.clear()
			_cracked[v.seat] = arena.clock + 8.0 * n
			show_at.rpc("justice", v.center())
		_cracks[v.seat] = hits


## Host: somebody lost health, and their own items answer.
func _felt(h: Dictionary, v: Fighter) -> void:
	var s := v.seat
	if bags[s].is_empty():
		return
	if count(s, "medkit") > 0:
		_medkit[s] = 2.0
	var n := count(s, "razorwire")
	if n > 0 and h.a >= 0 and not h.get("dot", false) and not _in_mask(h, "razorwire"):
		var crit := _crits(s)
		var hit: Array[Fighter] = []
		for i in 5 + 2 * (n - 1):
			var x := _closest(v, v.center(), (25.0 + 10.0 * (n - 1)) * METRE, hit)
			if x == null:
				break
			hit.append(x)
			zap.rpc(PackedVector3Array([v.center(), x.center()]), Color("c9ccd6"))
			_hurt(s, x, 1.6 * BASE, {"px": 0.5, "cr": crit, "mask": ["razorwire"]})
	if _saved.has(s) or (v.health + guards[s].x) > (v.whole() + _shield_of(v)) * 0.25:
		return
	n = count(s, "stealthkit")
	if n > 0 and arena.clock >= _kit.get(s, 0.0):
		_kit[s] = arena.clock + 30.0 * pow(0.5, n - 1)
		note.rpc(s, "stealth", 5.0)
	if count(s, "elixir") > 0:
		spend.rpc(s, "elixir", 1)
		_heal(v, v.whole() * 0.75)
	if count(s, "watch") > 0:
		spend.rpc(s, "watch", count(s, "watch"))


## Host. more: a little of it all the time, which no other item makes anything of but the rack and the skulls.
func _heal(f: Fighter, amount: float, regen := false) -> void:
	if not f.alive() or amount <= 0.0:
		return
	amount *= 1.0 + count(f.seat, "rack")
	var most := f.def.most(f)
	var room := maxf(most - f.health, 0.0)
	if not regen and amount > room and count(f.seat, "aegis") > 0:
		_guard_more(f, (amount - room) * 0.5 * count(f.seat, "aegis"))
	if count(f.seat, "nkuhana") > 0:
		_souls[f.seat] = minf(_souls.get(f.seat, 0.0) + amount * count(f.seat, "nkuhana"), most)
	if room > 0.01:
		arena.set_health.rpc(f.seat, minf(f.health + amount, most))
		if not regen and minf(amount, room) >= 4.0:
			show_at.rpc("heal", f.center())


func _guard_more(f: Fighter, barrier: float) -> void:
	var g := guards[f.seat]
	guard_is.rpc(f.seat, Vector2(g.x, minf(g.y + barrier, f.whole() + _shield_of(f))))


## How big a personal shield is when it is full.
func _shield_of(f: Fighter) -> float:
	return 0.08 * count(f.seat, "shield_generator") * f.whole()


## Host: somebody knocked somebody out.
func killed(by: int, v: Fighter) -> void:
	var a := arena.by_seat(by)
	if a == null or a == v or bags[by].is_empty():
		return
	var at := v.center()
	var n := count(by, "gasoline")
	if n > 0:
		var r := (8.0 + 4.0 * n) * METRE + v.radius()
		show_at.rpc("gasoline", at, r)
		for x in arena.enemies(a):
			if x != v and x.center().distance_to(at) < r:
				_ignite(by, x, 0.75 * (1 + n) * BASE)
				_hurt(by, x, 1.5 * BASE)
	n = count(by, "wisp")
	if n > 0:
		_bombs.append({"v": -1, "at": at, "by": by, "dmg": 3.5 * (1.0 + 0.8 * (n - 1)) * BASE, "cr": _crits(by), "left": 0.5, "r": (12.0 + 2.4 * (n - 1)) * METRE})
	n = count(by, "dagger")
	if n > 0:
		for i in 3:
			var way := Vector3.UP.rotated(Vector3.RIGHT, 0.5).rotated(Vector3.UP, TAU * i / 3.0)
			launch.rpc("dagger", by, -1, at + Vector3.UP * 0.8, way * 9.0, 1.5 * n * BASE)
			_flying[-1].more = {"px": 1.0}
	if count(by, "tooth") > 0:
		orb.rpc("tooth", by, at, 8.0, 0.02 * count(by, "tooth"))
	n = count(by, "bandolier")
	if n > 0 and _roll(by, 1.0 - 1.0 / pow(n + 1, 0.33)):
		orb.rpc("bandolier", by, at, 0.0, 0.0)
	n = count(by, "brooch")
	if n > 0 and a.alive():
		_guard_more(a, 15.0 * n)
	n = count(by, "harpoon")
	if n > 0:
		note.rpc(by, "harpoon", 1.0 + 0.5 * (n - 1))


## Host: total: all that this fire does. A tank makes it burn as long, only hotter.
func _ignite(by: int, v: Fighter, total: float) -> void:
	_dots.append({"v": v.seat, "by": by, "left": total / (0.5 * BASE), "dps": 0.5 * BASE * (1.0 + 3.0 * count(by, "ignition_tank")), "fire": true})


## Host: opening something, from a chest or a shop.
func _celebrate(seat: int, at: Vector3) -> void:
	var n := count(seat, "fireworks")
	if n > 0:
		_rockets.append({"by": seat, "at": at + Vector3.UP * 2.0, "left": 4 + 4 * n, "wait": 0.0, "cr": _crits(seat)})


## Host: whether somebody who should be out by now has a friend left. They get up again a moment later (see _later).
func rescue(v: Fighter) -> bool:
	if not _saved.has(v.seat):
		if count(v.seat, "dio") == 0:
			return false
		_saved[v.seat] = Vector3.INF
	return true


## Host: they fell off the map, so they get up somewhere else.
func rescued_at(seat: int, at: Vector3) -> void:
	if _saved.has(seat):
		_saved[seat] = at


@rpc("authority", "call_local", "reliable")
func revive(seat: int, at: Vector3) -> void:
	var f := arena.by_seat(seat)
	_take_away(seat, "dio", 1)
	f.start_again()
	f.stop_cast()
	f.state = Fighter.S.FREE
	f.velocity = Vector3.ZERO
	if at.is_finite():
		f.global_position = at
		f._net_pos = at
		f.reset_physics_interpolation()
	f.health = f.def.most(f)
	f.safe = 3.0
	arena.fx.word("DIO'S BEST FRIEND", f.top() + Vector3.UP * 0.4, COLORS[Tier.LEGENDARY], 1.1, 1.4)
	arena.fx.ring(f.global_position + Vector3.UP * 0.1, 3.0, COLORS[Tier.UNCOMMON], 0.5)
	arena.fx.beam(f.global_position, f.global_position + Vector3.UP * 20.0, COLORS[Tier.UNCOMMON], 0.6, 0.6)
	Sfx.at("sfx/titanic/level_up", f.center())


## Used up or broken.
@rpc("authority", "call_local", "reliable")
func spend(seat: int, id: String, n: int) -> void:
	_take_away(seat, id, n)
	var f := arena.by_seat(seat)
	arena.fx.word("WATCH BROKEN" if id == "watch" else "DRUNK UP", f.top() + Vector3.UP * 0.4, COLORS[ITEMS[id][2]], 0.8)
	Sfx.at("glass", f.center(), -4.0)


func _take_away(seat: int, id: String, n: int) -> void:
	bags[seat][id] = count(seat, id) - n
	if bags[seat][id] <= 0:
		bags[seat].erase(id)


## Every machine: something that lasts for a while begins.
@rpc("authority", "call_local", "reliable")
func note(seat: int, what: String, secs: float) -> void:
	var f := arena.by_seat(seat)
	if f == null or not f.alive():
		return
	match what:
		"frenzy": # One for each crit, up to so many at once.
			var all: Array = _frenzy.get(seat, []).filter(func(t: float) -> bool: return t > arena.clock)
			all.append(arena.clock + secs)
			while all.size() > 1 + 2 * count(seat, "predatory"):
				all.pop_front()
			_frenzy[seat] = all
		"harpoon":
			_dash[seat] = [arena.clock + secs, secs]
		"stealth":
			f.buff("stealthkit", secs, {"unseen": true, "speed": 1.4})
			arena.fx.smoke(f.center(), 1.4, Color(0.7, 0.75, 0.85, 0.5), 14, 0.6)
			Sfx.at("sfx/titanic/imp_blink", f.center(), -5.0)
		"slow60", "slow80":
			f.buff("loot_" + what, secs, {"speed": 1.0 / (1.6 if what == "slow60" else 1.8), "color": Color("8fb4ff")})
		"stun":
			if f.state in [Fighter.S.FREE, Fighter.S.HURT]:
				f.stop_cast()
				f.state = Fighter.S.HURT
				f.stun = secs
				arena.fx.word("STUNNED", f.top() + Vector3.UP * 0.4, Color("ffe14d"), 0.8)


# --- What goes on by itself --------------------------------------------------------------------------------------------

## Host, each tick.
func _later(dt: float) -> void:
	for seat: int in _saved.keys():
		var at: Vector3 = _saved[seat]
		_saved.erase(seat)
		if arena.by_seat(seat).alive() and count(seat, "dio") > 0:
			revive.rpc(seat, at)
	for seat: int in _medkit.keys():
		_medkit[seat] -= dt
		if _medkit[seat] <= 0.0:
			_medkit.erase(seat)
			var f := arena.by_seat(seat)
			_heal(f, 20.0 + 0.05 * count(seat, "medkit") * f.whole())
	for b in _bombs.duplicate():
		b.left -= dt
		var on := arena.by_seat(b.v)
		if on and on.alive():
			b.at = on.center()
		if b.left <= 0.0:
			_bombs.erase(b)
			_blast(b)
	for s in _storms.duplicate():
		s.wait -= dt
		if s.wait <= 0.0:
			s.wait += 0.3
			s.left -= 1
			if s.left <= 0:
				_storms.erase(s)
			for x in arena.enemies(arena.by_seat(s.by)):
				var off := x.global_position - (s.at as Vector3)
				if Vector2(off.x, off.z).length() < 2.6 + x.radius() and absf(off.y) < 4.0:
					_hurt(s.by, x, s.dmg, {"cr": s.cr, "fire": true})
	for r in _rockets.duplicate():
		r.wait -= dt
		if r.wait <= 0.0:
			r.wait += 0.1
			r.left -= 1
			if r.left <= 0:
				_rockets.erase(r)
			launch.rpc("firework", r.by, -1, r.at, Vector3(_dice.randf_range(-5, 5), 9.0, _dice.randf_range(-5, 5)), 3.0 * BASE)
			_flying[-1].more = {"px": 0.2, "cr": r.cr}
	_orbs_taken()
	_beat += dt
	if _beat >= 0.25:
		_beat -= 0.25
		_quarter()


## Four times a second: what bleeds and burns, and what heals.
func _quarter() -> void:
	_half = not _half
	if _half:
		var sums := {} # One hit for everything of a kind that one person has on another.
		for x in _dots.duplicate():
			var v := arena.by_seat(x.v)
			if v == null or not v.alive():
				_dots.erase(x)
				continue
			var key := "%d %d %s" % [x.v, x.by, x.fire]
			var one: Dictionary = sums.get_or_add(key, {"v": v, "by": x.by, "fire": x.fire, "d": 0.0})
			one.d += x.dps * minf(0.5, x.left)
			x.left -= 0.5
			if x.left <= 0.01:
				_dots.erase(x)
		for one: Dictionary in sums.values():
			show_at.rpc("fire" if one.fire else "blood", one.v.center())
			_hurt(one.by, one.v, one.d, {"fire": one.fire, "dot": true})
	for f in arena.fighters:
		if not f.alive() or bags[f.seat].is_empty():
			_still.erase(f.seat)
			continue
		var n := count(f.seat, "slug")
		if n > 0 and _calm(f):
			_heal(f, 3.0 * n * 0.25, true)
		var was: Array = _still.get(f.seat, [f.global_position, 0.0])
		_still[f.seat] = [f.global_position, was[1] + 0.25 if f.global_position.distance_to(was[0]) < 0.12 else 0.0]
		n = count(f.seat, "fungus")
		if n > 0 and _still[f.seat][1] >= 1.0:
			var r := (3.0 + 1.5 * (n - 1)) * METRE
			if fmod(_still[f.seat][1], 1.0) < 0.1:
				show_at.rpc("fungus", f.global_position + Vector3.UP * 0.1, r)
			for x in arena.fighters:
				if x == f or (f.team >= 0 and x.team == f.team and x.global_position.distance_to(f.global_position) < r):
					_heal(x, (0.045 + 0.0225 * (n - 1)) * x.whole() * 0.25, true)
		n = count(f.seat, "nkuhana")
		if n > 0 and _souls.get(f.seat, 0.0) >= f.whole() * 0.1:
			var x := _closest(f, f.center(), 40.0 * METRE)
			if x:
				_souls[f.seat] -= f.whole() * 0.1
				zap.rpc(PackedVector3Array([f.top(), x.center()]), Color("6dff9a"))
				_hurt(f.seat, x, 2.5 * n * BASE + f.whole() * 0.25 * BASE / COMMANDO, {"px": 0.2, "mask": ["nkuhana"]})


## A sticky bomb or the pillar of a wisp. Only a quarter of it in the outer half.
func _blast(b: Dictionary) -> void:
	var wisp := b.has("r")
	var r: float = b.r if wisp else 10.0 * METRE
	show_at.rpc("wisp" if wisp else "sticky", b.at, r)
	for x in arena.enemies(arena.by_seat(b.by)):
		var far := x.center().distance_to(b.at) - x.radius()
		if far < r:
			_hurt(b.by, x, b.dmg * (1.0 if far < r * 0.5 else 0.25), {"px": 1.0 if wisp else 0.0, "cr": b.cr})


## Host: ten seconds on, ten off, from when it was picked up.
func _coils(dt: float) -> void:
	for f in arena.fighters:
		var n := count(f.seat, "tesla_coil")
		if n == 0 or not f.alive():
			_shock.erase(f.seat)
			continue
		var s: Dictionary = _shock.get_or_add(f.seat, {"age": 0.0, "wait": 0.0, "cr": false})
		var was: float = s.age
		s.age += dt
		if int(was / 10.0) != int(s.age / 10.0):
			s.cr = _crits(f.seat)
		if int(s.age / 10.0) % 2 == 0:
			continue
		s.wait -= dt
		if s.wait > 0.0:
			continue
		s.wait += 0.5
		var hit: Array[Fighter] = []
		var line := PackedVector3Array([f.top()])
		for i in 1 + 2 * n:
			var x := _closest(f, line[-1], 35.0 * METRE, hit)
			if x == null:
				break
			hit.append(x)
			line.append(x.center())
		if not hit.is_empty():
			zap.rpc(line)
		for x in hit:
			_hurt(f.seat, x, 2.0 * BASE, {"px": 0.3, "cr": s.cr})


## The nearest enemy of somebody around a place. Walls don't matter to lightning, only to what flies.
func _closest(a: Fighter, at: Vector3, reach: float, but: Array[Fighter] = []) -> Fighter:
	var best: Fighter = null
	for v in arena.enemies(a):
		var far := v.center().distance_to(at)
		if far < reach and v not in but and v.alive() and not v.flag("unseen") and not v.untouchable():
			reach = far
			best = v
	return best


## Only takes health, unless it pulls at them: nobody flinches from an item.
## more: px (proc coefficient, 0 if missing), cr (a crit), mask (items this chain has been through), fire, dot, pull
func _hurt(by: int, v: Fighter, d: float, more := {}) -> void:
	if arena.phase != Arena.Phase.FIGHT or not v.alive():
		return
	var pull: Vector3 = more.get("pull", Vector3.ZERO)
	var h := {"a": by, "v": v.seat, "d": d, "k": pull if pull != Vector3.ZERO else Vector3.UP, "st": 0.36, "melee": false, "n": -1, "r": pull == Vector3.ZERO, "t": "loot", "c": 0, "m": 0, "f": more.get("fire", false),
		"px": float(more.get("px", 0.0)), "mask": more.get("mask", []), "dot": more.get("dot", false)}
	h.cr = more.cr if more.has("cr") else not h.dot and _crits(by)
	if pull == Vector3.ZERO:
		h.q = true
	arena._judge(h)


## Every machine: speeds that come and go, shields that fill up again and barriers that wear off.
func _keep_up(dt: float) -> void:
	for f in arena.fighters:
		var s := f.seat
		if f.cast:
			_fought[s] = arena.clock
		if guards[s] != Vector2.ZERO or count(s, "shield_generator") > 0:
			var full := _shield_of(f)
			var g := guards[s]
			g.x = minf(g.x + (full * 0.5 * dt if _calm(f) else 0.0), full)
			g.y = maxf(g.y - (f.whole() + full) / 30.0 * dt, 0.0)
			guards[s] = g
		if f.alive() and not bags[s].is_empty():
			_wear(f)


## What only changes numbers. Things of the same kind add up, they don't multiply.
func _wear(f: Fighter) -> void:
	var s := f.seat
	var speed := 1.0 + 0.14 * count(s, "hoof") + 0.07 * count(s, "mocha")
	if _calm(f) and arena.clock - _fought.get(s, -99.0) > QUIET:
		speed += 0.3 * count(s, "whip")
	var dash: Array = _dash.get(s, [0.0, 1.0])
	if dash[0] > arena.clock: # Five steps down.
		speed += 0.25 * ceilf((dash[0] - arena.clock) / dash[1] * 5.0)
	var quick: float = 1.0 + 0.15 * count(s, "syringe") + 0.075 * count(s, "mocha") \
		+ 0.12 * _frenzy.get(s, []).filter(func(t: float) -> bool: return t > arena.clock).size()
	var fields := {"quick": quick, "speed": speed, "haste": pow(4.0 / 3.0, count(s, "alien_head"))}
	if f.has_buff("loot"):
		f.buffs.loot.fields = fields
	else:
		f.buff("loot", INF, fields)


# --- Lying about after a knockout ------------------------------------------------------------------------------------

## A tooth's orb or a bandolier's pack, for whoever made the knockout and their team.
@rpc("authority", "call_local", "reliable")
func orb(kind: String, by: int, at: Vector3, flat: float, share: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = _floor(at, at.y - 0.9) + Vector3.UP * 0.7
	n.add_child(sprite(kind, 0.6))
	var l := OmniLight3D.new()
	l.light_color = COLORS[Tier.UNCOMMON] if kind == "tooth" else Color("ffd060")
	l.omni_range = 3.0
	n.add_child(l)
	n.reset_physics_interpolation()
	_orb_next += 1
	orbs[_orb_next] = {"kind": kind, "by": by, "node": n, "flat": flat, "share": share, "left": 10.0 if kind == "tooth" else 7.0}


func _orbs_taken() -> void:
	for i: int in orbs.keys():
		var o: Dictionary = orbs[i]
		var a := arena.by_seat(o.by)
		for f in arena.fighters:
			if f.alive() and (f == a or (a.team >= 0 and f.team == a.team)) and f.center().distance_to(o.node.global_position) < 2.0:
				orb_to.rpc(i, f.seat)
				if o.kind == "tooth":
					_heal(f, o.flat + o.share * f.whole())
				break


@rpc("authority", "call_local", "reliable")
func orb_to(i: int, seat: int) -> void:
	if not orbs.has(i):
		return
	var o: Dictionary = orbs[i]
	orbs.erase(i)
	o.node.queue_free()
	var f := arena.by_seat(seat)
	if o.kind == "bandolier":
		f.cooldowns.fill(0.0)
		arena.fx.word("RELOADED", f.top() + Vector3.UP * 0.4, COLORS[Tier.UNCOMMON], 0.9)
	Sfx.at("sfx/titanic/pickup", f.center(), 0.0, 1.3)


## Every machine: a bomb sits on somebody until it goes off.
@rpc("authority", "call_local", "reliable")
func stick(seat: int) -> void:
	var f := arena.by_seat(seat)
	var s := sprite("sticky_bomb", 0.45)
	f.add_child(s)
	s.position = Vector3(0, f.def.height * 0.75, 0)
	var t := s.create_tween()
	for i in 5:
		t.tween_property(s, "scale", Vector3.ONE * 1.35, 0.15)
		t.tween_property(s, "scale", Vector3.ONE, 0.15)
	t.tween_callback(s.queue_free)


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
		"bear":
			arena.fx.word("BLOCKED", at + Vector3.UP * 0.4, Color("e8c79a"), 0.9)
			Sfx.at("sfx/master_chief/bubble_block", at, -6.0)
		"sticky":
			arena.fx.explosion(at, r * 0.45, FIRE)
			Sfx.at("sfx/titanic/elite_bomb", at, -4.0)
		"wisp":
			arena.fx.explosion(at, r * 0.5, FIRE)
			arena.fx.beam(at + Vector3.DOWN, at + Vector3.UP * 9.0, FIRE, 1.6, 0.4)
			arena.fx.ring(at, r, FIRE, 0.45)
			Sfx.at("sfx/titanic/wisp_death", at, -4.0)
		"ice":
			arena.fx.burst(at, {"count": 24, "speed": 6.0, "color": BLUE, "size": 0.18, "life": 0.6, "gravity": 4.0})
			arena.fx.ring(at, 2.4, BLUE, 0.35)
			Sfx.at("sfx/titanic/elite_ice", at, -4.0)
		"tornado":
			for i in 11: # It stands there for 3.3 seconds.
				var t := create_tween()
				t.tween_interval(i * 0.3)
				t.tween_callback(func() -> void:
					arena.fx.burst(at + Vector3.UP * 1.2, {"count": 14, "speed": 5.0, "color": FIRE, "size": 0.3, "life": 0.5, "gravity": -9.0, "box": 1.4})
					arena.fx.ring(at + Vector3.UP * (0.2 + 0.5 * (i % 4)), 2.6 - 0.35 * (i % 4), FIRE, 0.3))
			Sfx.at("sfx/titanic/elder_flame", at, -3.0)
		"justice":
			arena.fx.word("ARMOR CRACKED", at + Vector3.UP * 1.2, COLORS[Tier.LEGENDARY], 0.8)
			arena.fx.sparks(at, Vector3.UP, COLORS[Tier.LEGENDARY], 16)
			Sfx.at("sfx/titanic/crowbar", at, -5.0, 0.8)
		"heal":
			arena.fx.burst(at, {"count": 12, "speed": 2.0, "color": COLORS[Tier.UNCOMMON], "size": 0.12, "life": 0.7, "gravity": -3.0, "box": 0.5})
		"fungus":
			arena.fx.ring(at, r, COLORS[Tier.UNCOMMON], 0.6)
		"blood":
			arena.fx.burst(at, {"count": 8, "speed": 2.5, "color": Color("c01525"), "add": false, "size": 0.1, "life": 0.5, "gravity": 12.0, "box": 0.3})
		"fire":
			arena.fx.burst(at, {"count": 10, "speed": 2.5, "color": FIRE, "size": 0.22, "life": 0.45, "gravity": -5.0, "box": 0.35})


## A missile, or a dagger that looks for somebody itself. Every machine flies its own; the host says when it hits.
@rpc("authority", "call_local", "reliable")
func launch(kind: String, by: int, on: int, at: Vector3, v: Vector3, dmg: float) -> void:
	var n := (Keep.file(DIR + ("dagger_proc" if kind == "dagger" else "missile") + ".glb") as PackedScene).instantiate() as Node3D
	add_child(n)
	n.global_position = at
	n.scale = Vector3.ONE * {"missile": 1.5, "dagger": 1.0, "firework": 0.8}[kind]
	n.add_child(Fx.trail({"missile": FIRE, "dagger": Color("bfffd8"), "firework": Color.from_hsv(randf(), 0.6, 1.0)}[kind], 0.12))
	n.reset_physics_interpolation()
	_flying.append({"kind": kind, "by": by, "on": on, "dmg": dmg, "v": v, "age": 0.0, "node": n})
	Sfx.at("sfx/titanic/" + ("dagger" if kind == "dagger" else "missile"), at, -5.0 if kind != "firework" else -11.0, 1.0 if kind != "firework" else 1.4)


## They turn slowly and need a clear way: stepping aside late, or behind something, loses them.
func _fly(dt: float) -> void:
	for m in _flying.duplicate():
		m.age += dt
		var n: Node3D = m.node
		var from := n.global_position
		var a := arena.by_seat(m.by)
		var v := arena.by_seat(m.on)
		if (v == null or not v.alive()) and m.age > 0.35 and a: # Whoever is closest now.
			v = _closest(a, from, 60.0 * METRE)
			m.on = v.seat if v else -1
		if v and v.alive() and m.age > 0.35:
			var want := (v.center() - from).normalized() * 17.0
			m.v = (m.v as Vector3).lerp(want, minf(dt * 5.0, 1.0))
		var to := from + (m.v as Vector3) * dt
		var wall := arena.ray(from, to)
		var over: bool = m.age > 4.5 or not wall.is_empty()
		var near: bool = v != null and v.alive() and v.off_line(from, to) < v.radius() + 0.35
		if near and arena.host():
			_hurt(m.by, v, m.dmg, m.get("more", {}))
		if near or over:
			if m.kind == "firework":
				arena.fx.burst(from, {"count": 18, "speed": 7.0, "color": Color.from_hsv(randf(), 0.6, 1.0), "size": 0.1, "life": 0.5, "gravity": 5.0})
				Sfx.at("explosion", from, -14.0, 1.6)
			elif m.kind == "missile":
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
	_keep_up(dt)
	_fly(dt)
	for i: int in orbs.keys():
		orbs[i].left -= dt
		orbs[i].node.visible = orbs[i].left > 1.0 or fmod(orbs[i].left, 0.3) < 0.2
		if orbs[i].left <= 0.0:
			orbs[i].node.queue_free()
			orbs.erase(i)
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
