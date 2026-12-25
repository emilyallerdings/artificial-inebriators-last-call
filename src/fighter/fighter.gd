class_name Fighter
extends CharacterBody3D
## One fighter in the arena. The machine that owns it moves it and decides what it does and hits; the others follow.
## Health belongs to the host.

enum S { FREE, HURT, LAUNCHED, HELD, DEAD }

const GRAVITY := 28.0
const JUMP := 11.2
const DODGE_SPEED := 19.0
const DODGE_TIME := 0.24
const DODGE_EVERY := 1.1
const SPLAT_SPEED := 13.0
const PACKED := 29 ## Bytes per fighter in Arena.states.

var def: FighterDef
var arena: Arena
var body: Body
var seat := 0
var team := -1
var is_local := true ## This machine moves it.
var intent := Intent.new()
var pad: Pad
var bot: Bot

var state := S.FREE
var health := 100.0
var ult := 0.0
var cast: Cast
var cooldowns := [0.0, 0.0, 0.0, 0.0]
var cooldown_full := [1.0, 1.0, 1.0, 1.0]
var mem := {} ## Free for the fighter's own script.
var buffs := {} ## id -> {left, fields}
var target: Fighter ## Nearest to the aim, for lunges, assist and the interface.
var last_hit_by := -1
var last_hit_time := -99.0

var freeze := 0.0 ## Hit-stop.
var stun := 0.0
var safe := 0.0 ## Untouchable for this long.
var dodge_t := 0.0
var dodge_wait := 0.0
var dodge_dir := Vector3.ZERO
var facing := 0.0
var held_by: Fighter

var _air_jumps := 1
var _air_dodge := true
var _coyote := 0.0
var _buffer := {}
var _step := 0
var _step_left := 0.0
var _face_aim := 0.0
var _dash := Vector3.ZERO
var _dash_left := 0.0
var _dash_full := 1.0
var _dash_ease := true
var _launch_t := 0.0
var _splats := 0
var _was_floor := true
var _fall := 0.0
var _step_phase := 0.0
var _net_pos := Vector3.ZERO
var _net_vel := Vector3.ZERO
var _told := 0 ## Hits, knockouts and respawns so far: news from before the last one is old and ignored.
var _shape := CollisionShape3D.new()


func setup(arena_: Arena, seat_: int, def_: FighterDef) -> void:
	arena = arena_
	seat = seat_
	def = def_
	name = "Fighter%d" % seat
	collision_layer = 2
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.35
	var c := CapsuleShape3D.new()
	c.radius = minf(def.radius, 0.6)
	c.height = maxf(minf(def.height, 2.2), c.radius * 2.0 + 0.1)
	_shape.shape = c
	_shape.position.y = c.height * 0.5
	add_child(_shape)
	body = Body.new()
	add_child(body)
	body.setup(def)
	def.dress(self, body)
	health = def.max_health()


# --- Questions -------------------------------------------------------------------------------------------------------

func alive() -> bool:
	return state != S.DEAD


func radius() -> float:
	return def.radius * size()


func size() -> float:
	return stat("size")


func center() -> Vector3:
	return global_position + Vector3.UP * def.height * 0.55 * size()


func top() -> Vector3:
	return global_position + Vector3.UP * (def.height * size() + 0.25)


## Where things leave from: chest height, a little ahead.
func muzzle(ahead := 0.6, side := 0.25) -> Vector3:
	var b := Basis(Vector3.UP, intent.yaw)
	return global_position + (Vector3.UP * def.height * 0.72 + b * Vector3(side, 0, -ahead)) * size()


func dodging() -> bool:
	return dodge_t > 0.0


func untouchable() -> bool:
	return safe > 0.0 or dodge_t > 0.0 or state == S.DEAD


func color() -> Color:
	return Game.color_of(seat)


func aim() -> Vector3:
	return intent.aim()


## The product of a number across everything affecting the fighter. Known: speed, damage, knock, taken, size, gravity, haste, jump.
func stat(key: String) -> float:
	var v := 1.0
	for b: Dictionary in buffs.values():
		v *= float(b.fields.get(key, 1.0))
	return v


