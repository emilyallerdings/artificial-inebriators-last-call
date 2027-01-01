extends "res://src/roster/parts/guest.gd"
## Steve. The body is the owner's figure (Jack+Black.obj), made whole and given a skeleton in src_art/fighters_a/steve_figure.py and steve.py.
## The six moves are the owner's list (2026-12-30), with the numbers given there; everything he uses is Minecraft's (parts/builder_props.gd).

const Things := preload("res://src/roster/parts/builder_props.gd")
const Raider := preload("res://src/roster/parts/raider.gd")
const Burning := preload("res://src/roster/parts/burning.gd")
const SFX := "sfx/steve/"
const DIAMOND := Color("4aedd9")
const FIRE := Color("ff7a24")

const CUTS := [7.0, 7.0, 10.0]
const RESTED := 2.0 ## Seconds without a swing...
const BONUS := 8.0 ## ...and the next hit does this much more.
const FRONT := 90.0 ## Degrees to each side of where he looks that the shield covers.
const GUARD := 100.0 ## Damage the shield stops before it breaks.
const MENDS_IN := 3.0 ## Seconds it has to be down before it mends...
const MENDS := 20.0 ## ...and how much of it a second. A broken one only comes back whole.
const BLOCKS := 12 ## A computer player stops building with this many of its own standing. People can build as much as they like.
const TOUGH := 50.0
const REACH := 8.0 ## Metres from him that he can put a block.
const SQUARE := 3.2 ## Metres along each edge of the fire.
const BURNS := 3.0 ## Seconds the floor is on fire.
const ABLAZE := 8 ## Seconds people are, and how often it hurts.
const SCORCH := 3.0
const FEAST := 10.0
const FED := 1.5
const SONG := 16.4 ## All of "Lava Chicken" but its last fade. It outlasts the feast.
const OUCH := 0.25 ## Seconds between two hit sounds, or a flurry is one long rattle.


func setup() -> void:
	guest("Steve", "Builds first, asks later.", "Brawler", Weight.MEDIUM, DIAMOND, 1.8, 0.46)
	attack = [_cut(0), _cut(1), _cut(2)]
	special = _shield()
	trick = _build()
	power = _fire()
	gadget = _raider()
	ult = _feast()


func dress(f: Fighter, body: Body) -> void:
	Things.ready()
	var sword := body.attach(Things.sword(), "DEF-hand.R", "blade")
	f.set_meta("sword", sword)
	var gem: BaseMaterial3D = (sword.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0) # His own copy, see Body.dress().
	gem.emission_enabled = true
	gem.emission = Color.BLACK
	gem.emission_texture = gem.albedo_texture
	f.set_meta("gem", gem)
	f.set_meta("shield", body.attach(Things.shield(), "DEF-forearm.L", "blade", Vector3(0.14, 0.07, 0), Vector3(0, 0, 90), 0.9))
	var leg := body.attach(Things.drumstick(), "DEF-hand.R", "blade", Vector3.ZERO, Vector3.ZERO)
	tuck_away(f, "leg", leg)
	var swirls := Things.swirls()
	f.add_child(swirls)
	f.set_meta("swirls", swirls)
	tuck_away(f, "striker", body.attach(Things.striker(), "DEF-hand.R", "blade"))


func tick(f: Fighter, dt: float) -> void:
	super(f, dt)
	f.mem.calm = float(f.mem.get("calm", RESTED)) + dt
	var gem: BaseMaterial3D = f.get_meta("gem")
	gem.emission_energy_multiplier = move_toward(gem.emission_energy_multiplier, 1.6 if f.has_buff("feast") else 0.9 if f.mem.calm >= RESTED else 0.0, dt * 5.0)
	(f.get_meta("swirls") as GPUParticles3D).emitting = f.has_buff("feast") and f.alive()
	_mend(f, dt)
	var shield: Node3D = f.get_meta("shield")
	shield.visible = not f.mem.get("broken", false)
	if not shield.has_meta("rest"):
		shield.set_meta("rest", shield.transform)
	if f.flag("guarding") and f.alive(): # Squarely between him and them, whatever his arm does.
		var ahead := Basis(Vector3.UP, f.facing)
		var size := shield.get_parent_node_3d().global_basis.get_scale().x
		shield.global_transform = Transform3D((ahead * Basis(Vector3.UP, PI * 0.5)).scaled(Vector3.ONE * size * 1.15), f.global_position + (Vector3.UP * 1.12 + ahead * Vector3(-0.08, 0, -0.62)) * f.size())
	else:
		shield.transform = shield.transform.interpolate_with(shield.get_meta("rest"), minf(dt * 18.0, 1.0))
	f.mem.guards = maxf(float(f.mem.get("guards", 0.0)) - dt, 0.0)
	if f.has_buff("feast") and f.arena.host() and f.arena.running():
		f.mem.meal = float(f.mem.get("meal", 0.0)) + dt
		if f.mem.meal >= 0.25:
			f.mem.meal -= 0.25
			if f.health < f.def.most(f):
				f.arena.set_health.rpc(f.seat, minf(f.health + f.def.most(f) * 0.25 / (FEAST - 0.4), f.def.most(f)))


