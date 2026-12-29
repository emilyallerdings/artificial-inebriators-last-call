class_name ZooChild
extends Fighter
## A little boy who gets loose in Gorilla World now and then, runs about, and goes home again. Nobody can hurt him, but whoever hits him at all makes
## him cry, and what comes then (child_wrath.gd) nobody survives; the knockout is for whoever hurt them last in this life.
## He is a Fighter only so that every attack can meet him (Arena.targets); he is in none of its lists, so nobody aims at him and bots leave him be.
## The host decides when he comes, which way he takes and whom he costs a life. His ways are worked out beforehand (tools/import/gorilla_world/child_paths.gd).

const WAYS := "res://assets/maps/gorilla_world/child.json"
const ChildLook := preload("res://src/roster/parts/zoo_child_look.gd")
const SEAT := 90 ## Nobody's.
const RUN := 5.4
const HOPS := 1.5 ## Seconds, at every place he gets to.
const FIRST := Vector2(10.0, 22.0) ## Seconds until he comes for the first time, and then again.
const AGAIN := Vector2(18.0, 38.0)
const GOLD := Color("ffd23c")

var here := false
var look: ChildLook
var wrath: ChildWrath
var _ways: Dictionary
var _line := PackedVector3Array()
var _along := PackedFloat32Array() ## Metres from the start to each corner.
var _stops := PackedFloat32Array() ## Where along it he stops to hop.
var _gone := 0.0 ## Metres so far.
var _hop := 0.0
var _next := 0.0 ## The stop he gets to next.
var _wait := 0.0 ## Host: until he comes.
var _laugh := 0.0
var _tell := 0.0


## Every machine, at the start of a match.
static func let_in(to: Arena) -> void:
	var d := FighterDef.new()
	d.id = "zoo_child"
	d.name = "A child"
	d.height = 1.2
	d.radius = 0.3
	d.placeholder = true
	var c := ZooChild.new()
	to.add_child(c)
	c.setup(to, SEAT, d)
	c.name = "Child"
	c.collision_layer = 0
	c.collision_mask = 0
	c.body.visible = false
	c.body.process_mode = Node.PROCESS_MODE_DISABLED
	c.is_local = false
	c.look = ChildLook.new()
	c.add_child(c.look)
	c.look.visible = false
	c._ways = (load(WAYS) as JSON).data
	c._wait = randf_range(FIRST.x, FIRST.y)
	to.bystander = c
	c.wrath = ChildWrath.new()
	c.wrath.arena = to
	to.add_child(c.wrath)
	to.director = c.wrath


func untouchable() -> bool:
	return not here or wrath.on and not wrath.open()


func _physics_process(dt: float) -> void:
	if not arena.running():
		return
	if not here:
		if arena.host() and Game.rules.hazards and not wrath.on:
			_wait -= dt
			if _wait <= 0.0:
				_wait = randf_range(AGAIN.x, AGAIN.y)
				_come.rpc(_ways_today())
		return
	if wrath.on:
		look.doing = ChildLook.Do.CRY if wrath.t < ChildWrath.STARE else ChildLook.Do.STARE
		if look.doing == ChildLook.Do.STARE: # At whoever it was.
			var to := arena.by_seat(wrath.seats[0]).global_position - look.at
			look.yaw = lerp_angle(look.yaw, atan2(-to.x, -to.z), 0.2)
		if wrath.t >= ChildWrath.GONE:
			here = false
			look.visible = false
		return
	if arena.fighters.any(func(f: Fighter) -> bool: return f.flag("stopped")): # Time stands still for him too.
		look.speed = -1.0
		return
	look.speed = RUN
	if _hop > 0.0:
		_hop -= dt
		look.doing = ChildLook.Do.HOP
	else:
		look.doing = ChildLook.Do.RUN
		_gone += look.speed * dt
		if _next < _stops.size() and _gone >= _stops[int(_next)]:
			_next += 1.0
			_hop = HOPS
			Sfx.at("sfx/child/laugh", center(), 2.0)
			_laugh = 3.5
		_laugh -= dt
		if _laugh <= 0.0:
			_laugh = randf_range(3.0, 5.0)
			Sfx.at("sfx/child/laugh", center(), 0.0)
		if _gone >= _along[-1]:
			_leave()
			return
		_stand()
	if arena.host() and multiplayer.get_peers().size() > 0:
		_tell -= dt
		if _tell <= 0.0:
			_tell = 0.5
			_sync.rpc(_gone, _hop)


