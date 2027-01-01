class_name Fighter
extends CharacterBody3D
## One fighter in the arena. The machine that owns it moves it and decides what it does and hits; the others follow.
## Health belongs to the host.

enum S { FREE, HURT, LAUNCHED, HELD, DEAD }

const Limp := preload("res://src/roster/parts/epic_gamer_limp.gd")
const Death := preload("res://src/fighter/death.gd")
const GRAVITY := 28.0
const JUMP := 11.2
const DODGE_SPEED := 19.0
const DODGE_CLOSE := 1.6 ## So much farther for those who have to get close to hit anybody.
const DODGE_TIME := 0.24
const DODGE_EVERY := 1.265
const SPLAT_SPEED := 13.0
const LADDER_SPEED := 6.0 ## Metres a second, up and down.
const ULT_TIME := 45.0 ## Seconds until the ultimate is full, unless FighterDef.ult_time says otherwise. Only time fills it.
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
var cooldowns := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0] ## One for each of Intent.SLOTS.
var cooldown_full := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
var seen_by := 0 ## Above 0: only these render layers show the body (see BlackRoom).
var mem := {} ## Free for the fighter's own script.
var buffs := {} ## id -> {left, fields}
var target: Fighter ## Nearest to the aim, for lunges, assist and the interface.
var last_hit_by := -1
var last_hit_time := -99.0

var freeze := 0.0 ## Hit-stop.
var stun := 0.0
var safe := 0.0 ## Untouchable for this long.
var dodge_t := 0.0
var dashes := 0 ## Every machine: how often they have dashed so far, whatever their dash looks like. A teleport never sets dodge_t.
var dodge_wait := 0.0
var dodge_dir := Vector3.ZERO
var facing := 0.0
var held_by: Fighter
var drawn := Vector3.ZERO ## m/s: something pulls at them this tick, whatever they do. Whoever pulls sets it anew every tick, on every machine.
var mash := 0.0 ## How far they have got out of the hold they are in, 0-1 (see FighterDef.struggle). Only on their own machine.
var noclip := false ## Flies through everything, for looking around (Pad.CODE). Never online.
var ladder := {} ## The one they are on (see ArenaMap.ladder). Only on their own machine; the others know `climbing`.
var climbing := false

var _off_ladder := 0.0 ## Won't take hold of a ladder for this long.
var _stepping_off := false
var _ashore := Vector3.ZERO ## They came up holding this way, but stepped off another: it doesn't count until they let go of it, or they would walk back in.
var _air_jumps := 1
var _air_dodge := true
var _coyote := 0.0
var _buffer := {} ## Buttons pressed a moment ago, for how much longer they count.
var _cooling := 0 ## The buttons whose move still had to recharge a tick ago...
var _due := 0 ## ...and those that were held down when it was done: as good as pressed until they are let go or do something.
var _reborn := false
var _step := 0
var _step_left := 0.0
var _face_aim := 0.0
var _dash := Vector3.ZERO
var _dash_left := 0.0
var _dash_full := 1.0
var _dash_ease := true
var _streak := 0.0 ## Leaves pictures behind for this long.
var _ghost_in := 0.0
var _launch_t := 0.0
var _launch_least := 0.35 ## Seconds until a jump or a dash gets them out of it.
var _launch_for := 1.0 ## Seconds until they have themselves under control again by themselves, if they are still in the air.
var _splats := 0
var _drops := false ## The blow that killed them doesn't throw them (see "drops" in Cast)...
var _death: Death ## ...so they die in their own way (death_acts.gd)...
var _limp: Limp ## ...or, if they have none, just fall down.
var empty_handed := false ## Dead, and has let go of everything (Death.drop).
var _was_floor := true
var _fall := 0.0
var _step_phase := 0.0
var _stood := 0.0 ## Seconds in which time stood still for them.
var _halt: Variant ## How they were moving when time stopped for them.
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
	if arena.map.slim:
		c.radius = minf(c.radius, 0.43)
		c.height = minf(c.height, 1.85)
	_shape.shape = c
	_shape.position.y = c.height * 0.5
	add_child(_shape)
	body = def.make_body()
	add_child(body)
	body.setup(def)
	def.dress(self, body)
	body.wear(Game.alt_of(Game.seats, seat))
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


## The middle of the head, wherever it is right now.
func head_point() -> Vector3:
	var b := body.poser._find("DEF-head") if body.poser else -1
	if b < 0:
		return global_position + Vector3.UP * def.height * 0.88 * size()
	var g := body.poser.sk.global_transform * body.poser.sk.get_bone_global_pose(b)
	return g.origin + g.basis.y.normalized() * def.height * 0.055 * size()


func top() -> Vector3:
	return global_position + Vector3.UP * (def.height * size() + 0.25)


## Where things leave from: chest height, a little ahead.
func muzzle(ahead := 0.6, side := 0.25) -> Vector3:
	var b := Basis(Vector3.UP, intent.yaw)
	return global_position + (Vector3.UP * def.height * 0.72 + b * Vector3(side, 0, -ahead)) * size()


## How far a line passes from the middle of their body, from the head down to the shins; low: from their belly alone, so that they can jump over it.
func off_line(from: Vector3, to: Vector3, low := false) -> float:
	var tall := Vector3.ZERO if low else Vector3.UP * def.height * 0.38 * size()
	var near := Geometry3D.get_closest_points_between_segments(from, to, center() - tall, center() + tall) if not low else PackedVector3Array([Geometry3D.get_closest_point_to_segment(center(), from, to), center()])
	return near[0].distance_to(near[1])


## In the middle of their ultimate: nothing but a knockout stops them.
func ulting() -> bool:
	return cast != null and cast.slot == 3


## Dodging and dashing protect from nothing: they only get people out of the way.
func untouchable() -> bool:
	return safe > 0.0 or state == S.DEAD


## The seat of whoever has them to themselves, out of everybody else's reach (a buff with "only"); -1: nobody.
func shut_in() -> int:
	for id: String in buffs:
		var b: Dictionary = buffs[id]
		if b.fields.has("only"):
			return int(b.fields.only)
	return -1


func color() -> Color:
	return Game.color_of(seat)


