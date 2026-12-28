extends Node3D
## Flowery's friend: an orange mouse with a boxing glove as big as himself. call_in() lets him jump in beside somebody, draw back
## and punch straight across the line between them and Flowery. He can be knocked out of it.

const LOOK := "res://assets/npc/glove_mouse.glb"
const ORANGE := Color("ff9a2e")
const FPS := 12.0 ## As choppy as Flowery himself.
const LOCK := 0.2 ## Seconds before the punch from which on he doesn't turn any more.
const LUNGE := 0.16
const FAST := 27.0
const FROM := 4.2 ## Metres from them where he lands.

var draw := 0.0 ## 0 at his side, -1 drawn back, 1 stretched out.
var run := 0.0 ## Metres a second.
var cheer := false

var _p := {}
var _rest := {}
var _since := 1.0
var _time := 0.0


func _init() -> void:
	var m := (Keep.file(LOOK) as PackedScene).instantiate() as Node3D
	add_child(m)
	m.rotation.y = PI
	for id: String in ["Body", "Head", "Tail", "Foot_L", "Foot_R", "Arm_L", "Glove"]:
		var n := m.find_child(id, true, false) as Node3D
		if n:
			_p[id] = n
			_rest[id] = n.position


func _physics_process(dt: float) -> void:
	_time += dt
	_since += dt
	if _since < 1.0 / FPS or _p.size() < 7:
		return
	_since = 0.0
	var s := sin(_time * 21.0) * clampf(run / 5.0, 0.0, 1.0)
	var up := absf(sin(_time * 11.0)) * 0.22 if cheer else absf(s) * 0.07
	_p.Body.position = _rest.Body + Vector3(0, up, 0)
	_p.Body.rotation = Vector3(0.25 * clampf(run / 6.0, 0.0, 1.0) + draw * (0.35 if draw < 0.0 else 0.1), -draw * 0.6 if draw < 0.0 else draw * 0.4, 0)
	_p.Foot_L.position = _rest.Foot_L + Vector3(0, up + maxf(s, 0.0) * 0.08, s * 0.14)
	_p.Foot_R.position = _rest.Foot_R + Vector3(0, up + maxf(-s, 0.0) * 0.08, -s * 0.14)
	_p.Head.rotation = Vector3(-_p.Body.rotation.x * 0.8, -_p.Body.rotation.y * 0.8, sin(_time * 5.0) * 0.08)
	_p.Tail.rotation.y = sin(_time * 8.0) * 0.4
	_p.Arm_L.rotation.x = -2.4 if cheer else s * 0.7
	_p.Glove.rotation = Vector3(-1.9 if cheer else 0.15 - (0.15 if draw < 0.0 else 0.4) * absf(draw), 0, 0)
	_p.Glove.position = _rest.Glove + Vector3(0, 0.2 * maxf(draw, 0.0), draw * (0.5 if draw < 0.0 else 0.6))
	_p.Glove.scale = Vector3.ONE * (1.0 + (0.18 if draw < 0.0 else 0.4) * absf(draw)) * Vector3(1, 1, 1.0 + 0.25 * maxf(draw, 0.0))


