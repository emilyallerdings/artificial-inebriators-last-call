extends RefCounted
## Things that roll: hand roll() to a shot as on_tick, or call follow() from your own. They keep to one straight line seen from above and
## follow whatever floor is under it: up and down slopes, over steps, off ledges and on along the floor below. The shot has to be a ghost,
## because the walls are looked after here. Every machine works it out from the same floor.

const FLOOR := 0.45 ## How level (normal.y) it has to be to roll on. Fighters can walk up to 0.64.
const SWING := 3.0 ## Radians a second a steady one turns at most.


## high: from the floor to the middle of it. step: how high a kerb it hops over; anything higher is a wall, and there it ends.
static func roll(s: Shot, dt: float, high: float, step := 0.6) -> void:
	if not s.has_meta("way"): # Where it was thrown, at full speed however far up or down that was.
		var flat := s.velocity * Vector3(1, 0, 1)
		s.set_meta("way", (flat if flat.length() > 0.1 else s.cast.flat()).normalized())
	var way: Vector3 = s.get_meta("way")
	if follow(s, dt, way * float(s.o.speed), high, {"step": step}):
		s.end(s.global_position + way * high, -way)


## Sets velocity and height for this tick. flat: how fast it goes, seen from above. o: step; climb (m: how high a wall it rolls up, if there
## is room on top); fall (m/s2); bridge (true: straight on where there is no floor at all); steady
## (true: never turns round, but comes back backward). Returns whether a wall is in the way: ending it
## there is up to the caller, else it goes through.
static func follow(s: Shot, dt: float, flat: Vector3, high: float, o := {}) -> bool:
	var arena := s.cast.arena
	var way := flat.normalized()
	var at := s.global_position
	var foot := at.y - high
	var top: float = foot + float(o.get("step", 0.6))
	var falling: float = s.get_meta("falling", 0.0)
	if way != Vector3.ZERO:
		if o.get("steady", false) and s.has_meta("faces"): # It comes back backward rather than turning round, and swings gently into a new line.
			var ahead := (-s.global_basis.z * Vector3(1, 0, 1)).normalized()
			var line := way if way.dot(ahead) >= 0.0 else -way
			var most := SWING * dt * clampf((flat.length() - 6.0) / 12.0, 0.0, 1.0) # Not while it all but stands still: its line means nothing then.
			s.look_at(at + ahead.rotated(Vector3.UP, clampf(ahead.signed_angle_to(line, Vector3.UP), -most, most)))
		else:
			s.set_meta("faces", true)
			s.look_at(at + way) # It spins about its own axle, whichever way it goes.
	s._look.position.y = move_toward(s._look.position.y, 0.0, dt * 9.0)
	var eye := Vector3(at.x, top, at.z)
	var wall := arena.ray(eye, eye + flat * dt + way * high * 0.7)
	var blocked: bool = not wall.is_empty() and wall.normal.y < FLOOR
	var edge := _top(arena, at, wall.position, way, foot, o.get("climb", 0.0)) if blocked else -INF
	if edge > -INF:
		s.set_meta("falling", 0.0)
		s.set_meta("edge", [edge, high * 0.7 + 0.6]) # How high it is up there, and how far it is to where it can stand on it.
		s.velocity = Vector3.UP * minf(flat.length(), maxf(edge - foot, 0.0) / dt)
		if edge - foot > 0.02:
			return false
		blocked = false
	var next := at + flat * dt
	if s.has_meta("edge"):
		var e: Array = s.get_meta("edge")
		var there := under(arena, next, float(e[0]) + 0.3, float(e[0]) - 0.3)
		e[1] -= flat.length() * dt
		if there.is_empty() and e[1] > 0.0 and foot > float(e[0]) - 1.0: # Its rim is over, its middle isn't yet.
			s.velocity = Vector3(flat.x, clampf((float(e[0]) - foot) / dt, 0.0, flat.length()), flat.z)
			return false
		s.remove_meta("edge")
	var deep := foot - maxf(0.3, flat.length() * dt * 1.4) - falling * dt # As far as a slope can drop away in one tick.
	var h := under(arena, next, top + 0.05, deep)
	if not h.is_empty():
		var y: float = h.position.y + high
		s.set_meta("falling", 0.0)
		if falling > 5.0:
			arena.fx.dust(h.position, clampi(int(falling), 4, 14))
			s._look.position.y = 0.0
		elif y - at.y > flat.length() * dt * 1.4: # Up a step at once, but to the eye it hops.
			s._look.position.y += at.y - y
		s.global_position.y = maxf(at.y, y) # Up first and then ahead, never through the edge.
		s.velocity = Vector3(flat.x, (y - s.global_position.y) / dt, flat.z)
		return blocked
	if o.get("bridge", false) and under(arena, next, foot, foot - 16.0).is_empty():
		s.set_meta("falling", 0.0)
		s.velocity = flat
		return blocked
	falling = minf(falling + float(o.get("fall", 34.0)) * dt, 40.0)
	s.set_meta("falling", falling)
	s.velocity = flat + Vector3.DOWN * falling
	return blocked


static func under(arena: Arena, at: Vector3, top: float, bottom: float) -> Dictionary:
	var h := arena.ray(Vector3(at.x, top, at.z), Vector3(at.x, bottom, at.z))
	return h if not h.is_empty() and h.normal.y >= FLOOR else {}


## How high the floor on top of that wall is, if it is wide enough to roll on (no poles) and nothing is overhead on the way. Else -INF.
static func _top(arena: Arena, at: Vector3, wall: Vector3, way: Vector3, foot: float, most: float) -> float:
	if most <= 0.0:
		return -INF
	var a := under(arena, wall + way * 0.2, foot + most, foot)
	if a.is_empty() or under(arena, wall + way * 1.4, foot + most, foot).is_empty():
		return -INF
	return a.position.y if arena.ray(at, Vector3(at.x, a.position.y + 1.0, at.z)).is_empty() else -INF
