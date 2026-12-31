extends RefCounted
## How the AE86 drives and what its bumper does, after the first game's car: it goes where its wheels point (Fighter.facing), not where anybody
## looks. Stick or keys forward and back are throttle and brake, left and right steer. The handbrake lets the tail go, and a long drift pays
## out speed and nitro. A jump is a hop, a second one in the air a boost with a flip. Whoever the bumper touches at speed is run over.
## Only the owner's machine drives and hits; the others hear of nitro, handbrake, flips and crashes with Arena.tell (see told).
## The numbers of the driving are the first game's. What a hit takes is a share of somebody's health as there, but a small one, unless
## the car has had a long run-up: foot down it goes on gaining speed with every metre, and the share grows with the square of the speed (both the owner's wish).

const TOP := 17.0 ## m/s, reached at once.
const LONG := 10.0 ## So much more on top of it, foot down and straight ahead...
const LONG_FOR := 50.0 ## ...after this many metres. Steering builds up less, full lock nothing.
const FASTEST := 36.0 ## Whatever adds up: no faster by its own power.
const PULL := 30.0
const BRAKES := 46.0
const COAST := 3.2
const REVERSE := 0.42 ## Of the top speed.
const NITRO := 1.35
const NITRO_PULL := 24.0
const OVERSPEED := 1.6 ## Speed above the limit goes at this rate.
const TURN := 4.2 ## rad/s on full lock.
const TURN_FROM := 2.2 ## m/s below which it turns less: it can't spin on the spot.
const TURN_FAST := 0.8 ## What is left of it at top speed.
const TURN_AIR := 2.4
const GRIP := 16.0
const DRIFT_GRIP := 1.6
const DRIFT_TURN := 1.5
const SAVED := 0.75 ## Of the sideways speed the tyres take away, so much comes back as speed ahead.
const SLIDES := 2.5 ## m/s sideways that count as a drift.
const DRIFT_LEAST := 0.7
const DRIFT_FULL := 2.2
const DRIFT_KICK := 7.0
const HOP := Fighter.JUMP ## Like everybody's first jump, as in the first game.
const BOOST := 9.0
const BOOST_UP := 9.4
const FLIP := 0.5 ## Seconds.

const TANK := 100.0
const BURNS := 26.0 ## Nitro a second.
const REFILL := 4.0
const DRIFT_FILL := 14.0

const NOSE := 1.75 ## Metres from the middle: the car stops this far from a wall it runs straight into.
const HEAD_ON := -0.72
const CRASH := 7.0
const BOUNCE := 0.3

const BUMPER := 1.5 ## The bumper is a ball this far ahead of the middle, the way the car is moving...
const WIDE := 1.15 ## ...and this big.
const RAM_FROM := 6.0 ## m/s. Slower, it only pushes people out of the way.
const RAM_SHARE := 0.15 ## Of the victim's whole health at TOP; twice as fast is four times as much.
const RAM_KNOCK := 19.0
const RAM_AGAIN := 0.8
const KEPT := 0.62 ## Speed left after a hit.
const SHOVE_FROM := 0.6
const SHOVE_AGAIN := 0.3
const FLAT_AGAIN := 1.6
const FLAT_FOR := 2.5

const GAS := "Gas Gas Gas"
const KING := "asgore"
const KING_TURN := 4.6


static func ahead(f: Fighter) -> Vector3:
	return Vector3(-sin(f.facing), 0.0, -cos(f.facing))


static func right(f: Fighter) -> Vector3:
	return Vector3(cos(f.facing), 0.0, -sin(f.facing))


## Speed along the nose; below 0 in reverse.
static func along(f: Fighter) -> float:
	return f.velocity.dot(ahead(f))


## Speed sideways, to the right.
static func slip(f: Fighter) -> float:
	return f.velocity.dot(right(f))


static func king(f: Fighter) -> bool:
	return f.has_buff(KING)


static func tank(f: Fighter) -> float:
	return f.mem.get("n2o", TANK)


## What running into somebody at this speed takes, as a share of their whole health.
static func share(fast: float) -> float:
	return RAM_SHARE * pow(minf(fast, FASTEST) / TOP, 2.0)


# --- Every machine ---------------------------------------------------------------------------------------------------

