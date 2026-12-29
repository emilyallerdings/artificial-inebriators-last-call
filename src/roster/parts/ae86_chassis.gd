extends Node
## What makes the AE86 a car and not a box that slides: wheels that roll and steer, a body on springs that squats, dives, leans and
## bounces, tyres that stay on slopes, King Asgore behind the wheel, and the engine. Only for show; each machine works out its own.
## Moves call pose() on every tick they want to turn or tip the whole car. When they stop, it settles by itself, however they ended.

const AXLE := 1.2 ## Metres from the middle to either axle.
const TRACK := 0.7 ## And to the wheels on either side.
const HUB := 0.3 ## Middle of a wheel above the floor.
const STIFF := 15.0
const DAMP := 9.0

var f: Fighter
var body: Body
var king: Body
var turn := 0.0 ## Degrees to the left.
var nose := 0.0 ## Degrees down.
var roll := 0.0 ## Degrees, the left side up.
var ahead := 0.0 ## Metres.
var rev := 0.0 ## Foot down though it isn't moving, 0-1.
var wreck := -1.0 ## Seconds since the wheels came off (see death_acts.gd), below 0: they are on.
var burn := 0.0 ## Rear wheels spinning faster than the car goes, 0-1.

var _posed := false
var _wheels: Array[Node3D] = [] ## Front left, front right, rear left, rear right.
var _hubs: Array[Vector3] = []
var _shell: Node3D
var _spin := [0.0, 0.0]
var _steer := 0.0
var _slow := Vector3.ZERO ## The velocity a moment ago.
var _tilt := Vector3.ZERO ## Of the body on its springs: nose down, up (metres), left side up.
var _tilt_v := Vector3.ZERO
var _slope := Vector3.ZERO ## Of the floor, the same way round.
var _rpm := 0.0
var _smoke := 0.0
var _idle: AudioStreamPlayer3D
var _drive: AudioStreamPlayer3D


static func on(f_: Fighter, body_: Body, king_: Body) -> Node:
	var n: Node = new()
	n.f = f_
	n.body = body_
	n.king = king_
	for w: String in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
		var wheel := body_.model.find_child(w, true, false) as Node3D
		n._wheels.append(wheel)
		n._hubs.append(wheel.position)
	for m in n._wheels[0].get_parent().get_children():
		if m is MeshInstance3D and m not in n._wheels:
			n._shell = m
	n._shell.add_child(king_)
	body_.add_child(n)
	f_.set_meta("chassis", n)
	return n


## From a move, each tick: the whole car turned, tipped over an axle, moved ahead, up on the wheels of one side.
func pose(turn_: float, nose_ := 0.0, ahead_ := 0.0, roll_ := 0.0) -> void:
	turn = turn_
	nose = nose_
	ahead = ahead_
	roll = roll_
	_posed = true


## A point on the car, in metres to the left, up and ahead of its middle.
func point(at: Vector3) -> Vector3:
	return body.model.global_transform * at


func _physics_process(dt: float) -> void:
	if not is_instance_valid(f):
		return
	if f.arena == null: # In the menus: only a burnout turns anything (idle_acts.gd wags the tail).
		if absf(body.rotation.y) > 0.01:
			_spin[1] = fposmod(_spin[1] + 17.0 * dt, TAU)
			_place()
		return
	var held := f.flag("stopped") or f.flag("frozen")
	_engine(dt, held)
	if held or f.freeze > 0.0:
		return
	var wild := f.state in [Fighter.S.LAUNCHED, Fighter.S.HELD] or (f.state == Fighter.S.DEAD and f.velocity.length() > 1.0) # Not thrown: he stays on his wheels.
	var floor_now := f.grounded() and not wild
	if not _posed: # The move is over, or was cut off.
		var k := 1.0 - exp(-dt * 16.0)
		turn = lerpf(wrapf(turn, -180.0, 180.0), 0.0, k)
		nose = lerpf(nose, 0.0, k)
		ahead = lerpf(ahead, 0.0, k)
		roll = lerpf(roll, 0.0, k)
	_posed = false
	_roll_on(dt, floor_now)
	_bounce(dt, wild)
	_feel_floor(dt, floor_now, wild)
	_place()
	if king.visible:
		_drink_and_drive(dt)
	rev = move_toward(rev, 0.0, dt * 3.0)
	burn = move_toward(burn, 0.0, dt * 3.0)