func wiped(f: Fighter) -> void:
	_hand(f, "sword")
	_hush(f)


## Minecraft's hit sound, for every hit that costs him something. What knocks him out has its own (voice/steve/death), and he has no
## recorded "hurt" line, so that it never cuts off what he is saying.
func took(f: Fighter, h: Dictionary) -> void:
	super(f, h)
	if h.d <= 0.0 or h.hp <= 0.0 or h.get("q", false) or f.arena.clock < float(f.mem.get("ouch", 0.0)):
		return
	f.mem.ouch = f.arena.clock + OUCH
	Sfx.at(SFX + "hurt", f.center(), 2.0)


## What he has in his right hand: sword, leg or striker.
static func _hand(f: Fighter, what: String) -> void:
	for id_ in ["sword", "leg", "striker"]:
		(f.get_meta(id_) as Node3D).visible = id_ == what


# --- LMB: Diamond Sword ----------------------------------------------------------------------------------------------

func _cut(i: int) -> Move:
	var last := i == 2
	var secs := 0.56 if last else 0.4
	var hits := 0.22 if last else 0.13
	var keys: Array = _KEYS.blade[1 if last else 0]
	var clip := Clip.make(secs, [[0.0, {}], [hits * 0.7, keys[0]], [hits + 0.04, keys[1]], [secs * 0.75, keys[1], "line"], [secs, {}]])
	if i == 1: # Back the other way.
		clip = Clip.make(secs, [[0.0, {}], [hits * 0.7, {"chest": [4, 44], "arm_r": [84, -44], "fore_r": 50, "head": [0, -34]}], [hits + 0.04, {"chest": [4, -44], "arm_r": [78, 84], "fore_r": 6, "head": [-2, 34]}],
			[secs * 0.75, {"chest": [4, -40], "arm_r": [76, 80], "fore_r": 8, "head": [-2, 32]}, "line"], [secs, {}]])
	return blow("Diamond Sword", "Three slashes: %d, %d and %d. After %d seconds without a swing the blade glows, and the first hit does %d more." % [CUTS[0], CUTS[1], CUTS[2], RESTED, BONUS], "SWORD", secs, secs * 0.8, 2.7, clip) \
		.at(0.0, func(c: Cast) -> void:
			c.data.rested = float(c.f.mem.get("calm", 0.0)) >= RESTED
			c.f.mem.calm = 0.0) \
		.at(hits, func(c: Cast) -> void:
			c.f.mem.calm = 0.0
			var fed := FED if c.f.has_buff("feast") else 1.0
			c.sound(SFX + "sword", -1.0, 0.85 if last else 1.0 + 0.08 * i)
			c.melee({"dmg": (CUTS[i] + (BONUS if c.data.rested else 0.0)) * fed, "knock": 12.0 if last else 2.5, "stun": 0.3 if last else 0.24, "reach": 2.7, "arc": 120.0, "flurry": not last, "tag": "rested" if c.data.rested else "cut"})
			var s := 1.0 if i != 1 else -1.0
			c.fx().slash(c.f, DIAMOND, 2.7, 75.0 * s, -75.0 * s, 78.0 if last else 10.0 * s, 0.2, 0.62, 1.5 if c.data.rested or fed > 1.0 else 1.0))