static func tick(f: Fighter, dt: float) -> void:
	var m := f.mem
	if m.get("nitro", false):
		m.n2o = maxf(tank(f) - (BURNS - REFILL) * dt, 0.0)
	else:
		m.n2o = minf(tank(f) + REFILL * dt, TANK)
	if sliding(f) and m.get("brake", false):
		m.n2o = minf(tank(f) + DRIFT_FILL * dt, TANK)
	if m.get("flip", -1.0) >= 0.0:
		m.flip += dt
		if m.flip >= FLIP:
			m.flip = -1.0


static func sliding(f: Fighter) -> bool:
	return f.state == Fighter.S.FREE and f.grounded() and absf(slip(f)) > SLIDES and absf(along(f)) > 4.0


static func told(f: Fighter, what: String, a: Vector3, b: Vector3) -> void:
	var fx := f.arena.fx
	match what:
		"pedals":
			if a.x > 0.0 and not f.mem.get("nitro", false):
				Sfx.at("sfx/ae86/pull", f.center(), -3.0, 1.15)
				fx.burst(f.center() - ahead(f) * 1.9 + Vector3.DOWN * 0.3, {"count": 14, "dir": -ahead(f), "spread": 14.0, "speed": 9.0, "color": Color(0.7, 1.6, 2.6, 0.9), "size": 0.22, "life": 0.25, "gravity": 0.0, "drag": 4.0})
			if a.y > 0.0 and not f.mem.get("brake", false) and f.velocity.length() > 6.0:
				Sfx.at("sfx/ae86/chirp", f.global_position, -7.0)
			f.mem.nitro = a.x > 0.0
			f.mem.brake = a.y > 0.0
		"flip":
			f.mem.flip = 0.0 if a != Vector3.ZERO else -1.0
			f.mem.flip_round = a.normalized() if a != Vector3.ZERO else Vector3.RIGHT
			fx.ring(f.global_position + Vector3.UP * 0.2, 1.9, Color("ff9a3c"), 0.3)
			fx.burst(f.global_position + Vector3.UP * 0.2, {"count": 18, "dir": Vector3.DOWN, "spread": 50.0, "speed": 7.0, "color": Color(2.4, 1.2, 0.4, 0.9), "size": 0.2, "life": 0.3, "gravity": 0.0, "drag": 3.0})
			Sfx.at("sfx/ae86/pull", f.center(), -5.0, 1.35)
		"kick":
			fx.burst(f.center() - ahead(f) * 1.9 + Vector3.DOWN * 0.3, {"count": int(16 + 20 * a.x), "dir": -ahead(f), "spread": 16.0, "speed": 11.0, "color": Color(0.8, 1.8, 2.8, 0.9), "size": 0.26, "life": 0.35, "gravity": 0.0, "drag": 4.0})
			fx.ring(f.global_position + Vector3.UP * 0.25 - ahead(f) * 1.6, 1.0 + a.x, Color("66ccff"), 0.25, ahead(f))
			Sfx.at("sfx/ae86/pull", f.center(), -1.0, 1.0 + 0.2 * a.x)
		"crash":
			fx.sparks(a, b, Color("ffcf66"), 16)
			fx.dust(a, 8, b)
			Sfx.at("sfx/ae86/bump", a, 0.0, 0.85)
			f.body.squash(-0.12)
			for w: Variant in f.arena.views:
				w.shake_at(a, 0.3)


# --- The owner's machine ---------------------------------------------------------------------------------------------

