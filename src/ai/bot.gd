class_name Bot
extends RefCounted
## A computer player. It fills in the same Intent a person's pad does, with human limits: reaction time, aim that drifts,
## and plans it sticks to for a moment.

var f: Fighter
var level := 1
var goal: Fighter
var _path := PackedVector3Array()
var _path_i := 0
var _repath := 0.0
var _plan := 0.0
var _side := 1.0
var _react := 0.0
var _off := Vector3.ZERO
var _buttons := 0
var _press := 0.0
var _stuck := 0.0
var _last := Vector3.ZERO
var _threat := 0.0


func _init(f_: Fighter, level_: int) -> void:
	f = f_
	level = level_


func think(dt: float) -> void:
	var it := f.intent
	it.assist = [5.0, 8.0, 12.0][level]
	var a := f.arena
	_plan -= dt
	_repath -= dt
	_press -= dt
	_react -= dt
	_threat -= dt
	if _plan <= 0.0 or goal == null or not goal.alive():
		_plan = randf_range(0.8, 1.8)
		_side = -1.0 if randf() < 0.5 else 1.0
		goal = _choose_goal()
		_off = Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * [1.6, 0.8, 0.35][level]
	var to := Vector3.ZERO
	var dest := f.global_position
	var walk := 1.0
	var now := 0
	var sight := false
	if goal:
		to = goal.center() - f.center()
		sight = not a.wall_between(f.center(), goal.center())
		dest = goal.global_position
	if not a.drink.is_empty():
		var there: Vector3 = a.drink.at
		if f.global_position.distance_to(there) < minf(16.0, to.length() * 1.6 + 4.0):
			dest = there
			sight = sight and to.length() < 5.0
	if Game.rules.mode == Game.Mode.KING and not a.map.king_spots.is_empty() and to.length() > 6.0:
		dest = a.map.king_spots[a.king_spot]
	var move := _walk_to(dest, dt)
	if goal and sight and dest == goal.global_position:
		var m := f.def.pick(f, 0, 0)
		var likes: float = clampf(m.reach * 0.75, 1.4, 13.0) if m else 2.0
		var far := Vector2(to.x, to.z).length()
		var ahead := Vector3(to.x, 0, to.z).normalized()
		if far < likes * 1.1 and absf(to.y) < 2.5:
			move = ahead.cross(Vector3.UP) * _side * 0.8
			if likes > 5.0 and far < likes * 0.5:
				move -= ahead
			elif likes <= 5.0:
				move = move * 0.4 + ahead * 0.6
		now = _pick_buttons(to.length(), dt)
	if goal and (sight or to.length() < 12.0):
		var lead := goal.velocity * clampf(to.length() / 45.0, 0.0, 0.4) if sight else Vector3.ZERO
		it.look_toward(goal.center() + lead + _off * clampf(to.length() / 10.0, 0.2, 1.0) - (f.global_position + Vector3.UP * f.def.height * 0.95), 1.0 - exp(-dt * [5.0, 9.0, 16.0][level]))
	elif move.length() > 0.1:
		it.look_toward(move, 1.0 - exp(-dt * 6.0))
	now |= _defend(dt)
	# Don't walk off the edge.
	if f.is_on_floor() and move.length() > 0.1 and f.dodge_t <= 0.0:
		var probe := f.global_position + move.normalized() * 1.3 + Vector3.UP * 0.6
		if a.ray(probe, probe + Vector3.DOWN * 7.0).is_empty():
			move = Vector3.ZERO if a.ray(f.global_position + Vector3.UP * 0.6, f.global_position + Vector3.DOWN * 3.0).is_empty() else (Vector3(-f.global_position.x, 0, -f.global_position.z).normalized() * 0.8)
	# Falling: get back.
	if not f.is_on_floor() and a.ray(f.global_position, f.global_position + Vector3.DOWN * 9.0).is_empty():
		var home := a.map.drink_spots[0] if not a.map.drink_spots.is_empty() else Vector3.ZERO
		move = (home - f.global_position) * Vector3(1, 0, 1)
		if f.velocity.y < -3.0 and _press <= 0.0:
			now |= Intent.JUMP | Intent.DODGE
			_press = 0.25
	it.pitch = clampf(it.pitch, -0.55, 0.5)
	it.move = move.limit_length(walk)
	it.set_buttons(now)


func _choose_goal() -> Fighter:
	var best: Fighter = null
	var score := INF
	for v in f.arena.enemies(f):
		if v.flag("unseen"):
			continue
		var s := v.global_position.distance_to(f.global_position) + v.health * 0.05 + randf() * 7.0
		if v.seat == f.last_hit_by:
			s -= 5.0
		if s < score:
			score = s
			best = v
	return best


func _pick_buttons(far: float, _dt: float) -> int:
	var now := 0
	if _react > 0.0:
		return _buttons if _buttons == Intent.ATTACK else 0
	_react = randf_range(0.08, [0.55, 0.28, 0.12][level])
	_buttons = 0
	for slot: int in [3, 1, 2, 0]:
		if not f.can_use(slot):
			continue
		var m := f.def.pick(f, slot, 0)
		if far > m.reach + m.lunge + 0.6 or far < m.reach_min:
			continue
		if slot > 0 and randf() > [0.25, 0.5, 0.75][level]:
			continue
		now = [Intent.ATTACK, Intent.SPECIAL, Intent.TRICK, Intent.ULT][slot]
		break
	_buttons = now
	return now


## Dodges what it can see coming, sometimes.
func _defend(_dt: float) -> int:
	if _threat > 0.0 or f.dodge_wait > 0.0:
		return 0
	for v in f.arena.enemies(f):
		if v.cast and v.cast.t < 0.16 and v.cast.slot > 0 and v.global_position.distance_to(f.global_position) < v.cast.move.reach + 1.5:
			_threat = 0.7
			if randf() < [0.1, 0.35, 0.65][level]:
				return Intent.DODGE
	if f.state == Fighter.S.LAUNCHED:
		_threat = 0.15
		return Intent.JUMP if randf() < 0.4 else 0
	return 0


func _walk_to(dest: Vector3, dt: float) -> Vector3:
	if _repath <= 0.0:
		_repath = randf_range(0.35, 0.6)
		_path = f.arena.path(f.global_position, dest)
		_path_i = 1
	while _path_i < _path.size() and Vector2(_path[_path_i].x - f.global_position.x, _path[_path_i].z - f.global_position.z).length() < 0.7:
		_path_i += 1
	var next := _path[_path_i] if _path_i < _path.size() else dest
	var d := (next - f.global_position) * Vector3(1, 0, 1)
	if f.global_position.distance_to(_last) < 0.02 and d.length() > 1.0 and f.state == Fighter.S.FREE and f.cast == null:
		_stuck += dt
	else:
		_stuck = maxf(_stuck - dt * 2.0, 0.0)
	_last = f.global_position
	if _stuck > 0.25:
		_buttonless_hop()
		return d.normalized().rotated(Vector3.UP, 0.9 * _side)
	return d.normalized() if d.length() > 0.4 else Vector3.ZERO


func _buttonless_hop() -> void:
	if f.is_on_floor():
		f._buffer[Intent.JUMP] = 0.1
	if _stuck > 0.8:
		_side = -_side
		_stuck = 0.0