## Wheels turn as fast as the floor goes by and point where the car is really going, so it steers against its own drifts.
func _roll_on(dt: float, floor_now: bool) -> void:
	var flat := f.velocity * Vector3(1, 0, 1)
	var speed := flat.length()
	var heading := f.facing + deg_to_rad(turn)
	var want := 0.0
	var way := 1.0
	var slip := 0.0
	if speed > 1.5:
		slip = wrapf(atan2(-flat.x, -flat.z) - heading, -PI, PI)
		way = cos(slip)
		want = clampf(slip if way >= 0.0 else -wrapf(slip - PI, -PI, PI), -0.55, 0.55)
	_steer = lerpf(_steer, want, 1.0 - exp(-dt * 12.0))
	# Slower than in truth, or the spokes seem to turn backwards.
	var step := clampf(speed * way * 2.0, -18.0, 18.0) * dt
	_spin[0] = fposmod(_spin[0] + step, TAU)
	_spin[1] = fposmod(_spin[1] + lerpf(step, 18.0 * dt, clampf(burn, 0.0, 1.0)), TAU)
	_smoke -= dt
	if floor_now and _smoke <= 0.0 and (burn > 0.3 or absf(sin(slip)) > 0.6 and speed > 5.0) and not f.flag("unseen"):
		_smoke = 0.05
		for x: float in [-TRACK, TRACK]:
			f.arena.fx.smoke(point(Vector3(x, 0.12, -AXLE - 0.15)), 0.75, Color(0.92, 0.92, 0.94, 0.36), 2, 0.8)


## Springs: the body lags behind whatever the wheels do.
func _bounce(dt: float, wild: bool) -> void:
	var pull := (f.velocity - _slow) * 9.0
	_slow = _slow.lerp(f.velocity, 1.0 - exp(-dt * 9.0))
	pull = Basis(Vector3.UP, f.facing + deg_to_rad(turn) + PI).inverse() * pull
	var goal := Vector3.ZERO
	if not wild:
		goal = Vector3(clampf(-pull.z * 0.11, -6.0, 6.0) - rev * 2.5, clampf(-pull.y * 0.0016, -0.1, 0.07), clampf(pull.x * 0.12, -6.5, 6.5))
	_tilt_v += ((goal - _tilt) * STIFF * STIFF - _tilt_v * DAMP) * dt
	_tilt += _tilt_v * dt
	_tilt = _tilt.clamp(Vector3(-6, -0.1, -7), Vector3(6, 0.09, 7))


## All four wheels on the floor, on ramps and steps too. In the air the nose goes the way the car flies.
func _feel_floor(dt: float, floor_now: bool, wild: bool) -> void:
	var goal := Vector3.ZERO
	if floor_now:
		var b := Basis(Vector3.UP, f.facing + deg_to_rad(turn) + PI)
		var at := f.global_position
		var h := []
		for p: Vector3 in [b.z * AXLE, -b.z * AXLE, b.x * TRACK, -b.x * TRACK]:
			var hit := f.arena.ray(at + p + Vector3.UP * 0.9, at + p + Vector3.DOWN * 0.9)
			h.append(null if hit.is_empty() or hit.normal.y < 0.6 else hit.position.y - at.y)
		if h[0] != null and h[1] != null:
			goal.x = rad_to_deg(atan2(h[1] - h[0], AXLE * 2.0))
			goal.y = clampf((h[0] + h[1]) * 0.5, -0.25, 0.45)
		if h[2] != null and h[3] != null:
			goal.z = rad_to_deg(atan2(h[2] - h[3], TRACK * 2.0))
	elif not wild:
		goal.x = clampf(-f.velocity.y * 1.1, -9.0, 14.0)
	_slope = _slope.lerp(goal, 1.0 - exp(-dt * (16.0 if floor_now else 6.0)))