func on_hit(f: Fighter, v: Fighter, tag: String) -> void:
	if tag in ["alight", "scorch"]:
		Burning.on(v)
		if tag == "scorch":
			Sfx.at(SFX + "fire_hurt", v.center(), 2.0)
		return
	if tag == "rested":
		f.arena.fx.burst(v.center(), {"count": 16, "speed": 7.0, "spread": 180.0, "color": Color(DIAMOND * 1.6, 1.0), "size": 0.12, "life": 0.35})
		f.arena.fx.word("SWEEPING ATTACK!", v.top() + Vector3.UP * 0.3, DIAMOND, 0.9, 0.6)


# --- RMB: Shield -----------------------------------------------------------------------------------------------------

func _shield() -> Move:
	var up := {"chest": [6, -22], "spine": [5, 0], "head": [-4, 20], "arm_l": [74, -8], "fore_l": [78, 0], "arm_r": [-16, 24], "fore_r": 50}
	var pose := Clip.make(0.3, [[0.0, up], [0.3, up, "line"]], {"loop": true})
	var m := Move.new("Shield", "Hold: stops everything that comes from in front, up to %d damage, also while you dash. Goes back up by itself as long as you hold the button. Mends once it has been down for %d seconds; broken, it takes %d seconds to come back." % [GUARD, MENDS_IN, MENDS_IN + GUARD / MENDS]).time(0.16, 0.03) \
		.with({"icon": "SHLD", "hold": 0.04, "hold_max": 9999.0, "light": true, "tough": true, "walk": 0.5, "reach": 0.0, "keeps": true, "slides": true})
	m.at(0.0, func(c: Cast) -> void:
		c.f.body.play(pose)
		c.sound("sfx/kled/leather", -4.0))
	m.during(0.0, 0.12, func(c: Cast, _dt: float) -> void: Kit2.keep_buff(c.f, "shielding", 0.1, {"guarding": true}))
	return m.after(func(c: Cast) -> void:
		c.f.unbuff("shielding")
		if c.f.body.clip == pose:
			c.f.body.stop())


static func guard(f: Fighter) -> float:
	return f.mem.get("guard", GUARD)


## Every machine.
func _mend(f: Fighter, dt: float) -> void:
	f.mem.lowered = 0.0 if f.flag("guarding") else float(f.mem.get("lowered", 0.0)) + dt
	if f.mem.lowered >= MENDS_IN and guard(f) < GUARD:
		f.mem.guard = minf(guard(f) + MENDS * dt, GUARD)
		if f.mem.guard >= GUARD:
			f.mem.broken = false


## The host: takes this much out of the shield. What is more than it has left gets past it.
static func _spend(f: Fighter, d: float) -> float:
	var left := guard(f)
	f.arena.tell.rpc(f.seat, "guarded", Vector3(maxf(left - d, 0.0), 0, 0), Vector3.ZERO)
	return maxf(d - left, 0.0)


func ready(f: Fighter, slot: int) -> bool:
	return slot != 1 or not f.mem.get("broken", false)


func pool(f: Fighter) -> Array:
	return ["SHIELD", guard(f) / GUARD, Color("8a8f98") if f.mem.get("broken", false) else DIAMOND, str(ceili(guard(f)))]


## The host: whether this comes from where the shield is.
static func _covers(f: Fighter, h: Dictionary) -> bool:
	if f.mem.get("broken", false) or not f.flag("guarding") or int(h.a) < 0 or h.a == f.seat or h.get("q", false) or h.get("how", "") == "map":
		return false
	var by := f.arena.by_seat(h.a)
	var from: Vector3 = by.global_position - f.global_position if h.get("melee", true) else -(h.k as Vector3)
	from.y = 0.0
	return from.length() < 0.05 or rad_to_deg((Intent.dir_of(f.intent.yaw, 0.0) * Vector3(1, 0, 1)).angle_to(from)) <= FRONT


func endures(f: Fighter, h: Dictionary, d: float) -> float:
	if not _covers(f, h):
		return d
	var past := _spend(f, d)
	if past > 0.0: # That was too much for it: the rest hits him as if it weren't there.
		return past
	h.k = Vector3.ZERO
	h.st = 0.0
	h.snd = SFX + "block"
	h.w = "BLOCK!"
	for k in ["h", "b", "o"]:
		h.erase(k)
	return 0.0


static func _shatter(f: Fighter) -> void:
	var at := f.center() + Intent.dir_of(f.facing, 0.0) * 0.6
	f.arena.fx.burst(at, {"count": 26, "speed": 6.0, "spread": 180.0, "color": Color("8a6a3c"), "add": false, "size": 0.1, "life": 0.6, "gravity": 14.0, "box": 0.4})
	f.arena.fx.word("SHIELD BROKEN!", f.top() + Vector3.UP * 0.3, Color("ffb06a"), 0.9, 0.8)
	Sfx.at(SFX + "shield_break", at, 2.0)


