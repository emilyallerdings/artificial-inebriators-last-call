class_name Bot
extends RefCounted
## A computer player. It fills in the same Intent a person's pad does, with human limits: reaction time, aim that drifts,
## and plans it sticks to for a moment.

## One for each of Game.LEVELS.
## assist: aim help in degrees. off: metres its aim is out. turn: how fast it turns. wait: seconds between decisions to attack.
## slow: one attack at a time, no strings. skill, ult: chance to use an ability or the ult when it could. dodge: chance to dodge
## an ability, read: a basic attack, shots: something flying at it. again: seconds before it can notice the next one.
## up: gets out of being launched, and jumps after people in the air. hunt: how much rather it goes for people than for bots (metres).
## The rest is multiplied into Fighter.stat(): damage, knock, taken, speed, haste, rage. Sober and Tipsy play by the same numbers as people.
const BRAINS: Array[Dictionary] = [
	{},
	{"assist": 1.0, "off": 4.0, "turn": 2.0, "wait": [4.0, 8.0], "slow": true, "walk": 0.45, "skill": 0.0, "ult": 0.0, "dodge": 0.0, "again": 0.7, "damage": 0.35, "knock": 0.5},
	{"assist": 5.0, "off": 1.6, "turn": 5.0, "wait": [0.08, 0.55], "skill": 0.1, "ult": 0.25, "dodge": 0.1, "again": 0.7},
	{"assist": 8.0, "off": 0.8, "turn": 9.0, "wait": [0.08, 0.28], "skill": 0.22, "ult": 0.5, "dodge": 0.35, "again": 0.7},
	{"assist": 12.0, "off": 0.35, "turn": 16.0, "wait": [0.08, 0.12], "skill": 0.45, "ult": 0.8, "dodge": 0.65, "read": 0.1, "shots": 0.25, "again": 0.6, "up": true,
		"damage": 1.15, "knock": 1.05, "taken": 0.87},
	{"assist": 14.0, "off": 0.2, "turn": 22.0, "wait": [0.06, 0.1], "skill": 0.55, "ult": 0.9, "dodge": 0.75, "read": 0.2, "shots": 0.4, "again": 0.5, "up": true, "hunt": 4.0,
		"damage": 1.4, "knock": 1.12, "taken": 0.72, "speed": 1.08, "haste": 1.3, "rage": 1.15},
	{"assist": 17.0, "off": 0.08, "turn": 32.0, "wait": [0.05, 0.08], "skill": 0.75, "ult": 1.0, "dodge": 0.88, "read": 0.4, "shots": 0.7, "again": 0.3, "up": true, "hunt": 14.0,
		"damage": 1.75, "knock": 1.22, "taken": 0.54, "speed": 1.17, "haste": 1.8, "rage": 1.3},
	{"assist": 22.0, "off": 0.0, "turn": 60.0, "wait": [0.05, 0.05], "skill": 1.0, "ult": 1.0, "dodge": 1.0, "read": 0.75, "shots": 0.95, "again": 0.12, "up": true, "hunt": 200.0,
		"damage": 2.4, "knock": 1.4, "taken": 0.3, "speed": 1.3, "haste": 2.5, "rage": 1.5},
]

var f: Fighter
var level := 0
var brain: Dictionary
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
var _thirst := 0.0 ## On the way to a drink, for this much longer.
var _sated := 0.0 ## Not interested in drinks, for this much longer.
var _way := Vector3.ZERO ## Where to dodge to.
var _shaft := false ## Its way leads up or down a ladder right here.
var _down := false


func _init(f_: Fighter, level_: int) -> void:
	f = f_
	level = level_
	brain = BRAINS[level]


