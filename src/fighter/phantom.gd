class_name Phantom
extends Fighter
## A copy of somebody that only one player sees (Grand Dad's Bootleg Cartridge). It exists on that player's machine alone and in nobody's lists
## but Arena.phantoms: it runs about, jumps, dodges and uses its original's moves, but like a fighter that another machine owns, so nothing it
## does ever hits. Whatever its player hits it with makes it glitch out, and goes on as if nothing had been there.

const SEAT := 100 ## Theirs start here: nobody's.
const OUT := 0.6 ## Seconds it takes to go.
const NEAR := 15.0 ## Metres: farther from its player it doesn't stray.
const TINTS: Array[Color] = [Color("c04aff"), Color("35f0ff"), Color("ff3c8c")]

static var _next := 0

var of: Fighter
var fooled: Fighter
var moves: Array = [] ## Slots it uses, some more than once to use them more often.
var cry := "" ## What is heard when it is hit.
var left := 8.0
var going := -1.0 ## Seconds since it began to go; below 0: it hasn't.

var _way := Vector3.ZERO
var _walk := 0.0 ## Seconds until it wants to go somewhere else.
var _act := 0.0 ## ...and until it uses something.
var _hop := 0.0
var _mine: Array[Shot] = []
var _alone := true ## Nobody else plays on this machine, who could see its shadow.


## Only on the machine of whoever is fooled. way: where it runs first.
static func split(from: Fighter, by: Fighter, way: Vector3, slots: Array, secs: float, cry_: String) -> Phantom:
	var p := Phantom.new()
	p.of = from
	p.fooled = by
	p.moves = slots
	p.cry = cry_
	p.left = secs
	var arena_ := from.arena
	arena_.add_child(p)
	_next = (_next + 1) % 1000
	p.setup(arena_, SEAT + _next, from.def)
	p.body.wear(from.body.alt)
	p.team = from.team
	p.is_local = false
	p.collision_layer = 0
	p.seen_by = 1 << (Body.PRIVATE + by.seat)
	p._alone = arena_.fighters.filter(func(f: Fighter) -> bool: return f.pad != null).size() <= 1
	p.child_entered_tree.connect(p._hide_part)
	p.global_position = from.global_position
	p.velocity = from.velocity
	p.intent.yaw = from.intent.yaw
	p.facing = from.facing
	p.body.rotation.y = from.facing
	p.body.show_only(p.seen_by)
	if p._alone: # Without one it would give itself away.
		for g: Array in p.body._gone:
			g[0].cast_shadow = g[2]
	p._apply_size()
	p._was_floor = from.grounded()
	p._way = way
	p._walk = randf_range(0.5, 1.0)
	p._act = randf_range(0.3, 1.6)
	p._hop = randf_range(0.3, 2.0)
	p.reset_physics_interpolation()
	arena_.phantoms.append(p)
	return p


func untouchable() -> bool:
	return going >= 0.0


func stat(key: String) -> float:
	return of.stat(key) if key in ["size", "wide"] and is_instance_valid(of) else super(key)


## Whoever stops its original stops it too.
func flag(key: String) -> bool:
	return of.flag(key) if key in ["stopped", "frozen"] and is_instance_valid(of) else super(key)


func _physics_process(dt: float) -> void:
	if going >= 0.0:
		_go(dt)
		return
	left -= dt
	if left <= 0.0 or not arena.running() or not is_instance_valid(of) or not of.alive() or not is_instance_valid(fooled) or not fooled.alive() or global_position.y < arena.map.kill_y:
		leave()
		return
	if flag("stopped"):
		return
	health = of.health
	arena.fx.only = seen_by # Nobody else sees its dust either.
	_face_aim = maxf(_face_aim - dt, 0.0)
	dodge_t = maxf(dodge_t - dt, 0.0)
	_think(dt)
	if cast:
		cast.tick(dt)
	_move(dt)
	_show(dt)
	arena.fx.only = 0


# --- What it does ----------------------------------------------------------------------------------------------------

func _think(dt: float) -> void:
	_walk -= dt
	_act -= dt
	_hop -= dt
	if _walk <= 0.0:
		_walk = randf_range(0.4, 1.5)
		_way = Vector3.ZERO if randf() < 0.12 else _some_way()
	elif is_on_floor() and _way != Vector3.ZERO and _dash_left <= 0.0 and not _open(_way):
		_way = _some_way()
	if cast == null and dodge_t <= 0.0 and _act <= 0.0 and not moves.is_empty():
		_act = randf_range(0.5, 2.2)
		var yaw := randf_range(-PI, PI)
		if randf() < 0.65: # At the one it fools, more or less, as the real one would.
			var to := fooled.global_position - global_position
			yaw = atan2(-to.x, -to.z) + randf_range(-0.25, 0.25)
		var slot: int = moves.pick_random()
		var again := slot == 0 and _step_left > 0.0
		begin_cast(slot, _step if again else 0, global_position, yaw, 0.0, -1, randi(), -SEAT - randi() % 1000000)
		_step = _step + 1 if again else 1
		if slot == 0 and randf() < 0.75: # Goes on for a few.
			_act = cast.move.cancel if cast else 0.5
	_step_left = maxf(_step_left - dt, 0.0)
	if cast and _dash_left > 0.0 and is_on_floor(): # Driving: past walls and edges.
		var ahead := cast.flat()
		if not _open(ahead, 6.0):
			intent.yaw += dt * (4.0 if _open(ahead.rotated(Vector3.UP, 0.9), 6.0) or not _open(ahead.rotated(Vector3.UP, -0.9), 6.0) else -4.0)
			if not _open(ahead, 2.5):
				stop_cast()
				_dash_left = 0.0
	if cast == null:
		intent.yaw = lerp_angle(intent.yaw, atan2(-_way.x, -_way.z) if _way != Vector3.ZERO else intent.yaw, 0.2)
	if _hop <= 0.0 and is_on_floor():
		_hop = randf_range(0.6, 2.6)
		if randf() < 0.65:
			velocity.y = JUMP * def.nature(self, "jump")
			body.squash(0.3)
			Sfx.at(def.noise("jump"), global_position, -9.0, 1.0)
			arena.fx.dust(global_position, 6)
		elif cast == null and _way != Vector3.ZERO and dodge_t <= 0.0:
			begin_dodge(_way)


