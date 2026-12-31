class_name ShowcaseStage
extends Node3D
## The ring behind the attack showcase: one fighter, one sandbag and a camera at the ropes. play(slot) shows a move from the
## start, whatever was going on before; nothing here ever waits for a cooldown.

signal done ## A move is over, and so is what it left behind.
signal struck(damage: float, at: Vector3) ## The sandbag was hit.

const START := Vector3(0, 0.1, 3.5)
## These do nothing until somebody hits them.
const COUNTERS := ["Vengeance", "Stand Aside", "Belly Shield", "Dead Weight"]
## Distance to the sandbag where the usual rule doesn't show the move well.
const FAR := {"Pounce": 7.5, "I Made You Something": 1.6, "Bat Swarm": 4.0, "The Bite of '87": 1.15}
## Moves for getting about: after the sandbag they are shown on the light rig.
const HOOKS := ["Grappendix"]
## Beams that turn slowly: led to the sandbag and across it.
const BEAMS := ["Plasma Beam"]
## Moves with something big over the fighter's head: metres of extra room for it.
const TALL := {"Vengeance": 1.7}

var arena: Arena
var me: Fighter
var bag: Fighter
var cam := Camera3D.new()
var tour := false ## Nobody picks the attacks: after turning into somebody else, both attacks of that one are shown as well.

var _screen: Control ## What the fighter sees through a camera of theirs, in a corner of the picture.
var _run := 0 ## Counts moves, so one that was replaced stops.
var _look := Vector3.ZERO
var _eye := Vector3.ZERO
var _turn := Vector2.ZERO ## How far somebody turned the camera from its usual place: around, and up.
var _shake := 0.0
var _tall := 0.0
var _t := 0.0
var _rules := {}
var _seats: Array[Dictionary] = []


func _ready() -> void:
	_rules = Game.rules.duplicate()
	_seats = Game.seats.duplicate()
	add_child(cam)
	cam.fov = 48.0
	cam.cull_mask = Body.eyes()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _exit_tree() -> void:
	Game.rules = _rules
	Game.seats = _seats


func dealt() -> float:
	return arena.dealt[0] if arena else 0.0


## Whether this button turns the fighter into somebody else. They stay that until another such button, or enter().
func swaps(slot: int) -> bool:
	return me.def.changes and slot in [2, 4, 5]


## Puts another fighter in the ring.
func enter(id: String) -> void:
	_run += 1
	_show_eye(false)
	if arena:
		remove_child(arena)
		arena.free()
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": "training_ring", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats = [Game.seat(Game.Kind.BOT, id), Game.seat(Game.Kind.BOT, "sandbag")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.views.append(self)
	me = arena.fighters[0]
	bag = arena.fighters[1]
	me.bot = null
	bag.bot = null
	arena.phase = Arena.Phase.FIGHT
	_eye = Vector3.ZERO
	_tall = 0.0
	_reset(3.0)


func play(slot: int) -> void:
	_run += 1
	var run := _run
	var m := me.def.pick(me, slot, 0)
	if m == null:
		return
	_tall = TALL.get(m.name, 0.0)
	if me.def.wheels:
		if not await _road(slot, run):
			done.emit()
		return
	if m.passive and slot == 3:
		if not await _last_stand(run):
			done.emit()
		return
	if m.passive and slot == 4:
		if not await _set_off(run):
			done.emit()
		return
	if m.passive:
		if not await _fly(run):
			done.emit()
		return
	_reset(FAR.get(m.name, 1.9 if slot == 0 else clampf(m.reach * 0.55, 1.6, 5.0)))
	if await _wait(0.05 if swaps(slot) else 0.45, run):
		return
	if slot == 0:
		me.cooldowns[4] = 9.0 # So that no passive gets into it.
		if await _string(run):
			return
	elif slot == 3 and me.def.has_method("demo"):
		if await _demo(run):
			return
	else:
		_cast(slot, 0)
		if m.name == "Star Finger": # The mark, and then what it is for.
			if await _wait(0.9, run):
				return
			_cast(slot, 0)
		if m.name in COUNTERS:
			if await _wait(0.15, run):
				return
			arena.cast_move.rpc(1, 0, 0, bag.global_position, bag.intent.yaw, 0.0, 0, 5)
		if m.name in HOOKS:
			if not await _swing_by(slot, run):
				done.emit()
			return
		if await _finish(m, slot, run):
			return
	if not await _wait(0.6, run):
		done.emit()


