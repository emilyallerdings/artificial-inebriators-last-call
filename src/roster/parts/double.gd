extends Body
## Somebody's double: looks just like them, but goes where it likes. It picks somebody to go for, circles them, and keeps off walls and
## edges. Every machine moves its own copies by the same rules. Nobody can hit it, and what it throws is up to the move that made it.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const SEES := 22.0 ## Metres.
const RING := 6.0 ## How far from them it circles.
const TURNS := 12.0

var of: Fighter
var number := 0
var target: Fighter
var velocity := Vector3.ZERO
var out := Vector3.ZERO ## Where it goes first, seen from whoever it is a double of.
var age := 0.0
var _side := 1.0
var _look := 0.0 ## Seconds until it chooses again.


func start(f: Fighter, n: int, place: Vector3) -> void:
	of = f
	number = n
	out = place
	_side = -1.0 if n % 2 else 1.0
	setup(f.def)
	hang = f.body.hang
	wear(f.body.alt)
	global_position = f.global_position
	rotation.y = f.body.rotation.y
	scale = f.body.scale
	reset_physics_interpolation()
	if not f.has_meta("doubles"):
		f.set_meta("doubles", [])
	f.get_meta("doubles").append(self)


func _exit_tree() -> void:
	if is_instance_valid(of) and of.has_meta("doubles"):
		of.get_meta("doubles").erase(self)


func middle() -> Vector3:
	return global_position + Vector3.UP * of.def.height * 0.55 * of.size()


func hands() -> Vector3:
	return global_position + Vector3.UP * of.def.height * 0.7 * of.size()


## Everybody's nearest, but rather somebody the others haven't chosen.
func _choose() -> void:
	target = null
	var best := SEES
	for v in of.arena.enemies(of):
		if v.flag("unseen"):
			continue
		var far := v.global_position.distance_to(global_position)
		for d: Node3D in of.get_meta("doubles"):
			if d != self and d.target == v:
				far += 5.0
		if far < best and not of.arena.wall_between(middle(), v.center()):
			best = far
			target = v


func step(dt: float) -> void:
	age += dt
	_look -= dt
	if _look <= 0.0 or (target and (not is_instance_valid(target) or not target.alive())):
		_look = 0.3
		_choose()
	var goal := of.global_position + Basis(Vector3.UP, of.intent.yaw) * out
	var fast: float = of.def.speed
	if age < 0.24: # Out of her.
		fast = 14.0
	elif target:
		var from := (global_position - target.global_position) * Vector3(1, 0, 1)
		from = from.normalized() if from.length() > 0.1 else Vector3.RIGHT.rotated(Vector3.UP, number * 2.1)
		goal = target.global_position + from.rotated(Vector3.UP, _side * 0.55) * (RING + number * 0.8)
	var to := (goal - global_position) * Vector3(1, 0, 1)
	velocity = velocity.lerp(to.normalized() * minf(fast, to.length() * 6.0), 1.0 - exp(-dt * 12.0))
	_walk(dt)
	var yaw := of.intent.yaw
	if target:
		var d := target.global_position - global_position
		yaw = atan2(-d.x, -d.z)
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-dt * TURNS))
	scale = of.body.scale
	animate(dt, velocity, "ground", 0.0)


## Not through walls, not over an edge; up and down steps with the floor.
func _walk(dt: float) -> void:
	var go := velocity * Vector3(1, 0, 1) * dt
	if go.length() < 0.0005:
		return
	var a := of.arena
	var ahead := go.normalized() * (go.length() + of.def.radius + 0.15)
	var next := global_position + go
	var down := a.ray(next + Vector3.UP * 1.2, next + Vector3.DOWN * 2.5)
	if not a.ray(middle(), middle() + ahead).is_empty() or down.is_empty() or down.normal.y < 0.6:
		_side = -_side # The other way round, then.
		velocity = Vector3.ZERO
		return
	next.y = move_toward(global_position.y, down.position.y, maxf(dt * 9.0, go.length() * 1.2))
	global_position = next