## In place of walking (FighterDef.drive).
static func go(f: Fighter, dt: float) -> bool:
	var m := f.mem
	var free := f.state == Fighter.S.FREE
	var auto := king(f)
	var on_floor := f.is_on_floor()
	var by_hand := _hands(f, dt) if not auto else _asgore(f, dt)
	var rooted := f.flag("root")
	if not free or rooted:
		by_hand = Vector2.ZERO
	_pedals(f, free and not rooted, auto)
	ram(f)
	if f._dash_left > 0.0: # A jump pad, or a blow that pushes it along, has it for now.
		m.drift = 0.0
		m.steer = 0.0
		return false
	var steer := by_hand.x
	var gas := by_hand.y
	m.steer = move_toward(m.get("steer", 0.0), steer, dt * 6.0)
	var nitro: bool = m.get("nitro", false)
	var brake: bool = m.get("brake", false) and not auto
	var top := f.def.speed * f.stat("speed")
	var run: float = m.get("run", 0.0) if not auto else 0.0 # Metres of run-up.
	var most := minf(top + LONG * run / LONG_FOR + (top * (NITRO - 1.0) if nitro else 0.0), maxf(FASTEST, top))
	var pull := PULL * (1.6 if auto or f.has_buff(GAS) else 1.0) + (NITRO_PULL if nitro else 0.0)
	var flat := Vector3(f.velocity.x, 0.0, f.velocity.z)
	var jumps := free and not rooted and not auto and f._want(Intent.JUMP)
	if on_floor:
		m.boost = 1
		if m.get("flip", -1.0) >= 0.0 and f.velocity.y <= 0.0:
			m.flip = -1.0
		var vf := flat.dot(ahead(f))
		var bite := clampf(absf(vf) / TURN_FROM, 0.0, 1.0) * lerpf(1.0, TURN_FAST, clampf(absf(vf) / maxf(most, 0.1), 0.0, 1.0))
		# The nose turns first; where the car is going doesn't.
		f.facing = wrapf(f.facing - steer * (KING_TURN if auto else TURN) * (DRIFT_TURN if brake else 1.0) * bite * (1.0 if vf >= -0.5 else -1.0) * dt, -PI, PI)
		vf = flat.dot(ahead(f))
		var side := flat.dot(right(f))
		var kept := side * exp(-(DRIFT_GRIP if brake else GRIP) * f.stat("grip") * dt)
		var freed := sqrt(maxf(side * side - kept * kept, 0.0)) * SAVED
		side = kept
		if absf(vf) > 0.5:
			vf = signf(vf) * sqrt(vf * vf + freed * freed)
		if gas > 0.01:
			if vf < 0.0:
				vf = minf(vf + BRAKES * dt, 0.0)
			elif vf < most * gas:
				vf = minf(vf + pull * gas * dt, most * gas)
		elif gas < -0.01:
			if vf > 0.3:
				vf = maxf(vf + BRAKES * gas * dt, 0.0)
			else:
				vf = maxf(vf + PULL * 0.7 * gas * dt, top * REVERSE * gas)
		else:
			vf = move_toward(vf, 0.0, (COAST + absf(vf) * 0.12) * dt)
		if rooted:
			vf = move_toward(vf, 0.0, BRAKES * 1.5 * dt)
			side = move_toward(side, 0.0, BRAKES * dt)
		if vf > most:
			vf = maxf(vf - (vf - most) * OVERSPEED * dt - 0.5 * dt, most)
		if brake:
			vf *= exp(-0.35 * dt)
		if brake and absf(side) > SLIDES and absf(vf) > 4.0:
			m.drift = m.get("drift", 0.0) + dt
		elif not brake:
			var long: float = m.get("drift", 0.0)
			if long >= DRIFT_LEAST and vf > 0.0 and free:
				var much := clampf(long / DRIFT_FULL, 0.3, 1.0)
				vf += DRIFT_KICK * much
				f.arena.tell.rpc(f.seat, "kick", Vector3(much, 0, 0), Vector3.ZERO)
			m.drift = 0.0
		vf = _nose(f, vf, dt)
		if gas > 0.9 and vf > top * 0.9 and not brake:
			run += vf * dt * (1.0 - absf(float(m.steer)))
		m.run = clampf(run, 0.0, LONG_FOR * clampf((vf - top + 2.0) / LONG, 0.0, 1.0)) # Whatever slows it down costs run-up.
		f.velocity.x = ahead(f).x * vf + right(f).x * side
		f.velocity.z = ahead(f).z * vf + right(f).z * side
	else:
		f.facing = wrapf(f.facing - steer * TURN_AIR * dt, -PI, PI)
		if nitro: # A rocket.
			var push := (ahead(f) + Vector3.UP * 0.35).normalized() * NITRO_PULL * dt
			if flat.dot(ahead(f)) < most:
				f.velocity.x += push.x
				f.velocity.z += push.z
			f.velocity.y += push.y
	var g := Fighter.GRAVITY * f.stat("gravity") * (1.25 if f.velocity.y < 0.0 else 1.0)
	f.velocity.y = maxf(f.velocity.y - g * dt, -38.0 * f.stat("fall"))
	if jumps and f._coyote > 0.0:
		f._coyote = 0.0
		f._buffer.erase(Intent.JUMP)
		f.velocity.y = HOP * f.stat("jump")
		f.arena.show_jump.rpc(f.seat, false)
	elif jumps and int(m.get("boost", 1)) > 0:
		m.boost = 0
		f._buffer.erase(Intent.JUMP)
		_boost(f, steer, gas)
	f._fall = f.velocity.y
	m.going = f.velocity
	return true