func has_buff(id: String) -> bool:
	return buffs.has(id)


# --- Effects over time -----------------------------------------------------------------------------------------------

## Changes numbers for a while, on whichever machine calls it (move timelines run everywhere, so from there it is everywhere).
## fields: the numbers in stat(), plus root, frozen, unseen, tough (true/false), color (glow).
func buff(id: String, secs: float, fields := {}) -> void:
	buffs[id] = {"left": secs, "full": secs, "fields": fields}
	_apply_size()


func unbuff(id: String) -> void:
	if buffs.erase(id):
		_apply_size()


func flag(key: String) -> bool:
	for b: Dictionary in buffs.values():
		if b.fields.get(key, false):
			return true
	return false


func _apply_size() -> void:
	var s := size()
	create_tween().tween_property(body, "scale", Vector3.ONE * s, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_shape.scale = Vector3.ONE * minf(s, 1.6)
	_shape.position.y = (_shape.shape as CapsuleShape3D).height * 0.5 * minf(s, 1.6)


# --- Every tick ------------------------------------------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	if state == S.DEAD:
		velocity.y -= GRAVITY * 0.6 * dt
		global_position += velocity * dt
		body.animate(dt, velocity, "dead", 0.0)
		return
	if is_local and arena.running():
		if pad:
			var near := 1.0 if is_instance_valid(target) and _on_reticle(target) else 0.0
			pad.read(dt, near)
			intent = pad.intent
		elif bot:
			bot.think(dt)
	elif is_local:
		if pad:
			pad.read(dt)
			intent.yaw = pad.intent.yaw
			intent.pitch = pad.intent.pitch
		intent.move = Vector3.ZERO
		intent.set_buttons(0)
	if freeze > 0.0:
		freeze -= dt
		if is_local:
			_remember_buttons(dt)
		return
	_timers(dt)
	# People need this at once; for everybody else some twenty times a second is enough.
	if pad or (Engine.get_physics_frames() + seat) % 3 == 0 or not is_instance_valid(target) or not target.alive():
		target = arena.aimed_at(self)
	def.tick(self, dt)
	if cast:
		cast.tick(dt)
	if is_local:
		_remember_buttons(dt)
		_own_tick(dt)
		if global_position.y < arena.map.kill_y:
			arena.report_fall(self)
	else:
		_follow(dt)
	_show(dt)


func _timers(dt: float) -> void:
	var fast := stat("haste")
	for i in 4:
		cooldowns[i] = maxf(cooldowns[i] - dt * (fast if i > 0 else 1.0), 0.0)
	safe = maxf(safe - dt, 0.0)
	dodge_t = maxf(dodge_t - dt, 0.0)
	dodge_wait = maxf(dodge_wait - dt, 0.0)
	_face_aim = maxf(_face_aim - dt, 0.0)
	_step_left = maxf(_step_left - dt, 0.0)
	if arena.running():
		gain_ult(dt * 0.9)
	for id: String in buffs.keys():
		buffs[id].left -= dt
		if buffs[id].left <= 0.0:
			unbuff(id)
	if state == S.HURT:
		stun -= dt
		if stun <= 0.0:
			state = S.FREE


func gain_ult(points: float) -> void:
	if cast and cast.slot == 3:
		return
	var before := ult
	ult = clampf(ult + points, 0.0, 100.0)
	if before < 100.0 and ult >= 100.0 and pad:
		Sfx.ui("ult_ready")


func _remember_buttons(dt: float) -> void:
	for b: int in _buffer.keys():
		_buffer[b] -= dt
		if _buffer[b] <= 0.0:
			_buffer.erase(b)
	for b: int in [Intent.ATTACK, Intent.SPECIAL, Intent.TRICK, Intent.ULT, Intent.JUMP, Intent.DODGE]:
		if intent.pressed & b:
			_buffer[b] = 0.16
	if cast and cast.move.hold > 0.0 and not cast.released:
		var bit: int = [Intent.ATTACK, Intent.SPECIAL, Intent.TRICK, Intent.ULT][cast.slot]
		if not intent.held & bit:
			arena.release.rpc(seat)


func _want(b: int) -> bool:
	return _buffer.has(b)


func _own_tick(dt: float) -> void:
	if state == S.HELD:
		if not is_instance_valid(held_by) or not held_by.alive() or stun <= 0.0:
			state = S.FREE
			held_by = null
		else:
			stun -= dt
			velocity = Vector3.ZERO
		return
	var floor_now := is_on_floor()
	if floor_now:
		_coyote = 0.1
		_air_jumps = 1
		_air_dodge = true
	else:
		_coyote -= dt
	if state == S.LAUNCHED:
		_launched(dt)
		return
	var stuck := flag("frozen")
	if stuck:
		velocity = Vector3.ZERO
		return
	if state == S.FREE:
		_choose()
	if def.drive(self, dt):
		move_and_slide()
		return
	var rooted := flag("root")
	var walk := 1.0 if state == S.FREE else 0.0
	if cast:
		walk *= cast.move.walk
	var wish := intent.move * def.speed * stat("speed") * walk
	if rooted:
		wish = Vector3.ZERO
	var flat := Vector3(velocity.x, 0, velocity.z)
	var grip := 70.0 if floor_now else 30.0
	if state == S.HURT:
		grip = 26.0
	flat = flat.move_toward(wish, grip * dt)
	if dodge_t > 0.0:
		flat = dodge_dir * DODGE_SPEED * (0.55 + 0.45 * dodge_t / DODGE_TIME)
		velocity.y = maxf(velocity.y, -1.0)
	elif _dash_left > 0.0:
		var k := (0.35 + 0.65 * _dash_left / _dash_full) if _dash_ease else 1.0
		flat = Vector3(_dash.x, 0, _dash.z) * k
		if absf(_dash.y) > 0.01:
			velocity.y = _dash.y * k
		_dash_left -= dt
		if _dash_left <= 0.0:
			flat *= 0.3
	velocity.x = flat.x
	velocity.z = flat.z
	var g := GRAVITY * stat("gravity")
	if cast and cast.move.hover:
		g *= 0.12
		velocity.y = maxf(velocity.y, -2.0)
	if velocity.y < 0.0:
		g *= 1.25
	velocity.y = maxf(velocity.y - g * dt, -38.0)
	if _want(Intent.JUMP) and state == S.FREE and not rooted and (cast == null or cast.t >= cast.move.cancel or cast.landed > 0):
		if _coyote > 0.0 or _air_jumps > 0:
			if _coyote <= 0.0:
				_air_jumps -= 1
			_coyote = 0.0
			_buffer.erase(Intent.JUMP)
			velocity.y = JUMP * stat("jump")
			arena.show_jump.rpc(seat, _air_jumps == 0)
	_fall = velocity.y
	move_and_slide()


func _launched(dt: float) -> void:
	_launch_t += dt
	velocity.y -= GRAVITY * 0.85 * stat("gravity") * dt
	velocity += intent.move * 7.0 * dt
	velocity.x *= 1.0 - 0.35 * dt
	velocity.z *= 1.0 - 0.35 * dt
	var before := velocity
	move_and_slide()
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var n := hit.get_normal()
		var into := -before.dot(n)
		if n.y < 0.5 and into > SPLAT_SPEED and _splats < 1:
			_splats += 1
			velocity = before.bounce(n) * 0.32 + Vector3.UP * 4.0
			arena.report_splat(self, hit.get_position(), n, into)
			return
		if n.y >= 0.5 and into > 9.0:
			velocity = before.bounce(n) * 0.42
			arena.show_bounce.rpc(seat, hit.get_position())
			return
	if is_on_floor() and _launch_t > 0.18:
		get_up()
	elif _launch_t > 0.6 and (_want(Intent.JUMP) or _want(Intent.DODGE)):
		_buffer.erase(Intent.JUMP)
		state = S.FREE
		safe = maxf(safe, 0.25)
		velocity = Vector3(velocity.x * 0.35, JUMP * 0.85, velocity.z * 0.35)
		arena.show_jump.rpc(seat, true)


func get_up() -> void:
	state = S.FREE
	safe = maxf(safe, 0.5)
	velocity *= 0.3


## Turns what is pressed into dodges and moves.
func _choose() -> void:
	if _want(Intent.DODGE) and dodge_wait <= 0.0 and not flag("root") and (is_on_floor() or _air_dodge):
		if cast == null or cast.slot != 3:
			_buffer.erase(Intent.DODGE)
			_air_dodge = is_on_floor()
			dodge_wait = DODGE_EVERY
			var d := intent.move
			if d.length() < 0.2:
				d = Basis(Vector3.UP, intent.yaw) * Vector3.BACK
			arena.show_dodge.rpc(seat, d.normalized())
			return
	if dodge_t > 0.05:
		return
	for slot: int in [3, 1, 2, 0]:
		var bit: int = [Intent.ATTACK, Intent.SPECIAL, Intent.TRICK, Intent.ULT][slot]
		if not (_want(bit) or (slot == 0 and intent.held & bit)):
			continue
		if can_use(slot):
			_buffer.erase(bit)
			_use(slot)
			return


func can_use(slot: int) -> bool:
	if state != S.FREE or cooldowns[slot] > 0.0 or (slot == 3 and ult < 100.0):
		return false
	var m := def.pick(self, slot, _step if _step_left > 0.0 else 0)
	if m == null or (not m.air and not is_on_floor()):
		return false
	if cast == null:
		return true
	if cast.slot == 3:
		return false
	# A hit lets you go straight into a different move.
	return cast.t >= cast.move.cancel or (slot != cast.slot and cast.landed > 0 and cast.slot == 0)


func _use(slot: int) -> void:
	if _step_left <= 0.0:
		_step = 0
	var step := _step
	_step = step + 1
	var t := target.seat if is_instance_valid(target) else -1
	arena.cast_move.rpc(seat, slot, step, global_position, intent.yaw, intent.pitch, t, randi())


## Every machine, when the owner starts a move.
func begin_cast(slot: int, step: int, pos: Vector3, yaw: float, pitch: float, target_seat: int, roll: int, id: int) -> void:
	if not alive():
		return
	if cast:
		cast.finish()
	if not is_local:
		_net_pos = pos
		intent.yaw = yaw
		intent.pitch = pitch
	var m := def.pick(self, slot, step)
	if m == null:
		return
	safe = 0.0
	var c := Cast.new()
	c.f = self
	c.arena = arena
	c.move = m
	c.slot = slot
	c.step = step
	c.id = id
	c.rng.seed = roll
	c.target = arena.by_seat(target_seat)
	cast = c
	cooldowns[slot] = m.cooldown
	cooldown_full[slot] = maxf(m.cooldown, 0.01)
	if slot == 3:
		ult = 0.0
		arena.fx.ult_burst(self)
	facing = yaw
	_face_aim = m.duration + 0.25
	_step_left = m.duration + 0.55
	if m.anim:
		body.play(m.anim)
	if m.lunge > 0.0 and is_local:
		c.lunge(m.lunge)


func end_cast() -> void:
	cast = null
	_step_left = 0.5


func stop_cast() -> void:
	if cast:
		cast.finish()
	cast = null
	body.stop()


func dash(vel: Vector3, secs: float, ease_out := true) -> void:
	_dash = vel
	_dash_left = secs
	_dash_full = maxf(secs, 0.01)
	_dash_ease = ease_out


func begin_dodge(dir: Vector3) -> void:
	if cast:
		stop_cast()
	dodge_dir = dir
	dodge_t = DODGE_TIME
	_dash_left = 0.0
	facing = atan2(-dir.x, -dir.z)
	body.play(_ROLL)
	body.squash(-0.35)
	Sfx.at("dash", center(), -5.0)
	arena.fx.dust(global_position, 7, -dir)


static var _ROLL := Clip.make(0.34, [
	[0.0, {"spine": 20}],
	[0.07, {"hips_at": [0, -0.32, 0], "hips": 28, "spine": 42, "chest": 18, "head": 24, "arm_l": [60, 20], "arm_r": [60, 20], "fore_l": 120, "fore_r": 120,
		"leg_l": [70, 6], "leg_r": [20, 6], "shin_l": 100, "shin_r": 95}],
	[0.22, {"hips_at": [0, -0.28, 0], "hips": 22, "spine": 34, "chest": 12, "head": 10, "arm_l": [20, 30], "arm_r": [40, 30], "fore_l": 100, "fore_r": 100,
		"leg_l": [30, 6], "leg_r": [60, 6], "shin_l": 70, "shin_r": 105}],
	[0.34, {}],
], {"aims": false})


# --- Being hit -------------------------------------------------------------------------------------------------------

## Every machine, with what the host decided.
func take(h: Dictionary) -> void:
	var by := arena.by_seat(h.a)
	_told += 1
	health = h.hp
	last_hit_by = h.a if h.a >= 0 else last_hit_by
	last_hit_time = arena.clock
	gain_ult(h.d * 0.6)
	if by:
		by.gain_ult(h.d)
		by.def.on_hit(by, self, h.get("t", ""))
		def.on_hurt(self, by, h.d)
	body.flash(Color.WHITE if h.l else Color(1, 0.8, 0.7), 1.0)
	body.squash(-0.22 if h.l else -0.1)
	var stop: float = h.s
	freeze = maxf(freeze, stop)
	if by and h.get("melee", true) and by.cast:
		by.freeze = maxf(by.freeze, stop * 0.85)
	if h.has("b"):
		buff(h.b[0], h.b[1], h.b[2])
	var firm: bool = (cast != null and cast.move.tough and not h.l) or (cast != null and cast.move.tough and (h.k as Vector3).length() < 16.0) or flag("tough")
	if h.get("h", 0.0) > 0.0 and by:
		stop_cast()
		state = S.HELD
		held_by = by
		stun = h.h
	elif not firm:
		stop_cast()
		_dash_left = 0.0
		dodge_t = 0.0
		if h.l:
			state = S.LAUNCHED
			_launch_t = 0.0
			_splats = 0
			held_by = null
			velocity = h.k
			var out: Vector3 = h.k
			facing = atan2(out.x, out.z)
		elif state != S.LAUNCHED and state != S.HELD:
			state = S.HURT
			stun = h.st
			velocity = h.k + Vector3(0, minf(velocity.y, 2.0), 0)
			if by:
				var to := by.global_position - global_position
				facing = atan2(-to.x, -to.z)
		elif state == S.LAUNCHED:
			velocity += (h.k as Vector3) * 0.5 + Vector3.UP * 2.0
	_net_vel = velocity
	if h.d > 4.0 and h.hp > 0.0 and randf() < 0.3:
		Sfx.voice(self, def.id, "hurt")


func die(vel: Vector3) -> void:
	_told += 1
	stop_cast()
	state = S.DEAD
	velocity = vel
	held_by = null
	buffs.clear()
	collision_layer = 0
	ult *= 0.5
	Sfx.voice(self, def.id, "death")


func spawn(at: Vector3, yaw: float) -> void:
	stop_cast()
	_told += 1
	global_position = at
	_net_pos = at
	_net_vel = Vector3.ZERO
	velocity = Vector3.ZERO
	state = S.FREE
	health = def.max_health()
	safe = 1.5
	stun = 0.0
	freeze = 0.0
	held_by = null
	cooldowns = [0.0, 0.0, 0.0, 0.0]
	collision_layer = 2
	visible = true
	facing = yaw
	intent.yaw = yaw
	intent.pitch = -0.12
	if pad:
		pad.intent.yaw = yaw
		pad.intent.pitch = -0.12
	mem.clear()
	buffs.clear()
	body.scale = Vector3.ONE
	body.fade(0.0)
	reset_physics_interpolation()
	Sfx.voice(self, def.id, "spawn")


# --- Other machines' fighters ----------------------------------------------------------------------------------------

func pack() -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(PACKED)
	b[0] = seat
	b[1] = _told & 0xff
	for i in 3:
		b.encode_float(2 + i * 4, global_position[i])
		b.encode_half(14 + i * 2, velocity[i])
	b.encode_half(20, wrapf(intent.yaw, -PI, PI))
	b.encode_half(22, intent.pitch)
	b.encode_half(24, wrapf(facing, -PI, PI))
	b[26] = state | (8 if is_on_floor() else 0)
	b[27] = int(clampf(dodge_t, 0.0, 2.5) * 100.0)
	b[28] = int(clampf(safe, 0.0, 2.5) * 100.0)
	return b


func unpack(b: PackedByteArray, at: int) -> void:
	var pos := Vector3(b.decode_float(at + 2), b.decode_float(at + 6), b.decode_float(at + 10))
	var vel := Vector3(b.decode_half(at + 14), b.decode_half(at + 16), b.decode_half(at + 18))
	var look := Vector3(b.decode_half(at + 20), b.decode_half(at + 22), b.decode_half(at + 24))
	if not (pos.is_finite() and vel.is_finite() and look.is_finite()) or pos.length() > 2000.0 or state == S.DEAD:
		return
	# Sent before its owner knew about the last hit or respawn: old news.
	var ahead := wrapi(b[at + 1] - _told, -128, 128)
	if ahead < 0:
		return
	_net_pos = pos
	_net_vel = vel
	velocity = vel
	intent.yaw = look.x
	intent.pitch = look.y
	facing = look.z
	var st := b[at + 26] & 7
	if st < S.DEAD:
		if state == S.HELD and st != S.HELD:
			held_by = null
		state = st as S
	dodge_t = b[at + 27] * 0.01
	safe = b[at + 28] * 0.01
	_was_floor = b[at + 26] & 8 != 0


func _follow(dt: float) -> void:
	if state == S.HELD:
		return
	if state == S.LAUNCHED:
		_net_vel.y -= GRAVITY * 0.85 * dt
	_net_pos += _net_vel * dt
	if global_position.distance_to(_net_pos) > 5.0:
		global_position = _net_pos
	else:
		global_position = global_position.lerp(_net_pos, 1.0 - exp(-dt * 18.0))


# --- Looks -----------------------------------------------------------------------------------------------------------

func grounded() -> bool:
	return is_on_floor() if is_local else _was_floor


func _show(dt: float) -> void:
	if state == S.HELD and is_instance_valid(held_by):
		global_position = held_by.hold_point()
	var floor_now := grounded()
	if is_local:
		if floor_now and not _was_floor and _fall < -9.0:
			body.squash(-0.3)
			Sfx.at("land", global_position, -4.0)
			arena.fx.dust(global_position, 9)
		_was_floor = floor_now
	var flat := Vector2(velocity.x, velocity.z)
	if state == S.FREE and dodge_t <= 0.0:
		if _face_aim > 0.0 or (cast and cast.move.turn):
			if cast == null or cast.move.turn:
				facing = lerp_angle(facing, intent.yaw, 1.0 - exp(-dt * 22.0))
		elif flat.length() > 1.0:
			facing = lerp_angle(facing, atan2(-flat.x, -flat.y), 1.0 - exp(-dt * 13.0))
	body.rotation.y = facing
	var how := "ground" if floor_now else "air"
	match state:
		S.HURT: how = "hurt"
		S.LAUNCHED: how = "launched"
		S.HELD: how = "held"
	body.animate(dt * (0.0 if flag("frozen") else 1.0), velocity, how, intent.pitch if _face_aim > 0.0 else 0.0)
	if floor_now and how == "ground" and flat.length() > 2.0:
		_step_phase += flat.length() * dt
		if _step_phase > 1.75:
			_step_phase = 0.0
			Sfx.at("step", global_position, -14.0)
	body.fade(0.88 if flag("unseen") else 0.0)


## Where somebody this fighter holds hangs.
func hold_point() -> Vector3:
	return global_position + Basis(Vector3.UP, facing) * Vector3(0, 0.35, -(radius() + 0.55)) * 1.0


func _on_reticle(v: Fighter) -> bool:
	return aim().angle_to(v.center() - (global_position + Vector3.UP * 1.9)) < 0.09
