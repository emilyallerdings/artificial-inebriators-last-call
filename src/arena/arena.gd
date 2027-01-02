class_name Arena
extends Node3D
## One match: the map, the fighters, hits, knockouts, rules. Always at the same path so machines can call each other.
## The host decides health, knockouts, scores, drinks and time. Everybody else asks it and is told.

signal finished(results: Array)
signal knocked_out(victim: Fighter, by: Fighter, how: String)
signal stolen(thief: Fighter, robbed: Fighter, victim: Fighter)
signal announced(text: String, color: Color)
signal at_jukebox(who: Fighter) ## Somebody who plays at this PC hit it, and wants to choose a song.
signal tune_chosen(who: Fighter, title: String)

enum Phase { INTRO, FIGHT, OVER }

const RESPAWN := 2.5
const APART := 0.65 ## Of the map's size: far enough from everybody to start or come back there. Any farther is no better, or it would always be the corners.
const FAR := 45.0 ## Farther than this from everybody they would have to look for the fight.
const DRINKS := {
	"double": ["SCREWDRIVER", Color("ff8420"), 8.0, {"knock": 1.6, "damage": 1.25}],
	"energy": ["VODKA RED BULL", Color("e2f53a"), 8.0, {"speed": 1.6, "jump": 1.1}],
	"protein": ["BEER", Color("ffb833"), 8.0, {"size": 1.4, "fits": 1.0 / 1.4, "damage": 1.25, "taken": 0.8, "speed": 0.92}],
	"fizzy": ["BLUE LAGOON", Color("6fd8ff"), 9.0, {"quick": 1.25, "basic": 1.25}],
	"coffee": ["ESPRESSO MARTINI", Color("c98a55"), 9.0, {"haste": 3.0, "speed": 1.1}],
	"milk": ["MILK", Color("ffffff"), 0.0, {}],
}

static var current: Arena

var map: ArenaMap
var fx: Fx
var fighters: Array[Fighter] = []
var shots := {}
var things := {}
var loose: Array[LooseProp] = []
var phantoms: Array[Phantom] = [] ## Copies of somebody that only one player on this machine sees.
var bystander: ZooChild ## Somebody in the way who is nobody's enemy. Null on most maps.
var director: ChildWrath ## Takes the cameras of some people for a while (its frame(), see View). Null on most maps.
var phase := Phase.INTRO
var clock := 0.0 ## Seconds since the fight began.
var left := 240.0
var scores: Array[int] = []
var falls: Array[int] = []
var lives: Array[int] = []
var dealt: Array[float] = []
var streak: Array[int] = []
var king_spot := 0
var _used := {} ## Number of a spawn -> when somebody last came back there.
var drink := {} ## {kind, at, node}
var loot: Loot ## Chests, shops and what people carry out of them. Null on most maps.
var views: Array = []

var _cast_id := 0
var _back := {} ## seat -> seconds until it returns (host)
var _steady := {} ## seat -> until when nothing staggers them again (host)
var _caught := {} ## seat -> {cast id: {a, sum, paid, until}}: the attacks Vengeance gives back (host, see _catch)
var _kept := {} ## seat -> the hits that wait for time to go on, added up (host)
var _drink_wait := 9.0
var _king_left := 20.0
var _king_points := {}
var _send := 0
var _second := 0.0
var tune := "" ## Chosen at the jukebox: its file, and when it began on the host's stopwatch.
var tune_from := 0.0
var _watch := 0.0 ## The host's stopwatch minus this machine's, in seconds. See host_now.
var _watches: Array[Array] = [] ## The last answers to that: how long there and back, and what came out.
var _watch_wait := 0.0
var _tune_on := 0.0 ## For how long it has been heard here.
var _drift := 0.0 ## How far this machine's clock is behind the host's.


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func setup() -> void:
	name = "Arena"
	Sfx.prepare(Game.seats.map(func(s: Dictionary) -> String: return s.fighter))
	map = load("res://src/maps/%s.gd" % Game.rules.map).new()
	map.rng.seed = hash(Game.rules.map)
	add_child(map)
	map.build()
	map.arena = self
	fx = Fx.new()
	add_child(fx)
	left = Game.rules.minutes * 60.0
	var starts := _starts(int(Game.rules.get("draw", 0)), Game.seats.size())
	for i in Game.seats.size():
		var s: Dictionary = Game.seats[i]
		scores.append(0)
		falls.append(0)
		dealt.append(0.0)
		streak.append(0)
		lives.append(int(Game.rules.lives))
		var f := Fighter.new()
		add_child(f)
		f.setup(self, i, Game.def(s.fighter, s.get("kit", 0)))
		f.team = s.team if Game.rules.mode == Game.Mode.TEAMS else -1
		var me := multiplayer.get_unique_id()
		f.is_local = (s.peer == me) if s.kind == Game.Kind.HUMAN else multiplayer.is_server()
		if f.is_local and s.kind == Game.Kind.HUMAN:
			f.pad = Pad.new(s.device)
		elif f.is_local:
			f.bot = Bot.new(f, s.level)
		fighters.append(f)
		if Game.rules.drinks:
			DrinkSwirl.of(f)
		var spot := starts[i]
		f.spawn(spot, _yaw_in(spot))
		f.safe = 0.0
	if not map.loot_spots.is_empty() and Game.rules.hazards:
		loot = Loot.new()
		loot.name = "Loot"
		add_child(loot)
		loot.setup(self)
	Keep.rehearse(self)
	Keep.file("res://src/fighter/death_acts.gd") # Large: not in the middle of the first knockout.
	map.start()
	_bake_paths()
	Sfx.music("map_" + Game.rules.map if Sfx.has("music/map_" + Game.rules.map) else map.music)


func host() -> bool:
	return multiplayer.is_server()


## Somebody has stopped time (Jotaro, Vergil): the match clock waits, and so does whoever is on their way back.
func time_stands_still() -> bool:
	return fighters.any(func(f: Fighter) -> bool: return f.alive() and float(f.mem.get("stop", 0.0)) > clock)


func running() -> bool:
	return phase == Phase.FIGHT


@rpc("authority", "call_local", "reliable")
func begin() -> void:
	phase = Phase.FIGHT
	announced.emit("FIGHT!", Color("ffc83d"))
	Sfx.ui("announcer/fight")


func _physics_process(dt: float) -> void:
	if phase != Phase.FIGHT:
		return
	# A clock that is off runs a little faster or slower until it is right, so nothing on the map happens twice.
	var step := dt * (1.0 + clampf(_drift * 2.0, -0.3, 0.3))
	_drift -= step - dt
	clock += step
	if not time_stands_still():
		left = maxf(left - step, 0.0)
	map.time += step
	map.tick(step)
	_keep_tune(dt)
	_send += 1
	if _send % 2 == 0 and multiplayer.get_peers().size() > 0:
		var out := PackedByteArray()
		for f in fighters:
			if f.is_local:
				out.append_array(f.pack())
		if not out.is_empty():
			states.rpc(out)
	_touch_drink()
	if host():
		_host_tick(dt)


func _host_tick(dt: float) -> void:
	_second += dt
	if _second >= 1.0:
		_second = 0.0
		if multiplayer.get_peers().size() > 0:
			sync_clock.rpc(clock, left)
	_watch_low()
	for f in fighters:
		if f.alive() and f.flag("vengeance"):
			_catch(f)
	for seat: int in _caught:
		for id: int in _caught[seat]:
			var one: Dictionary = _caught[seat][id]
			var a := by_seat(one.a)
			if a.cast and a.cast.id == id: # Still at it.
				one.until = maxf(one.until, clock + 1.0)
			if one.wait and not _goes_on(a, by_seat(seat), id, clock - one.seen):
				one.wait = false
			if one.sum > one.paid:
				_pay(seat, one)
	for seat: int in _kept.keys():
		if not by_seat(seat).flag("stopped"):
			_let_go(seat)
	for seat: int in _back.keys() if not time_stands_still() else []:
		_back[seat] -= dt
		if _back[seat] <= 0.0:
			_back.erase(seat)
			var at := _best_spawn(seat)
			respawn.rpc(seat, at, _yaw_in(at))
	if Game.rules.drinks and drink.is_empty() and not map.drink_spots.is_empty():
		_drink_wait -= dt
		if _drink_wait <= 0.0:
			_drink_wait = 14.0
			put_drink.rpc(DRINKS.keys().pick_random(), randi() % map.drink_spots.size() if map.sections.is_empty() else _drink_near())
	if loot:
		loot.host_tick(dt)
	if Game.rules.mode == Game.Mode.KING:
		_king(dt)
	if left <= 0.0:
		_finish()


# --- Finding people --------------------------------------------------------------------------------------------------

func by_seat(seat: int) -> Fighter:
	return fighters[seat] if seat >= 0 and seat < fighters.size() else null


func enemies(f: Fighter) -> Array[Fighter]:
	var all: Array[Fighter] = []
	for v in fighters: # Asked hundreds of times a tick.
		if v == f or v.state == Fighter.S.DEAD or (f.team >= 0 and v.team == f.team):
			continue
		if v.buffs.is_empty() or v.shut_in() in [-1, f.seat]:
			all.append(v)
	return all


## Everybody an attack can meet: the enemies, and whoever just happens to be there. For working out whom a blow lands on; whom to aim at,
## follow or fear is enemies().
func targets(f: Fighter) -> Array[Fighter]:
	var all := enemies(f)
	if bystander and bystander.here:
		all.append(bystander)
	for p in phantoms:
		if p.fooled == f:
			all.append(p)
	return all


