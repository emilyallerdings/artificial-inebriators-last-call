extends RigidBody3D
## The body of a bowling ball: rolls, bounces off walls, floors, loose props, other balls and people. The Shot it belongs to follows it, so what
## it hits, for whom and how hard stays the Shot's business. Every machine rolls its own; whoever threw it says now and then where it really is.

const Bowling := preload("res://src/roster/parts/bowling.gd")
const LAYER := 16 ## Nothing else is on it: they only meet each other there.
const SPEED := 20.0
const SLOW := 4.0 ## Rolls people over from this speed up.
const LIFE := 5.0
const AGAIN := 0.8 ## Seconds until it can hit the same person again.
const TELL := 0.15

var shot: Shot
var _whose: Fighter
var _was := Vector3.ZERO ## Its velocity a tick ago.
var _quiet := 0.0
var _tell := TELL
var _off := Vector3.ZERO ## How far the picture lags behind after somebody has said where it is.
var _kept: Variant ## How it was moving when time stopped for it.
var _spun := Vector3.ZERO


## What a shot needs for it. high: its radius.
static func shot_of(c: Cast, high: float) -> Dictionary:
	var up := clampf(sin(c.f.intent.pitch), 0.0, 0.8) # Thrown up if he looks up, but never into the floor.
	var from := c.f.global_position + c.flat() * 0.9 + Vector3.UP * (high + 0.12)
	var source := c.f.global_position + Vector3.UP * (high + 0.12)
	var wall := c.arena.ray(source, from + c.flat() * high)
	if not wall.is_empty():
		from = source + c.flat() * maxf(source.distance_to(wall.position) - high - 0.05, 0.0)
	return {"speed": SPEED, "up": SPEED * up + 2.0, "life": LIFE, "pierce": true, "ghost": true, "steady": true, "again": AGAIN, "radius": high + 0.2, "from": from, "source": source,
		"spin": 0.001, # So that it isn't turned to where it flies.
		"on_tick": follow, "judge": meet, "moved": moved}


static func put_in(s: Shot, high: float, big: bool) -> void:
	var b := Bowling.new()
	b.shot = s
	b._whose = s.owner_f
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = high
	shape.shape = ball
	b.add_child(shape)
	var stuff := PhysicsMaterial.new()
	stuff.bounce = 0.62 if big else 0.76
	stuff.friction = 0.25
	b.physics_material_override = stuff
	b.mass = 14.0 if big else 6.0
	b.continuous_cd = true
	b.can_sleep = false
	b.linear_damp = 0.12
	b.angular_damp = 0.1
	var real := not s.owner_f is Phantom
	b.collision_layer = LAYER if real else 0
	b.collision_mask = 1 | 4 | (LAYER if real else 0)
	b.top_level = true
	s.add_child(b)
	s.set_meta("ball", b)
	b.global_position = s.global_position
	b.linear_velocity = s.velocity
	b._was = s.velocity
	b.angular_velocity = Vector3.UP.cross(s.velocity) / high
	b.reset_physics_interpolation()


func _physics_process(_dt: float) -> void:
	var still := is_instance_valid(shot.owner_f) and shot.owner_f.flag("stopped")
	if still and _kept == null:
		_kept = linear_velocity
		_spun = angular_velocity
		freeze = true
	elif not still and _kept != null:
		freeze = false
		linear_velocity = _kept
		angular_velocity = _spun
		_kept = null


static func follow(s: Shot, dt: float) -> void:
	if s.has_meta("ball"):
		(s.get_meta("ball") as Bowling)._lead(s, dt)


func _lead(s: Shot, dt: float) -> void:
	if s.owner_f != _whose: # Hit back.
		_whose = s.owner_f
		linear_velocity = s.velocity
		_was = s.velocity
	var arena := s.cast.arena
	if global_position.y < arena.map.kill_y:
		s.life = 0.0
	if s.life <= dt and s.owner_f is Phantom: # Without the sparks everybody would see.
		s.queue_free()
		return
	s.velocity = (global_position - s.global_position) / dt
	s.o.radius = s.o.wide if linear_velocity.length() > SLOW else -99.0
	var bump := (linear_velocity - _was - Vector3.DOWN * Fighter.GRAVITY * dt).length()
	_was = linear_velocity
	_quiet -= dt
	if bump > 2.6 and _quiet <= 0.0:
		_quiet = 0.09
		Sfx.at("sfx/grand_dad/drop", global_position, clampf(bump * 0.7 - 19.0, -17.0, -3.0), 1.0 if mass < 10.0 else 0.8)
		if bump > 9.0:
			arena.fx.only = s.owner_f.seen_by if s.owner_f is Phantom else 0
			arena.fx.dust(global_position, 4)
			arena.fx.only = 0
	_off = _off.lerp(Vector3.ZERO, 1.0 - exp(-dt * 14.0))
	s._look.global_transform = Transform3D(global_basis.scaled(Vector3.ONE * clampf(s.life / 0.25, 0.05, 1.0)), s.global_position + s.velocity * dt + _off)
	if s.owner_f.is_local and arena.multiplayer.get_peers().size() > 0:
		_tell -= dt
		if _tell <= 0.0:
			_tell = TELL
			arena.move_shot.rpc(s.key, global_position, linear_velocity)


## On the machine that decides: a slow one hurts less, and it bounces off whoever it hits.
static func meet(s: Shot, v: Fighter, _from: Vector3, _to: Vector3, h: Dictionary) -> void:
	var b := s.get_meta("ball") as Bowling
	var fast := b.linear_velocity
	h.dmg = float(h.dmg) * clampf(fast.length() / (SPEED * 0.8), 0.35, 1.0)
	h.dir = fast
	var out := (b.global_position - v.center()) * Vector3(1, 0, 1)
	out = out.normalized() if out.length() > 0.05 else (fast * Vector3(-1, 0, -1)).normalized()
	if fast.dot(out) < 0.0:
		b.linear_velocity = fast.bounce(out) * 0.85 + Vector3.UP * 2.5
	b._tell = 0.0


## On the others: where it is for whoever threw it.
static func moved(s: Shot, at: Vector3, vel: Vector3) -> void:
	var b := s.get_meta("ball") as Bowling
	b._off += b.global_position - at
	if b._off.length() > 3.0:
		b._off = Vector3.ZERO
	b.global_position = at
	b.linear_velocity = vel
	b._was = vel