## An ultimate that has to be steered: the fighter's own file knows how, and says when it is over.
func _demo(run: int) -> bool:
	me.def.demo(me)
	_cast(3, 0)
	var left := 40.0
	while left > 0.0:
		if await _tick(run):
			return true
		var dt := get_process_delta_time()
		left -= dt
		if not me.def.demo_goes_on(me, bag, dt):
			break
		_show_eye(me.def.demo_eye(me))
	_show_eye(false)
	return false


## A real player's window, small, at the bottom left of the ring.
func _show_eye(on: bool) -> void:
	if on == is_instance_valid(_screen):
		return
	if not on:
		_screen.queue_free()
		_screen = null
		return
	var u := get_viewport().get_visible_rect().size / Vector2(1920, 1080)
	_screen = Panel.new()
	_screen.add_theme_stylebox_override("panel", Look.panel(Color.BLACK))
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)
	_screen.position = Vector2(500, 588) * u
	_screen.size = Vector2(496, 280) * u
	var v := View.new()
	_screen.add_child(v)
	v.setup(arena, me)
	v.port.audio_listener_enable_3d = false
	v.position = Vector2(8, 9) * u
	v.size = Vector2(480, 262) * u


## The sandbag gets hooked, then the light rig.
func _swing_by(slot: int, run: int) -> bool:
	if await _wait(1.6, run):
		return true
	_reset(4.0)
	me.global_position = START + Vector3(0, 0, 2.5)
	bag.global_position = START - Vector3(4.5, 0, 4.0)
	me.target = null
	if await _wait(0.4, run):
		return true
	me.intent.look_toward(arena.map.rig - (me.global_position + Vector3.UP * (me.def.height * 0.95 + 0.25)), 1.0)
	me.intent.held = Intent.SLOTS[slot]
	_cast(slot, 0)
	var left := 0.62
	while left > 0.0 and me.cast:
		me.intent.held = Intent.SLOTS[slot]
		if await _tick(run):
			return true
		left -= get_process_delta_time()
	me.intent.held = 0
	return await _wait(1.6, run)


## A passive that changes the basic attack: one blow to set it off, and then the ones it changes.
func _set_off(run: int) -> bool:
	_reset(1.9)
	me.cooldowns[4] = 0.0
	if await _wait(0.45, run):
		return true
	for i in 5:
		_aim(1.0)
		var m := me.def.pick(me, 0, 0)
		_cast(0, me.def.version(me, 0, 0))
		while me.cast and (i == 4 or me.cast.t < m.cancel): # Not by the clock: every hit stops it for a moment.
			if await _tick(run):
				return true
	return await _wait(0.6, run)


## The sandbag gets the last hit in, and that was not a good idea.
func _last_stand(run: int) -> bool:
	_reset(1.9)
	if await _wait(0.45, run):
		return true
	me.ult = 100.0
	me.health = 1.0
	arena.cast_move.rpc(1, 0, 0, bag.global_position, bag.intent.yaw, 0.0, 0, 5)
	if await _wait(0.8, run):
		return true
	var left := 14.0
	while left > 0.0 and me.alive():
		var way := (bag.global_position - me.global_position) * Vector3(1, 0, 1)
		_aim(0.2)
		var close := 2.1 if left < 9.5 else 5.0 # First what he does by himself, then with his fists.
		me.intent.move = way.normalized() if way.length() > close else Vector3.ZERO
		if left < 9.5 and me.cast == null and way.length() < 2.6 and me.state == Fighter.S.FREE:
			_aim(1.0)
			_cast(0, int(left * 2.0) % 3)
		if await _tick(run):
			return true
		left -= get_process_delta_time()
	me.intent.move = Vector3.ZERO
	return await _wait(2.0, run)