func ray(from: Vector3, to: Vector3) -> Dictionary:
	if from.is_equal_approx(to):
		return {}
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


## Down from the sky: past the walls nobody sees, which only keep people in (see "unseen" in map_kit.gd).
func ray_from_above(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var past: Array[RID] = []
	for i in 8:
		var hit := {} if from.is_equal_approx(to) else get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or not (hit.collider as Node).has_meta("unseen"):
			return hit
		past.append(hit.rid)
		q.exclude = past
	return {}


func wall_between(a: Vector3, b: Vector3) -> bool:
	return not ray(a, b).is_empty()


## Who the fighter is most likely aiming at: close to the reticle counts for more than close by.
func aimed_at(f: Fighter) -> Fighter:
	var best: Fighter = null
	var score := 1.0
	var look := f.aim()
	for v in enemies(f):
		if v.flag("unseen"):
			continue
		var to := v.center() - f.center()
		var far := to.length()
		if far > 45.0:
			continue
		var angle := look.angle_to(to)
		var limit := deg_to_rad(lerpf(75.0, 12.0, clampf(far / 16.0, 0.0, 1.0)))
		if angle > limit:
			continue
		var s := angle / limit * 0.7 + far / 45.0 * 0.6
		if s < score and not wall_between(f.center(), v.center()):
			score = s
			best = v
	return best


## Whose shots go along a line from their head instead of through the reticle, as everybody's did before: the owner wants him left alone.
const HEAD_LINE: Array[String] = ["pker"]


## The line through the middle of the reticle: [a point on it level with the fighter, the way it goes]. Everything that flies or reaches far aims with it,
## not with f.aim() from wherever it comes out: the camera is over their right shoulder, so those two lines are half a metre apart.
## On other machines, where nobody knows their camera, it is worked out from where they look; only pictures depend on it there.
func sight(f: Fighter) -> Array:
	var way := f.aim()
	var tall := f.def.height * f.size()
	var person: bool = f.pad != null or (f.bot == null and f.seat < Game.seats.size() and Game.seats[f.seat].kind == Game.Kind.HUMAN)
	if not person or f.def.id in HEAD_LINE: # Computer players look out of their own heads.
		return [f.global_position + Vector3.UP * (tall * 0.95 + 0.25), way]
	var chest := f.center()
	if f.pad:
		for w: Variant in views:
			if w is View and w.f == f and not w.line.is_empty() and way.angle_to(w.line[1]) < 0.2:
				return [w.line[0] + w.line[1] * maxf((chest - w.line[0]).dot(w.line[1]), 0.0), w.line[1]]
	var over := f.global_position + Vector3.UP * (tall * 0.86 + View.UP) + Basis(Vector3.UP, f.intent.yaw).x * View.SIDE * f.def.view_side * clampf(tall / 1.8, 0.9, 1.7)
	return [over + way * (chest - over).dot(way), way]


## The point under the reticle: on the first person, thing or wall there, with a little help onto a target near it. Shoot from anywhere to this point and it
## goes where the reticle is.
## far: how far the attack gets; with nothing nearer there, the point is that far away, so that it also ends under the reticle.
## fast: how fast it flies (m/s; 0: at once), to find whoever will have run into the reticle by then. help: how much of the usual aim help counts.
func aim_point(f: Fighter, far := 80.0, fast := 0.0, help := 1.0) -> Vector3:
	var line := sight(f)
	var from: Vector3 = line[0]
	var dir: Vector3 = line[1]
	var near: bool = is_instance_valid(f.target) and f.target.alive() and dir.angle_to(f.target.center() - from) < deg_to_rad(f.intent.assist * help)
	if f.pad == null or f.def.id in HEAD_LINE: # Somebody on another machine as well: it says whom they aim at, and ends the shot where it hit.
		if near:
			if f.bot and fast > 0.0 and f.def.id not in HEAD_LINE: # Only the best computer players have enough help to get here often.
				return f.target.center() + f.target.velocity * minf(from.distance_to(f.target.center()) / fast, 1.0)
			return f.target.center()
	if f.bot or f.def.id in HEAD_LINE:
		var stop := ray(from, from + dir * 80.0)
		return stop.position if not stop.is_empty() and from.distance_to(stop.position) > 1.5 else from + dir * 80.0
	far = clampf(far, 3.0, 80.0)
	var wall := ray(from, from + dir * far)
	if not wall.is_empty():
		far = from.distance_to(wall.position)
	var on := far
	for v in targets(f):
		on = minf(on, _meets(from, dir, far, v, v.center()))
	for t: Thing in things.values():
		if t.health > 0.0 and t.cast.f != f:
			var at := Geometry3D.get_closest_point_to_segment(t.global_position, from, from + dir * far)
			if at.distance_to(t.global_position) < float(t.o.get("wide", 0.6)):
				on = minf(on, from.distance_to(at))
	if on == far and fast > 0.0:
		for v in enemies(f):
			if not v.flag("unseen"):
				on = minf(on, _meets(from, dir, far, v, v.center() + v.velocity * minf(from.distance_to(v.center()) / fast, 1.0)))
	if on == far and near: # Only for whoever just misses: on somebody, it goes exactly where they aim.
		return from + (f.target.center() - from).limit_length(maxf(on, 1.5))
	return from + dir * maxf(on, 1.5) # Never beside or behind the hand it comes from.


## How far along a line it meets somebody's body, if their middle were there; `far` if it doesn't.
static func _meets(from: Vector3, dir: Vector3, far: float, v: Fighter, middle: Vector3) -> float:
	var tall := Vector3.UP * maxf(v.def.height * v.size() * 0.5 - v.radius(), 0.05)
	var near := Geometry3D.get_closest_points_between_segments(from, from + dir * far, middle - tall, middle + tall)
	return from.distance_to(near[0]) if near[0].distance_to(near[1]) < v.radius() + 0.1 else far


## Which way something goes on from `at` that is steered with the reticle: onto the line through its middle, and then along it.
func steer(f: Fighter, at: Vector3) -> Vector3:
	var line := sight(f)
	var dir: Vector3 = line[1]
	return (line[0] + dir * (maxf((at - line[0]).dot(dir), 0.0) + 4.0) - at).normalized()


# --- Hits ------------------------------------------------------------------------------------------------------------

## From the machine that owns the attacker.
## slot: the button of the move it comes from (see Intent.SLOTS), -1 for anything else. id: of the cast it comes from.
func report_hit(a: Fighter, v: Fighter, o: Dictionary, dir: Vector3, slot := -1, id := 0) -> void:
	if v == bystander and v != null:
		bystander.hit_by(a)
		return
	if v is Phantom:
		v.struck()
		return
	var flat := Vector3(dir.x, 0, dir.z)
	flat = flat.normalized() if flat.length() > 0.05 else -a.global_basis.z
	var lift: float = o.get("lift", 0.38)
	var knock: float = float(o.get("knock", 3.0)) * a.stat("knock")
	var h := {
		"a": a.seat, "v": v.seat, "d": float(o.get("dmg", 5.0)) * a.stat("damage"), "k": (flat * (1.0 - lift * 0.5) + Vector3.UP * lift).normalized() * knock,
		"st": float(o.get("stun", 0.24)), "melee": o.get("melee", true), "n": slot,
		"r": not o.get("melee", true) or a.global_position.distance_to(v.global_position) > 6.0,
	}
	for pair: Array in [["buff", "b"], ["hold", "h"], ["tag", "t"], ["word", "w"], ["sound", "snd"], ["flurry", "fl"], ["far", "far"], ["orbit", "o"], ["drops", "dr"], ["heal", "e"], ["tint", "tn"], ["bullet", "bu"]]:
		if o.has(pair[0]):
			h[pair[1]] = o[pair[0]]
	if o.get("fire", false) or (o.has("buff") and o.buff[0] == "burn"):
		h.f = true
	h.c = id if id != 0 or a.cast == null else a.cast.id
	if o.has("last") or o.has("more"):
		h.m = -1 if o.get("last", false) else int(o.get("more", false))
	if o.get("quiet", false): # Only takes health: no flinch, no bang.
		h.q = true
	if host():
		_judge(h)
	else:
		_ask_hit.rpc_id(1, h)


@rpc("any_peer", "call_remote", "reliable")
func _ask_hit(h: Dictionary) -> void:
	if host():
		var ok := _clean_hit(h)
		if not ok.is_empty() and _from(ok.a):
			_judge(ok)


## What another machine says it hit: only known fields, of the right kind, with sane numbers. Empty if it makes no sense.
func _clean_hit(h: Dictionary) -> Dictionary:
	if not (h.get("a") is int and h.get("v") is int and h.get("k") is Vector3 and _number(h.get("d")) and _number(h.get("st"))):
		return {}
	if by_seat(h.a) == null or by_seat(h.v) == null or h.a == h.v or not (h.k as Vector3).is_finite():
		return {}
	var out := {"a": h.a, "v": h.v, "d": clampf(h.d, 0.0, 120.0), "k": (h.k as Vector3).limit_length(80.0), "st": clampf(h.st, 0.0, 3.0),
		"melee": h.get("melee", true) == true, "fl": h.get("fl", false) == true, "q": h.get("q", false) == true, "f": h.get("f", false) == true, "dr": h.get("dr", false) == true, "bu": h.get("bu", false) == true,
		"n": clampi(h.n, -1, Intent.SLOTS.size() - 1) if h.get("n") is int else -1, "r": h.get("r", false) == true,
		"c": h.c if h.get("c") is int else 0, "m": clampi(h.m, -1, 1) if h.get("m") is int else 0}
	for key: String in ["t", "w", "snd"]:
		if h.get(key) is String:
			out[key] = (h[key] as String).left(60)
	if h.get("tn") is Color:
		out.tn = h.tn
	if _number(h.get("h")):
		out.h = clampf(h.h, 0.0, 5.0)
	if _number(h.get("far")):
		out.far = clampf(h.far, 0.0, 60.0)
	if _number(h.get("o")):
		out.o = clampf(h.o, 0.0, 150.0)
	if _number(h.get("e")):
		out.e = clampf(h.e, 0.0, 40.0)
	var b: Variant = h.get("b")
	if b is Array and b.size() >= 2 and b[0] is String and _number(b[1]):
		var fields: Dictionary = b[2] if b.size() > 2 and b[2] is Dictionary else {}
		var good := {}
		for f: Variant in fields:
			if fields[f] is bool or fields[f] is Color or fields[f] is String:
				good[f] = fields[f]
			elif _number(fields[f]):
				good[f] = clampf(fields[f], 0.0, 20.0)
		out.b = [b[0], clampf(b[1], 0.0, 30.0), good]
	return out


static func _number(x: Variant) -> bool:
	return (x is float or x is int) and is_finite(x)


## Whether the message being handled may speak for this seat: from its owner or the host.
func _from(seat: int) -> bool:
	var who := multiplayer.get_remote_sender_id()
	return by_seat(seat) != null and (who <= 1 or who == multiplayer.get_unique_id() or who == _owner_of(seat))


func is_from(seat: int) -> bool:
	return _from(seat)


## Host: out, whatever protects them. It counts for whoever hurt them last in this life.
func punish(v: Fighter, vel := Vector3.UP * 9.0) -> void:
	if host() and v.alive() and phase == Phase.FIGHT:
		set_health.rpc(v.seat, 0.0)
		_ko(v.seat, v.last_hit_by if v.last_hit_by != v.seat else -1, vel, "child")


## Host: somebody's own doing. It hurts like a hit, but nobody gets anything for it, except the knockout: that is for whoever hit them last
## in this life.
## more: fields of the finished hit, like "w" (word), "tn" (colour) or "q" (only takes health).
func harm(v: Fighter, dmg: float, more := {}) -> void:
	if host():
		_judge({"a": -1, "v": v.seat, "d": dmg, "k": Vector3.UP * 2.0, "st": 0.1, "melee": false, "n": 0, "r": true, "snd": "", "own": true}.merged(more, true))


static func _taken(h: Dictionary, v: Fighter) -> float:
	var theirs: bool = h.a >= 0 and h.a != h.v and h.get("how", "") != "map"
	return v.stat("taken") * (v.def.takes(v) if theirs else 1.0)


## Host: what a hit really does.
func _judge(h: Dictionary) -> void:
	var v := by_seat(h.v)
	if v == null or not v.alive() or (v.safe > 0.0 and h.get("t", "") != "venged") or phase != Phase.FIGHT or not (h.k as Vector3).is_finite():
		return
	if v.shut_in() >= 0 and h.get("t", "") != "venged" and (h.a != v.shut_in() or h.get("how", "") == "map"): # Nobody and nothing else gets at them.
		return
	if h.get("f", false):
		h.d *= v.stat("fire")
	if v.flag("stopped"):
		_keep(h)
		return
	if v.flag("parry") and h.a >= 0 and h.a != h.v and not (h.get("q", false) or h.has("kept") or h.get("t", "") in ["parried", "venged"] or h.get("how", "") == "map"):
		_parry(h, v)
		return
	if h.get("bu", false) and v.flag("deflects") and h.a >= 0 and h.a != h.v:
		_deflect(h, v)
		return
	if loot and not loot.sharpen(h, v):
		return
	var d: float = h.d * (1.0 if h.has("paid") else _taken(h, v))
	if d > 0.0:
		d = v.def.endures(v, h, d)
	var knock: Vector3 = h.k
	var weight := _weigh(h, v)
	var launch := weight == Blow.LAUNCH
	if v.ulting() or v.flag("anchored"):
		h.erase("h") # Nobody grabs somebody out of their ultimate.
	var lost := loot.soak(v, d) if loot else d
	var shield := v.shield()
	if shield > 0.0 and lost > 0.0: # It goes first. Everybody is told what is left of it.
		h.sh = maxf(shield - lost, 0.0)
		lost = maxf(lost - shield, 0.0)
	var hp := maxf(v.health - lost, 0.0)
	if h.has("e") and hp > 0.0: # A hit that does them good.
		hp = maxf(hp, minf(hp + float(h.e), v.def.most(v)))
	var by: int = v.last_hit_by if h.get("own", false) else h.a # Who gets it if this is the end of them.
	if hp <= 0.0 and _denied(v, by): # Not dead yet, and nothing moves them.
		hp = 1.0
		knock = Vector3.ZERO
		launch = false
	var missing := 1.0 - hp / v.whole()
	if hp <= 0.0 and knock.length() >= 10.0: # The last blow: as far as it goes.
		launch = true
	if launch:
		knock *= (1.0 + (1.2 if hp <= 0.0 else 0.8) * missing) / v.def.heft()
		if hp <= 0.0:
			knock = knock.normalized() * maxf(knock.length() * 1.35, 30.0)
		knock = knock.limit_length(h.get("far", 46.0)) # "far": a move that may throw people harder than anything else.
	elif hp <= 0.0:
		knock = (knock.normalized() + Vector3.UP * 0.5).normalized() * 28.0
		launch = true
	if hp > 0.0: # Heavy on their feet, but not for the blow that ends it.
		knock *= v.stat("push")
	if hp <= 0.0 and h.get("o", 0.0) > 0.0: # "orbit": whoever this kills is gone, up and away at this speed.
		var away := Vector3(knock.x, 0, knock.z)
		away = away.normalized() if away.length() > 0.5 else Vector3.ZERO
		knock = (away + Vector3.UP * 1.1).normalized() * float(h.o)
		launch = true
	if hp <= 0.0 and h.get("dr", false): # "drops": whoever this kills falls down where they are.
		knock = Vector3.ZERO
		launch = false
	if weight == Blow.STAGGER and not launch:
		if knock.length() >= 10.0:
			h.g = true
		if h.n != 3 and h.a >= 0:
			_steady[h.v] = clock + h.st + STEADY
		knock = knock.limit_length(SHOVE)
	h.z = weight == Blow.LIGHT and not launch
	h.d = d
	h.hp = hp
	h.k = knock
	h.l = launch
	h.s = clampf(0.035 + d * 0.0055, 0.03, 0.16) if h.get("melee", true) else 0.02
	if h.get("q", false):
		h.s = 0.0
	if hp <= 0.0:
		h.s = 0.2
	if h.a >= 0:
		dealt[h.a] += d
		for part: Array in (h.cs.values() if h.has("cs") else [[h.a, 1.0]]):
			_blow(v, part[0], minf(lost, v.health) * float(part[1]))
	apply_hit.rpc(h)
	if hp <= 0.0:
		_ko(h.v, by, knock, h.get("how", "hit"))
	_avenge(h, v)
	if loot:
		loot.landed(h, v, d)


enum Blow { LIGHT, STAGGER, LAUNCH }

const LAUNCHES := 16.0 ## A special move with this much knock sends people flying. Ultimates, throws and the map need only 10.
const SHOVE := 9.0 ## m/s: the most a stagger pushes.
const STEADY := 0.8 ## Seconds after a stagger in which nothing staggers them again.


## Host: how much a hit does to what somebody is doing. LIGHT: nothing, it only hurts. STAGGER: a short shove that ends light moves.
## LAUNCH: off their feet. A blow that knocks somebody out always launches, whatever this says.
func _weigh(h: Dictionary, v: Fighter) -> Blow:
	var slot: int = h.get_or_add("n", -1)
	var far: bool = h.get("r", not h.get("melee", true)) and h.get("how", "") != "map"
	var knock := (h.k as Vector3).length()
	if v.ulting() and not h.get("x", false):
		return Blow.LIGHT
	if (v.flag("anchored") or v.flag("braced")) and v.state != Fighter.S.HELD:
		return Blow.LIGHT
	if v.state == Fighter.S.HELD: # Thrown.
		return Blow.LAUNCH if knock >= 10.0 else Blow.STAGGER
	if slot == 0: # Basic attacks never launch, and shots don't even make anybody flinch.
		return Blow.LIGHT if far or knock < 10.0 or clock < _steady.get(h.v, 0.0) else Blow.STAGGER
	if knock >= (LAUNCHES if slot > 0 and slot != 3 else 10.0):
		return Blow.LAUNCH
	if slot == 3:
		return Blow.STAGGER
	if knock < 10.0 and (far if slot < 0 else float(h.st) < 0.35): # Many small hits, unless a move is made to stun.
		return Blow.LIGHT
	return Blow.LIGHT if clock < _steady.get(h.v, 0.0) else Blow.STAGGER


## Host: whether somebody refuses to be knocked out just now (see FighterDef.last_stand).
func _denied(v: Fighter, by: int) -> bool:
	if v.flag("deathless"):
		return true
	if phase != Phase.FIGHT:
		return false
	if not v.def.last_stand(v):
		return loot != null and loot.rescue(v)
	v.mem.killer = by
	tell.rpc(v.seat, "last_stand", v.global_position, Vector3.ZERO)
	return true


## Host: the end of a last stand. It counts for whoever would have had the knockout in the first place.
func expire(v: Fighter) -> void:
	if host() and v.alive():
		set_health.rpc(v.seat, 0.0)
		_ko(v.seat, int(v.mem.get("killer", -1)), Vector3.UP * 4.0, "heart")


## Host: a hit on somebody with "parry". It does nothing to them, and whoever sent it gets it back, harder than it came. What keeps
## hitting (a beam, a puddle) is only answered now and then.
func _parry(h: Dictionary, v: Fighter) -> void:
	var a := by_seat(h.a)
	var last: Dictionary = v.mem.get_or_add("parried", {})
	if a == null or not a.alive() or clock - float(last.get(h.a, -9.0)) < 0.8:
		return
	last[h.a] = clock
	var way := (a.global_position - v.global_position) * Vector3(1, 0, 1)
	if way.length() < 0.2:
		way = -(h.k as Vector3) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.05 else v.global_basis.z
	_judge({"a": h.v, "v": h.a, "d": clampf(h.d * 1.2, 9.0, 60.0), "k": (way * 0.85 + Vector3.UP * 0.5).normalized() * maxf((h.k as Vector3).length() * 1.25, 21.0),
		"st": 0.3, "melee": true, "fl": true, "t": "parried"})


## Host: a bullet that needs no time to get there ("bullet" in Cast) on somebody with "deflects". It goes back to whoever fired it, unless
## there is a wall in between by now. Shots that fly are turned round on their way (see Shot._touch).
func _deflect(h: Dictionary, v: Fighter) -> void:
	var a := by_seat(h.a)
	tell.rpc(h.v, "deflected", v.center(), a.center())
	if a.alive() and not wall_between(v.center(), a.center()):
		_judge({"a": h.v, "v": h.a, "d": clampf(h.d * 1.2, 0.0, 60.0), "k": (a.center() - v.center()).normalized() * (h.k as Vector3).length(), "st": h.st,
			"melee": false, "r": true, "n": h.get("n", -1), "t": "deflected", "dr": h.get("dr", false)})


const VENGEANCE_FOR := 8.0 ## Seconds after Vengeance in which an attack it caught is still given back; a move that goes on longer than that, until it is over.
const VENGEANCE_KNOCK := Vector2(10.5, 42.0) ## How hard the least and the most damage throws them, in m/s.
const VENGEANCE := Vector2(9.0, 60.0) ## The least and the most damage that comes back for one attack.


## Host: somebody has Vengeance up (a buff with "vengeance"). It is short, and many attacks go on long after it, so every attack that gets to
## them while it is up is remembered, and all it does later comes back as well. What only gets there afterwards is not: that was too early.
## Hits are noted in _avenge and _keep; here is what has hold of them without hitting: hands, shots stuck in them, a room to themselves.
func _catch(v: Fighter) -> void:
	for a in enemies(v):
		if a.cast and _has_hold(a, v):
			_note(v, a.seat, a.cast.id)
	for s: Shot in shots.values():
		if s.host == v and s.owner_f != v and is_instance_valid(s.owner_f):
			_note(v, s.owner_f.seat, s.cast.id)


func _note(v: Fighter, a: int, id: int) -> void:
	var all: Dictionary = _caught.get_or_add(v.seat, {})
	var one: Dictionary = all.get_or_add(id, {"a": a, "sum": 0.0, "paid": 0.0, "wait": false, "seen": 0.0, "until": 0.0})
	one.until = clock + VENGEANCE_FOR


## Host: what a caught attack does to them, it does to whoever sent it, at once and however far away they are. In full, also when Vengeance
## softened the blow. It throws them back, the harder the more it is. An ultimate goes on, but they are shoved (see Fighter.take).
## An attack that hits many times is paid back in one blow, with its last hit.
func _avenge(h: Dictionary, v: Fighter) -> void:
	if h.a < 0 or h.a == h.v or h.get("t", "") == "venged" or h.get("how", "") == "map":
		return
	var shares: Dictionary = h.get("cs", {h.get("c", 0): [h.a, 1.0]}) # "cs": many attacks in one, see _let_go.
	var up := v.flag("vengeance")
	for id: int in shares:
		var a := by_seat(shares[id][0])
		if up:
			_note(v, a.seat, id)
		var one: Dictionary = _caught.get(h.v, {}).get(id, {})
		if one.is_empty() or one.a != a.seat or one.until < clock:
			continue
		one.sum += h.d * float(shares[id][1]) / (float(v.buffs.guard.fields.get("taken", 1.0)) if up else 1.0)
		one.seen = clock
		one.wait = _more(h, a, v, id)
		_pay(h.v, one)


const LULL := 0.6 ## Seconds without a hit after which an attack that hits many times is taken to be over.


## Whether an attack goes on hitting after this hit. Moves say so: all but the last of many hits are "flurry" or "quiet", or have "more"
## (see Cast). Otherwise it does while it has hold of him or sticks in him.
func _more(h: Dictionary, a: Fighter, v: Fighter, id: int) -> bool:
	if h.get("kept", false) or h.get("m", 0) < 0:
		return false
	return (h.get("m", 0) > 0 or h.get("fl", false) or h.get("q", false) or _has_hold(a, v) or _sticks(v, id)) and _goes_on(a, v, id, 0.0)


## Whether anything of an attack that is not over yet can still get at him, so long after its last hit.
func _goes_on(a: Fighter, v: Fighter, id: int, quiet: float) -> bool:
	if _has_hold(a, v) or _sticks(v, id):
		return true
	for s: Shot in shots.values():
		if s.cast.id == id and (quiet < LULL or s.o.get("pierce", false)): # It may come back.
			return true
	if quiet >= LULL:
		return false
	return (a.cast != null and a.cast.id == id) or things.values().any(func(t: Thing) -> bool: return t.cast.id == id)


func _sticks(v: Fighter, id: int) -> bool:
	return shots.values().any(func(s: Shot) -> bool: return s.host == v and s.cast.id == id)


## Whether v is in a's hands, or alone in a room with them.
func _has_hold(a: Fighter, v: Fighter) -> bool:
	return v.alive() and ((v.state == Fighter.S.HELD and v.held_by == a) or v.shut_in() == a.seat)


## Host: gives back what is still owed for an attack. Nobody gets out of it by being out of reach for a moment.
func _pay(seat: int, one: Dictionary) -> void:
	var a := by_seat(one.a)
	var due := clampf(one.sum, VENGEANCE.x, VENGEANCE.y) - float(one.paid)
	if one.wait or one.sum <= 0.0 or due <= 0.0 or not a.alive():
		return
	var way := (a.global_position - by_seat(seat).global_position) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.05 else by_seat(seat).global_basis.z
	var hard := remap(due, VENGEANCE.x, VENGEANCE.y, VENGEANCE_KNOCK.x, VENGEANCE_KNOCK.y) if due >= VENGEANCE.x else VENGEANCE_KNOCK.x * due / VENGEANCE.x
	var k := (way + Vector3.UP * 0.4).normalized() * hard
	one.paid += due
	# An ultimate that has only its last moments left is as good as over: then it doesn't keep them on their feet.
	var spent := a.ulting() and a.cast.move.duration - a.cast.t < 0.65
	_judge({"x": spent, "a": seat, "v": a.seat, "d": due, "k": k, "st": 0.0, "melee": false, "r": true, "fl": true, "t": "venged"})


## Host: a hit on somebody time stands still for. Nothing happens to them yet; damage and knockback pile up.
func _keep(h: Dictionary) -> void:
	var v := by_seat(h.v)
	if v.flag("vengeance") and h.a >= 0 and h.a != h.v:
		_note(v, h.a, h.get("c", 0))
	var k: Dictionary = _kept.get_or_add(h.v, {"d": 0.0, "way": Vector3.ZERO, "far": 0.0, "last": Vector3.UP, "st": 0.0, "by": {}, "cs": {}, "a": -1, "dr": true})
	var knock: Vector3 = h.k
	k.d += h.d
	k.way += knock
	k.far += knock.length()
	if knock.length() > 0.1:
		k.last = knock.normalized()
	k.st = maxf(k.st, h.st)
	k.dr = k.dr and h.get("dr", false) # Only if nothing else hit them meanwhile.
	if h.a >= 0:
		k.a = h.a
		k.by[h.a] = float(k.by.get(h.a, 0.0)) + h.d
		var share: Array = k.cs.get_or_add(h.get("c", 0), [h.a, 0.0])
		share[1] += h.d
	for key: String in ["b", "t", "w", "o"]: # Of these the last one counts.
		if h.has(key):
			k[key] = h[key]
	var weight := _weigh(h, v)
	var show := {"a": h.a, "v": h.v, "k": knock, "d": h.d * _taken(h, v), "melee": h.get("melee", true), "q": h.get("q", false), "l": weight == Blow.LAUNCH, "g": weight == Blow.STAGGER and knock.length() >= 10.0, "held": true}
	for key: String in ["t", "w", "snd"]:
		if h.has(key):
			show[key] = h[key]
	show_kept.rpc(show)


## Host: time goes on, and everything lands at once.
func _let_go(seat: int) -> void:
	var k: Dictionary = _kept[seat]
	_kept.erase(seat)
	# Blows from all sides don't cancel out: the strength adds up, and the sum of them gives the direction.
	var way: Vector3 = k.way
	var h := {"a": k.a, "v": seat, "d": k.d, "k": (way.normalized() if way.length() > 0.5 else k.last as Vector3) * float(k.far), "st": k.st, "melee": true, "fl": true, "kept": true, "dr": k.dr}
	for key: String in ["b", "t", "w", "o"]:
		if k.has(key):
			h[key] = k[key]
	if k.d > 0.0:
		h.cs = {}
		for id: int in k.cs:
			h.cs[id] = [k.cs[id][0], k.cs[id][1] / k.d]
	var before := dealt.duplicate()
	_judge(h)
	if k.a >= 0 and k.d > 0.0: # Everybody gets their own share of the damage.
		var all: float = dealt[k.a] - before[k.a]
		dealt[k.a] = before[k.a]
		for a: int in k.by:
			dealt[a] += all * float(k.by[a]) / float(k.d)


## Host: hits that wait are dropped.
func forget_kept() -> void:
	_kept.clear()
	_caught.clear()


## A blow on somebody standing still in time: seen, heard and felt like any other, but nothing happens to them yet.
@rpc("authority", "call_local", "reliable")
func show_kept(h: Dictionary) -> void:
	var v := by_seat(h.v)
	var a := by_seat(h.a)
	if v == null:
		return
	fx.hit(v, a, h)
	if not h.q:
		v.body.flash(Color.WHITE if h.l else Color(1, 0.8, 0.7), 1.0)
	if a:
		a.def.struck(a, v, h.get("t", ""))
		if h.melee and not h.q and a.cast:
			a.freeze = maxf(a.freeze, clampf(0.035 + h.d * 0.0055, 0.03, 0.16) * 0.85)
	for w: Variant in views:
		w.on_hit(h)


@rpc("authority", "call_local", "reliable")
func apply_hit(h: Dictionary) -> void:
	var v := by_seat(h.v)
	if v == null:
		return
	v.take(h)
	fx.hit(v, by_seat(h.a), h)
	for w: Variant in views:
		w.on_hit(h)


## Attacks on loose props, shots that can be hit back, and breakable things. Owner's machine only. True if it hit any.
func whack(f: Fighter, at: Vector3, reach: float, o: Dictionary) -> bool:
	var any := false
	var dir: Vector3 = o.get("dir", f.aim())
	for i in loose.size():
		if loose[i].ready_to_fly() and loose[i].global_position.distance_to(at) < reach + 0.7:
			throw_prop.rpc(i, f.seat, dir.normalized())
			any = true
	for t: Thing in things.values():
		if t.health > 0.0 and (t.cast.f != f or t.o.get("wild", false)) and t.mem.get("on") != f and t.global_position.distance_to(at) < reach + float(t.o.get("wide", 0.6)):
			hurt_thing.rpc(t.key, float(o.get("dmg", 5.0)))
			any = true
	if not o.get("from_shot", false):
		for s: Shot in shots.values():
			if s.o.get("bat", false) and s.owner_f != f and s.global_position.distance_to(at) < reach + 0.8:
				bat_shot.rpc(s.key, f.seat, f.aim())
		if f.pad and not o.get("ram", false):
			map.struck(f, at, reach)
	return any


# --- The jukebox's song ----------------------------------------------------------------------------------------------
# Everybody hears the same place in the song at the same moment. The match clock is not good enough for that: on every other machine it is
# behind by as long as the line takes. So each one works out what the host's stopwatch says, and the host says when a song begins on it.

const TUNE_LEAD := 0.3 ## Seconds until a chosen song begins, so that it has reached everybody by then.


## The host's stopwatch, in seconds. It runs on whatever happens in the fight.
func host_now() -> float:
	return Time.get_ticks_usec() * 0.000001 + _watch


@rpc("any_peer", "call_remote", "unreliable")
func _ask_watch(mine: int) -> void:
	if host():
		_tell_watch.rpc_id(multiplayer.get_remote_sender_id(), mine, Time.get_ticks_usec())


## The answer that was quickest there and back is the best one: half of that time is how old it is.
@rpc("authority", "call_remote", "unreliable")
func _tell_watch(mine: int, theirs: int) -> void:
	var now := Time.get_ticks_usec()
	_watches.append([now - mine, (theirs - now + (now - mine) / 2) * 0.000001])
	if _watches.size() > 12:
		_watches.pop_front()
	var best := _watches[0]
	for w in _watches:
		if w[0] < best[0]:
			best = w
	_watch = best[1]


## Only asked for: the host decides, so two who choose at once don't leave everybody with a different song.
func choose_tune(f: Fighter, file: String) -> void:
	_ask_tune.rpc_id(1, f.seat, file)


@rpc("any_peer", "call_local", "reliable")
func _ask_tune(seat: int, file: String) -> void:
	if host() and _from(seat) and phase == Phase.FIGHT and map.jukebox.is_finite() and Tunes.find(file) >= 0:
		play_tune.rpc(seat, file, host_now() + (TUNE_LEAD if multiplayer.get_peers().size() > 0 else 0.0))


@rpc("authority", "call_local", "reliable")
func play_tune(seat: int, file: String, from: float) -> void:
	var i := Tunes.find(file)
	if phase == Phase.OVER or i < 0:
		return
	tune = file
	tune_from = from
	map.tune_changed()
	tune_chosen.emit(by_seat(seat), Tunes.all()[i].title)


func _keep_tune(dt: float) -> void:
	if not map.jukebox.is_finite():
		return
	var online := multiplayer.get_peers().size() > 0
	if online and not host():
		_watch_wait -= dt
		if _watch_wait <= 0.0:
			_watch_wait = 0.25 if _watches.size() < 8 else 1.0
			_ask_watch.rpc_id(1, Time.get_ticks_usec())
	var on := host_now() - tune_from
	if tune == "" or on < 0.0:
		return
	if Sfx.tune != tune:
		Sfx.play_tune(tune, on)
		_tune_on = 0.0
	elif online: # Alone nobody has to agree, and a pause doesn't stop the song.
		_tune_on += dt
		if _tune_on > 0.2: # Then it is known how late the sound card really was, and it is put right once, before anybody is into the song.
			Sfx.keep_time(tune, on, 0.02 if _tune_on < 1.0 else 0.12)


## Hurt by the map: from the host only. more: other fields of a hit, see _clean_hit.
func map_hit(v: Fighter, dmg: float, knock: Vector3, word := "", more := {}) -> void:
	if host() and v.alive() and not v.untouchable():
		var h := {"a": v.last_hit_by if clock - v.last_hit_time < 6.0 else -1, "v": v.seat, "d": dmg, "k": knock, "st": 0.3, "melee": false, "how": "map", "fl": true}
		h.merge(more, true)
		if word != "":
			h.w = word
		_judge(h)


func report_splat(f: Fighter, at: Vector3, n: Vector3, speed: float) -> void:
	_splat.rpc_id(1, f.seat, at, n, speed)


@rpc("any_peer", "call_local", "reliable")
func _splat(seat: int, at: Vector3, n: Vector3, speed: float) -> void:
	var v := by_seat(seat)
	if not host() or not _from(seat) or not v.alive() or phase != Phase.FIGHT or not (at.is_finite() and n.is_finite()):
		return
	n = n.limit_length(1.0)
	speed = clampf(speed, 0.0, 60.0)
	var hurt := 14.0 if v.has_buff("starred") else 6.0 # Flying as one of Dedede's stars, it hurts more.
	if v.has_buff("reeling") and not v.buffs.reeling.get("splat", false): # Once.
		hurt = float(v.buffs.reeling.fields.get("splat", hurt))
	show_splat.rpc(seat, at, n, speed)
	var by := v.last_hit_by if clock - v.last_hit_time < 6.0 else -1
	hurt = v.def.endures(v, {"a": by, "v": seat, "how": "wall"}, hurt)
	var hp := maxf(v.health - hurt, 0.0)
	if hp <= 0.0 and _denied(v, by):
		hp = 1.0
	set_health.rpc(seat, hp)
	if hp <= 0.0:
		_ko(seat, by, n * 12.0 + Vector3.UP * 10.0, "wall")


@rpc("authority", "call_local", "reliable")
func show_splat(seat: int, at: Vector3, n: Vector3, speed: float) -> void:
	var v := by_seat(seat)
	if v:
		v.unbuff("starred")
		if v.has_buff("reeling"):
			v.buffs.reeling.splat = true
		v.freeze = 0.12
		v.body.squash(-0.35)
		fx.splat(at, n, speed)
		for w: Variant in views:
			w.shake_at(at, 0.5)


@rpc("authority", "call_local", "reliable")
func set_health(seat: int, hp: float) -> void:
	by_seat(seat).health = hp


# --- Knockouts -------------------------------------------------------------------------------------------------------

func report_fall(f: Fighter) -> void:
	if f.alive() and not f.mem.get("fell", false):
		f.mem.fell = true
		_fell.rpc_id(1, f.seat)


@rpc("any_peer", "call_local", "reliable")
func _fell(seat: int) -> void:
	var v := by_seat(seat)
	if host() and _from(seat) and v.alive():
		var by := v.last_hit_by if clock - v.last_hit_time < 6.0 else -1
		if _denied(v, by): # Back up they come.
			if loot:
				loot.rescued_at(seat, _best_spawn(seat))
			tell.rpc(seat, "back_up", _best_spawn(seat), Vector3.ZERO)
			return
		_ko(seat, by, Vector3.ZERO, "fall")


func _ko(seat: int, by: int, vel: Vector3, how: String) -> void:
	if phase != Phase.FIGHT:
		return
	falls[seat] += 1
	if by >= 0 and by != seat and Game.rules.mode != Game.Mode.KING:
		scores[by] += 1
	lives[seat] -= 1
	var robbed := _robbed(seat, by, how)
	_blows = _blows.filter(func(o: Array) -> bool: return o[1] != seat and o[2] != seat)
	_low.erase(seat)
	knocked.rpc(seat, by, vel, how, scores, lives, falls)
	if robbed >= 0:
		steal.rpc(by, robbed, seat)
	if loot:
		loot.killed(by, by_seat(seat))
	if Game.rules.mode != Game.Mode.LAST_CALL or lives[seat] > 0:
		_back[seat] = RESPAWN
	elif _standing().size() <= 1:
		_finish()


const LOW := 0.15 ## Of their whole health: whoever is down to this is as good as beaten, and whoever joins in only now steals the kill.
const STILL := 5.0 ## Seconds without a hit between two people until their fight is over.
const OUTSIDE := 10.0 ## Seconds somebody must have kept out of a fight to be no part of it.
const WORK := 0.2 ## Of the victim's whole health: somebody who did less than this in the fight has no claim to the kill.
const COMFORT := 30.0 ## Percent of an ultimate for whoever was robbed.
var _blows: Array[Array] = [] ## Host: [when, by whom, on whom, how much], oldest first. Those of a life end with it.
var _low := {} ## Host: seat -> since when they have been down to LOW.


func _blow(v: Fighter, by: int, d: float) -> void:
	if by >= 0 and by != v.seat and d > 0.0:
		_blows.append([clock, by, v.seat, d])
		while clock - _blows[0][0] > 60.0:
			_blows.pop_front()


## Host, each tick and not at the hit itself: the blow that brings somebody down to it is still part of the fight.
func _watch_low() -> void:
	for f in fighters:
		if not f.alive() or f.health > LOW * f.whole():
			_low.erase(f.seat)
		elif not _low.has(f.seat):
			_low[f.seat] = clock


## Host: from whom this knockout was stolen, -1 if from nobody. It is stolen if others are in the middle of a fight with the victim, who has
## hardly any health left, and somebody who had no part in it comes in and ends it. Whoever has already lost to the victim has no claim.
func _robbed(seat: int, by: int, how: String) -> int:
	if by < 0 or by == seat or how in ["nuke", "child", "heart", "car"] or not _low.has(seat):
		return -1
	var last := {} # Who fights with the victim -> when the two hit each other, going back in time from now.
	var over := {} # Whose older blows belong to another fight.
	var did := {}
	for i in range(_blows.size() - 1, -1, -1):
		var o: Array = _blows[i]
		if o[1] != seat and o[2] != seat:
			continue
		var foe: int = o[1] if o[2] == seat else o[2]
		if float(last.get(foe, clock)) - o[0] > STILL:
			over[foe] = true
		if foe == by or over.has(foe) or not by_seat(foe).alive():
			continue
		last[foe] = o[0]
		if o[1] == foe:
			did[foe] = float(did.get(foe, 0.0)) + o[3]
	var best := -1
	for a: int in did:
		if did[a] >= WORK * by_seat(seat).whole() and (best < 0 or did[a] > did[best]):
			best = a
	if best < 0:
		return -1
	for o in _blows: # Did they have a part in it before the victim was that low?
		if clock - o[0] <= OUTSIDE and o[0] < _low[seat] and ((o[1] == by and (o[2] == seat or last.has(o[2]))) or (o[2] == by and (o[1] == seat or last.has(o[1])))):
			return -1
	return best


## Every machine: everybody gets to know, and whoever was robbed gets something for it.
@rpc("authority", "call_local", "reliable")
func steal(by: int, robbed: int, seat: int) -> void:
	var thief := by_seat(by)
	var poor := by_seat(robbed)
	var v := by_seat(seat)
	if thief == null or poor == null or v == null:
		return
	var before := poor.ult
	poor.ult = minf(poor.ult + COMFORT, 100.0)
	if before < 100.0 and poor.ult >= 100.0 and poor.pad:
		Sfx.ui("ult_ready")
	stolen.emit(thief, poor, v)


const NUKED := 170.0 ## m/s: how fast a nuke throws everybody out of the map, in flames (see Fx._into_orbit).


## Host: the end of everybody, whatever protects them. Those on other sides first, so that it still counts for whoever did it.
func wipe_out(by: Fighter, at: Vector3) -> void:
	if not host() or phase != Phase.FIGHT:
		return
	var foes := fighters.filter(func(v: Fighter) -> bool: return v != by and (by.team < 0 or v.team != by.team))
	for v: Fighter in foes + fighters.filter(func(v: Fighter) -> bool: return v not in foes and v != by) + [by]:
		if not v.alive():
			continue
		var away := (v.global_position - at) * Vector3(1, 0, 1)
		away = away.normalized() if away.length() > 0.3 else Basis(Vector3.UP, randf() * TAU) * Vector3.FORWARD
		if v in foes:
			dealt[by.seat] += v.health
		set_health.rpc(v.seat, 0.0)
		_ko(v.seat, by.seat if v in foes else -1, (away + Vector3.UP * 0.9).normalized() * NUKED, "nuke")


func _standing() -> Array:
	return range(fighters.size()).filter(func(i: int) -> bool: return lives[i] > 0)


@rpc("authority", "call_local", "reliable")
func knocked(seat: int, by: int, vel: Vector3, how: String, scores_: Array, lives_: Array, falls_: Array) -> void:
	var v := by_seat(seat)
	var a := by_seat(by)
	scores.assign(scores_)
	lives.assign(lives_)
	falls.assign(falls_)
	v.die(vel, how)
	if loot:
		loot.lose(seat)
	fx.knockout(v, how)
	streak[seat] = 0
	if a and a != v:
		if a.alive(): # What he left behind may go on without him, but that is not this life any more.
			streak[by] += 1
		if a.def.brags(a, streak[by]):
			Sfx.voice(a, a.def.id, "kill")
	knocked_out.emit(v, a, how)


## Every machine: takes away whatever somebody has left in the world that could still hit people, and what sticks to them.
func call_off(f: Fighter) -> void:
	_kept.erase(f.seat)
	_steady.erase(f.seat)
	for all: Dictionary in _caught.values(): # A new life owes nothing.
		for id: int in all.keys():
			if all[id].a == f.seat:
				all.erase(id)
	for t: Thing in things.values():
		if t.cast.f == f and not t.o.get("stays", false):
			t.call_off()
	for s: Shot in shots.values():
		if s.owner_f == f or (is_instance_valid(s.host) and f.is_ancestor_of(s.host)):
			s.call_off()
	for n in fx.get_children():
		if n.has_meta("warns_of") and n.get_meta("warns_of") == f:
			n.queue_free()


@rpc("authority", "call_local", "reliable")
func respawn(seat: int, at: Vector3, yaw: float) -> void:
	var v := by_seat(seat)
	var roof := ray(at + Vector3.UP * 0.5, at + Vector3.UP * (3.7 + v.def.height))
	v.spawn(at + Vector3.UP * (3.5 if roof.is_empty() else maxf(roof.position.y - at.y - v.def.height - 0.2, 0.0)), yaw)
	fx.arrive(at, v.color())


func _best_spawn(seat: int) -> Vector3:
	var others: Array = []
	for v in fighters:
		if v.alive() and v.seat != seat:
			others.append([v.global_position, _mates(seat, v.seat)])
	if map.fixed:
		return _best_fixed(others)
	if not map.sections.is_empty():
		return _rejoin(others)
	return _choose(others, null)


## The wide maps' way: anywhere far enough from everybody, but not so far that nobody finds anybody, and not where somebody just came back.
func _choose(others: Array, dice: RandomNumberGenerator) -> Vector3:
	var best := 0
	var most := -INF
	for i in map.spawns.size():
		var s := map.spawns[i]
		var near := INF
		for o: Array in others:
			near = minf(near, s.distance_to(o[0]) * (2.0 if o[1] else 1.0)) # Friends may be closer.
		var score := minf(near, _apart())
		if near < 2.0: # Somebody stands there.
			score -= 99.0
		if near < INF:
			score -= maxf(near - FAR, 0.0) * 0.5
		if Game.rules.mode == Game.Mode.KING and not map.king_spots.is_empty():
			score -= maxf(s.distance_to(map.king_spots[king_spot]) - FAR, 0.0) * 0.5
		score -= 9.0 * maxf(1.0 - (clock - float(_used.get(i, -INF))) / 25.0, 0.0)
		score += (dice.randf() if dice else randf()) * 6.0
		if score > most:
			most = score
			best = i
	if dice == null:
		_used[best] = clock
	return map.spawns[best]


func _apart() -> float:
	return clampf(map.size * APART, 8.0, 24.0)


func _best_fixed(others: Array) -> Vector3:
	var best := map.spawns[0]
	var score := -1.0
	for s in map.spawns:
		var near := 99.0
		for o: Array in others:
			near = minf(near, s.distance_to(o[0]))
		near = minf(near, 18.0) + randf() * 4.0
		if near > score:
			score = near
			best = s
	return best


func _mates(a: int, b: int) -> bool:
	return Game.rules.mode == Game.Mode.TEAMS and Game.seats[a].team == Game.seats[b].team


## Where everybody begins. Different in each match, but the same on every machine: the host draws the number.
func _starts(draw: int, people: int) -> Array[Vector3]:
	var best: Array[Vector3] = []
	if map.fixed:
		for i in people:
			best.append(map.spawns[i % map.spawns.size()])
		return best
	if not map.sections.is_empty():
		return _gather(draw, people)
	var dice := RandomNumberGenerator.new()
	dice.seed = draw
	var most := -1.0
	for n in 14: # The first way to spread them that leaves everybody enough room, or else the best of these.
		var out: Array[Vector3] = []
		var room := _apart()
		for i in people:
			var others := range(out.size()).map(func(k: int) -> Array: return [out[k], _mates(i, k)])
			out.append(_choose(others, dice))
			for o: Array in others:
				room = minf(room, out[i].distance_to(o[0]) * (2.0 if o[1] else 1.0))
		if room > most:
			most = room
			best = out
		if room >= _apart() * (0.95 - n * 0.03):
			break
	return best


## Maps with sections: how far the next person is at the start and after coming back. The more people, the more room.
static func _gap(people: int) -> float:
	return lerpf(14.0, 24.0, clampf((people - 2) / 6.0, 0.0, 1.0))


## Everybody begins in one section of a very large map, each about as far from the next as _gap says. The spotlight stays in that section, and the
## drinks can be anywhere. Like _starts the same on every machine.
func _gather(draw: int, people: int) -> Array[Vector3]:
	var dice := RandomNumberGenerator.new()
	dice.seed = draw
	var hub: int = map.sections[dice.randi() % map.sections.size()]
	var section: Array = [hub] + map.ways[hub]
	var gap := _gap(people)
	var best: Array[Vector3] = []
	var least := INF
	for n in 12: # The best of some ways to do it.
		var taken: Array[int] = [section[0 if n == 0 else dice.randi() % section.size()]]
		var out: Array[Vector3] = [map.spawns[taken[0]]]
		var off := 0.0
		while out.size() < people:
			var mid: Vector3 = out.reduce(func(s: Vector3, p: Vector3) -> Vector3: return s + p, Vector3.ZERO) / out.size()
			var pick := hub
			var next := INF
			var score := INF
			for k: int in section:
				var p := map.spawns[k]
				var near := INF
				var by := 0
				for i in out.size():
					var d := p.distance_to(out[i]) * (2.0 if _mates(i, out.size()) else 1.0) # Friends may be closer.
					if d < near:
						near = d
						by = taken[i]
				var s := (0.0 if map.ways[by].has(k) else 30.0) + absf(near - gap) * (3.0 if near < gap else 1.0) + p.distance_to(mid) * 0.3 + dice.randf() * 3.0 + (999.0 if taken.has(k) else 0.0)
				if s < score:
					score = s
					pick = k
					next = near
			off = maxf(off, absf(next - gap))
			taken.append(pick)
			out.append(map.spawns[pick])
		if off < least:
			least = off
			best = out
	map.middle = best.reduce(func(s: Vector3, p: Vector3) -> Vector3: return s + p, Vector3.ZERO) / best.size()
	map.drink_spots = map.spawns
	var lit: Array[Vector3] = [map.spawns[section[0]]]
	for k: int in section:
		if lit.size() < 3 and lit.all(func(q: Vector3) -> bool: return q.distance_to(map.spawns[k]) > 18.0):
			lit.append(map.spawns[k])
	map.king_spots = lit
	return best


## Maps with sections: near somebody, as far as at the start, where one can walk to them without a long way round.
func _rejoin(others: Array) -> Vector3:
	var gap := _gap(fighters.size())
	var by: Vector3 = others.pick_random()[0] if not others.is_empty() else map.middle
	if Game.rules.mode == Game.Mode.KING and not map.king_spots.is_empty():
		by = map.king_spots[king_spot]
	var at := _spawn_by(by) # Looking for the way itself takes too long on so large a map.
	var best := at
	var least := INF
	for i: int in map.ways[at]:
		var near := INF if not others.is_empty() else map.spawns[i].distance_to(by)
		for o: Array in others:
			near = minf(near, map.spawns[i].distance_to(o[0]) * (2.0 if o[1] else 1.0)) # Friends may be closer.
		var score := absf(near - gap) * (3.0 if near < gap else 1.0) + randf() * 8.0 + 9.0 * maxf(1.0 - (clock - float(_used.get(i, -INF))) / 25.0, 0.0)
		if score < least:
			least = score
			best = i
	_used[best] = clock
	return map.spawns[best]


## The nearest spawn from which one can walk to others.
func _spawn_by(p: Vector3) -> int:
	var best := 0
	var least := INF
	for i in map.spawns.size():
		var d := p.distance_squared_to(map.spawns[i])
		if d < least and map.ways[i].size() >= 8:
			least = d
			best = i
	return best


## Maps with sections: the number of a place for a drink, close to people but not next to anybody.
func _drink_near() -> int:
	var on := fighters.filter(func(f: Fighter) -> bool: return f.alive())
	var mid: Vector3 = on.pick_random().global_position if not on.is_empty() else map.middle
	var best := 0
	var least := INF
	for i: int in map.ways[_spawn_by(mid)]:
		var s := map.spawns[i]
		var score := absf(s.distance_to(mid) - 16.0) + randf() * 8.0
		for f: Fighter in on:
			score += maxf(8.0 - s.distance_to(f.global_position), 0.0) * 4.0
		if score < least:
			least = score
			best = i
	return best


func _yaw_in(at: Vector3) -> float:
	if clock > 0.0 and not map.sections.is_empty(): # Coming back: towards whoever is nearest.
		var on := fighters.filter(func(f: Fighter) -> bool: return f.alive() and f.global_position.distance_to(at) > 2.0)
		if not on.is_empty():
			var to: Vector3 = on.reduce(func(a: Fighter, b: Fighter) -> Fighter: return a if a.global_position.distance_to(at) < b.global_position.distance_to(at) else b).global_position
			return atan2(at.x - to.x, at.z - to.z)
	var i := map.spawns.find(at)
	if i >= 0 and i < map.looks.size():
		return deg_to_rad(map.looks[i])
	return atan2(at.x - map.middle.x, at.z - map.middle.z)


func _finish() -> void:
	var order := range(fighters.size())
	var worth := func(i: int) -> float:
		return float(lives[i]) * 1000.0 + dealt[i] * 0.01 if Game.rules.mode == Game.Mode.LAST_CALL else float(scores[i]) * 1000.0 - falls[i]
	order.sort_custom(func(a: int, b: int) -> bool: return worth.call(a) > worth.call(b))
	var out := []
	for i: int in order:
		out.append({"seat": i, "score": scores[i], "falls": falls[i], "lives": lives[i], "damage": dealt[i]})
	over.rpc(out)


@rpc("authority", "call_local", "reliable")
func over(results: Array) -> void:
	phase = Phase.OVER
	announced.emit("LAST CALL!", Color("ff4d5e"))
	Sfx.ui("announcer/game_over")
	finished.emit(results)


# --- Drinks and the spotlight ----------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func put_drink(kind: String, spot: int) -> void:
	take_drink_away()
	drink = {"kind": kind, "at": map.drink_spots[spot], "node": fx.drink(map.drink_spots[spot], kind, DRINKS[kind][1]), "asked": false}


func take_drink_away() -> void:
	if not drink.is_empty() and is_instance_valid(drink.node):
		drink.node.queue_free()
	drink = {}


func _touch_drink() -> void:
	if drink.is_empty() or drink.asked:
		return
	for f in fighters:
		if f.is_local and f.alive() and f.state != Fighter.S.LAUNCHED and f.global_position.distance_to(drink.at) < 1.5 + f.radius():
			drink.asked = true
			_ask_drink.rpc_id(1, f.seat)
			return


@rpc("any_peer", "call_local", "reliable")
func _ask_drink(seat: int) -> void:
	if host() and _from(seat) and not drink.is_empty() and by_seat(seat).alive() and by_seat(seat).global_position.distance_to(drink.at) < 7.0:
		drank.rpc(seat, drink.kind)


@rpc("authority", "call_local", "reliable")
func drank(seat: int, kind: String) -> void:
	var f := by_seat(seat)
	var d: Array = DRINKS[kind]
	take_drink_away()
	if kind == "milk":
		f.health = minf(f.health + 40.0, f.def.most(f))
	else:
		var fields: Dictionary = d[3].duplicate()
		fields.color = d[1]
		fields.kind = kind # For the looks (DrinkSwirl).
		f.buff("drink", d[2], fields)
		DrinkSwirl.of(f)
	f.body.flash(d[1])
	fx.drunk(f, d[0], d[1])


func _king(dt: float) -> void:
	_king_left -= dt
	if _king_left <= 0.0 and map.king_spots.size() > 1:
		_king_left = 20.0
		move_king.rpc((king_spot + 1 + randi() % (map.king_spots.size() - 1)) % map.king_spots.size())
	if map.king_spots.is_empty():
		return
	var inside := fighters.filter(func(f: Fighter) -> bool: return f.alive() and f.global_position.distance_to(map.king_spots[king_spot]) < 4.0)
	if inside.size() == 1:
		var i: int = inside[0].seat
		_king_points[i] = float(_king_points.get(i, 0.0)) + dt
		if _king_points[i] >= 1.0:
			_king_points[i] -= 1.0
			scores[i] += 1
			set_scores.rpc(scores)


@rpc("authority", "call_local", "reliable")
func move_king(spot: int) -> void:
	king_spot = spot


@rpc("authority", "call_local", "reliable")
func set_scores(s: Array) -> void:
	scores.assign(s)


# --- Messages between machines ---------------------------------------------------------------------------------------

@rpc("any_peer", "call_remote", "unreliable_ordered")
func states(all: PackedByteArray) -> void:
	for at in range(0, all.size() - Fighter.PACKED + 1, Fighter.PACKED):
		var f := by_seat(all[at])
		if f and not f.is_local and _from(f.seat):
			f.unpack(all, at)


## A person left: from now on a bot on the host's machine plays that fighter. Called on every machine.
func take_over(seat: int) -> void:
	Game.seats[seat].merge({"kind": Game.Kind.BOT, "peer": 1, "level": Game.USUAL_LEVEL}, true)
	var f := by_seat(seat)
	if f == null or f.is_local or not host():
		return
	f.is_local = true
	f.pad = null
	f.bot = Bot.new(f, Game.USUAL_LEVEL)


func _owner_of(seat: int) -> int:
	var s: Dictionary = Game.seats[seat]
	return s.peer if s.kind == Game.Kind.HUMAN else 1


@rpc("authority", "call_remote", "unreliable")
func sync_clock(clock_: float, left_: float) -> void:
	_drift = clock_ - clock
	if absf(_drift) > 0.5:
		clock = clock_
		left = left_
		map.time = clock_
		_drift = 0.0


@rpc("any_peer", "call_local", "reliable")
func cast_move(seat: int, slot: int, step: int, pos: Vector3, yaw: float, pitch: float, target_seat: int, roll: int) -> void:
	if not _from(seat) or slot < 0 or slot >= Intent.SLOTS.size() or step < 0 or not (pos.is_finite() and is_finite(yaw) and is_finite(pitch)):
		return
	by_seat(seat).begin_cast(slot, step, pos, yaw, pitch, target_seat, roll, hash([seat, roll]))


## From a fighter's owner to its script on every machine (FighterDef.told).
@rpc("any_peer", "call_local", "reliable")
func tell(seat: int, what: String, a: Vector3, b: Vector3) -> void:
	if _from(seat) and a.is_finite() and b.is_finite():
		by_seat(seat).def.told(by_seat(seat), what, a, b)


@rpc("any_peer", "call_local", "reliable")
func release(seat: int) -> void:
	var f := by_seat(seat)
	if _from(seat) and f.cast:
		f.cast.released = true


@rpc("any_peer", "call_local", "reliable")
func show_dodge(seat: int, dir: Vector3) -> void:
	if _from(seat) and dir.is_finite():
		by_seat(seat).begin_dodge(dir.limit_length(1.0))


@rpc("any_peer", "call_local", "reliable")
func break_free(seat: int) -> void:
	if _from(seat):
		by_seat(seat).break_free()


@rpc("any_peer", "call_local", "unreliable")
func show_jump(seat: int, second: bool) -> void:
	if not _from(seat):
		return
	var f := by_seat(seat)
	f.unhang()
	f.body.squash(0.28)
	Sfx.at(f.def.noise("jump"), f.global_position, -9.0, 1.15 if second else 1.0)
	fx.dust(f.global_position, 6)


## Somebody stepped on a WarpPlate.
@rpc("any_peer", "call_local", "reliable")
func warp(seat: int, from: Vector3, to: Vector3) -> void:
	if not _from(seat) or not from.is_finite() or not to.is_finite():
		return
	var f := by_seat(seat)
	if not f.alive():
		return
	fx.ring(from + Vector3.UP * 0.1, 1.8, f.color())
	fx.burst(from + Vector3.UP, {"count": 18, "speed": 5.0, "color": f.color(), "size": 0.14, "life": 0.5, "gravity": 0.0})
	Sfx.at("dash", from, 0.0, 1.6)
	f.warp(to)
	fx.arrive(to, f.color())
	Sfx.at("dash", to, 0.0, 1.3)


@rpc("any_peer", "call_local", "unreliable")
func show_bounce(seat: int, at: Vector3) -> void:
	if not _from(seat) or not at.is_finite():
		return
	by_seat(seat).body.squash(-0.3)
	fx.dust(at, 12)
	Sfx.at("land", at, 0.0, 0.8)


func add_shot(c: Cast, key: String, o: Dictionary) -> Shot:
	var s := Shot.new()
	if not c.f is Phantom: # Theirs are in nobody's way.
		shots[key] = s
	add_child(s)
	s.launch(c, key, o)
	if c.f is Phantom:
		c.f.adopt(s)
	return s


## Where one that doesn't simply fly straight on really is, from whoever decides what it hits.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func move_shot(key: String, at: Vector3, vel: Vector3) -> void:
	if shots.has(key) and shots[key].o.has("moved") and _from(shots[key].owner_f.seat) and at.is_finite() and vel.is_finite():
		shots[key].o.moved.call(shots[key], at, vel.limit_length(80.0))


@rpc("any_peer", "call_local", "reliable")
func end_shot(key: String, at: Vector3, normal: Vector3) -> void:
	if shots.has(key) and at.is_finite() and normal.is_finite() and (_from(shots[key].owner_f.seat) or _from(shots[key].cast.f.seat)):
		shots[key].end(at, normal)


@rpc("any_peer", "call_local", "reliable")
func stick_shot(key: String, what: String, at: Vector3, normal: Vector3) -> void:
	if shots.has(key) and shots[key].o.has("fuse") and at.is_finite() and normal.is_finite() and _from(shots[key].owner_f.seat):
		shots[key].cling(what, at, normal)


## The loose prop or thing that a shot of radius r touches here, as a name that every machine understands. Empty if none.
func touching(at: Vector3, r: float, by: Fighter) -> String:
	for i in loose.size():
		if loose[i].ready_to_fly() and loose[i].global_position.distance_to(at) < r + 0.55:
			return "p%d" % i
	for t: Thing in things.values():
		if t.health > 0.0 and t.cast.f != by and t.global_position.distance_to(at) < r + float(t.o.get("wide", 0.6)):
			return "t" + t.key
	return ""


func named(what: String) -> Node3D:
	match what.left(1):
		"f": return by_seat(what.substr(1).to_int())
		"p":
			var i := what.substr(1).to_int()
			return loose[i] if i >= 0 and i < loose.size() else null
		"t": return things.get(what.substr(1))
	return null


@rpc("any_peer", "call_local", "reliable")
func bat_shot(key: String, seat: int, dir: Vector3, deflected := false) -> void:
	if shots.has(key) and by_seat(seat) and (_from(seat) or _from(shots[key].owner_f.seat)) and dir.is_finite():
		shots[key].batted(by_seat(seat), dir, deflected)
		if deflected:
			by_seat(seat).def.told(by_seat(seat), "deflected", shots[key].global_position, by_seat(seat).center() + dir)
			return
		if by_seat(seat).flag("parry"):
			by_seat(seat).def.told(by_seat(seat), "bounced", shots[key].global_position, dir) # A belly has a sound of its own for that.
			return
		Sfx.at("metal_hit", shots[key].global_position)


func add_thing(c: Cast, key: String, o: Dictionary) -> Thing:
	var t := Thing.new()
	things[key] = t
	add_child(t)
	t.setup(c, key, o)
	return t


@rpc("any_peer", "call_remote", "unreliable_ordered")
func move_thing(key: String, at: Vector3, vel: Vector3) -> void:
	if things.has(key) and _from(things[key].cast.f.seat) and at.is_finite() and vel.is_finite():
		things[key].global_position = at
		things[key].velocity = vel


@rpc("any_peer", "call_local", "reliable")
func hurt_thing(key: String, dmg: float) -> void:
	if things.has(key):
		var t: Thing = things[key]
		t.health -= clampf(dmg, 0.0, 200.0) if is_finite(dmg) else 0.0
		fx.sparks(t.global_position + Vector3.UP * 0.5, Vector3.UP, Color.WHITE, 6)
		if t.health <= 0.0:
			t.finish()


@rpc("any_peer", "call_local", "reliable")
func throw_prop(i: int, seat: int, dir: Vector3) -> void:
	if i >= 0 and i < loose.size() and _from(seat) and dir.is_finite():
		loose[i].fly(by_seat(seat), dir)


# --- Bots' feet ------------------------------------------------------------------------------------------------------

var _nav: NavigationRegion3D


## Who the floor is worked out for: anybody, at any size.
static func walking() -> NavigationMesh:
	var m := NavigationMesh.new()
	m.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	m.geometry_collision_mask = 1
	m.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	m.agent_radius = 0.5
	m.agent_height = 1.75
	m.agent_max_climb = 0.5
	m.agent_max_slope = 48.0
	m.cell_size = 0.25
	m.cell_height = 0.25
	return m


func _bake_paths() -> void:
	_nav = NavigationRegion3D.new()
	var m := walking()
	if map.paths != "":
		m = load(map.paths)
	_nav.navigation_mesh = m
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map, 0.25)
	NavigationServer3D.map_set_cell_height(get_world_3d().navigation_map, 0.25)
	add_child(_nav)
	if map.paths == "":
		var src := NavigationMeshSourceGeometryData3D.new()
		NavigationServer3D.parse_source_geometry_data(m, src, map)
		NavigationServer3D.bake_from_source_geometry_data(m, src)
		_nav.navigation_mesh = m
	if not map.ladders.is_empty():
		NavigationServer3D.map_set_link_connection_radius(get_world_3d().navigation_map, 1.6)
	for l in map.ladders:
		if l.hang:
			continue
		var way := NavigationLink3D.new()
		way.start_position = l.at
		way.end_position = l.out
		way.navigation_layers = 2
		add_child(way)


## climbs: up and down ladders as well.
func path(from: Vector3, to: Vector3, climbs := true) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(get_world_3d().navigation_map, from, to, true, 3 if climbs else 1)