func bot_holds(f: Fighter) -> int:
	return Intent.SPECIAL if float(f.mem.get("guards", 0.0)) > 0.0 else 0


func answer(f: Fighter, _b: Bot, v: Fighter, _slot: int) -> int:
	if f.cast or not is_instance_valid(v):
		return 0
	f.mem.guards = 0.6
	return Intent.SPECIAL


# --- E: Build ----------------------------------------------------------------------------------------------------------

func _build() -> Move:
	return Arts._move("Build", "One click, one block of planks, dirt, cobbles or stone, right where your crosshair is, up to %d metres away. It stays until it has taken %d damage, from anybody." % [REACH, TOUGH], "BUILD", 0.0, 0.3, 5.0,
		Clip.make(0.3, [[0.0, {}], [0.05, {"spine": 14, "chest": [12, -18], "arm_l": [76, 0], "fore_l": 6, "head": [-12, 10]}], [0.3, {}]]), {"walk": 0.8, "light": true, "cancel": 0.04}) \
		.at(0.0, func(c: Cast) -> void:
			c.f.set_meta("builds", c)
			c.f.mem.built = c.arena.clock
			if not c.mine():
				return
			# His machine says where, so that it stands in the same place for everybody.
			var at := _spot(c.f)
			if at != Vector3.INF:
				c.arena.tell.rpc(c.f.seat, "built", at, Vector3(c.rng.randi() % Things.STUFF.size(), 0, 0)))


## Where the crosshair puts a block (the middle of its underside): always into the grid, into the cell it points at. That is the one against the side
## of another block, on the floor, in front of a wall, or in the air where there is nothing in reach. INF: not there, somebody stands in it.
static func _spot(f: Fighter) -> Vector3:
	const B := Things.BLOCK
	var arena := f.arena
	var line := arena.sight(f)
	var from: Vector3 = line[0]
	var way: Vector3 = line[1]
	var mid := from + way * REACH
	var bricks: Array[Vector3] = [] ## The middles of all that stand.
	for t: Thing in arena.things.values():
		if t.o.get("brick", false):
			bricks.append(t.global_position + Vector3.UP * B * 0.5)
	if f.bot: # They look at people, not at the floor: a wall in front of them.
		mid = from + way * 2.4
		mid.y = f.center().y
		var under := arena.ray(mid, mid + Vector3.DOWN * 4.0)
		if under.is_empty():
			return Vector3.INF
		mid = _cell(arena, under.position, true)
	else:
		var hit := arena.ray(from, mid)
		if hit.is_empty():
			mid = _cell(arena, mid, false)
		else:
			var n: Vector3 = hit.normal
			mid = _cell(arena, hit.position, true) if n.y > 0.6 else _cell(arena, hit.position + n * B * 0.5, false)
			for x in bricks:
				var off: Vector3 = (hit.position - n * 0.05 - x).abs()
				if maxf(off.x, maxf(off.y, off.z)) < B * 0.5:
					mid = x + n.round() * B
					break
	for i in 3: # Floors aren't all at the same height: half inside of another one is on top of it or below it.
		for x in bricks:
			var gap := mid - x
			var deep := Vector3.ONE * B - gap.abs()
			if minf(deep.x, minf(deep.y, deep.z)) < 0.01:
				continue
			var k := deep.min_axis_index()
			mid[k] = x[k] + B * (1.0 if gap[k] >= 0.0 else -1.0)
	for x in bricks:
		var gap := (mid - x).abs()
		if maxf(gap.x, maxf(gap.y, gap.z)) < B - 0.02:
			return Vector3.INF
	var p := mid + Vector3.DOWN * B * 0.5
	for v in arena.fighters:
		var at := v.global_position
		if v.alive() and absf(at.x - p.x) < B * 0.5 + v.radius() and absf(at.z - p.z) < B * 0.5 + v.radius() and at.y < p.y + B - 0.02 and at.y + v.def.height * v.size() > p.y + 0.02:
			return Vector3.INF
	return p