func aim() -> Vector3:
	return intent.aim()


## The product of a number across everything affecting the fighter. Known: speed, damage, knock, taken, fire (taken from
## fire), rage (how fast the ult fills), size, gravity, haste (how fast moves recharge), quick (how fast the basic attack goes), jump, grip (how fast walking turns and stops),
## fall (the most they fall at), wide (how fat they are), nimble (how far dodges and dashes go).
func stat(key: String) -> float:
	var v := def.nature(self, key)
	for id: String in buffs:
		var b: Dictionary = buffs[id]
		v *= float(b.fields.get(key, 1.0))
	if bot:
		v *= float(bot.brain.get(key, 1.0))
	return v


## All the health they can have, with what items add.
func whole() -> float:
	return def.max_health() + (arena.loot.bonus(seat) if arena and arena.loot else 0.0)


## Jumps they have once they are in the air.
func air_jumps() -> int:
	return def.air_jumps + (arena.loot.count(seat, "feather") if arena.loot else 0)


func has_buff(id: String) -> bool:
	return buffs.has(id)


# --- Effects over time -----------------------------------------------------------------------------------------------

## Changes numbers for a while, on whichever machine calls it (move timelines run everywhere, so from there it is everywhere).
## fields: the numbers in stat() ("push": how far blows throw them; "wide" and "tall": only looks), plus root, frozen, reeling (sent flying, they don't get out of it before this is over), splat (with it: what the first wall costs them), stopped (time stands still for them; hits wait, see Arena._keep), anchored (blows hurt them, but nothing moves, stuns or grabs them), braced (the same, but they can be grabbed, and thrown from there), helpless (nothing they press counts), unseen, vanish (with unseen: only whoever plays them still sees them, faintly), shy (true: ends when they attack, that is with any button but those in "keeps", which is E alone if it isn't there), peek (with shy: an attack doesn't end it, it only shows them until so many seconds after the attack; an ultimate still ends it), ambush (how much harder a blow out of hiding hits, where "damage" would count for all of them), tough,
## shield (only in the buff called "shield": so much damage goes into it before any reaches their health), only (a seat: nobody but this one can hit or aim at them), deathless (nothing knocks them out), parry (hits on them go back to whoever sent them, see Arena._parry), deflects (shots and bullets go back to whoever fired them and do nothing to them; blows, beams and blasts get through), vengeance (attacks that get to them now hurt whoever sent them as well, see Arena._avenge), afraid (runs away from the seat in "of" and can do nothing else), limp (see parts/limp.gd) (true/false), color (glow).
func buff(id: String, secs: float, fields := {}) -> void:
	buffs[id] = {"left": secs, "full": secs, "fields": fields}
	if fields.has("shield"):
		buffs[id].shield = float(fields.shield)
	_apply_size()


## What is left of their shield.
func shield() -> float:
	return buffs.get("shield", {}).get("shield", 0.0)


## The same with what items put before it.
func cover() -> float:
	return shield() + (arena.loot.guard(seat) if arena.loot else 0.0)


func unbuff(id: String) -> void:
	if buffs.erase(id):
		_apply_size()


## Every machine: out of whatever hangs them up in the air (buffs with "hung": half their speed up there, and no steering while they are stunned), by a jump, a dash or the floor.
func unhang() -> void:
	for id: String in buffs.keys():
		if buffs[id].fields.get("hung", false):
			unbuff(id)


func flag(key: String) -> bool:
	for id: String in buffs:
		var b: Dictionary = buffs[id]
		if b.get("shown", 0.0) > 0.0 and key in ["unseen", "vanish"]: # An attack has shown them for a moment (see "peek").
			continue
		if b.fields.get(key, false):
			return true
	return false