## A car shows everything on the move: a run-up and through the sandbag, a drift, or a lap for the king.
func _road(slot: int, run: int) -> bool:
	_reset(FAR.get(me.def.pick(me, slot, 0).name, 3.0 if slot in [1, 2] else 9.0))
	if await _wait(0.45, run):
		return true
	if slot in [1, 2]:
		_cast(slot, 0)
		return await _wait(1.8, run)
	if slot != 0 and slot != 4:
		_cast(slot, 0)
		if await _wait(0.5, run):
			return true
	var t := 0.0
	while t < (8.0 if slot == 3 else 1.9 if slot == 4 else 1.1):
		var way := (bag.global_position - me.global_position) * Vector3(1, 0, 1)
		me.intent.move = way.normalized()
		me.intent.held = Intent.ATTACK if slot == 0 else 0
		if slot == 4: # Round to the left, and out of it with a kick.
			me.intent.move = -me.global_basis.z if t < 0.45 or t > 1.4 else -me.global_basis.x
			me.intent.held = Intent.DODGE if t > 0.45 and t < 1.4 else 0
		if slot == 5 and me.arena.clock - float(me.mem.get("rammed", {}).get(bag.get_instance_id(), -9.0)) < 0.8:
			me.intent.move = Vector3.ZERO
		if await _tick(run):
			return true
		t += get_process_delta_time()
	me.intent.move = Vector3.ZERO
	me.intent.held = 0
	return await _wait(1.2, run)


## Up and round over the ring for as long as the button is held, and down again next to the sandbag, which gets a punch.
func _fly(run: int) -> bool:
	_reset(3.5)
	if await _wait(0.45, run):
		return true
	var t := 0.0
	me.intent.set_buttons(Intent.JUMP)
	me._buffer[Intent.JUMP] = 0.16
	while t < 3.1:
		me.intent.held = Intent.JUMP
		var goal := bag.global_position + Vector3(sin(t * 2.4) * 3.0, 0, cos(t * 2.4) * 3.0)
		me.intent.move = ((goal - me.global_position) * Vector3(1, 0, 1)).limit_length(1.0)
		if t > 0.3 and me.intent.move.length() > 0.2:
			me.intent.look_toward(me.intent.move, 0.12)
		if await _tick(run):
			return true
		t += get_process_delta_time()
	me.intent.set_buttons(0)
	while t < 6.0 and (not me.is_on_floor() or (bag.global_position - me.global_position).length() > 2.3):
		var way := (bag.global_position - me.global_position) * Vector3(1, 0, 1)
		me.intent.move = way.normalized() if way.length() > 2.0 else Vector3.ZERO
		_aim(0.2)
		if await _tick(run):
			return true
		t += get_process_delta_time()
	me.intent.move = Vector3.ZERO
	if await _string(run):
		return true
	return await _wait(0.8, run)


func _reset(far: float) -> void:
	_show_eye(false)
	arena.forget_kept()
	for t: Variant in arena.things.values():
		if is_instance_valid(t):
			t.finish()
	for f: Fighter in [me, bag]:
		if not f.alive(): # After a move that was the end of them.
			arena._back.erase(f.seat)
			f.spawn(START, 0.0)
		if f.cast:
			f.cast.finish()
		f.held_by = null
		f.state = Fighter.S.FREE
		f.buffs.clear()
		var stays := {} # Between moves: nobody died, and whoever they turned into they still are.
		for k: String in ["skulled", "who"]:
			if f.mem.has(k):
				stays[k] = f.mem[k]
		f.mem.clear()
		f.mem.merge(stays)
		f.velocity = Vector3.ZERO
		f.stun = 0.0
		f.safe = 0.0
		f.freeze = 0.0
		f.health = f.def.max_health()
		f.intent.move = Vector3.ZERO
		f.intent.pitch = 0.0
		f.intent.set_buttons(0)
		f._apply_size()
	me.global_position = START
	bag.global_position = START - Vector3(0, 0, far)
	me.intent.yaw = 0.0
	me.facing = 0.0
	bag.intent.yaw = PI
	bag.facing = PI
	me.reset_physics_interpolation()
	bag.reset_physics_interpolation()
	me.target = bag
	arena.dealt[0] = 0.0