func _place() -> void:
	var whole := Transform3D(Basis(Vector3.UP, PI), Vector3(0, _slope.y, -ahead)) * Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3.ZERO)
	whole.basis = whole.basis * Basis(Vector3.RIGHT, deg_to_rad(_slope.x)) * Basis(Vector3.BACK, deg_to_rad(_slope.z))
	var tip := _about(Vector3(0, 0, AXLE * signf(nose)), Basis(Vector3.RIGHT, deg_to_rad(nose))) * _about(Vector3(-TRACK * signf(roll), 0, 0), Basis(Vector3.BACK, deg_to_rad(roll)))
	body.model.transform = whole * tip
	_shell.transform = _about(Vector3(0, HUB, 0), Basis(Vector3.RIGHT, deg_to_rad(_tilt.x)) * Basis(Vector3.BACK, deg_to_rad(_tilt.z))).translated(Vector3(0, _tilt.y, 0))
	for i in 4:
		_wheels[i].transform = Transform3D((Basis(Vector3.UP, _steer) if i < 2 else Basis.IDENTITY) * Basis(Vector3.RIGHT, _spin[i / 2]), _hubs[i])
	if wreck < 0.0:
		return
	# The body drops onto the floor and bounces once; the wheels roll a little way out and lie down.
	var drop := minf(wreck / 0.14, 1.0)
	var hop := 0.05 * sin(clampf((wreck - 0.14) / 0.16, 0.0, 1.0) * PI)
	_shell.position.y += -0.17 * drop * drop + hop
	for i in 4:
		var side := 1.0 if _hubs[i].x > 0.0 else -1.0
		var out := 1.0 - exp(-wreck * 4.0)
		var lies := smoothstep(0.25, 0.75, wreck - 0.06 * i)
		_wheels[i].transform = Transform3D(Basis(Vector3.BACK, -side * PI * 0.5 * lies) * _wheels[i].basis, _hubs[i] + Vector3(side * 0.75 * out, (0.1 - HUB) * lies, (0.35 if i < 2 else -0.35) * out))


## Turned round a point that stays where it is.
static func _about(at: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, at - b * at)


## He doesn't fit under the roof. One hand is on the wheel, the other one is waving at people, and he sways more than the car does.
func _drink_and_drive(dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	king.stance.spine = Vector3(6.0 + _tilt.x * 1.5, 0, -_tilt.z * 1.6 + sin(t * 5.0) * 7.0)
	king.stance.head = Vector3(-6, sin(t * 3.1) * 14.0, sin(t * 5.0 - 0.8) * 9.0)
	king.stance.arm_l = Vector3(160, 24.0 + sin(t * 13.0) * 14.0, 0)
	if wreck >= 0.0: # That was his car.
		var x := smoothstep(0.1, 0.6, wreck)
		king.stance.spine = (king.stance.spine as Vector3).lerp(Vector3(26, 0, 6), x)
		king.stance.head = (king.stance.head as Vector3).lerp(Vector3(46, 0, 14), x)
		king.stance.arm_l = (king.stance.arm_l as Vector3).lerp(Vector3(36, 30, 0), x)
	king.animate(dt, Vector3.ZERO, "ground", 0.0)


# --- The engine ------------------------------------------------------------------------------------------------------

func _engine(dt: float, held: bool) -> void:
	if _idle == null:
		_idle = _loop("sfx/ae86/idle")
		_drive = _loop("sfx/ae86/drive")
	if not f.alive() or f.arena.phase == Arena.Phase.OVER or f.flag("unseen"):
		_rpm = 0.0
		for p: AudioStreamPlayer3D in [_idle, _drive]:
			p.stop()
		return
	for p: AudioStreamPlayer3D in [_idle, _drive]:
		p.stream_paused = held # Time stands still for it too.
		if not p.playing and not held:
			p.play()
	var speed := (f.velocity * Vector3(1, 0, 1)).length()
	var want := clampf(speed / 11.0, 0.0, 1.0) if speed > 0.8 else 0.0
	if f.state == Fighter.S.FREE and not f.grounded(): # Nothing under the wheels to hold it back.
		want = maxf(want, 0.6)
	want = maxf(want, maxf(rev, burn))
	_rpm = move_toward(_rpm, want, dt * (3.2 if want > _rpm else 2.0))
	_idle.volume_db = lerpf(-15.0, -34.0, clampf(_rpm * 2.0, 0.0, 1.0))
	_idle.pitch_scale = 1.0 + _rpm * 0.8
	_drive.volume_db = lerpf(-38.0, -14.0, sqrt(_rpm))
	_drive.pitch_scale = lerpf(0.36, 1.08, _rpm)


func _loop(event: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	var s := Sfx.clip(event)
	if s:
		s = s.duplicate()
		s.set("loop", true)
	p.stream = s
	p.bus = &"Sfx"
	p.unit_size = 9.0
	p.max_distance = 45.0
	p.volume_db = -40.0
	f.add_child(p)
	p.position.y = 0.6
	return p