## To where he is by now, on whatever floor is there.
func _stand() -> void:
	var i := clampi(_along.bsearch(_gone), 1, _line.size() - 1)
	var x := clampf(inverse_lerp(_along[i - 1], _along[i], _gone), 0.0, 1.0)
	var p := _line[i - 1].lerp(_line[i], x)
	var floor_ := arena.ray(p + Vector3.UP * 1.0, p + Vector3.DOWN * 1.6)
	if not floor_.is_empty():
		p = floor_.position
	var way := _line[i] - _line[i - 1]
	velocity = Vector3(way.x, 0, way.z).normalized() * look.speed
	if velocity.length() > 0.1:
		look.yaw = lerp_angle(look.yaw, atan2(-way.x, -way.z), 0.18)
	var was := look.at.y
	global_position = Vector3(p.x, lerpf(was, p.y, 0.4) if absf(was - p.y) < 1.0 else p.y, p.z)
	look.at = global_position
	look.grown = clampf(minf(_gone, _along[-1] - _gone) / 0.8, 0.05, 1.0)


# --- Coming and going ------------------------------------------------------------------------------------------------

## Host: out of the door, by a few places, and back.
func _ways_today() -> PackedStringArray:
	var all: Array = (_ways.places as Array).filter(func(n: String) -> bool: return n != "door")
	var out := PackedStringArray(["door"])
	var far := 0.0
	while far < 75.0 and out.size() < 7:
		var good := all.filter(func(n: String) -> bool: return n not in out and _leg(out[-1], n).size() > 1)
		if good.is_empty():
			break
		good.shuffle()
		if out.size() > 1: # Rather somewhere close than all across the zoo each time.
			good = good.slice(0, 3)
			good.sort_custom(func(a: String, b: String) -> bool: return _long(_leg(out[-1], a)) < _long(_leg(out[-1], b)))
		far += _long(_leg(out[-1], good[0]))
		out.append(good[0])
	out.append("door")
	return out


func _leg(a: String, b: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	var there: Array = _ways.legs.get(a + "|" + b, [])
	var back: Array = _ways.legs.get(b + "|" + a, [])
	for p: Array in (there if not there.is_empty() else back):
		out.append(Vector3(p[0], p[1], p[2]))
	if there.is_empty():
		out.reverse()
	return out


static func _long(line: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, line.size()):
		l += line[i - 1].distance_to(line[i])
	return l


@rpc("authority", "call_local", "reliable")
func _come(by: PackedStringArray) -> void:
	_line.clear()
	_along.clear()
	_stops.clear()
	for i in range(1, by.size()):
		for p in _leg(by[i - 1], by[i]):
			if _line.is_empty() or p.distance_to(_line[-1]) > 0.05:
				_along.append(0.0 if _line.is_empty() else _along[-1] + p.distance_to(_line[-1]))
				_line.append(p)
		if i < by.size() - 1 and not _along.is_empty():
			_stops.append(_along[-1])
	if _line.size() < 2:
		return
	_gone = 0.0
	_next = 0.0
	_hop = 0.0
	_laugh = 0.4
	here = true
	global_position = _line[0]
	look.doing = ChildLook.Do.RUN
	look.speed = RUN
	look.grown = 0.05
	var way := _line[1] - _line[0]
	look.place(_line[0], atan2(-way.x, -way.z))
	look.visible = true
	arena.announced.emit("MIND THE CHILD!", GOLD)


func _leave() -> void:
	here = false
	look.visible = false
	arena.fx.smoke(global_position + Vector3.UP * 0.5, 0.5, Color(0.9, 0.88, 0.8, 0.35), 6, 0.5)


## Where the host has him. Small steps only; whoever is far off goes there at once.
@rpc("authority", "call_remote", "unreliable")
func _sync(gone: float, hop: float) -> void:
	if here and not wrath.on and hop <= 0.0 and _hop <= 0.0:
		_gone = lerpf(_gone, gone, 0.5) if absf(gone - _gone) < 3.0 else gone


# --- Being hit -------------------------------------------------------------------------------------------------------

## On the machine of whoever hit him.
func hit_by(a: Fighter) -> void:
	if not here:
		return
	if arena.host():
		_struck(a.seat)
	else:
		_ask.rpc_id(1, a.seat)


@rpc("any_peer", "call_remote", "reliable")
func _ask(seat_: int) -> void:
	if arena.host() and arena.is_from(seat_):
		_struck(seat_)


func _struck(seat_: int) -> void:
	var a := arena.by_seat(seat_)
	if a == null or not a.alive() or not here or not arena.running() or wrath.on and (seat_ in wrath.seats or not wrath.open()):
		return
	_bawl.rpc(_gone, seat_, wrath._foot if wrath.on else ChildWrath.place(arena, a.global_position))


## foot: where the demon will stand.
@rpc("authority", "call_local", "reliable")
func _bawl(gone: float, seat_: int, foot: Vector3) -> void:
	if not here:
		return
	if wrath.on:
		wrath.add(seat_)
	else:
		_gone = gone
		_stand()
		_hop = 0.0
		look.grown = 1.0
		wrath.begin(look.at, seat_, foot)
	arena.fx.word("WAAAH!", top() + Vector3.UP * 0.3, Color("8fd0ff"), 1.5, 1.1)