## The middle of the cell with this point in it. Cells are in line all over the map, and go up from the floor there. floor_: the point is on it.
static func _cell(arena: Arena, at: Vector3, floor_: bool) -> Vector3:
	const B := Things.BLOCK
	var out := Vector3(snappedf(at.x, B), at.y, snappedf(at.z, B))
	var above := Vector3(out.x, at.y + (0.9 if floor_ else 0.05), out.z)
	var under := arena.ray(above, above + Vector3.DOWN * (1.8 if floor_ else 40.0))
	var base: float = at.y if floor_ else 0.0
	if not under.is_empty():
		base = under.position.y
	out.y = base + B * (0.5 if floor_ else floorf((at.y - base) / B + 0.001) + 0.5)
	return out


## Computer players would put down a wall with every thought.
func habits(f: Fighter, b: Bot) -> void:
	var standing: Array = (f.get_meta("blocks") if f.has_meta("blocks") else []).filter(func(k: String) -> bool: return f.arena.things.has(k))
	b.want[2] = 1.0 if standing.size() < BLOCKS and f.arena.clock - float(f.mem.get("built", -9.0)) > 1.5 else 0.0


# --- F: Flint and Steel ---------------------------------------------------------------------------------------------------

func _fire() -> Move:
	var m := Arts._move("Flint and Steel", "Sets a square of floor in front of him alight at once, for %d seconds. Only from the ground. Whoever steps in burns: %d damage a second, for %d seconds after leaving it." % [BURNS, SCORCH, ABLAZE], "FIRE", 10.0, 0.3, 4.5,
		Clip.make(0.3, [[0.0, {}], [0.05, {"spine": 30, "chest": [16, 14], "arm_l": [56, -6], "fore_l": 30, "arm_r": [58, -14], "fore_r": 20, "head": -26}], [0.16, {"spine": 28, "chest": [15, 12], "arm_l": [54, -6], "fore_l": 32, "arm_r": [56, -12], "fore_r": 24, "head": -24}, "line"], [0.3, {}]]), {"walk": 0.6, "air": false}) \
		.at(0.0, func(c: Cast) -> void:
			_hand(c.f, "striker")
			c.voice("fire")
			c.sound(SFX + "ignite", 2.0)
			var at := Kit.floor_at(c.arena, c.f.global_position + c.flat() * (SQUARE * 0.5 + 0.7))
			Sfx.at(SFX + "burning", at + Vector3.UP * 0.3, 2.0)
			c.fx().sparks(at + Vector3.UP * 0.3, Vector3.UP, FIRE, 18)
			c.f.set_meta("fire", "")
			# It lives on past the flames, for those who are still burning.
			var t := c.thing({"at": at, "life": BURNS + ABLAZE + 0.5, "look": Things.fire(SQUARE), "stays": true, "tick": _burn})
			t.rotation.y = atan2(-c.flat().x, -c.flat().z)
			c.f.set_meta("fire", t.key))
	return m.after(func(c: Cast) -> void: _hand(c.f, "sword"))


func _burn(t: Thing, _dt: float) -> void:
	var c := t.cast
	var f := c.f
	var lit := t.age < BURNS
	t.look.visible = lit
	if lit:
		Things.flicker(t.look, t.age)
		if t.age > BURNS * 0.5 and not t.mem.has("again"):
			t.mem.again = true
			Sfx.at(SFX + "burning", t.global_position + Vector3.UP * 0.3, 2.0)
	if not c.mine():
		return
	# One list for all of his fires, or two of them would burn somebody twice as fast. The newest looks after it.
	if not f.has_meta("ablaze"):
		f.set_meta("ablaze", {})
	var ablaze: Dictionary = f.get_meta("ablaze")
	if lit:
		for v in c.arena.targets(f):
			var at := t.global_transform.affine_inverse() * v.global_position
			var edge := SQUARE * 0.5 + v.radius() * 0.5
			if absf(at.x) > edge or absf(at.z) > edge or at.y < -0.6 or at.y > 1.3 or v.untouchable() or v is Phantom:
				continue
			if not ablaze.has(v.seat):
				ablaze[v.seat] = {"next": t.cast.arena.clock + 1.0, "left": 0}
				c.arena.report_hit(f, v, {"dmg": 0.0, "knock": 0.0, "stun": 0.0, "quiet": true, "melee": false, "fire": true, "word": "ON FIRE!", "tag": "alight", "buff": ["ablaze", ABLAZE + 0.5, {"color": FIRE}]}, Vector3.UP, -1, -1)
			ablaze[v.seat].left = ABLAZE
	if f.get_meta("fire") != t.key:
		return
	for seat: int in ablaze.keys():
		var v := c.arena.by_seat(seat)
		var one: Dictionary = ablaze[seat]
		if v == null or not v.alive() or one.left <= 0:
			ablaze.erase(seat)
			continue
		if c.arena.clock < float(one.next):
			continue
		one.next += 1.0
		one.left -= 1
		c.arena.report_hit(f, v, {"dmg": SCORCH / maxf(f.stat("damage"), 0.1), "knock": 0.0, "stun": 0.0, "quiet": true, "melee": false, "fire": true, "sound": "", "tag": "scorch", "buff": ["ablaze", one.left + 0.4, {"color": FIRE}]}, Vector3.UP, -1, -1)