func _some_way() -> Vector3:
	var home := (fooled.global_position - global_position) * Vector3(1, 0, 1)
	for i in 8:
		var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		if home.length() > NEAR and way.dot(home.normalized()) < 0.3:
			continue
		if _open(way):
			return way
	return Vector3.ZERO


## No wall close by that way, and a floor to walk on.
func _open(way: Vector3, far := 1.7) -> bool:
	var at := global_position + Vector3.UP * 0.6
	var there := at + way * far
	return arena.ray(at, there).is_empty() and not arena.ray(there, there + Vector3.DOWN * 5.0).is_empty()


## As in Fighter._own_tick, without anything that could happen to it.
func _move(dt: float) -> void:
	var floor_now := is_on_floor()
	var wish := _way * def.speed * def.nature(self, "speed") * (cast.move.pace(cast.slot) if cast else 1.0)
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(wish, (70.0 if floor_now else 30.0) * dt)
	if dodge_t > 0.0:
		flat = dodge_dir * DODGE_SPEED * (DODGE_CLOSE if def.melee() else 1.0) * (0.55 + 0.45 * dodge_t / DODGE_TIME)
		velocity.y = maxf(velocity.y, -1.0)
	elif _dash_left > 0.0:
		flat = Vector3(_dash.x, 0, _dash.z) * ((0.35 + 0.65 * _dash_left / _dash_full) if _dash_ease else 1.0)
		_dash_left -= dt
		if _dash_left <= 0.0:
			flat *= 0.3
	velocity = Vector3(flat.x, maxf(velocity.y - GRAVITY * (1.25 if velocity.y < 0.0 else 1.0) * dt, -38.0), flat.z)
	_fall = velocity.y
	move_and_slide()
	if is_on_floor() and not _was_floor and _fall < -9.0:
		body.squash(-0.3)
		Sfx.at(def.noise("land"), global_position, -4.0)
		arena.fx.dust(global_position, 9)
	_was_floor = is_on_floor()


# --- What belongs to it ----------------------------------------------------------------------------------------------

## Its shots fly for nobody else either, and nobody can meet them (Arena.add_shot).
func adopt(s: Shot) -> void:
	_mine = _mine.filter(func(x: Variant) -> bool: return is_instance_valid(x))
	_mine.append(s)
	_hide_part(s)


func _hide_part(n: Node) -> void:
	Fx.keep_for(n, seen_by)
	if not _alone:
		for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Going -----------------------------------------------------------------------------------------------------------

## Its player has hit it.
func struck() -> void:
	if going >= 0.0:
		return
	if cry != "":
		Sfx.at(cry, center(), 3.0)
	leave()


func leave() -> void:
	if going >= 0.0:
		return
	going = 0.0
	arena.phantoms.erase(self)
	stop_cast()
	for s: Variant in _mine: # They hold on to it, so they can't outlive it.
		if is_instance_valid(s):
			s.queue_free()
	_mine.clear()
	Sfx.at("sfx/grand_dad/glitch", center(), -3.0, randf_range(0.9, 1.25))
	_scraps(22)


func _scraps(count: int) -> void:
	arena.fx.only = seen_by
	for c in TINTS:
		arena.fx.burst(center(), {"count": count / 3, "speed": 3.5, "spread": 180.0, "color": Color(c * 1.6, 1.0), "size": 0.11, "life": 0.45, "gravity": 0.0, "box": 0.6})
	arena.fx.only = 0


## A picture that hangs, tears sideways, and comes apart.
func _go(dt: float) -> void:
	going += dt
	if going >= OUT:
		queue_free()
		return
	var x := going / OUT
	if Engine.get_physics_frames() % 3 == 0: # In jerks, not smoothly.
		var wild := 0.12 + 0.5 * x
		body.position = Vector3(randf_range(-wild, wild), randf_range(-0.1, 0.25) * x, randf_range(-wild, wild))
		body.scale = Vector3(randf_range(1.0 - 0.6 * x, 1.0 + 0.9 * x), randf_range(1.0 - 0.5 * x, 1.0 + 0.35 * x), 1.0) * of_size()
		body.flash(TINTS.pick_random(), 1.6)
		body.visible = randf() > 0.15 + 0.4 * x
		body.reset_physics_interpolation()
		if randf() < 0.5:
			_scraps(6)
	body.fade(clampf(x * 0.9, 0.0, 1.0))


func of_size() -> float:
	return size()