static func _boost(f: Fighter, steer: float, gas: float) -> void:
	var way := ahead(f) * gas + right(f) * steer
	var round := Vector3.ZERO
	if way.length() > 0.25:
		way = way.normalized() * BOOST
		f.velocity += Vector3(way.x, 0.0, way.z)
		f.velocity.y = maxf(f.velocity.y, 0.0) + BOOST_UP * 0.55 * f.stat("jump")
		round = Vector3.RIGHT * signf(-gas) if absf(gas) >= absf(steer) else Vector3.FORWARD * signf(steer)
	else:
		f.velocity.y = maxf(f.velocity.y, 0.0) + BOOST_UP * f.stat("jump")
	f.arena.tell.rpc(f.seat, "flip", round, Vector3.ZERO)


## Nitro and handbrake: held down, and told to everybody whenever that changes.
static func _pedals(f: Fighter, can: bool, auto: bool) -> void:
	var m := f.mem
	var held := f.intent.held
	if not held & Intent.ATTACK:
		m.dry = false
	elif tank(f) <= 0.0: # Empty: let go first.
		m.dry = true
	var nitro: bool = can and held & Intent.ATTACK != 0 and not m.get("dry", false)
	var brake: bool = can and not auto and held & Intent.DODGE != 0
	if nitro != m.get("nitro", false) or brake != m.get("brake", false):
		f.arena.tell.rpc(f.seat, "pedals", Vector3(float(nitro), float(brake), 0.0), Vector3.ZERO)


## Stops the nose at a wall ahead, or the tail in reverse. Fast, it bounces off.
static func _nose(f: Fighter, vf: float, dt: float) -> float:
	if absf(vf) < 0.2:
		return vf
	var way := ahead(f) * signf(vf)
	var from := f.global_position + Vector3.UP * 0.45
	var hit := f.arena.ray(from, from + way * (NOSE + absf(vf) * dt))
	if hit.is_empty() or hit.normal.y > 0.5 or way.dot(hit.normal) > HEAD_ON or _stairs(f, hit):
		return vf
	if absf(vf) < CRASH:
		return 0.0
	f.arena.tell.rpc(f.seat, "crash", hit.position, hit.normal)
	return -vf * BOUNCE


## Whether that is only one step of some stairs, seen from further down.
static func _stairs(f: Fighter, hit: Dictionary) -> bool:
	var into := -(hit.normal as Vector3) * Vector3(1, 0, 1)
	var on := f.arena.ray(hit.position + into * 0.1 + Vector3.UP * 0.5, hit.position + into * 0.1 + Vector3.DOWN * 0.1)
	var under := f.arena.ray(hit.position - into * 0.1, hit.position - into * 0.1 + Vector3.DOWN * 0.7)
	return not on.is_empty() and not under.is_empty() and on.normal.y > 0.6 and on.position.y - under.position.y < 0.32


# --- The bumper ------------------------------------------------------------------------------------------------------

static func ram(f: Fighter) -> void:
	var going := Vector3(f.velocity.x, 0.0, f.velocity.z)
	var fast := going.length()
	if fast < SHOVE_FROM or f.state != Fighter.S.FREE:
		return
	var m := f.mem
	var way := going / fast
	var auto := king(f)
	var push := fast < RAM_FROM and not auto
	var again := SHOVE_AGAIN if push else FLAT_AGAIN if auto else RAM_AGAIN
	var at := f.global_position + Vector3.UP * 0.5 + way * BUMPER
	var last: Dictionary = m.get_or_add("rammed", {})
	var now := f.arena.clock
	var struck := false
	for v in f.arena.targets(f):
		if v == f.arena.bystander and (auto or f.bot): # They mind the child, and so does the king.
			continue
		if now - float(last.get(v.get_instance_id(), -99.0)) < again or v.untouchable() or v.off_line(at, at + way * 0.2) > WIDE + v.radius():
			continue
		if f.arena.wall_between(f.global_position + Vector3.UP * 0.6, v.center()):
			continue
		last[v.get_instance_id()] = now
		f.safe = 0.0
		if push: # Out of the line, not ahead along it.
			var aside := way.cross(Vector3.UP)
			aside *= 1.0 if (v.global_position - f.global_position).dot(aside) >= 0.0 else -1.0
			f.arena.report_hit(f, v, {"dmg": 1.5, "knock": 9.0, "lift": 0.35, "stun": 0.35, "tag": "shove", "sound": "sfx/ae86/bump"}, way * 0.6 + aside, -1, randi() | 1)
			continue
		struck = true
		if auto:
			f.arena.report_hit(f, v, {"dmg": 21.0, "knock": 6.0, "lift": 0.2, "stun": FLAT_FOR, "tag": "flat", "word": "SPLAT!", "sound": "sfx/ae86/crash",
				"buff": ["run_over", FLAT_FOR, {"root": true, "helpless": true, "tall": 0.1, "wide": 1.5}]}, way, 3, randi() | 1)
			continue
		var hard := clampf(fast / TOP, 0.3, 1.08)
		f.arena.report_hit(f, v, {"dmg": share(fast) * v.def.max_health(), "knock": RAM_KNOCK * hard, "lift": 0.55, "stun": 0.4, "tag": "ram", "sound": "sfx/ae86/sideswipe"}, way, -1, randi() | 1)
	if fast >= RAM_FROM and now >= float(m.get("whack", 0.0)):
		m.whack = now + 0.12
		if f.arena.whack(f, at, WIDE, {"dmg": 30.0 * fast / TOP, "dir": way + Vector3.UP * 0.3, "ram": true}):
			m.whack = now + 0.4
	if struck and not auto and not f.has_buff(GAS):
		f.velocity.x *= KEPT
		f.velocity.z *= KEPT


