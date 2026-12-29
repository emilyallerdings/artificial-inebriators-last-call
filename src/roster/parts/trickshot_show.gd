extends RefCounted
## The attack showcase opens a different care package every time and he uses what is in it on the sandbag. Nothing is faked: this only presses the
## buttons and turns the head of somebody who has neither a player nor a computer player.

const Streaks := preload("res://src/roster/parts/trickshot_streaks.gd")
const ORDER := [Streaks.SENTRY, Streaks.CAR, Streaks.MISSILE, Streaks.CHOPPER, Streaks.WONDER, Streaks.NUKE]
const SENTRY_SHOOTS := 4.5 ## Seconds it is left to do its work.
const GUNNER := 8.0 ## Seconds over the ring; in a match it is far longer.

static var _next := 0


static func open(f: Fighter) -> void:
	f.mem.in_the_crate = ORDER[_next % ORDER.size()]
	f.mem.show = {"after": 0.0}
	_next += 1


static func _look(f: Fighter, way: Vector3, dt: float, quick: float) -> void:
	f.intent.look_toward(way, 1.0 - exp(-dt * quick))


## Once a frame, from the moment the crate is called. False: that was it.
static func go(f: Fighter, v: Fighter, dt: float) -> bool:
	var s: Dictionary = f.mem.get("show", {})
	if s.is_empty():
		return false
	var c := f.cast if f.cast and f.cast.slot == 3 else null
	var d: Dictionary = c.data if c else {}
	var press := false
	f.intent.move = Vector3.ZERO
	s.after = 0.0 if c else s.after + dt
	var most := 1.6
	match f.mem.in_the_crate:
		Streaks.SENTRY:
			most = SENTRY_SHOOTS
			if c:
				var stands := f.global_position + c.flat() * 2.0 + c.flat().cross(Vector3.UP)
				_look(f, (v.global_position - stands) * Vector3(1, 0, 1), dt, 3.0)
				press = c.t > 2.0
		Streaks.CAR:
			var car: Variant = d.get("car")
			if is_instance_valid(car):
				# Out to the side first, then straight at them.
				if not s.has("round") and (car.age > 1.6 or car.global_position.distance_to(s.get_or_add("by", f.global_position.lerp(v.global_position, 0.3) + Vector3(4.2, 0, 0))) < 1.2):
					s.round = true
				var to: Vector3 = ((v.global_position if s.has("round") else s.by) - car.global_position) * Vector3(1, 0, 1)
				f.intent.move = to.normalized() * 0.8
				_look(f, to.normalized() * 4.0 + Vector3.DOWN, dt, 5.0)
				press = s.has("round") and to.length() < 1.3
		Streaks.MISSILE:
			var missile: Variant = d.get("missile")
			if is_instance_valid(missile):
				_look(f, v.center() - missile.global_position, dt, 2.6)
				press = missile.age > 1.4
		Streaks.CHOPPER:
			var chopper: Variant = d.get("chopper")
			if is_instance_valid(chopper):
				_look(f, v.center() - Streaks.gun_at(chopper), dt, 14.0) # Quick: it flies fast.
				press = c.t > Streaks.COMES and fmod(c.t - Streaks.COMES, 2.4) < 1.7
				if c.t > Streaks.COMES + GUNNER:
					c.finish()
		Streaks.WONDER:
			if not c and f.mem.get("wonder", 0) > 0:
				s.after = 0.0
				_look(f, v.center() - (f.global_position + Vector3.UP * f.def.height * f.size() * 0.93), dt, 14.0)
				if f.cast == null and f.def.ready(f, 0):
					s.wait = s.get("wait", 0.5) - dt
					if s.wait <= 0.0:
						s.wait = 0.3
						f.arena.cast_move.rpc(f.seat, 0, 0, f.global_position, f.intent.yaw, f.intent.pitch, v.seat, randi())
		Streaks.NUKE:
			most = 3.0
			press = c != null and c.t > 1.4
			if not f.arena.things.is_empty() and f.alive():
				s.after = 0.0
	f.intent.held = Intent.ATTACK if press else 0
	if s.after < most:
		return true
	f.intent.set_buttons(0)
	for t: Thing in f.arena.things.values():
		if is_instance_valid(t):
			t.call_off() # Packed up, not blown up.
	return false