## angle: 90 or -90, which side of the line from `who` to Flowery he comes from (the other one if there is no room). who may be null:
## then he goes for `spot`. strike: seconds from landing to the punch. hit: hit fields.
static func call_in(c: Cast, who: Fighter, spot: Vector3, angle: float, strike: float, hit: Dictionary) -> Thing:
	var mid := who.global_position if is_instance_valid(who) else spot
	var back := (c.f.global_position - mid) * Vector3(1, 0, 1)
	back = back.normalized() if back.length() > 0.3 else -c.flat()
	var at := mid + back * 2.0
	for way: Array in [[angle, FROM], [-angle, FROM], [angle, 2.6], [-angle, 2.6], [angle, 1.4], [-angle, 1.4]]:
		var p: Vector3 = mid + back.rotated(Vector3.UP, deg_to_rad(way[0])) * way[1]
		var floor_ := c.arena.ray(p + Vector3.UP * 1.6, p + Vector3.DOWN * 3.0)
		if not floor_.is_empty() and not c.arena.wall_between(mid + Vector3.UP * 1.2, p + Vector3.UP * 1.2):
			at = floor_.position
			break
	var m: Node3D = new()
	var o := {"at": at, "look": m, "life": strike + 0.95, "sync": true, "health": 5.0, "end": func(th: Thing) -> void:
		th.cast.arena.fx.smoke(th.global_position + Vector3.UP * 0.5, 0.6, Color(1.0, 0.75, 0.45, 0.4), 9, 0.5)
		Sfx.at("sfx/flowery/bye", th.global_position, -5.0)}
	o.tick = func(th: Thing, dt: float) -> void: _live(th, dt, m, who, strike, hit)
	var th := c.thing(o)
	th.mem.goal = mid
	_face(th, mid - at)
	c.fx().smoke(at + Vector3.UP * 0.4, 0.6, Color(1.0, 0.75, 0.45, 0.45), 10, 0.6)
	Sfx.at("sfx/flowery/squeak", at, 1.0)
	return th


static func _face(th: Thing, way: Vector3) -> void:
	if Vector2(way.x, way.z).length() > 0.05:
		th.look.rotation.y = atan2(-way.x, -way.z)


static func _live(th: Thing, dt: float, m: Node3D, who: Fighter, strike: float, hit: Dictionary) -> void:
	var c := th.cast
	var fx := c.arena.fx
	m.scale = Vector3.ONE * clampf(minf(th.age / 0.1, th.life / 0.12), 0.05, 1.0)
	m.position.y = 1.5 * (1.0 - pow(minf(th.age / 0.16, 1.0), 2.0)) # Comes down from above, both feet first.
	if is_instance_valid(who) and who.alive() and not who.flag("unseen"):
		th.mem.goal = who.global_position
	m.run = 0.0
	if th.age < strike:
		if th.age < strike - LOCK or not th.mem.has("way"):
			var to: Vector3 = (th.mem.goal - th.global_position) * Vector3(1, 0, 1)
			th.mem.way = to.normalized() if to.length() > 0.1 else -c.flat()
			_face(th, th.mem.way)
		if not th.mem.has("warned"):
			th.mem.warned = true
			fx.word("!", th.global_position + Vector3.UP * 1.6, ORANGE, 1.5, 0.35)
			fx.ring(th.global_position + Vector3.UP * 0.1, 1.2, ORANGE, strike)
		m.draw = -1.0
	elif th.age < strike + LUNGE:
		var way: Vector3 = th.mem.get("way", Vector3.FORWARD)
		if not th.mem.has("out"):
			th.mem.out = true
			m._since = 1.0 # A new picture right now, or the blow lands before he has moved.
			Sfx.at("sfx/flowery/glove_go", th.global_position, 2.0)
			fx.dust(th.global_position, 8, -way)
		m.draw = 1.0
		_go(th, way * FAST * dt)
		var fist := th.global_position + way * 1.0 + Vector3.UP * 0.75
		var h := {"at": fist, "radius": 1.05, "dir": way, "melee": false, "key": th.key}
		h.merge(hit, true)
		c.blast(h)
		if Engine.get_physics_frames() % 3 == 0:
			fx.ring(fist, 0.8, ORANGE, 0.16, way)
	else:
		m.draw = move_toward(m.draw, 0.0, dt * 5.0)
		m.cheer = th.age > strike + LUNGE + 0.2


## Along the floor, not through walls and not over an edge.
static func _go(th: Thing, by: Vector3) -> void:
	var a := th.cast.arena
	var from := th.global_position + Vector3.UP * 0.6
	if not a.ray(from, from + by + by.normalized() * 0.4).is_empty():
		return
	var under := a.ray(from + by + Vector3.UP * 0.6, from + by + Vector3.DOWN * 2.2)
	if not under.is_empty():
		th.global_position = under.position