# --- R: Chicken Jockey ----------------------------------------------------------------------------------------------------

func _raider() -> Move:
	return Arts._move("Chicken Jockey!", "Calls a baby zombie on a chicken that goes for whoever is nearest, him included. %d damage knock it off; then the zombie hangs on to people until they dash twice, and takes another %d." % [Raider.HEALTH, Raider.HEALTH], "JOCKEY", 16.0, 0.7, 12.0,
		Clip.make(0.7, [[0.0, {}], [0.16, {"spine": -8, "chest": -12, "arm_l": [150, 24], "arm_r": [150, 24], "fore_l": 20, "fore_r": 20, "head": -12}], [0.5, {"spine": -8, "chest": -10, "arm_l": [164, 20], "arm_r": [164, 20], "fore_l": 10, "fore_r": 10, "head": -14}, "line"], [0.7, {}]]), {"walk": 0.5}) \
		.at(0.3, func(c: Cast) -> void:
			var old: Variant = c.f.get_meta("raider") if c.f.has_meta("raider") else null
			if is_instance_valid(old) and not (old as Thing)._over:
				(old as Thing).call_off()
			var at := Kit.floor_at(c.arena, c.f.global_position + c.flat() * 3.2)
			var t := Raider.call_up(c, at)
			t.mem.rest = 0.8 # Time to get out of its way.
			c.f.set_meta("raider", t)
			c.fx().smoke(at + Vector3.UP * 0.6, 1.2, Color(0.9, 0.9, 0.95, 0.5), 18, 0.7)
			c.sound(SFX + "chicken", 6.0)
			c.voice("jockey") # Here and nowhere else: whoever is stopped before it comes doesn't say it.
			c.fx().word("CHICKEN JOCKEY!", c.f.top() + Vector3.UP * 0.4, Raider.ORANGE, 1.2, 1.0))


func told(f: Fighter, what: String, at: Vector3, more: Vector3) -> void:
	var raider: Variant = f.get_meta("raider") if f.has_meta("raider") else null
	match what:
		"built":
			# On other machines this may come before the move has had its first tick there.
			var c: Cast = f.cast if f.cast and f.cast.move == trick else f.get_meta("builds") if f.has_meta("builds") else null
			if c == null:
				return
			var arena := f.arena
			var t := c.thing({"at": at, "life": 1.0e9, "look": Things.block(int(more.x)), "health": TOUGH, "solid": Vector3.ONE * Things.BLOCK, "wide": 0.95, "wild": true, "stays": true, "brick": true,
				"tick": func(x: Thing, _dt: float) -> void: Things.crack(x.look, 1.0 - x.health / TOUGH),
				"end": func(x: Thing) -> void:
					arena.fx.debris(x.global_position + Vector3.UP * 0.6)
					arena.fx.dust(x.global_position + Vector3.UP * 0.5, 14)})
			var mine: Array = (f.get_meta("blocks") if f.has_meta("blocks") else []).filter(func(k: String) -> bool: return arena.things.has(k))
			mine.append(t.key)
			f.set_meta("blocks", mine)
			arena.fx.dust(at, 10)
			Sfx.at(SFX + "place", at + Vector3.UP * 0.5, 4.0)
		"guarded":
			f.mem.guard = at.x
			if at.x <= 0.0 and not f.mem.get("broken", false):
				f.mem.broken = true
				if f.cast and f.cast.move == special:
					f.stop_cast()
				f.unbuff("shielding")
				_shatter(f)
		"raided": # It got him himself. The host takes it from his health.
			var hurts := more.x
			if at.length() > 1.0 and not f.mem.get("broken", false) and f.flag("guarding") and rad_to_deg((Intent.dir_of(f.intent.yaw, 0.0) * Vector3(1, 0, 1)).angle_to(-at * Vector3(1, 0, 1))) <= FRONT:
				Sfx.at(SFX + "block", f.center())
				if not f.arena.host():
					return
				hurts = _spend(f, hurts)
				if hurts <= 0.0:
					return
			if f.arena.host():
				var h := {"a": f.seat, "k": at, "how": "", "melee": false}
				f.arena.harm(f, hurts, {"k": (at + Vector3.UP * at.length() * 0.35), "st": 0.2 if at.length() > 1.0 else 0.0, "q": at.length() <= 1.0, "n": 5})
		"grabbed":
			var v := f.arena.by_seat(int(at.x))
			if is_instance_valid(raider) and v and v.alive():
				Raider.grab(raider, v)
		"shaken":
			if is_instance_valid(raider):
				Raider.let_go(raider)