func _apply_size() -> void:
	var s := size()
	var fat := s * stat("wide")
	create_tween().tween_property(body, "scale", Vector3(fat, s * stat("tall"), fat), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var solid := minf(s * stat("fits"), 1.6) # What walls and ceilings meet. "fits" takes back a size that only counts for blows.
	_shape.scale = Vector3.ONE * solid
	_shape.position.y = (_shape.shape as CapsuleShape3D).height * 0.5 * solid


## Goes on in another body (see frank.gd), and whatever is on them or happens to them goes along.
func change_body(next: Body) -> void:
	var old := body
	if next == old:
		return
	next.take_over(old)
	for s: Shot in arena.shots.values():
		if s.host and old.is_ancestor_of(s.host):
			s.move_to(next.like(old, s.host))
	body = next
	_apply_size()
	next.reset_physics_interpolation()


# --- Every tick ------------------------------------------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	if state == S.DEAD and _death:
		velocity.y -= GRAVITY * dt
		move_and_slide()
		_was_floor = is_on_floor()
		_death.tick(dt)
		return
	if state == S.DEAD and _limp:
		velocity.y -= GRAVITY * dt
		move_and_slide()
		_was_floor = is_on_floor()
		if def.crumples:
			_limp.tick(self, dt)
		body.animate(dt, velocity, "limp" if def.crumples else "ground", 0.0)
		return
	if state == S.DEAD:
		velocity.y -= GRAVITY * 0.6 * dt
		global_position += velocity * dt
		body.animate(dt, velocity, "dead", 0.0)
		return
	if is_local and arena.running():
		if pad:
			pad.slow = 1.0 if on_somebody() else 0.0
			pad.read()
			intent = pad.intent
			if pad.code():
				_switch_noclip()
		elif bot:
			bot.think(dt)
	elif is_local:
		if pad:
			pad.slow = 0.0
			pad.read()
			intent.yaw = pad.intent.yaw
			intent.pitch = pad.intent.pitch
		intent.move = Vector3.ZERO
		intent.set_buttons(0)
	if is_local and flag("helpless"):
		intent.move = Vector3.ZERO
		intent.set_buttons(0)
	elif is_local and flag("afraid"):
		_flee()
	if _reborn: # What was pressed on the way back doesn't count.
		_reborn = false
		intent.pressed = 0
	if flag("stopped"):
		_stand_still(dt)
		return
	if _halt != null: # Goes on exactly where it was.
		velocity = _halt
		_halt = null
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
		if noclip:
			_fly(dt)
		else:
			_own_tick(dt)
		if not noclip and global_position.y < arena.map.kill_y:
			arena.report_fall(self)
	else:
		_follow(dt)
	_show(dt)


func _switch_noclip() -> void:
	if not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		return
	noclip = not noclip
	leave_ladder()
	stop_cast()
	_buffer.clear()
	_dash_left = 0.0
	velocity = Vector3.ZERO
	arena.fx.word("NOCLIP ON" if noclip else "NOCLIP OFF", center() + Vector3.UP * 1.4, Color("7dffb0"), 1.0, 1.4)
	Sfx.ui("ui_confirm")


## Where they look, as fast as they like: jump goes up, Pad.sinks() down, dodge makes it three times as fast. Nobody can hit them.
func _fly(dt: float) -> void:
	leave_ladder()
	state = S.FREE
	held_by = null
	stun = 0.0
	dodge_t = 0.0
	_dash_left = 0.0
	_fall = 0.0
	safe = maxf(safe, 0.2)
	_buffer.clear()
	var ahead := Vector3(-sin(intent.yaw), 0, -cos(intent.yaw))
	var go := intent.move + Vector3.UP * intent.move.dot(ahead) * tan(intent.pitch)
	go = go.normalized() * intent.move.length()
	go.y += float(intent.held & Intent.JUMP != 0) - float(pad != null and pad.sinks())
	velocity = velocity.lerp(go * (66.0 if intent.held & Intent.DODGE else 22.0), 1.0 - exp(-dt * 12.0))
	global_position += velocity * dt


## Time stands still for them: in the air, in the middle of a step, whatever they were doing. Only the end of it comes closer.
func _stand_still(dt: float) -> void:
	if _halt == null:
		_halt = velocity
	_stood += dt
	velocity = Vector3.ZERO
	_net_vel = Vector3.ZERO
	freeze = 0.0
	safe = maxf(safe - dt, 0.0)
	dodge_t = maxf(dodge_t - dt, 0.0)
	_buffer.clear()
	for id: String in buffs.keys():
		if buffs[id].fields.get("stopped", false):
			buffs[id].left -= dt
			if buffs[id].left <= 0.0:
				unbuff(id)


## The match clock without the seconds in which time stood still for them: for moves that measure how long they have been going on.
func lived() -> float:
	return arena.clock - _stood


## Time goes on for them now, whatever their own clock says.
func start_again() -> void:
	for id: String in buffs.keys():
		if buffs[id].fields.get("stopped", false):
			unbuff(id)
	if _halt != null:
		velocity = _halt
		_halt = null


func _timers(dt: float) -> void:
	var fast := stat("haste")
	var basic := stat("basic") # The same for the basic attack, which haste leaves alone.
	for i in cooldowns.size():
		cooldowns[i] = maxf(cooldowns[i] - dt * (fast if i > 0 else basic), 0.0)
	safe = maxf(safe - dt, 0.0)
	dodge_t = maxf(dodge_t - dt, 0.0)
	dodge_wait = maxf(dodge_wait - dt, 0.0)
	_face_aim = maxf(_face_aim - dt, 0.0)
	_step_left = maxf(_step_left - dt, 0.0)
	if arena.running():
		gain_ult(dt * 100.0 / def.ult_time)
	for id: String in buffs.keys():
		buffs[id].left -= dt
		if buffs[id].has("shown"):
			buffs[id].shown = maxf(buffs[id].shown - dt, 0.0)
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
	ult = clampf(ult + points * stat("rage"), 0.0, 100.0)
	if before < 100.0 and ult >= 100.0 and pad:
		Sfx.ui("ult_ready")


func _remember_buttons(dt: float) -> void:
	for b: int in _buffer.keys():
		_buffer[b] -= dt
		if _buffer[b] <= 0.0:
			_buffer.erase(b)
	for b: int in Intent.SLOTS + [Intent.JUMP, Intent.DODGE]:
		if intent.pressed & b:
			_buffer[b] = 0.16
	if cast and cast.move.hold > 0.0 and not cast.released:
		var bit: int = Intent.SLOTS[cast.slot]
		if not intent.held & bit:
			arena.release.rpc(seat)
	_due &= intent.held
	for slot in range(1, 6): # Basic attacks go on by themselves anyway.
		_recharge(Intent.SLOTS[slot], cooldowns[slot] > 0.0 or (slot == 3 and ult < 100.0))
	_recharge(Intent.DODGE, dodge_wait > 0.0)


## Whoever holds a button down while its move recharges uses it as soon as it can be used. Bots know what they want without it.
func _recharge(bit: int, waits: bool) -> void:
	if waits:
		_cooling |= bit
		_due &= ~bit
	elif _cooling & bit:
		_cooling &= ~bit
		if bot == null:
			_due |= intent.held & bit


func _want(b: int) -> bool:
	return _buffer.has(b) or _due & b != 0


func _own_tick(dt: float) -> void:
	_off_ladder = maxf(_off_ladder - dt, 0.0)
	if state in [S.HELD, S.LAUNCHED]:
		leave_ladder()
	if state == S.HELD:
		if not is_instance_valid(held_by) or held_by.def.holds(held_by, self) == null or stun <= 0.0:
			state = S.FREE
			held_by = null
		else:
			stun -= dt
			velocity = Vector3.ZERO
			_struggle(dt)
		return
	mash = 0.0
	if drawn != Vector3.ZERO:
		velocity.y = maxf(velocity.y, minf(drawn.y, 0.0))
		var hit := move_and_collide(drawn * dt)
		if hit:
			move_and_collide(hit.get_remainder().slide(hit.get_normal()))
		drawn = Vector3.ZERO
	var floor_now := is_on_floor()
	if floor_now:
		_coyote = 0.1
		_air_jumps = air_jumps()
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
	if _on_ladder(dt):
		return
	if def.drive(self, dt):
		if not flag("limp"):
			_step_up(dt)
		move_and_slide()
		return
	_grab_ladder(floor_now)
	var rooted := flag("root")
	var walk := 1.0 if state == S.FREE else 0.0
	if cast:
		walk *= cast.move.pace(cast.slot)
	var wish := intent.move * def.speed * stat("speed") * walk
	var hung := flag("hung")
	if floor_now and state == S.FREE:
		if hung:
			unhang()
		unbuff("uplifted")
	hung = hung and not floor_now
	if rooted:
		wish = Vector3.ZERO
	elif not floor_now and (hung or has_buff("uplifted")): # "uplifted": until they stand on a floor again, whatever they do.
		wish *= 0.5
	if _ashore != Vector3.ZERO:
		if intent.move.dot(_ashore) < 0.3:
			_ashore = Vector3.ZERO
		else:
			wish -= _ashore * wish.dot(_ashore)
	var flat := Vector3(velocity.x, 0, velocity.z)
	var grip := 70.0 if floor_now or hung else 30.0
	if state == S.HURT:
		grip = 26.0
	flat = flat.move_toward(wish, grip * stat("grip") * dt)
	if dodge_t > 0.0:
		flat = dodge_dir * DODGE_SPEED * (DODGE_CLOSE if def.melee() else 1.0) * (0.55 + 0.45 * dodge_t / DODGE_TIME) * stat("nimble")
		velocity.y = maxf(velocity.y, -1.0)
	elif _dash_left > 0.0:
		var k := (0.35 + 0.65 * _dash_left / _dash_full) if _dash_ease else 1.0
		flat = Vector3(_dash.x, 0, _dash.z) * k * stat("nimble")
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
		if _dash_left <= 0.0 or _dash.y > -0.01: # Unless the move itself takes them down.
			velocity.y = maxf(velocity.y, -2.0)
	if velocity.y < 0.0:
		g *= 1.25
	velocity.y = maxf(velocity.y - g * dt, -38.0 * stat("fall"))
	if _want(Intent.JUMP) and state == S.FREE and not rooted and (cast == null or cast.t >= cast.move.cancel or not cast.move.heavy(cast.slot)):
		if _coyote > 0.0 or _air_jumps > 0:
			var aloft := _coyote <= 0.0
			if aloft:
				_air_jumps -= 1
			_coyote = 0.0
			_buffer.erase(Intent.JUMP)
			velocity.y = JUMP * stat("jump")
			arena.show_jump.rpc(seat, aloft)
	_fall = velocity.y
	_step_up(dt)
	move_and_slide()


## Hammering the jump button gets them out of some holds. A little of it is lost again all the time. Computer players hammer as well as they fight.
func _struggle(dt: float) -> void:
	var much := held_by.def.struggle(held_by, self)
	if much <= 0.0:
		return
	mash = maxf(mash - 0.2 * dt, 0.0)
	if intent.pressed & Intent.JUMP:
		mash += much
	if bot:
		mash += much * lerpf(1.5, 7.5, clampf(bot.level / float(Game.LEVELS.size() - 1), 0.0, 1.0)) * dt
	if mash >= 1.0:
		mash = 0.0
		arena.break_free.rpc(seat)


## Every machine: out of somebody's hold by themselves.
func break_free() -> void:
	if state != S.HELD:
		return
	var from := held_by
	state = S.FREE
	held_by = null
	stun = 0.0
	safe = maxf(safe, 0.6)
	if is_instance_valid(from):
		var out := ((global_position - from.global_position) * Vector3(1, 0, 1)).normalized()
		velocity = out * 9.0 + Vector3.UP * 8.0
		_net_vel = velocity
	arena.fx.burst(center(), {"count": 16, "speed": 6.0, "spread": 180.0, "color": Color.WHITE, "size": 0.08, "life": 0.35})
	Sfx.at("dash", center(), 0.0, 1.2)


const STEP := 0.2 ## Metres: how high an edge nobody has to jump for. Anything higher is something to jump on.


## Walking, dodging and dashing go up small steps by themselves. The body follows a little later, so it doesn't look like a jolt.
func _step_up(dt: float) -> void:
	if _dash_left <= 0.0 and dodge_t <= 0.0 and (_coyote <= 0.0 or velocity.y > 0.5): # In the air only what carries them ahead.
		return
	var up := climb(self, velocity * Vector3(1, 0, 1) * dt, STEP)
	if up > 0.0:
		velocity.y = maxf(velocity.y, 0.0) if _dash_left > 0.0 else 0.0
		body.turner.position.y -= up


## Puts something that walks on top of the step it is about to run into, and says how much higher that is: 0 if there is none, or if it is a wall.
static func climb(b: CharacterBody3D, go: Vector3, high: float) -> float:
	var hit := KinematicCollision3D.new()
	if go.length() < 0.002 or not b.test_move(b.global_transform, go, hit) or hit.get_normal().y > cos(b.floor_max_angle):
		return 0.0
	var into := (hit.get_normal() * Vector3(-1, 0, -1)).normalized()
	if go.normalized().dot(into) < 0.25: # Only along it.
		return 0.0
	var at := b.global_position
	var edge := hit.get_position() + into * 0.05
	var q := PhysicsRayQueryParameters3D.create(Vector3(edge.x, at.y + high + 0.02, edge.z), Vector3(edge.x, at.y + 0.02, edge.z), 1)
	q.hit_back_faces = false
	var top := b.get_world_3d().direct_space_state.intersect_ray(q)
	if top.is_empty() or top.normal.y < cos(b.floor_max_angle):
		return 0.0
	var up := Vector3.UP * (float(top.position.y) - at.y + 0.02)
	# Far enough onto it that it carries them: what is round at the bottom would slip off its edge.
	var on := into * maxf((edge - at).dot(into) + 0.02, 0.0)
	if b.test_move(b.global_transform, up) or b.test_move(b.global_transform.translated(up), on):
		return 0.0
	b.global_position = at + up + on.limit_length(maxf(go.length(), 0.12))
	return up.y


## After a jump through space: on top of a small step instead of inside it.
func stand_up() -> void:
	var top := arena.ray(center(), global_position)
	if not top.is_empty() and top.normal.y > 0.6 and top.position.y - global_position.y <= STEP:
		global_position.y = top.position.y + 0.02


## Walking against a ladder takes hold of it, and so does stepping into the shaft from above.
func _grab_ladder(floor_now: bool) -> void:
	if arena.map.ladders.is_empty() or _off_ladder > 0.0 or state != S.FREE or cast or dodge_t > 0.0 or _dash_left > 0.0 or intent.held & Intent.JUMP or flag("root"):
		return
	var near := 0.62
	for l: Dictionary in arena.map.ladders_near(global_position):
		var d: Vector3 = global_position - l.at
		if absf(d.x) > 1.0 or absf(d.z) > 1.0 or d.y < -1.2 or (bot and l.hang):
			continue
		var high: float = l.top - l.at.y
		var edge := maxf(high, l.out.y - l.at.y)
		if d.y > edge + 0.3:
			continue
		var ahead := d.dot(l.into)
		var side: float = (d * Vector3(1, 0, 1) - l.into * ahead).length()
		if ahead < -0.7 or ahead > 0.5 or side > near:
			continue
		var climbs := intent.move.dot(l.into) > 0.4 and d.y < high - 0.25
		var drops: bool = not floor_now and velocity.y <= 0.0 and d.y > high - 1.3 and not (l.vine and (l.hang or velocity.y < -9.0)) # Off the edge.
		if climbs or drops:
			near = side
			ladder = l
	if ladder.is_empty():
		return
	climbing = true
	_stepping_off = false
	_ashore = Vector3.ZERO
	_coyote = 0.0
	_air_jumps = air_jumps()
	_air_dodge = true


## Up and down by walking toward the wall or away from it. Jumping, dodging and attacking let go. Nothing of the map is in the way: the shafts
## are only as wide as people.
func _on_ladder(dt: float) -> bool:
	if ladder.is_empty():
		return false
	if cast or dodge_t > 0.0 or _dash_left > 0.0:
		leave_ladder()
		return false
	var into: Vector3 = ladder.into
	if state == S.FREE and _want(Intent.JUMP):
		_buffer.erase(Intent.JUMP)
		leave_ladder()
		velocity = Vector3.UP * JUMP * 0.7 - into * 5.0
		arena.show_jump.rpc(seat, false)
		return false
	var pull := 0.0 if state != S.FREE or flag("root") else clampf(intent.move.dot(into) * 2.0, -1.0, 1.0)
	if absf(pull) < 0.3:
		pull = 0.0
	var out: Vector3 = ladder.out
	var high := maxf(ladder.top, out.y)
	var y := global_position.y
	if _stepping_off and pull < 0.0:
		_stepping_off = false
	elif not _stepping_off and pull > 0.0 and y >= high - 0.03 and _fits(Vector3(out.x, high, out.z)):
		_stepping_off = true
	var goal: Vector3 = out if _stepping_off else ladder.at
	var to := (goal - global_position) * Vector3(1, 0, 1)
	if _stepping_off and to.length() < 0.1:
		var way: Vector3 = ((out - ladder.at) * Vector3(1, 0, 1)).normalized()
		leave_ladder()
		_ashore = into if way.dot(into) < 0.5 else Vector3.ZERO
		velocity = way * 3.0
		return false
	if y <= ladder.at.y + 0.03 and pull <= 0.0:
		leave_ladder()
		return false
	var rise := clampf(pull * LADDER_SPEED * stat("speed"), minf((ladder.at.y - y) / dt, 9.0), (high - y) / dt)
	velocity = (to * 14.0).limit_length(7.0) + Vector3.UP * (0.0 if _stepping_off else rise)
	_fall = 0.0
	var solid := collision_mask
	collision_mask = 0
	move_and_slide()
	collision_mask = solid
	return true


## Whether there is room for them there. Somebody grown too big has to wait until it passes.
func _fits(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape.shape
	q.transform = Transform3D(_shape.global_basis.scaled(Vector3.ONE * 0.9), at + _shape.position + Vector3.UP * 0.1)
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Suddenly somewhere else, on every machine (Arena.warp).
func warp(to: Vector3) -> void:
	leave_ladder()
	_ashore = Vector3.ZERO
	_net_pos = to
	_net_vel = Vector3.ZERO
	global_position = to
	velocity = Vector3.ZERO
	_fall = 0.0
	safe = maxf(safe, 0.5) # Nobody waits there to hit who can't see yet.
	reset_physics_interpolation()


func leave_ladder() -> void:
	if ladder.is_empty():
		return
	ladder = {}
	climbing = false
	_stepping_off = false
	_off_ladder = 0.3


func _launched(dt: float) -> void:
	_launch_t += dt
	velocity.y -= GRAVITY * 0.85 * stat("gravity") * dt
	if stat("fall") <= 0.0: # Something holds them up, and the way up is over.
		velocity.y = maxf(velocity.y, 0.0)
	if not flag("hung"):
		velocity += intent.move * 7.0 * dt
	velocity.x *= 1.0 - 0.35 * dt
	velocity.z *= 1.0 - 0.35 * dt
	var before := velocity
	move_and_slide()
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var n := hit.get_normal()
		var into := -before.dot(n)
		if ((n.y < 0.5 and into > SPLAT_SPEED) or (into > 5.0 and has_buff("starred"))) and _splats < 1:
			_splats += 1
			velocity = before.bounce(n) * 0.32 + Vector3.UP * 4.0
			arena.report_splat(self, hit.get_position(), n, into)
			return
		var reels := flag("reeling")
		if n.y >= 0.5 and into > (3.0 if reels else 9.0):
			velocity = before.bounce(n) * 0.42
			if reels: # Skips along like a stone.
				velocity = before.slide(n) * 0.85 + n * minf(into * 0.6, 12.0)
			arena.show_bounce.rpc(seat, hit.get_position())
			return
	if flag("reeling"): # Until then nothing they press gets them out, and no floor stops them.
		if is_on_floor():
			velocity.x *= 1.0 - 1.5 * dt
			velocity.z *= 1.0 - 1.5 * dt
		return
	if is_on_floor() and _launch_t > 0.18:
		get_up()
	elif _launch_t > _launch_least and (_want(Intent.JUMP) or _want(Intent.DODGE)):
		_buffer.erase(Intent.JUMP)
		state = S.FREE
		safe = maxf(safe, 0.25)
		velocity = Vector3(velocity.x * 0.35, JUMP * 0.85, velocity.z * 0.35)
		arena.show_jump.rpc(seat, true)
	elif _launch_t > _launch_for: # The blow has worn off. No hop, unlike with the button: they go on from here, and still have their second jump.
		state = S.FREE
		safe = maxf(safe, 0.25)
		_air_jumps = maxi(_air_jumps, air_jumps())


func get_up() -> void:
	state = S.FREE
	safe = maxf(safe, 0.5)
	velocity *= 0.3


## Turns what is pressed into dodges and moves.
func _choose() -> void:
	if cast and cast.move.no_dodge and not cast.released: # Nor right afterwards, for having pressed it now.
		_buffer.erase(Intent.DODGE)
		_due &= ~Intent.DODGE
	if _want(Intent.DODGE) and not def.wheels and dodge_wait <= 0.0 and not flag("root") and (is_on_floor() or _air_dodge):
		if cast == null or cast.slot != 3:
			_buffer.erase(Intent.DODGE)
			_due &= ~Intent.DODGE
			_air_dodge = is_on_floor()
			dodge_wait = DODGE_EVERY
			var d := intent.move
			if d.length() < 0.2:
				d = Basis(Vector3.UP, intent.yaw) * Vector3.BACK
			arena.show_dodge.rpc(seat, d.normalized())
			return
	if dodge_t > 0.05:
		_keep_up(true)
		return
	for slot: int in [3, 1, 2, 4, 5, 0]:
		var bit: int = Intent.SLOTS[slot]
		if not _want(bit):
			if slot != 0 or not intent.held & bit:
				continue
			var m := def.pick(self, 0, _step if _step_left > 0.0 else 0)
			if m and m.semi:
				continue
		if can_use(slot):
			_buffer.erase(bit)
			_due &= ~bit
			_use(slot)
			return
	_keep_up(false)


## Moves that come back by themselves while their button is held (see Move.keeps). They don't count as a part of the string of basic attacks.
func _keep_up(dodging: bool) -> void:
	for slot in range(1, 6):
		if not intent.held & Intent.SLOTS[slot] or (cast and (cast.slot == slot or cast.t < cast.move.cancel)):
			continue
		var m := def.pick(self, slot, 0)
		if m and m.keeps and (m.slides or not dodging) and can_use(slot):
			var at := _step
			_use(slot)
			_step = at
			return


## Scared: away from whoever it was, round walls and not over an edge, and no button does anything.
func _flee() -> void:
	intent.set_buttons(0)
	intent.move = Vector3.ZERO
	for b: Dictionary in buffs.values():
		var by := arena.by_seat(int(b.fields.get("of", -1))) if b.fields.get("afraid", false) else null
		if by == null or by == self:
			continue
		var way := ((global_position - by.global_position) * Vector3(1, 0, 1)).normalized()
		for turn: float in [0.0, 40.0, -40.0, 80.0, -80.0]:
			var to := way.rotated(Vector3.UP, deg_to_rad(turn))
			var there := global_position + to * 1.7
			if is_on_floor() and (arena.wall_between(center(), center() + to * 1.7) or arena.ray(there + Vector3.UP * 0.5, there + Vector3.DOWN * 7.0).is_empty()):
				continue
			intent.move = to
			return


func can_use(slot: int) -> bool:
	if state != S.FREE or cooldowns[slot] > 0.0 or (slot == 3 and ult < 100.0) or not def.ready(self, slot):
		return false
	var m := def.pick(self, slot, _step if _step_left > 0.0 else 0)
	if m == null or m.passive or m.pedal or (not m.air and not is_on_floor()):
		return false
	if cast == null:
		return true
	if cast.slot == 3:
		return false
	if cast.t >= cast.move.cancel:
		return true
	if slot == cast.slot or slot == 0 or cast.move.heavy(cast.slot):
		return false
	# Light moves flow into a different one: at once when they hit, otherwise when most of the swing is over.
	return cast.landed > 0 or cast.t >= cast.move.cancel * 0.6


func _use(slot: int) -> void:
	if _step_left <= 0.0:
		_step = 0
	var step := _step
	_step = step + 1
	var t := target.seat if is_instance_valid(target) else -1
	arena.cast_move.rpc(seat, slot, def.version(self, slot, step), global_position, intent.yaw, intent.pitch, t, randi())


## Every machine, when the owner starts a move.
func begin_cast(slot: int, step: int, pos: Vector3, yaw: float, pitch: float, target_seat: int, roll: int, id: int) -> void:
	if not alive() or (flag("stopped") and is_local): # On another machine they began just before time stopped: then it waits like everything else.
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
	unbuff("ambush")
	_come_out(slot, m)
	var c := Cast.new()
	c.f = self
	c.arena = arena
	c.move = m
	c.slot = slot
	c.step = step
	c.id = id
	c.rng.seed = roll
	c.target = arena.by_seat(target_seat)
	if slot == 0:
		c.rate = stat("quick")
	cast = c
	cooldowns[slot] = m.cooldown
	cooldown_full[slot] = maxf(m.cooldown, 0.01)
	if slot == 3:
		ult = 0.0
		arena.fx.ult_burst(self)
	if not def.wheels:
		facing = yaw
	_face_aim = m.duration + 0.25
	_step_left = m.duration + 0.55
	if m.anim:
		body.play(m.anim, c.rate)
	if m.lunge > 0.0 and is_local:
		c.lunge(m.lunge)


## Attacking gives away whoever hides behind a buff with "shy". What it did for their blows still counts for this attack, but not for the next.
func _come_out(slot: int, m: Move) -> void:
	for id: String in buffs.keys():
		var b: Dictionary = buffs[id].fields
		if not b.get("shy", false) or slot in b.get("keeps", [2]):
			continue
		var shown: float = buffs[id].get("shown", 0.0)
		if b.has("peek") and slot != 3:
			buffs[id].shown = maxf(shown, m.duration + float(b.peek))
		else:
			unbuff(id)
		if shown > 0.0: # They were seen already.
			continue
		if b.has("damage") or b.has("ambush"):
			buff("ambush", m.duration + 0.6, {"damage": b.get("ambush", b.get("damage"))})
		def.came_out(self, id)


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
	if secs > 0.13 and secs < 1.0 and vel.length() > 14.0: # Not the half step of a blow, nor a flight off a jump pad.
		_rush(vel.normalized(), minf(secs, 0.45))
	_dash_ease = ease_out


func begin_dodge(dir: Vector3) -> void:
	dashes += 1
	unhang()
	var goes_on := cast != null and not cast.move.heavy(cast.slot) and (cast.t < cast.move.cancel or (cast.move.slides and not cast.released))
	if cast and not goes_on:
		stop_cast()
	if def.dodges(self, dir):
		return
	dodge_dir = dir
	dodge_t = DODGE_TIME
	_dash_left = 0.0
	if not goes_on: # Else they slide along and keep swinging.
		if not def.faces_aim:
			facing = atan2(-dir.x, -dir.z)
		body.play(_ROLL)
	body.squash(-0.35)
	_rush(dir, DODGE_TIME, false)


## Every dash can be seen and heard: a gust, streaks of air and pictures of them left behind in their colour.
func _rush(dir: Vector3, secs: float, attack := true) -> void:
	if flag("unseen"): # Not a sound.
		return
	if _streak <= 0.0:
		var pitch: float = [1.18, 1.0, 0.82][def.weight]
		Sfx.at(def.noise("dash"), center(), 0.0, pitch)
		if attack and def.melee(): # The plain dodge has no swing in it.
			Sfx.at(def.noise("whoosh"), center(), -4.0, pitch * 0.8)
		arena.fx.dust(global_position, 9, -dir)
		arena.fx.burst(center() - dir * 0.3, {"count": 14, "dir": -dir, "spread": 7.0, "speed": 9.0, "color": Color(def.color.lerp(Color.WHITE, 0.55), 0.7), "size": 0.06, "stretch": 9.0, "life": 0.26, "gravity": 0.0, "box": 0.7})
		_ghost_in = 0.0
	_streak = maxf(_streak, secs)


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
	if h.has("kept"):
		start_again()
	health = h.hp
	if h.has("sh") and has_buff("shield"):
		buffs.shield.shield = h.sh
		if h.sh <= 0.0:
			unbuff("shield")
			arena.fx.burst(center(), {"count": 26, "speed": 8.0, "color": Color("8fd8ff"), "size": 0.12, "life": 0.45, "gravity": 6.0, "box": 0.5})
			arena.fx.ring(center(), 1.8, Color("8fd8ff"), 0.25)
			Sfx.at("sfx/master_chief/shield_pop", center(), -4.0)
	_drops = h.hp <= 0.0 and h.get("dr", false)
	last_hit_by = h.a if h.a >= 0 else last_hit_by
	last_hit_time = arena.clock
	if by:
		by.def.on_hit(by, self, h.get("t", ""))
		def.on_hurt(self, by, h.d)
	if h.l or not h.get("q", false):
		body.flash(Color.WHITE if h.l else Color(1, 0.8, 0.7), 1.0)
		body.squash(-0.22 if h.l else -0.1)
	var stop: float = h.s
	var light: bool = h.get("z", false) or (ulting() and h.hp > 0.0 and not h.get("x", false))
	if not light:
		freeze = maxf(freeze, stop)
	if by and h.get("melee", true) and by.cast:
		by.freeze = maxf(by.freeze, stop * 0.85)
	if h.has("b") and alive():
		buff(h.b[0], h.b[1], h.b[2])
	var firm: bool = light or (cast != null and (cast.move.tough or cast.move.heavy(cast.slot)) and not h.l) or flag("tough") or (h.get("q", false) and not h.l)
	if light and is_local and h.get("t", "") == "venged" and alive() and not flag("anchored") and not flag("braced"): # Pushed along, whatever they are doing.
		var hard := (h.k as Vector3).length()
		var way := ((h.k as Vector3) * Vector3(1, 0, 1)).normalized()
		if _dash_left <= 0.0 or velocity.dot(way) < hard * 0.7: # Not slower than they are going already.
			dash(way * hard * 0.7, 0.5 if hard >= 10.0 else 0.2)
	if light and h.get("n", -1) > 0 and not h.get("r", true) and not h.get("q", false) and not ulting():
		_drag()
	if h.get("h", 0.0) > 0.0 and by and not ulting():
		stop_cast()
		state = S.HELD
		held_by = by
		stun = h.h
	elif not firm:
		stop_cast()
		_dash_left = 0.0
		dodge_t = 0.0
		if h.l:
			var again := state == S.LAUNCHED
			state = S.LAUNCHED
			_launch_t = 0.0
			_launch_for = maxf(clampf(0.45 + (h.k as Vector3).length() * 0.017, 0.6, 1.3), float(buffs.get("reeling", {}).get("left", 0.0)))
			_launch_least = 0.35
			_splats = 0
			held_by = null
			velocity = h.k
			if flag("hung"): # With nothing pulling them down they would drift for metres: Vergil's upward cut goes straight up and stuns for longer, anybody else's blow knocks them out of it.
				if h.get("t", "") == "rise":
					velocity = Vector3(0, velocity.y, 0)
					_launch_for += 0.3
					if not again: # Or one after another would hold them up there for good.
						_launch_least += 0.3
				elif h.get("t", "") != "cut":
					unhang()
			var out: Vector3 = h.k
			if not def.wheels:
				facing = atan2(out.x, out.z)
		elif state != S.LAUNCHED and state != S.HELD:
			state = S.HURT
			stun = h.st
			velocity = h.k + Vector3(0, minf(velocity.y, 2.0), 0)
			if by and not def.wheels:
				var to := by.global_position - global_position
				facing = atan2(-to.x, -to.z)
		elif state == S.LAUNCHED:
			velocity += (h.k as Vector3) * 0.5 + Vector3.UP * 2.0
	if h.get("t", "") == "homer" and not h.l: # Stood their ground: nothing to reel from.
		unbuff("reeling")
	def.took(self, h)
	_net_vel = velocity
	if h.d > 4.0 and h.hp > 0.0 and randf() < 0.3 and not (def.keeps_talking and Sfx.talking(self)):
		Sfx.voice(self, def.id, "hurt")


## Somebody's flurry has them: a little slower for a moment, but free to do whatever they like.
func _drag() -> void:
	if buffs.has("dragged"):
		buffs.dragged.left = 0.3
	else:
		buff("dragged", 0.3, {"speed": 0.6})


## Nothing goes on past a knockout or into the next life: no effects, no attack that has begun or still waits, nothing they left behind.
func _wipe() -> void:
	stop_cast()
	leave_ladder()
	arena.call_off(self)
	buffs.clear()
	_apply_size()
	_halt = null
	held_by = null
	stun = 0.0
	freeze = 0.0
	dodge_t = 0.0
	dodge_wait = 0.0
	_buffer.clear()
	_cooling = 0
	_due = 0
	_step = 0
	_step_left = 0.0
	_face_aim = 0.0
	_dash_left = 0.0
	_streak = 0.0
	_reborn = true
	seen_by = 0
	body.vanish(-1)
	def.wiped(self)


## how: see Arena._ko.
func die(vel: Vector3, how := "") -> void:
	_told += 1
	if def.wheels and vel.length() < Fx.ORBIT and not how in ["fall", "heart"]:
		_drops = true
		vel = Vector3(vel.x, 0, vel.z).limit_length(8.0) + Vector3.UP * clampf(vel.y, 0.0, 6.0)
	_wipe()
	state = S.DEAD
	velocity = vel
	collision_layer = 0
	if _drops:
		_death = Death.of(self)
		if _death == null:
			_limp = Limp.new(self)
	Sfx.voice(self, def.id, def.last_words(self))


func spawn(at: Vector3, yaw: float) -> void:
	_wipe()
	_drops = false
	_limp = null
	if _death:
		_death.end()
		_death = null
	_ashore = Vector3.ZERO
	_told += 1
	global_position = at
	_net_pos = at
	_net_vel = Vector3.ZERO
	velocity = Vector3.ZERO
	state = S.FREE
	health = def.max_health()
	safe = 1.5
	cooldowns.fill(0.0)
	collision_layer = 2
	visible = true
	facing = yaw
	intent.yaw = yaw
	intent.pitch = -0.12
	if pad:
		pad.intent.yaw = yaw
		pad.intent.pitch = -0.12
	mem.clear()
	last_hit_by = -1
	last_hit_time = -99.0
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
	b[26] = state | (8 if is_on_floor() else 0) | (16 if climbing else 0)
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
	climbing = b[at + 26] & 16 != 0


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
	return is_on_floor() and not noclip if is_local else _was_floor


func _show(dt: float) -> void:
	if state == S.HELD and is_instance_valid(held_by):
		var at: Variant = held_by.def.holds(held_by, self)
		if at != null:
			global_position = at
	if _streak > 0.0:
		_streak -= dt
		_ghost_in -= dt
		if _ghost_in <= 0.0 and not flag("unseen") and not (cast and has_meta("look") and get_meta("look").has_method("ghost")): # Flowery leaves his own.
			_ghost_in = 0.055
			body.ghost(arena.fx, def.color)
	var floor_now := grounded()
	if is_local:
		if floor_now and not _was_floor and _fall < -9.0:
			body.squash(-0.3)
			Sfx.at(def.noise("land"), global_position, -4.0)
			arena.fx.dust(global_position, 9)
		_was_floor = floor_now
	var flat := Vector2(velocity.x, velocity.z)
	if not ladder.is_empty():
		facing = lerp_angle(facing, atan2(-ladder.into.x, -ladder.into.z), 1.0 - exp(-dt * 16.0))
	elif def.wheels:
		_face_aim = 0.0
	elif def.faces_aim and state == S.FREE and (cast == null or cast.move.turn):
		facing = intent.yaw
		_face_aim = maxf(_face_aim, 0.1)
	elif state == S.FREE and dodge_t <= 0.0:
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
		_:
			if climbing and state == S.FREE:
				how = "climb"
				_step_phase += absf(velocity.y) * dt
				if _step_phase > 0.75:
					_step_phase = 0.0
					Sfx.at(def.noise("step"), global_position, -12.0, 1.5)
			how = "limp" if flag("limp") else how
	body.animate(dt * (0.0 if flag("frozen") else 1.0), velocity, how, intent.pitch if _face_aim > 0.0 and how != "climb" else 0.0)
	if floor_now and how == "ground" and flat.length() > 2.0 and not (body.gait.get("kind") == "float" and body.gait.high > 0.2):
		_step_phase += flat.length() * dt
		if _step_phase > float(body.gait.get("tread", 1.75)):
			_step_phase = 0.0
			Sfx.at(def.noise("step"), global_position, -14.0 + float(body.gait.get("heavy", 0.0)), 1.0 - 0.04 * float(body.gait.get("heavy", 0.0)))
	var gone := flag("vanish")
	if seen_by > 0 and not gone:
		body.show_only(seen_by)
	else:
		body.vanish(seat if gone else -1)
	body.fade(0.6 if gone else 0.88 if flag("unseen") else _fading())


## How far gone they are already, just before they are hidden again.
func _fading() -> float:
	for b: Dictionary in buffs.values():
		var shown: float = b.get("shown", 0.0)
		if shown > 0.0 and b.left > shown:
			return clampf(1.0 - shown / 0.3, 0.0, 0.9)
	return 0.0


## Where somebody this fighter holds hangs.
func hold_point() -> Vector3:
	return global_position + Basis(Vector3.UP, facing) * Vector3(0, 0.35, -(radius() + 0.55)) * 1.0


## Whether the reticle is on an enemy, or on what they take for one.
func on_somebody() -> bool:
	return is_instance_valid(target) and _on_reticle(target) or arena.phantoms.any(func(p: Phantom) -> bool: return p.fooled == self and _on_reticle(p) and not arena.wall_between(center(), p.center()))


func _on_reticle(v: Fighter) -> bool:
	var line := arena.sight(self)
	return (line[1] as Vector3).angle_to(v.center() - line[0]) < 0.09