## The wreck goes up, and that still counts for whoever drove it.
static func blow_up(f: Fighter, at: Vector3) -> void:
	const REACH := 6.5
	for v in f.arena.targets(f):
		var gap := maxf(v.center().distance_to(at) - v.radius(), 0.0)
		if v == f.arena.bystander or gap > REACH or v.untouchable() or f.arena.wall_between(at + Vector3.UP * 0.4, v.center()):
			continue
		var hard := lerpf(1.0, 0.35, gap / REACH)
		f.arena.report_hit(f, v, {"dmg": 41.0 * hard, "knock": 19.0 * hard, "lift": 0.6, "stun": 0.4, "melee": false, "word": "BOOM", "fire": true}, v.center() - at, -1, randi() | 1)
	f.arena.whack(f, at, REACH * 0.7, {"dmg": 41.0, "dir": Vector3.UP, "ram": true})


# --- Who steers ------------------------------------------------------------------------------------------------------

## Left and right (-1 to 1), brake and gas (-1 to 1).
static func _hands(f: Fighter, dt: float) -> Vector2:
	if f.pad == null and not f.mem.get("stick", false): # A computer player only knows where it wants to go.
		var way := f.intent.move * Vector3(1, 0, 1)
		if way.length() < 0.1:
			return Vector2(0.0, -clampf(along(f) * 0.3, 0.0, 1.0))
		return _pilot(f, way.normalized(), dt)
	var local := Basis(Vector3.UP, f.intent.yaw).inverse() * f.intent.move
	var most := maxf(absf(local.x), absf(local.z))
	if most > 0.01: # Full gas and full lock at once is no less of either.
		local *= Vector2(local.x, local.z).length() / most
	return Vector2(clampf(local.x, -1.0, 1.0), clampf(-local.z, -1.0, 1.0))


## Towards somewhere, round walls, not over an edge, and out of dead ends backwards.
static func _pilot(f: Fighter, way: Vector3, dt: float) -> Vector2:
	var m := f.mem
	var vf := along(f)
	if m.get("back", 0.0) > 0.0:
		m.back -= dt
		if _edge(f, -ahead(f), 2.8): # Nor over one behind it.
			m.back = 0.0
			return Vector2(m.get("avoid", 1.0), 1.0 if not _edge(f, ahead(f), 2.8) else 0.0)
		return Vector2(m.get("avoid", 1.0), -1.0)
	if absf(vf) < 1.5 and f.is_on_floor():
		m.stuck = m.get("stuck", 0.0) + dt
		if m.stuck > 0.5:
			m.stuck = 0.0
			m.back = 0.45
			m.avoid = -1.0 if m.get("avoid", -1.0) > 0.0 else 1.0
	else:
		m.stuck = 0.0
	var off := angle_difference(f.facing, atan2(-way.x, -way.z))
	var out := Vector2(clampf(-off * 2.5, -1.0, 1.0), 1.0 if absf(off) < 1.2 else 0.55)
	if not f.is_on_floor():
		return out
	var from := f.global_position + Vector3.UP * 0.45
	var look := 3.0 + absf(vf) * 0.25
	var wall := f.arena.ray(from, from + ahead(f) * look)
	if not wall.is_empty() and wall.normal.y < 0.5 and not _stairs(f, wall):
		var room := func(aside: Vector3) -> float:
			var h := f.arena.ray(from, from + (ahead(f) + aside).normalized() * look * 1.4)
			return look * 2.0 if h.is_empty() else from.distance_to(h.position)
		if from.distance_to(wall.position) < look and absf(off) < 1.0:
			out = Vector2(1.0 if room.call(right(f)) >= room.call(-right(f)) else -1.0, 0.7)
	var going := f.velocity * Vector3(1, 0, 1)
	var fast := going.length()
	if (fast > 1.0 and _edge(f, going / fast, _stops(fast))) or _edge(f, ahead(f), maxf(_stops(vf) * 0.8, 2.6)):
		out.y = -1.0 if vf > 0.5 else 0.0
	return out