func _cast(slot: int, step: int) -> void:
	arena.cast_move.rpc(0, slot, step, me.global_position, me.intent.yaw, me.intent.pitch, 1, randi())


func _aim(turn: float) -> void:
	me.intent.look_toward(bag.center() - me.center(), turn)


## The basic attack the way somebody mashing the button does it. True: replaced by another move (as in all of these).
func _string(run: int) -> bool:
	var blows := me.def.string(me)
	var n := maxi(blows.size(), 3)
	if blows.size() == 1 and (blows[0].cooldown > 0.0 or blows[0].duration > 1.0): # One blow at a time.
		n = 1
	for i in n:
		_aim(1.0)
		var m := me.def.pick(me, 0, i)
		_cast(0, i)
		if m.hold_max > 1.5: # It gets better with holding.
			me.intent.held = Intent.ATTACK
			if await _wait(1.5, run):
				return true
			me.intent.held = 0
		if await _wait(m.cancel if i < n - 1 else m.duration, run):
			return true
	return false


## Waits for a move and what it leaves behind. If it only made the fighter stronger, or left something lying about, the
## fighter then goes over and hits the sandbag, so there is something to see.
func _finish(m: Move, slot: int, run: int) -> bool:
	var hold := maxf(m.hold_max if m.hold > 0.0 else 0.0, 1.2)
	if hold > 3.0: # Aimed, not loaded: no need to wait for the end of it.
		hold = 2.0
	var t := 0.0
	while me.cast and t < 12.0:
		me.intent.held = Intent.SLOTS[slot] if t < hold else 0
		if slot == 3:
			_aim(0.08)
		elif m.name in BEAMS:
			me.intent.look_toward(bag.center() + Vector3(sin(t * 2.6) * 1.5, 0.25 * sin(t * 1.7), 0.0) - (me.global_position + Vector3.UP * (me.def.height * 0.95 + 0.25)), 1.0)
		if await _tick(run):
			return true
		t += get_process_delta_time()
	me.intent.held = 0
	if swaps(slot) and not tour:
		return await _wait(0.3, run)
	var strong := slot == 3 and (not me.buffs.is_empty() or me.mem.has("stop"))
	if not strong:
		if await _settle(14.0 if slot == 3 else (5.0 if me.def.changes else 2.0), run):
			return true
		if dealt() > 0.0 and not me.has_buff("fent"): # The poison is only half of that one.
			return false
	var left := 4.5 if strong else 2.6
	while left > 0.0:
		var way := bag.global_position - me.global_position
		way.y = 0.0
		_aim(1.0)
		me.intent.move = way.normalized() if way.length() > 2.1 and me.cast == null else Vector3.ZERO
		if way.length() < 2.6 and me.cast == null:
			if await _string(run):
				return true
			if swaps(slot): # What the right button does now.
				if await _wait(0.5, run):
					return true
				_aim(1.0)
				me.intent.move = Vector3.ZERO
				var close: bool = me.def.pick(me, 1, 0).reach < 4.0
				if close and me.global_position.distance_to(bag.global_position) > 2.0: # The basic attack pushed it away.
					me.global_position = bag.global_position + (me.global_position - bag.global_position).normalized() * 1.9
					me.reset_physics_interpolation()
				_cast(1, 0)
				if await _settle(5.0, run):
					return true
			if not strong:
				break
			left -= 1.0
		if await _tick(run):
			return true
		left -= get_process_delta_time()
	me.intent.move = Vector3.ZERO
	return await _settle(2.0, run)


