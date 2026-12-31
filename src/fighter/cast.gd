class_name Cast
extends RefCounted
## One use of a Move, and the toolbox its timeline works with.

var f: Fighter
var arena: Arena
var move: Move
var slot := 0
var step := 0
var id := 0 ## The same on every machine.
var t := 0.0
var rate := 1.0
var charge := 0.0
var released := false
var target: Fighter
var rng := RandomNumberGenerator.new() ## The same numbers on every machine.
var data := {} ## Free for the move.
var landed := 0 ## Hits so far (owner's machine).
var done := false

var _hit := {}
var _count := 0
var _held := 0.0


func tick(dt: float) -> void:
	if done:
		return
	if move.hold > 0.0 and t >= move.hold and not released:
		_held += dt
		charge = clampf(_held / move.hold_max, 0.0, 1.0)
		if _held < move.hold_max:
			_run_spans(t, t + 0.0001, dt)
			return
		released = true
	var from := t
	t += dt * rate
	for e: Array in move.events:
		if e[0] < t and (e[0] >= from or (from == 0.0 and e[0] <= 0.0)):
			e[1].call(self)
			if done:
				return
	_run_spans(from, t, dt)
	if t >= move.duration:
		finish()


func _run_spans(from: float, to: float, dt: float) -> void:
	for s: Array in move.spans:
		if to > s[0] and from < s[1] and not done:
			s[2].call(self, dt)


func finish() -> void:
	if done:
		return
	done = true
	for e in move.ends:
		e.call(self)
	if f.cast == self:
		f.end_cast()


func mine() -> bool:
	return f.is_local


func aim() -> Vector3:
	return f.aim()


## Level direction the fighter is aiming in.
func flat() -> Vector3:
	var a := f.aim()
	a.y = 0.0
	return a.normalized() if a.length_squared() > 0.001 else -f.global_basis.z


## The same for what rolls along the floor from their feet: the way it has to go to get to what is under the reticle, not past it on the left.
func level() -> Vector3:
	var a := flat()
	var line := arena.sight(f)
	var aside: Vector3 = (line[0] - f.global_position).slide(Vector3.UP).slide(a)
	return (a * maxf((arena.aim_point(f) - f.global_position).dot(a), 4.0) + aside).normalized()


# --- Hitting ---------------------------------------------------------------------------------------------------------
# Fields every hit understands: dmg, knock (m/s; 10 and up launches), lift (0-1, how much of it goes up), stun (s),
# buff ([id, seconds, {...}], see Fighter.buff), hold (s, grabbed by the attacker), tag (passed to FighterDef.on_hit),
# word (comic word), fire (true: counts as fire, see Fighter.stat), key (hits each person once per key; default once per cast), flurry (true: doesn't count for the chain),
# more (true: the move goes on hitting after this; flurry says so too), last (true: it doesn't, though it is a flurry or holds them),
# orbit (m/s: if this hit kills, they are thrown out of the map this fast), drops (true: if it kills, they aren't thrown at all but fall down on the spot),
# bullet (true: gets there at once but is a shot all the same: whoever deflects sends it back, see Arena._deflect), dir (Vector3; default away from the attacker), sound (event name), slot (counts as a hit of this button instead: basic attacks never launch anybody).

## Everybody in a wedge in front. reach, arc (degrees), height. Returns who was hit (owner's machine only).
func melee(o: Dictionary) -> Array[Fighter]:
	var out: Array[Fighter] = []
	var reach: float = o.get("reach", 2.5) * f.size()
	var arc: float = deg_to_rad(o.get("arc", 110.0)) * 0.5
	var tall: float = o.get("height", 2.4) * f.size()
	var ahead := flat()
	if not mine():
		return out
	for v in arena.targets(f):
		var d := v.global_position - f.global_position
		var flat_d := Vector3(d.x, 0.0, d.z)
		if absf(d.y) > tall or flat_d.length() - v.radius() > reach:
			continue
		if flat_d.length() > 0.9 and ahead.angle_to(flat_d) > arc:
			continue
		if arena.wall_between(f.center(), v.center()):
			continue
		if hit(v, o):
			out.append(v)
	arena.whack(f, f.global_position + ahead * reach * 0.6 + Vector3.UP, reach * 0.75, o)
	return out