func think(dt: float) -> void:
	var it := f.intent
	if level == Game.VEGETABLE:
		it.move = Vector3.ZERO
		it.set_buttons(0)
		return
	it.assist = brain.assist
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
		_off = Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * float(brain.off)
	var to := Vector3.ZERO
	var dest := f.global_position
	var walk := float(brain.get("walk", 1.0))
	var now := 0
	var sight := false
	if goal:
		to = goal.center() - f.center()
		sight = not a.wall_between(f.center(), goal.center())
		dest = goal.global_position
	_sated -= dt
	if a.drink.is_empty():
		_thirst = 0.0
	else:
		var there: Vector3 = a.drink.at
		# Once they go for it they keep going: the way there may lead further off first. After a while they give up on it.
		if _thirst > 0.0:
			_thirst -= dt
			if _thirst <= 0.0:
				_sated = 8.0
		elif _sated <= 0.0 and f.global_position.distance_to(there) < minf(16.0, to.length() * 1.6 + 4.0):
			_thirst = 10.0
		if _thirst > 0.0:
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
		if brain.has("up") and to.y > 1.8 and far < 5.0 and _press <= 0.0:
			now |= Intent.JUMP
			_press = 0.35
	if goal and (sight or to.length() < 12.0):
		var smear := Vector3(sin(a.clock * 5.0), 0.0, cos(a.clock * 4.0)) * (2.2 if f.has_buff("ghosting") else 0.0) # They can't see straight either.
		var lead := goal.velocity * clampf(to.length() / 45.0, 0.0, 0.4) if sight else Vector3.ZERO
		it.look_toward(goal.center() + lead + smear + _off * clampf(to.length() / 10.0, 0.2, 1.0) - (f.global_position + Vector3.UP * f.def.height * 0.95), 1.0 - exp(-dt * float(brain.turn)))
	elif move.length() > 0.1:
		it.look_toward(move, 1.0 - exp(-dt * 6.0))
	now |= _defend(dt)
	if not f.ladder.is_empty(): # Both hands full, until it is at the other end.
		it.move = f.ladder.into * (-1.0 if _down else 1.0)
		it.set_buttons(0)
		return
	if f.mem.has("lure") and float(brain.dodge) > 0.3: # Something of theirs to pick up (see tyler1.gd). Beginners forget.
		var there: Vector3 = f.mem.lure - f.global_position
		move = Vector3(there.x, 0, there.z).limit_length(1.0) if Vector2(there.x, there.z).length() > 0.5 else Vector3.ZERO
	# Don't walk off the edge.
	if f.is_on_floor() and move.length() > 0.1 and f.dodge_t <= 0.0 and not _shaft:
		var probe := f.global_position + move.normalized() * 1.3 + Vector3.UP * 0.6
		if a.ray(probe, probe + Vector3.DOWN * 7.0).is_empty():
			move = Vector3.ZERO if a.ray(f.global_position + Vector3.UP * 0.6, f.global_position + Vector3.DOWN * 3.0).is_empty() else (Vector3(-f.global_position.x, 0, -f.global_position.z).normalized() * 0.8)
	# Falling: get back.
	if not f.is_on_floor() and not _shaft and a.ray(f.global_position, f.global_position + Vector3.DOWN * 9.0).is_empty():
		var home := a.map.drink_spots[0] if not a.map.drink_spots.is_empty() else Vector3.ZERO
		move = (home - f.global_position) * Vector3(1, 0, 1)
		if f.velocity.y < -3.0 and _press <= 0.0:
			now |= Intent.JUMP | Intent.DODGE
			_press = 0.25
	it.pitch = clampf(it.pitch, -0.55, 0.5)
	it.move = move.limit_length(walk)
	if now & Intent.DODGE and _way != Vector3.ZERO:
		it.move = _way
	it.set_buttons(now | f.def.bot_holds(f))


func _choose_goal() -> Fighter:
	var best: Fighter = null
	var score := INF
	for v in f.arena.enemies(f):
		if v.flag("unseen"):
			continue
		var s := v.global_position.distance_to(f.global_position) + v.health * 0.05 + randf() * 7.0
		if v.seat == f.last_hit_by:
			s -= 5.0
		if Game.seats[v.seat].kind == Game.Kind.HUMAN:
			s -= float(brain.get("hunt", 0.0))
		if s < score:
			score = s
			best = v
	return best