## Until nothing flies or lies about any more and the sandbag has been left alone for a moment, but no longer than `most`.
func _settle(most: float, run: int) -> bool:
	var quiet := 0.0
	var last := dealt()
	while most > 0.0 and (quiet < 0.9 or not arena.things.is_empty() or not arena.shots.is_empty()):
		if await _tick(run):
			return true
		var dt := get_process_delta_time()
		quiet = quiet + dt if is_equal_approx(dealt(), last) else 0.0
		last = dealt()
		most -= dt
	return false


func _tick(run: int) -> bool:
	await get_tree().process_frame
	return run != _run


func _wait(secs: float, run: int) -> bool:
	while secs > 0.0:
		if await _tick(run):
			return true
		secs -= get_process_delta_time()
	return false


func _physics_process(_dt: float) -> void:
	if me: # Every attack is always ready.
		me.cooldowns.fill(0.0)
	if bag and bag.alive(): # It never wears out.
		bag.health = bag.def.max_health()


# --- Camera ----------------------------------------------------------------------------------------------------------

## Swings the camera around the fight. It stays there, whatever is shown next, until reset_camera().
func turn_camera(around: float, up: float) -> void:
	_turn = Vector2(wrapf(_turn.x + around, -PI, PI), clampf(_turn.y + up, -0.4, 0.95))


func reset_camera() -> void:
	_turn = Vector2.ZERO


## The usual place, turned: over the heads of the crowd, over the canvas, and under the lights.
func _turned() -> Vector3:
	if _turn == Vector2.ZERO:
		return _eye
	var off := _eye - _look
	var flat := Vector2(off.x, off.z).length()
	var rise := clampf(atan2(off.y, flat) + _turn.y, -0.3, 1.25)
	var way := Vector3(off.x / flat, 0.0, off.z / flat).rotated(Vector3.UP, _turn.x)
	var eye := _look + (way * cos(rise) + Vector3.UP * sin(rise)) * off.length()
	var out := maxf(absf(eye.x), absf(eye.z))
	eye.y = clampf(eye.y, 0.5 + maxf(out - 11.0, 0.0) * 0.5, 9.8)
	return eye


func _process(dt: float) -> void:
	if me == null:
		return
	_t += dt
	var a := me.get_global_transform_interpolated().origin + Vector3.UP * me.def.height * 0.5 * me.size()
	var b := bag.get_global_transform_interpolated().origin + Vector3.UP * 0.9
	var mid := a.lerp(b, 0.45) + Vector3.UP * _tall * 0.4
	var back := clampf(a.distance_to(b) * 0.8 + 3.2 + me.def.height * me.size() * 0.6 + _tall * 1.3, 5.0, 13.0)
	var eye := mid + Vector3(0.88, 0.24, 0.42).normalized() * back
	if _eye == Vector3.ZERO:
		_eye = eye
		_look = mid
	_eye = _eye.lerp(eye, 1.0 - exp(-4.0 * dt))
	_look = _look.lerp(mid, 1.0 - exp(-7.0 * dt))
	_shake = move_toward(_shake, 0.0, dt * 2.2)
	var j := Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.0), 0.0) * _shake * _shake * 0.2
	# Looks a little low, so the fight stands clear of the words along the bottom.
	cam.look_at_from_position(_turned() + j, _look + j * 0.5 - Vector3.UP * back * 0.07)
	cam.make_current()


## The arena and its effects treat the stage as one more person's view.
func shake_at(at: Vector3, amount: float) -> void:
	_shake = minf(_shake + amount * (1.0 - clampf(cam.global_position.distance_to(at) / 28.0, 0.0, 1.0)) * float(Game.settings.shake), 1.0)


func on_hit(h: Dictionary) -> void:
	if h.v == 1 and h.d > 0.0 and not h.has("held"): # Those come again, added up, when time goes on.
		struck.emit(h.d, bag.center() + Vector3.UP * 0.25)
	_shake = minf(_shake + clampf(float(h.d) * 0.018 + (0.12 if h.l else 0.0), 0.04, 0.45) * float(Game.settings.shake), 1.0)