# --- Q: Hot Chicken --------------------------------------------------------------------------------------------------------

## "Lava Chicken", the whole song, on him. The match music steps back for it. It is over when he is.
static func _sing(f: Fighter) -> void:
	_hush(f)
	var s := Sfx.clip("music/ult_steve")
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = &"Music"
	p.unit_size = 30.0
	p.max_distance = 160.0
	p.volume_db = 4.0
	f.add_child(p)
	p.play()
	f.set_meta("song", p)
	Sfx.step_back(true)
	p.tree_exiting.connect(Sfx.step_back.bind(false)) # However it ends, the end of the match included.
	_fade(p, SONG, 0.6)


static func _hush(f: Fighter) -> void:
	var p: Variant = f.get_meta("song") if f.has_meta("song") else null
	if is_instance_valid(p):
		_fade(p, 0.0, 0.3)
	f.remove_meta("song")


static func _fade(p: AudioStreamPlayer3D, after: float, secs: float) -> void:
	var t := p.create_tween()
	t.tween_interval(after)
	t.tween_property(p, "volume_db", -40.0, secs)
	t.tween_callback(p.queue_free)


func _feast() -> Move:
	var bite := {"spine": -4, "chest": [-6, 8], "arm_r": [70, -22], "fore_r": 124, "head": [8, -8]}
	var away := {"spine": 2, "chest": [2, 0], "arm_r": [58, -10], "fore_r": 96, "head": [-4, 0]}
	var m := Arts.ult(Move.new("Hot Chicken!", "Eats a cooked chicken straight out of the fire. For %d seconds he gets all of his health back bit by bit, runs half as fast again, and his sword does half as much again." % FEAST).time(1.3, 1.1).with(
		{"icon": "FEAST", "walk": 0.6, "reach": 12.0, "anim": Clip.make(1.3, [[0.0, {}], [0.2, away], [0.34, bite], [0.5, away], [0.64, bite], [0.8, away], [0.94, bite], [1.08, {"chest": -14, "arm_r": [150, 30], "arm_l": [150, 30], "head": -14}], [1.3, {}]])}))
	m.at(0.0, func(c: Cast) -> void:
		_hand(c.f, "leg")
		_sing(c.f))
	m.every(0.2, 0.2, 5, func(c: Cast, _i: int) -> void: c.sound(SFX + "eat", 6.0)) # As often as in Minecraft, and the burp when it is gone.
	m.at(1.15, func(c: Cast) -> void: c.sound(SFX + "burp", 2.0))
	m.every(0.34, 0.3, 3, func(c: Cast, _i: int) -> void:
		c.fx().burst(c.f.head_point(), {"count": 6, "speed": 2.4, "color": Color(2.0, 0.7, 0.2, 0.9), "size": 0.07, "life": 0.4}))
	m.at(1.05, func(c: Cast) -> void:
		c.f.mem.meal = 0.0
		c.f.buff("feast", FEAST, {"speed": FED, "color": FIRE})
		c.fx().ring(c.f.global_position + Vector3.UP * 0.1, 3.0, FIRE, 0.4)
		c.fx().word("HOT!", c.f.top() + Vector3.UP * 0.4, FIRE, 1.4, 0.9)
		c.sound(SFX + "whoosh", 0.0))
	return m.after(func(c: Cast) -> void:
		_hand(c.f, "sword"))