func _pick_buttons(far: float, _dt: float) -> int:
	var now := 0
	if _react > 0.0:
		if brain.has("slow"):
			return 0 # One punch at a time.
		var basic := f.def.pick(f, 0, 0)
		return _buttons if _buttons == Intent.ATTACK and not (basic and basic.semi) else 0
	_react = randf_range(brain.wait[0], brain.wait[1])
	_buttons = 0
	var extra := [1, 2, 4, 5]
	extra.shuffle()
	for slot: int in [3] + extra + [0]:
		if not f.can_use(slot):
			continue
		var m := f.def.pick(f, slot, 0)
		if far > m.reach + m.lunge + 0.6 or far < m.reach_min:
			continue
		if slot > 0 and randf() > float(brain.ult if slot == 3 else brain.skill):
			continue
		now = Intent.SLOTS[slot]
		break
	_buttons = now
	return now


## Dodges what it can see coming, sometimes.
func _defend(_dt: float) -> int:
	_way = Vector3.ZERO
	if f.state == Fighter.S.LAUNCHED:
		if _threat > 0.0:
			return 0
		_threat = 0.15
		return Intent.JUMP if randf() < (1.0 if brain.has("up") else 0.4) else 0
	if _threat > 0.0 or f.dodge_wait > 0.0:
		return 0
	for v in f.arena.enemies(f):
		if v.cast and v.cast.t < 0.16 and v.global_position.distance_to(f.global_position) < v.cast.move.reach + 1.5:
			var odds: float = brain.dodge if v.cast.slot > 0 else brain.get("read", 0.0)
			if odds > 0.0 or v.cast.slot > 0:
				_threat = brain.again
				if randf() < odds:
					return _dodge_from(f.global_position - v.global_position)
	var see: float = brain.get("shots", 0.0)
	if see > 0.0:
		for s: Shot in f.arena.shots.values():
			if s.stuck or s.owner_f == f or not is_instance_valid(s.owner_f) or (f.team >= 0 and s.owner_f.team == f.team):
				continue
			var gap := f.center() - s.global_position
			var fast := s.velocity.length()
			if fast < 1.0 or gap.dot(s.velocity) <= 0.0 or gap.length() > fast * 0.2 + 1.0:
				continue
			if (gap - s.velocity * gap.dot(s.velocity) / (fast * fast)).length() < float(s.o.get("radius", 0.3)) + 1.2:
				_threat = brain.again
				if randf() < see:
					return _dodge_from(s.velocity)
	return 0


## To the side of where it comes from, or along with it, but never over an edge.
func _dodge_from(dir: Vector3) -> int:
	if not brain.has("up"):
		return Intent.DODGE # Wherever they were going.
	var ahead := Vector3(dir.x, 0, dir.z).normalized()
	var side := ahead.cross(Vector3.UP) * _side
	for way: Vector3 in [side, -side, ahead]:
		var there := f.global_position + way * 4.6 + Vector3.UP * 0.6
		if way != Vector3.ZERO and not f.arena.ray(there, there + Vector3.DOWN * 5.0).is_empty():
			_way = way
			return Intent.DODGE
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
	_shaft = false
	for l: Dictionary in f.arena.map.ladders_near(f.global_position):
		var here := f.global_position
		if absf(next.y - here.y) < 1.5 or absf(l.at.x - here.x) > 3.0 or absf(l.at.z - here.z) > 3.0:
			continue
		var foot := ((l.at - here) * Vector3(1, 0, 1)) as Vector3
		if next.y > here.y and absf(l.at.y - here.y) < 1.2 and foot.length() < 1.1:
			_down = false
			_shaft = true
			return l.into if foot.length() < 0.55 else foot.normalized()
		if next.y < here.y and absf(l.out.y - here.y) < 1.2 and foot.length() < 1.7:
			_down = true
			_shaft = true
			return foot.normalized()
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
