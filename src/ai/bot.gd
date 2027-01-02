class_name Bot
extends RefCounted
## A computer player. It fills in the same Intent a person's pad does, with human limits: reaction time, aim that drifts,
## and plans it sticks to for a moment.

## One for each of Game.LEVELS.
## miss: how far off its aim wanders, in degrees; more after somebody who runs across, and after a whole turn (dizzy). Tipsy hits about as often as an
## ordinary person, the last level always: it also knows where they will be. pull: aim help in degrees. tools/check/aim.tscn counts what comes of it.
## assist, off: the same two for whom the owner wants left alone (Arena.HEAD_LINE): help in degrees, and metres its aim is out. turn: how fast it turns. wait: seconds between decisions to attack.
## slow: one attack at a time, no strings. skill, ult: chance to use an ability or the ult when it could. dodge: chance to dodge
## an ability, read: a basic attack, shots: something flying at it. again: seconds before it can notice the next one.
## up: gets out of being launched, and jumps after people in the air. hunt: how much rather it goes for people than for bots (metres).
## idle: how much of the time it just stands there. eye: how much rather it goes for somebody nearly beaten or too busy to get away (metres).
## punish: how much rather it uses its abilities on somebody who can't get out of the way, and then without waiting for its next decision.
## wary: leaves people alone while hitting them does nothing. care: with less of its health than this it keeps away until an ability is ready.
## calm: doesn't dodge what isn't coming at it, nor out of its own big moves.
## react: how long it takes to notice anything others do, in seconds, least and most, another one with each plan: where they are and go, for its aim
## and for who is in reach, what they start, what flies at it, that it has been hit. Everything of that kind has to ask seen(), at() or busy().
## strafe: how well it moves while it shoots: how fast it goes sideways, how hard it is to tell when it turns, and whether it minds walls and shots.
## close: how well somebody who has to get close gets there: cuts them off, comes at shooters in zigzags, dashes the last metres and past shots. Both 0-1.
## None of that makes anybody stronger: a level is only how well it plays. The exception is the last one, meant to be unfair: what else stands
## there is multiplied into Fighter.stat() (damage, knock, taken, speed, haste, rage).
const BRAINS: Array[Dictionary] = [
	{},
	{"react": [0.32, 0.45], "strafe": 0.0, "close": 0.0, "assist": 1.0, "off": 4.0, "miss": 15.0, "pull": 0.0, "turn": 2.0, "wait": [3.0, 6.0], "slow": true, "idle": 0.5, "skill": 0.0, "ult": 0.0, "dodge": 0.0, "again": 0.7},
	{"react": [0.2, 0.28], "strafe": 0.2, "close": 0.15, "assist": 4.0, "off": 1.9, "miss": 10.5, "pull": 0.0, "turn": 4.5, "wait": [0.15, 0.7], "skill": 0.1, "ult": 0.25, "dodge": 0.1, "again": 0.7},
	{"react": [0.12, 0.18], "strafe": 0.4, "close": 0.35, "assist": 8.0, "off": 0.8, "miss": 7.2, "pull": 0.5, "turn": 9.0, "wait": [0.08, 0.28], "skill": 0.22, "ult": 0.5, "dodge": 0.35, "again": 0.7},
	{"react": [0.09, 0.135], "strafe": 0.6, "close": 0.55, "assist": 10.0, "off": 0.55, "miss": 5.2, "pull": 1.0, "turn": 12.0, "wait": [0.08, 0.2], "skill": 0.35, "ult": 0.7, "dodge": 0.5, "shots": 0.15, "again": 0.6, "up": true},
	{"react": [0.06, 0.09], "strafe": 0.8, "close": 0.8, "assist": 14.0, "off": 0.25, "miss": 3.3, "pull": 2.0, "turn": 20.0, "wait": [0.05, 0.1], "skill": 0.6, "ult": 0.9, "dodge": 0.7, "read": 0.15, "shots": 0.45, "again": 0.45, "up": true, "hunt": 4.0,
		"eye": 1.5, "punish": 1.5, "calm": true},
	{"react": [0.03, 0.045], "strafe": 1.0, "close": 1.0, "assist": 21.0, "off": 0.02, "miss": 1.5, "pull": 5.0, "turn": 50.0, "wait": [0.03, 0.05], "skill": 0.95, "ult": 1.0, "dodge": 0.9, "read": 0.4, "shots": 0.9, "again": 0.15, "up": true, "hunt": 14.0,
		"eye": 3.0, "punish": 2.5, "wary": true, "calm": true, "care": 0.3},
	{"react": [0.0, 0.0], "strafe": 1.0, "close": 1.0, "assist": 22.0, "off": 0.0, "miss": 0.0, "pull": 22.0, "turn": 60.0, "wait": [0.05, 0.05], "skill": 1.0, "ult": 1.0, "dodge": 1.0, "read": 0.75, "shots": 0.95, "again": 0.12, "up": true, "hunt": 200.0,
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
var _astray := Vector2.ZERO ## How far off it aims right now, in degrees: to the side, up.
var _old := false ## Aims as they all used to.
var _buttons := 0
var _press := 0.0
var _stuck := 0.0
var _last := Vector3.ZERO
var _toward := Vector3.INF ## The point of its way it is walking to, how close it has got, and for how long it has got no closer.
var _closest := INF
var _no_gain := 0.0
var _threat := 0.0
var _thirst := 0.0 ## On the way to a drink, for this much longer.
var _sated := 0.0 ## Not interested in drinks, for this much longer.
var _way := Vector3.ZERO ## Where to dodge to.
var _shaft := false ## Its way leads up or down a ladder right here.
var _down := false
var _idle := false ## Stands around, until it makes a new plan.
var _open := false ## Its goal was busy a tick ago.

# What the fighter it plays likes right now. FighterDef.habits() fills these in anew every tick; left alone, the bot plays as it always did.
var keep := Vector2.ZERO ## Metres it wants to be from its goal, least and most. Zero: as close as the basic attack needs.
var want := {} ## slot -> how much rather than usual: 0 not now, 1 as usual, more: sooner, and before the others.
var from := {} ## slot -> Vector2(least, most) metres to use it from, in place of the move's own reach.
var anywhere: Array[int] = [] ## Slots that need nobody in sight or in reach.
var go := Vector3.ZERO ## Walks this way, whatever it was going to do.
var look := Vector3.INF ## Aims at this point in place of its goal.
var hold := 0 ## Buttons to hold down as well (Intent bits).
var tilt := 0.55 ## How far up and down it looks, in radians.
var guard := false ## It has something better than a dodge ready (see FighterDef.answer).
var own_way := false ## Leave its distance alone: it is where it is for a reason (see _keep_off).
var sees_it_through := false ## Stands where it is and finishes what it is doing: no dodging, no circling, no drinks. Only a step after them if they get away.
var kites := true ## Shooters keep off whoever has to get close. Only off to compare (tools/check/bots.tscn --still).
var kiting := false ## Backing off from somebody right now.
var _sore := 0.0 ## Has been hurt less than this long ago.
var _had := 0.0 ## Its health a tick ago.
# What it knows, for habits to go by.
var memo := {} ## Free for habits. Empty again after a knockout.
var dt := 0.0
var to := Vector3.ZERO ## To the goal.
var far := 99.0 ## How far that is over the floor.
var sight := false ## No wall between them.
var near := 99.0 ## How far away the closest enemy is.
var nearest: Fighter
var _flee := Vector3.ZERO
var _flee_t := 0.0
var _lag := 0.0 ## Its reaction time just now.
var _tape := {} ## seat -> the last moments of every enemy: [when, where, velocity, yaw, busy]
var _ow := INF ## It was hurt, and notices it in so many seconds.
var _dashes_in := false ## On its way in, and would dash the rest of it.
var _weave := 0.0 ## Seconds until it goes the other way sideways.


func _init(f_: Fighter, level_: int) -> void:
	f = f_
	level = level_
	brain = BRAINS[level]
	_new_lag()
	_old = f_.def.id in Arena.HEAD_LINE


func think(dt_: float) -> void:
	dt = dt_
	var it := f.intent
	if level == Game.VEGETABLE:
		it.move = Vector3.ZERO
		it.set_buttons(0)
		return
	it.assist = brain.assist if _old else brain.pull
	var a := f.arena
	_watch()
	_weave -= dt
	_plan -= dt
	_repath -= dt
	_press -= dt
	_react -= dt
	_threat -= dt
	if _plan <= 0.0 or goal == null or not goal.alive():
		_plan = randf_range(0.8, 1.8)
		_new_lag()
		goal = _choose_goal()
		_idle = randf() < float(brain.get("idle", 0.0))
		_off = Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * float(brain.off) if _old else Vector3.ZERO
	to = Vector3.ZERO
	var dest := f.global_position
	var now := 0
	sight = false
	if goal:
		_eye_goal()
		dest = goal.global_position
	_wander()
	_consider()
	if goal: # It may have changed its mind (see turn_to).
		dest = goal.global_position
	_sore -= dt
	if f.health < _had - 0.5 and _ow == INF:
		_ow = _lag
	_ow -= dt
	if _ow <= 0.0:
		_sore = 0.8
		_ow = INF
	_had = f.health
	_sated -= dt
	var prize := _prize()
	if prize == Vector3.INF:
		_thirst = 0.0
	else:
		var there := prize
		# Once they go for it they keep going: the way there may lead further off first. After a while they give up on it.
		if not a.drink.is_empty() and a.drink.kind == "milk" and there == a.drink.at and life(f) < PARCHED: # They need it: no giving up.
			_thirst = 1.0
		elif _thirst > 0.0:
			_thirst -= dt
			if _thirst <= 0.0:
				_sated = 8.0
		elif _sated <= 0.0 and (not a.drink.is_empty() and there == a.drink.at or f.global_position.distance_to(there) < minf(30.0, to.length() * 1.6 + 4.0)):
			_thirst = 10.0 if a.loot else 5.0
		if _thirst > 0.0:
			dest = there
			sight = sight and to.length() < 5.0
	var at_spot := false
	_dashes_in = false
	if Game.rules.mode == Game.Mode.KING and not a.map.king_spots.is_empty() and to.length() > 6.0:
		dest = a.map.king_spots[a.king_spot]
		at_spot = true
	var move := _walk_to(dest, dt)
	if goal and sight and dest == goal.global_position:
		var m := f.def.pick(f, 0, 0)
		var likes: float = clampf(m.reach * 0.75, 1.4, 13.0) if m else 2.0
		var ahead := Vector3(to.x, 0, to.z).normalized()
		if keep != Vector2.ZERO:
			if far < keep.x:
				move = _slants(away(), ahead)
			elif far < keep.y and absf(to.y) < 6.0:
				move = _circle(ahead)
			else:
				move = _slants(move, ahead)
		elif far < likes * 1.1 and absf(to.y) < 2.5:
			move = _circle(ahead)
			if likes > 5.0 and far < likes * 0.5:
				move -= ahead
			elif likes <= 5.0:
				move = move * 0.4 + ahead * 0.6
		elif _runs_in():
			move = _way_in(ahead, move)
			_dashes_in = true
		now = _pick_buttons(to.length())
		if brain.has("up") and to.y > 1.8 and far < 5.0 and _press <= 0.0:
			now |= Intent.JUMP
			_press = 0.35
	elif goal and (not anywhere.is_empty() or sight):
		now = _pick_buttons(to.length() if sight else INF)
	if go != Vector3.ZERO and _thirst <= 0.0 and not at_spot:
		move = go
	if look != Vector3.INF:
		it.look_toward(look - (f.global_position + Vector3.UP * f.def.height * 0.95), 1.0 - exp(-dt * float(brain.turn)))
	elif goal and (sight or to.length() < 12.0):
		var smear := Vector3(sin(a.clock * 5.0), 0.0, cos(a.clock * 4.0)) * (2.2 if f.has_buff("ghosting") or f.flag("coughing") else 0.0) # They can't see straight either.
		var lead := (seen(goal)[2] as Vector3) * clampf(to.length() / 45.0, 0.0, 0.4) if sight else Vector3.ZERO
		var eye := f.global_position + Vector3.UP * f.def.height * 0.95
		it.look_toward(astray(eye, at(goal) + goal.center() - goal.global_position + lead + smear + _off * clampf(to.length() / 10.0, 0.2, 1.0)) - eye, 1.0 - exp(-dt * float(brain.turn)))
	elif move.length() > 0.1:
		it.look_toward(move, 1.0 - exp(-dt * 6.0))
	now |= _defend()
	if kiting and not now & Intent.DODGE and _break_away():
		now |= Intent.DODGE
	if _dashes_in and go == Vector3.ZERO and _thirst <= 0.0 and not at_spot and not now & Intent.DODGE and _dash_in(move):
		now |= Intent.DODGE
	if not f.ladder.is_empty(): # Both hands full, until it is at the other end.
		it.move = f.ladder.into * (-1.0 if _down else 1.0)
		it.set_buttons(0)
		return
	if f.mem.has("lure") and float(brain.dodge) > 0.3: # Something of theirs to pick up (see tyler1.gd). Beginners forget.
		var there: Vector3 = f.mem.lure - f.global_position
		move = Vector3(there.x, 0, there.z).limit_length(1.0) if Vector2(there.x, there.z).length() > 0.5 else Vector3.ZERO
	if _idle and f.is_on_floor():
		move = Vector3.ZERO
	# Don't walk off the edge.
	if f.is_on_floor() and move.length() > 0.1 and f.dodge_t <= 0.0 and not _shaft:
		var probe := f.global_position + move.normalized() * 1.3 + Vector3.UP * 1.3 # From lower down it starts inside of steep stairs, and they look like an edge.
		if a.ray(probe, probe + Vector3.DOWN * 7.7).is_empty():
			move = Vector3.ZERO if a.ray(f.global_position + Vector3.UP * 0.6, f.global_position + Vector3.DOWN * 3.0).is_empty() else (Vector3(-f.global_position.x, 0, -f.global_position.z).normalized() * 0.8)
	# Falling: get back.
	var deep := 40.0 if f.cast and f.cast.slot > 0 and f.cast.move.heavy(f.cast.slot) else 9.0 # A big jump of their own goes higher than that, and a dash would end it.
	if not f.is_on_floor() and not _shaft and a.ray(f.global_position, f.global_position + Vector3.DOWN * deep).is_empty():
		var home := a.map.drink_spots[0] if not a.map.drink_spots.is_empty() else Vector3.ZERO
		move = (home - f.global_position) * Vector3(1, 0, 1)
		if f.velocity.y < -3.0 and _press <= 0.0:
			now |= Intent.JUMP | Intent.DODGE
			_press = 0.25
	if sees_it_through and f.cast and goal:
		if sight:
			move = Vector3(to.x, 0, to.z).normalized() if far > 1.6 else Vector3.ZERO
			if f.is_on_floor() and move != Vector3.ZERO and not floor_at(move * 1.3): # Not over an edge after them.
				move = Vector3.ZERO
		now &= ~(Intent.JUMP | Intent.DODGE)
	it.pitch = clampf(it.pitch, -tilt, maxf(tilt - 0.05, 0.5))
	it.move = move.limit_length(1.0)
	if now & Intent.DODGE and _way != Vector3.ZERO:
		it.move = _way
	if _child_in_the_way():
		now &= ~ALL_ATTACKS
		hold = 0
	it.set_buttons(now | hold | f.def.bot_holds(f))


# --- What it sees, and when ------------------------------------------------------------------------------------------

func _new_lag() -> void:
	_lag = randf_range(brain.react[0], brain.react[1]) if brain.has("react") else 0.0


## Remembers what everybody does, so that it can find out a little later.
func _watch() -> void:
	var now := f.arena.clock
	for v in f.arena.enemies(f):
		var all: Array = _tape.get_or_add(v.seat, [])
		if not all.is_empty() and now - float(all[-1][0]) > 0.3: # They were gone for a while.
			all.clear()
		all.append([now, v.global_position, v.velocity, v.intent.yaw, _tied_up(v)])
		while all.size() > 1 and now - float(all[1][0]) >= _lag - 0.001:
			all.pop_front()


## The newest it knows of somebody: [when, where, velocity, yaw, busy]
func seen(v: Fighter) -> Array:
	var all: Array = _tape.get(v.seat, [])
	if _lag <= 0.0 or all.is_empty():
		return [f.arena.clock, v.global_position, v.velocity, v.intent.yaw, _tied_up(v)]
	return all[0]


## Where it takes somebody to be: where they were a moment ago, gone on the way they went then. Whoever keeps going is where it thinks; whoever
## turns, stops or dashes isn't, until it has noticed.
func at(v: Fighter) -> Vector3:
	if _lag <= 0.0:
		return v.global_position
	var s := seen(v)
	return (s[1] as Vector3) + (s[2] as Vector3).limit_length(10.0) * clampf(f.arena.clock - float(s[0]), 0.0, 0.5)


func _eye_goal() -> void:
	var mid := at(goal) + goal.center() - goal.global_position
	to = mid - f.center()
	far = Vector2(to.x, to.z).length()
	sight = not f.arena.wall_between(f.center(), mid)


# --- On its feet -----------------------------------------------------------------------------------------------------

## Round whoever it is after. Beginners stroll and turn round when they feel like it; the better ones are quick, hard to read, and look where they go.
func _circle(ahead: Vector3) -> Vector3:
	var skill := float(brain.strafe)
	_turns_round(skill)
	var side := ahead.cross(Vector3.UP)
	if not floor_at(side * _side * 2.0) or (skill >= 0.5 and not f.arena.ray(f.center(), f.center() + side * _side * 1.8).is_empty()):
		_side = -_side
		_weave = maxf(_weave, 0.4)
	elif skill >= 0.5 and _weave < 0.6: # Something is coming: out of its line, not into it.
		var shot := _incoming()
		if shot:
			var off := (f.center() - shot.global_position).slide(shot.velocity.normalized()).dot(side)
			if absf(off) > 0.1 and signf(off) != _side:
				_side = signf(off)
			_weave = 0.6
	return side * _side * lerpf(0.3, 1.0, skill)


## Nearer or further off, but not in a straight line: that is as good as standing still for whoever shoots at them.
func _slants(way: Vector3, ahead: Vector3) -> Vector3:
	var skill := float(brain.strafe)
	if skill <= 0.0 or way == Vector3.ZERO:
		return way
	var out := (way + _circle(ahead) * 1.2 * skill).normalized()
	return out if floor_at(out * 2.0) and f.arena.ray(f.center(), f.center() + out * 1.5).is_empty() else way


func _turns_round(skill: float) -> void:
	if _weave <= 0.0:
		_weave = lerpf(randf_range(1.6, 3.0), randf_range(0.35, 0.95), skill)
		_side = -_side if randf() < 0.75 else _side


## Whether it is on its way to somebody it has to get close to, over open ground.
func _runs_in() -> bool:
	return not brain.has("slow") and go == Vector3.ZERO and not own_way and not sees_it_through and not f.def.wheels and absf(to.y) < 2.0 and _path.size() <= 2 and not shoots(f)


## To where they will be, not to where they are, and never in a straight line at somebody who shoots.
func _way_in(ahead: Vector3, plain: Vector3) -> Vector3:
	var skill := float(brain.close)
	var way := (to + (seen(goal)[2] as Vector3) * clampf(far / 12.0, 0.0, 0.7) * skill) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.5 else ahead
	if way.dot(ahead) < 0.3: # They come to it by themselves.
		way = ahead
	if far > 7.0 and shoots(goal) and faces(goal):
		_turns_round(skill)
		way = (way + way.cross(Vector3.UP) * _side * 0.5 * skill).normalized()
	return way if floor_at(way * 1.5) and not f.arena.wall_between(f.center(), f.center() + way * 2.0) else plain


## The last metres in one go. The better it is, the sooner.
func _dash_in(way: Vector3) -> bool:
	var reach := _basic_reach(f)
	var skill := float(brain.close)
	if f.dodge_wait > 0.0 or f.state != Fighter.S.FREE or (f.cast and f.cast.slot != 0) or way == Vector3.ZERO or far < reach + 1.5 or far > reach + 5.0 + 12.0 * skill or not chance(skill * skill * 10.0):
		return false
	if not floor_at(way.normalized() * 2.8, 4.0) or not floor_at(way.normalized() * 5.6, 4.0):
		return false
	_way = way.normalized()
	return true


## Something flying at it that it has noticed.
func _incoming() -> Shot:
	for s: Shot in f.arena.shots.values():
		if s.stuck or s.owner_f == f or not is_instance_valid(s.owner_f) or (f.team >= 0 and s.owner_f.team == f.team):
			continue
		var gap := f.center() - s.global_position
		var fast := s.velocity.length()
		if fast < 1.0 or s._flown / fast < _lag or gap.dot(s.velocity) <= 0.0 or gap.length() > fast * 0.2 + 1.0:
			continue
		if (gap - s.velocity * gap.dot(s.velocity) / (fast * fast)).length() < float(s.o.get("radius", 0.3)) + 1.2:
			return s
	return null


# --- Drinks ----------------------------------------------------------------------------------------------------------

const SIP := 8.0 ## Metres: a drink this near is worth the few steps, if there is nothing better to do.
const GULP := 12.0 ## And milk this near, to somebody who needs it.
const PARCHED := 0.4 ## With less of its health than this it needs milk.

## Whether the drink is worth going for right now: only one close by, and not in the middle of a fight. Milk is worth it even then to somebody
## who is low, and to nobody who has all their health.
func _thirsty() -> bool:
	var d := f.arena.drink
	if d.is_empty() or sees_it_through or absf(d.at.y - f.global_position.y) > (2.5 if f.is_on_floor() else 5.0): # On another floor it is a long way.
		return false
	var there: float = f.global_position.distance_to(d.at)
	if d.kind == "milk":
		if life(f) < PARCHED:
			return there < GULP + (4.0 if _thirst > 0.0 else 0.0) # Knocked back a little on the way there: still worth it.
		if life(f) > 0.95:
			return false
	return there < SIP and near > 10.0 and _sore < -2.0 and f.cast == null and not (goal and sight and far < _basic_reach(f))


## The drink, or something out of a chest or shop if that is nearer. INF: nothing it wants.
func _prize() -> Vector3:
	var a := f.arena
	var there: Vector3 = a.drink.at if _thirsty() else Vector3.INF
	var item := a.loot.lure(f) if a.loot else Vector3.INF
	return item if item != Vector3.INF and (there == Vector3.INF or item.distance_to(f.global_position) < there.distance_to(f.global_position)) else there


## Nobody holds a crosshair still: it drifts about whoever they are after, further off the harder they are to follow.
func _wander() -> void:
	const LASTS := 0.35 ## Seconds until it is somewhere else.
	if _old or goal == null:
		_astray = Vector2.ZERO
		return
	var across := (seen(goal)[2] as Vector3).slide(to.normalized()).length() if to.length() > 0.1 else 0.0
	var wide := float(brain.miss) * (0.6 + 0.5 * minf(across / 7.0, 1.5))
	_astray += -_astray * minf(dt / LASTS, 1.0) + Vector2(randfn(0.0, 1.0), randfn(0.0, 0.6)) * wide * sqrt(2.0 * dt / LASTS)


## The point it really aims at when it means this one, seen from there. Up close it hardly matters.
## dizzy: that many times as far off. who: whom it is meant for, if the point comes from where they really are: it only knows where they were.
func astray(eye: Vector3, at: Vector3, dizzy := 1.0, who: Fighter = null) -> Vector3:
	if who:
		at += self.at(who) - who.global_position
	var way := at - eye
	if _astray == Vector2.ZERO or way.length() < 0.1:
		return at
	var off := _astray * dizzy * clampf(way.length() / 6.0, 0.3, 1.0)
	var side := way.cross(Vector3.UP).normalized()
	return eye + (way + (side * tan(deg_to_rad(clampf(off.x, -60.0, 60.0))) + side.cross(way).normalized() * tan(deg_to_rad(clampf(off.y, -40.0, 40.0)))) * way.length()).normalized() * way.length()


const ALL_ATTACKS := Intent.ATTACK | Intent.SPECIAL | Intent.TRICK | Intent.ULT | Intent.POWER | Intent.GADGET

## Whoever hits him is out (see ZooChild), so nobody starts anything with him close by or before them. Beginners don't think of it.
func _child_in_the_way() -> bool:
	var c := f.arena.bystander
	if c == null or not c.here or brain.has("slow"):
		return false
	var there := c.center() - f.center()
	var gap := there.length()
	return gap < 4.0 or (gap < minf(to.length() + 5.0, 30.0) and f.aim().angle_to(there) < atan2(1.6, gap))


## Works out what habits go by, and asks for them. Beginners have none.
func _consider() -> void:
	keep = Vector2.ZERO
	want = {}
	from = {}
	anywhere = []
	go = Vector3.ZERO
	look = Vector3.INF
	hold = 0
	tilt = 0.55
	guard = false
	own_way = false
	sees_it_through = false
	far = Vector2(to.x, to.z).length() if goal else 99.0
	near = 99.0
	nearest = null
	for v in f.arena.enemies(f):
		var d := at(v).distance_to(f.global_position)
		if d < near and not v.flag("unseen") and not v.def.fools(v, f):
			near = d
			nearest = v
	if f.safe > 0.0 and memo.get("fell", -1) != f.arena.falls[f.seat]:
		memo = {"fell": f.arena.falls[f.seat]}
	if goal and not brain.has("slow"):
		f.def.habits(f, self)
		_use_wits()
		_keep_off()
	if near > 7.0 and level > Game.VEGETABLE + 1 and not brain.has("slow") and look == Vector3.INF and (f.cast == null or f.cast.slot == 0): # Something of theirs up there: down with it.
		var m := f.def.pick(f, 0, 0)
		for t: Thing in f.arena.things.values():
			if t.o.get("sky", false) and t.health > 0.0 and m and m.reach >= 15.0 and t.cast.f != f and (f.team < 0 or t.cast.f.team != f.team):
				look = t.global_position + t.velocity * 0.3
				tilt = 1.2
				hold |= Intent.ATTACK


## What the better ones know about fighting, whoever they play. On top of the habits.
func _use_wits() -> void:
	var open := busy(goal)
	if brain.has("punish"):
		if open and not _open and sight: # Now, not at the next decision.
			_react = minf(_react, 0.0)
		if open:
			for slot: int in [1, 2, 4, 5]:
				want[slot] = float(want.get(slot, 1.0)) * float(brain.punish)
	_open = open
	if brain.has("wary") and _in_vain(goal):
		for slot in range(1, 6): # Nothing big is wasted on them. Fists cost nothing.
			want[slot] = 0.0
	if life(f) < float(brain.get("care", 0.0)):
		if go == Vector3.ZERO and near < 5.0 and f.cast == null and not open and life(goal) > life(f) and not [1, 2, 3, 4, 5].any(func(slot: int) -> bool: return f.can_use(slot)):
			go = away()


const SHOOTS := 10.0 ## Metres: whoever hits from this far with the basic attack is a shooter, whatever it says on their card. Some are only for a while.

static func shoots(v: Fighter) -> bool:
	return _basic_reach(v) >= SHOOTS


static func _basic_reach(v: Fighter) -> float:
	var m := v.def.pick(v, 0, 0)
	return m.reach + m.lunge if m else 0.0


## Shooters fight from as far as they can hit, and back off, still shooting, from whoever has to get close to them.
## Not if their habits want them close (keep), somewhere else (go) or where they are (own_way).
func _keep_off() -> void:
	var was := kiting
	kiting = false
	if not kites or own_way or f.def.wheels or (keep != Vector2.ZERO and keep.y <= 8.0) or not shoots(f):
		return
	var most := _basic_reach(f)
	keep = Vector2(maxf(keep.x, most * 0.55), maxf(keep.y, most * 0.85))
	if nearest == null or shoots(nearest) or f.arena.wall_between(f.center(), nearest.center()):
		return
	# Closer than it wants anybody to be. Once on the way, on until there is some room again.
	var close := maxf(keep.x, minf(_basic_reach(nearest) + 3.5, most * 0.7)) + (1.5 if was else 0.0)
	if near > close:
		return
	if near < _basic_reach(nearest) + 5.0 and not busy(nearest):
		for slot: int in [1, 2, 4, 5]: # Nothing that nails it to the spot with them that close.
			var m := f.def.pick(f, slot, 0)
			if m and m.reach >= SHOOTS and m.heavy(slot):
				want[slot] = 0.0
	turn_to(nearest) # Whoever is after them is who they shoot at.
	kiting = true
	if go == Vector3.ZERO:
		go = away()


const CHEAP := 8.0 ## Seconds: a shot that is back this soon is no loss.

## Whether it would rather be out of here than finish what it is doing: a cheap shot, with somebody beating it up.
func _drops_it() -> bool:
	var slot := f.cast.slot
	return slot != 3 and _sore > 0.0 and f.cast.move.cooldown <= CHEAP and f.cast.move.reach >= SHOOTS and not f.cast.move.no_dodge and near < _basic_reach(nearest) + 1.0


## A dash out of it, once somebody has caught up.
func _break_away() -> bool:
	if nearest == null or f.dodge_wait > 0.0 or f.state != Fighter.S.FREE or near > _basic_reach(nearest) + 3.0 or f.cast != null and f.cast.slot > 0 and not _drops_it() or not chance(float(brain.dodge) * 20.0):
		return false
	var way := away()
	if way == Vector3.ZERO or not floor_at(way * 4.6, 5.0):
		return false
	_way = way
	return true


## Whether hitting somebody does nothing right now: just back, or behind a guard.
static func _in_vain(v: Fighter) -> bool:
	return v.untouchable() or v.buffs.values().any(func(b: Dictionary) -> bool: return float(b.fields.get("taken", 1.0)) <= 0.25)


# --- For habits ------------------------------------------------------------------------------------------------------

## Somebody else, now.
func turn_to(v: Fighter) -> void:
	if v == null or v == goal:
		return
	goal = v
	_plan = randf_range(0.8, 1.8)
	_eye_goal()


## Nobody else for a moment: a big move is on its way to this one.
func stick() -> void:
	_plan = maxf(_plan, 0.5)


## How much health somebody has left, 0-1.
static func life(v: Fighter) -> float:
	return v.health / v.whole()


## How many enemies are this close.
func around(r: float) -> int:
	return f.arena.enemies(f).filter(func(v: Fighter) -> bool: return v.global_position.distance_to(f.global_position) < r).size()


## Whether somebody looks this way.
func faces(v: Fighter) -> bool:
	return Intent.dir_of(seen(v)[3], 0.0).dot(((f.global_position - at(v)) * Vector3(1, 0, 1)).normalized()) > 0.75


## Whether somebody would rather be further away: they shoot, or they are running.
func shy(v: Fighter) -> bool:
	var way := ((at(v) - f.global_position) * Vector3(1, 0, 1)).normalized()
	return not v.def.melee() or (seen(v)[2] as Vector3).dot(way) > 4.0


## Too busy to get out of the way: in the middle of a big move, thrown, stunned or held.
func busy(v: Fighter) -> bool:
	return seen(v)[4]


static func _tied_up(v: Fighter) -> bool:
	return v.state != Fighter.S.FREE or v.stun > 0.15 or v.flag("root") or (v.cast != null and v.cast.move.heavy(v.cast.slot))


## Whether there is a floor below, however far down: whatever they are doing in the air, they come down on something.
func lands() -> bool:
	return not f.arena.ray(f.center(), f.center() + Vector3.DOWN * 40.0).is_empty()


## True this often a second, on average.
func chance(a_second: float) -> bool:
	return randf() < a_second * dt


func can(slot: int) -> bool:
	return f.can_use(slot)


## The seconds until a button is ready again.
func wait_for(slot: int) -> float:
	return f.cooldowns[slot]


## Whether this is the move it is in.
func doing(slot: int) -> bool:
	return f.cast != null and f.cast.slot == slot


## Whether there is something to stand on over there (metres from here), not too far down.
func floor_at(off: Vector3, down := 7.0) -> bool:
	var up := clampf(off.length() * 0.7, 0.6, 1.8) # Stairs go up on the way there.
	var at := f.global_position + off + Vector3.UP * up
	return not f.arena.ray(at, at + Vector3.DOWN * (down + up - 0.6)).is_empty()


## The way out: away from everybody close, not into a wall and not over an edge.
func away() -> Vector3:
	_flee_t -= dt
	if _flee_t > 0.0:
		return _flee
	_flee_t = randf_range(0.2, 0.35)
	var out := Vector3.ZERO
	for v in f.arena.enemies(f):
		var d := (f.global_position - v.global_position) * Vector3(1, 0, 1)
		if d.length() < 18.0:
			out += d.normalized() / maxf(d.length(), 1.0) * (2.0 if v == goal else 1.0)
	out = out.normalized() if out.length() > 0.001 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var best := -INF
	for i in 12:
		var way := out.rotated(Vector3.UP, TAU * i / 12.0)
		var score := way.dot(out) + way.dot(_flee) * 0.35 + randf() * 0.1 # Sticks to where it is going.
		var wall := f.arena.ray(f.center(), f.center() + way * (12.0 if kiting else 5.0))
		if not wall.is_empty():
			var gap := f.center().distance_to(wall.position)
			score -= 1.6 * maxf(1.0 - gap / 6.0, 0.0)
			if kiting: # They will be running for a while: not into a corner.
				score -= 0.7 * (1.0 - gap / 12.0)
		if kiting and sight and goal and f.arena.wall_between(f.center() + way * 4.0, goal.center()): # Round a corner there is nothing to shoot at.
			score -= 0.6
		if not floor_at(way * 2.0) or not floor_at(way * 4.0):
			score -= 3.0
		if score > best:
			best = score
			_flee = way
	if best < -2.0:
		_flee = Vector3.ZERO
	return _flee


func _choose_goal() -> Fighter:
	var best: Fighter = null
	var score := INF
	for v in f.arena.enemies(f):
		if v.flag("unseen") or v.def.fools(v, f):
			continue
		var s := v.global_position.distance_to(f.global_position) + v.health * 0.05 + randf() * 7.0
		if v.seat == f.last_hit_by:
			s -= 5.0
		if Game.seats[v.seat].kind == Game.Kind.HUMAN:
			s -= float(brain.get("hunt", 0.0))
		if brain.has("eye"):
			s -= float(brain.eye) * ((1.0 - life(v)) + (0.5 if busy(v) else 0.0))
			if _in_vain(v):
				s += float(brain.eye)
		if not brain.has("slow"):
			s -= f.def.fancies(f, v)
		if s < score:
			score = s
			best = v
	return best


func _pick_buttons(gap: float) -> int:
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
	if not want.is_empty():
		var keen := {}
		for slot: int in extra:
			keen[slot] = float(want.get(slot, 1.0)) * randf_range(0.7, 1.3)
		extra.sort_custom(func(x: int, y: int) -> bool: return keen[x] > keen[y])
	for slot: int in [3] + extra + [0]:
		if not f.can_use(slot):
			continue
		var much := float(want.get(slot, 1.0))
		if much <= 0.0:
			continue
		var m := f.def.pick(f, slot, 0)
		var band: Vector2 = from.get(slot, Vector2(m.reach_min, m.reach + m.lunge + 0.6))
		if (gap > band.y or gap < band.x) and not slot in anywhere:
			continue
		if slot > 0 and randf() < pow(1.0 - float(brain.ult if slot == 3 else brain.skill), much):
			continue
		now = Intent.SLOTS[slot]
		break
	_buttons = now
	return now


## Dodges what it can see coming, sometimes.
func _defend() -> int:
	_way = Vector3.ZERO
	if f.state == Fighter.S.LAUNCHED:
		if _threat > 0.0 or f._launch_t < _lag:
			return 0
		_threat = 0.15
		return Intent.JUMP if randf() < (1.0 if brain.has("up") else 0.4) else 0
	if _threat > 0.0 or (f.dodge_wait > 0.0 and not guard):
		return 0
	if f.flag("limp") or f.flag("stopped"):
		return 0
	if sees_it_through and f.cast:
		return 0
	if kites and f.cast and f.cast.slot > 0 and f.cast.move.heavy(f.cast.slot) and shoots(f) and not (nearest and _drops_it()): # A dodge would end it.
		return 0
	for v in f.arena.enemies(f):
		if v.cast and v.cast.t >= _lag and v.cast.t < _lag + 0.16 and not v.flag("stopped") and v.global_position.distance_to(f.global_position) < v.cast.move.reach + 1.5:
			var odds: float = brain.dodge if v.cast.slot > 0 else brain.get("read", 0.0)
			if brain.has("calm") and not _meant_for_me(v):
				continue
			if odds > 0.0 or v.cast.slot > 0:
				_threat = brain.again
				if randf() < odds:
					var other := f.def.answer(f, self, v, v.cast.slot)
					if other != 0:
						return other
					return _dodge_from(f.global_position - v.global_position)
	var see: float = brain.get("shots", 0.0)
	if see > 0.0:
		var s := _incoming()
		if s:
			_threat = brain.again
			if randf() < see:
				var other := f.def.answer(f, self, s.owner_f, -1)
				if other != 0:
					return other
				return _dodge_from(s.velocity, _dashes_in and float(brain.close) >= 0.5)
	return 0


## Whether an attack is worth getting out of the way of: it comes at this one, and nothing better is about to land first.
func _meant_for_me(v: Fighter) -> bool:
	if f.cast and f.cast.slot > 0:
		return false
	var there := (f.center() - v.center()) * Vector3(1, 0, 1)
	if there.length() > 2.5 and (v.aim() * Vector3(1, 0, 1)).angle_to(there) > 0.6:
		return false
	return v.cast.slot > 0 or f.cast == null


## To the side of where it comes from, or along with it, but never over an edge.
## inward: past it, and closer to whoever it came from.
func _dodge_from(dir: Vector3, inward := false) -> int:
	if not brain.has("up"):
		return Intent.DODGE # Wherever they were going.
	var ahead := Vector3(dir.x, 0, dir.z).normalized()
	var side := ahead.cross(Vector3.UP) * _side
	for way: Vector3 in ([(side - ahead).normalized(), (-side - ahead).normalized()] if inward else []) + [side, -side, ahead]:
		var there := f.global_position + way * 4.6 + Vector3.UP * 0.6
		if way != Vector3.ZERO and not f.arena.ray(there, there + Vector3.DOWN * 5.0).is_empty():
			_way = way
			return Intent.DODGE
	return 0


func _walk_to(dest: Vector3, dt: float) -> Vector3:
	if _repath <= 0.0:
		_repath = randf_range(0.35, 0.6)
		_path = f.arena.path(f.global_position, dest, not f.def.wheels)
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
	if f.global_position.distance_to(_last) < 0.02 and d.length() > 0.4 and f.state == Fighter.S.FREE and f.cast == null:
		_stuck += dt
	else:
		_stuck = maxf(_stuck - dt * 2.0, 0.0)
	_last = f.global_position
	# Jiggling at the foot of something too high to walk up: that is no standing still, but it gets nowhere either.
	if next.distance_to(_toward) > 0.8 or d.length() < _closest - 0.1:
		_toward = next
		_closest = d.length()
		_no_gain = 0.0
	elif f.is_on_floor() and f.state == Fighter.S.FREE and f.cast == null and d.length() > 0.4 and f.intent.move.dot(d.normalized()) > 0.6:
		_no_gain += dt
		if _no_gain > 0.7:
			_no_gain = 0.0
			_closest = INF
			f._buffer[Intent.JUMP] = 0.1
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