## Metres it takes to stop, and a little more.
static func _stops(fast: float) -> float:
	return fast * absf(fast) / (2.0 * BRAKES) + fast * 0.1 + 2.2


## Whether it can jump now and still come down on something.
static func may_hop(f: Fighter) -> bool:
	var going := f.velocity * Vector3(1, 0, 1)
	return not f.is_on_floor() or going.length() < 1.0 or not _edge(f, going.normalized(), going.length() * 1.1 + 5.0)


## Whether there is nothing to drive on somewhere within so many metres that way.
static func _edge(f: Fighter, way: Vector3, far: float) -> bool:
	var d := 1.4
	while d < far + 0.8:
		var at := f.global_position + way * minf(d, far) + Vector3.UP * 0.6
		if f.arena.ray(f.global_position + Vector3.UP * 0.6, at).is_empty() and f.arena.ray(at, at + Vector3.DOWN * 7.0).is_empty():
			return true
		d += 1.6
	return false


## The king goes for whoever is closest, and then for somebody he hasn't just run over.
static func _asgore(f: Fighter, dt: float) -> Vector2:
	var best: Fighter = null
	var score := INF
	var last: Dictionary = f.mem.get("rammed", {})
	for v in f.arena.enemies(f):
		if v.flag("unseen"):
			continue
		var d := v.global_position - f.global_position
		var s := d.length() + absf(d.y) * 3.0
		if f.arena.clock - float(last.get(v.get_instance_id(), -99.0)) < FLAT_AGAIN or v.untouchable():
			s += 1000.0
		if s < score:
			score = s
			best = v
	if best == null:
		return _pilot(f, ahead(f).rotated(Vector3.UP, -0.4), dt)
	var to := best.global_position - f.global_position
	if score >= 1000.0 and to.length() < 9.0: # On past them, for a run-up.
		return _pilot(f, ahead(f), dt)
	if absf(to.y) > 1.5 or f.arena.wall_between(f.global_position + Vector3.UP * 0.6, best.center()):
		f.mem.find = f.mem.get("find", 0.0) - dt
		if f.mem.find <= 0.0:
			f.mem.find = 0.4
			f.mem.road = f.arena.path(f.global_position, best.global_position, false)
		var road: PackedVector3Array = f.mem.get("road", PackedVector3Array())
		for p in road:
			if Vector2(p.x - f.global_position.x, p.z - f.global_position.z).length() > 2.5:
				to = p - f.global_position
				break
	return _pilot(f, (to * Vector3(1, 0, 1)).normalized(), dt)


# --- The camera ------------------------------------------------------------------------------------------------------

## Swings back behind the car once nobody has moved it for a moment.
static func follow(f: Fighter, dt: float) -> void:
	if f.pad == null or f.state != Fighter.S.FREE:
		return
	var m := f.mem
	var yaw := f.pad.intent.yaw
	if absf(angle_difference(yaw, m.get("cam", yaw))) > 0.004:
		m.look = 0.9
	m.look = maxf(m.get("look", 0.0) - dt, 0.0)
	m.cam = yaw
	var vf := along(f)
	if m.look > 0.0 or absf(vf) < 2.0:
		return
	var off := angle_difference(yaw, f.facing if vf >= 0.0 else f.facing + PI)
	if absf(off) < 0.01:
		return
	f.pad.intent.yaw = wrapf(yaw + off * clampf(3.2 * dt, 0.0, 1.0), -PI, PI)
	m.cam = f.pad.intent.yaw