## Everybody within radius of a point (default: the fighter's middle). skip: a fighter it leaves alone.
func blast(o: Dictionary) -> Array[Fighter]:
	var out: Array[Fighter] = []
	var at: Vector3 = o.get("at", f.center())
	var radius: float = o.get("radius", 3.0)
	if not mine():
		return out
	for v in arena.targets(f):
		if v == o.get("skip") or v.center().distance_to(at) - v.radius() > radius:
			continue
		if not o.get("through", false) and arena.wall_between(at + Vector3.UP * 0.3, v.center()):
			continue
		var h := o.duplicate()
		h.erase("skip")
		if not h.has("dir"):
			h.dir = v.center() - at
		if hit(v, h):
			out.append(v)
	arena.whack(f, at, radius, o)
	return out


## Everybody along a line. from (default the middle), dir (default the aim), length, width. Stops at walls.
func line(o: Dictionary) -> Array[Fighter]:
	var out: Array[Fighter] = []
	var from: Vector3 = o.get("from", f.center())
	var dir: Vector3 = o.get("dir_line", aim()).normalized()
	var length: float = o.get("length", 20.0)
	var width: float = o.get("width", 0.8)
	var stop := arena.ray(from, from + dir * length)
	if not stop.is_empty():
		length = from.distance_to(stop.position)
	data.line_end = from + dir * length
	if not mine():
		return out
	for v in arena.targets(f):
		if v.off_line(from, from + dir * length, o.get("low", false)) <= width + v.radius():
			var h := o.duplicate()
			if not h.has("dir"):
				h.dir = dir
			if hit(v, h):
				out.append(v)
	for t: Thing in arena.things.values():
		if t.health > 0.0 and (t.cast.f != f or t.o.get("wild", false)) and t.mem.get("on") != f and Geometry3D.get_closest_point_to_segment(t.global_position, from, from + dir * length).distance_to(t.global_position) < width + float(t.o.get("wide", 0.6)):
			var key := "%s/%s" % [o.get("key", ""), t.key]
			if not _hit.has(key):
				_hit[key] = true
				arena.hurt_thing.rpc(t.key, float(o.get("dmg", 5.0)))
	return out


## Reports one hit. Returns false if this person was already hit under this key or can't be hit now.
func hit(v: Fighter, o: Dictionary) -> bool:
	if not mine():
		return false
	var key := "%s/%d" % [o.get("key", ""), v.seat]
	if _hit.has(key):
		return false
	if v.untouchable():
		return false
	_hit[key] = true
	if v is Phantom: # Nobody was there: not a hit.
		v.struck()
		return false
	landed += 1
	var dir: Vector3 = o.get("dir", v.global_position - f.global_position)
	arena.report_hit(f, v, o.merged({"drops": true}) if move.drops else o, dir, o.get("slot", slot), id)
	return true


func forget_hits() -> void:
	_hit.clear()


# --- Making things ---------------------------------------------------------------------------------------------------

## Fires a shot. See Shot for the fields. Goes to whatever the reticle is on.
func shoot(o: Dictionary) -> Shot:
	_count += 1
	return arena.add_shot(self, "%d:%d" % [id, _count], o)


## Something that stays in the world: a trap, a pet, a wall. See Thing.
func thing(o: Dictionary) -> Thing:
	_count += 1
	return arena.add_thing(self, "%d:%d" % [id, _count], o)


# --- Moving ----------------------------------------------------------------------------------------------------------

## Overrides walking for a while: a velocity in m/s. Falls off at the end when ease is true.
func dash(velocity: Vector3, secs: float, ease_out := true) -> void:
	f.dash(velocity, secs, ease_out)


func hop(up: float) -> void:
	if f.is_local:
		f.velocity.y = up


## Slides toward the target (or the aim) by up to this far, and stops in front of it.
func lunge(far: float, secs := 0.12) -> void:
	var d := flat()
	var go := far * 0.35
	if is_instance_valid(target) and target.alive():
		var to := target.global_position - f.global_position
		to.y = 0.0
		if to.length() < far + move.reach + 1.0:
			d = to.normalized()
			go = clampf(to.length() - f.radius() - target.radius() - 0.45, 0.0, far)
	if go > 0.05:
		f.dash(d * go / secs, secs, false)


# --- Show ------------------------------------------------------------------------------------------------------------

func fx() -> Fx:
	return arena.fx


func sound(event: String, db := 0.0, pitch := 1.0) -> void:
	if "/" not in event and Sfx.has("sfx/%s/%s" % [f.def.id, event]):
		event = "sfx/%s/%s" % [f.def.id, event]
	Sfx.at(f.def.noise(event), f.center(), db, pitch)


func voice(event: String) -> AudioStreamPlayer3D:
	return Sfx.voice(f, f.def.id, event)
