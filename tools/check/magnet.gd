extends Node3D
## The noscoper's aim help, with and without: a pretend player with a slow eye and an unsteady hand follows somebody who runs to and fro.
##   --headless --fixed-fps 60 res://tools/check/magnet.tscn -- --nosteam

const Magnet := preload("res://src/roster/parts/trickshot_magnet.gd")
const LATE := 11 ## Ticks until the eye has seen it.

var arena: Arena
var a: Fighter
var v: Fighter
var view: View


func _ready() -> void:
	Game.rules.map = "square_one"
	Game.rules.minutes = 9999
	Game.seats = [Game.seat(Game.Kind.BOT, "trickshot"), Game.seat(Game.Kind.BOT, "zangief")]
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	a = arena.fighters[0]
	v = arena.fighters[1]
	a.bot = null
	v.bot = null
	a.pad = Pad.new(7) # A controller that isn't there.
	a.intent = a.pad.intent
	view = View.new()
	add_child(view)
	view.setup(arena, a)
	arena.phase = Arena.Phase.FIGHT
	for i in 30:
		await get_tree().physics_frame
	for far: float in [8.0, 16.0]:
		for speed: float in [6.0, 11.0]:
			var got := []
			for much: float in [0.0, 1.0]:
				got.append(await _follow(far, speed, much))
			print("at %2d m, running %2d m/s: on the body %2d%% of the time without, %2d%% with; rifle shots that hit %2d%% and %2d%%; pistols %2d%% and %2d%%" % [far, speed, got[0][0], got[1][0], got[0][1], got[1][1], got[0][2], got[1][2]])
	Magnet.strength = 1.0
	# Hands off: it must not aim by itself.
	_place(10.0)
	a.pad.intent.yaw = 0.0
	for i in 60:
		await get_tree().physics_frame
	var stood := a.pad.intent.yaw
	for i in 90:
		v.global_position.x += 0.06
		await get_tree().physics_frame
	print("%s hands off: the crosshair moved %.2f degrees" % ["OK  " if absf(a.pad.intent.yaw - stood) < 0.002 else "BAD ", rad_to_deg(a.pad.intent.yaw - stood)])
	# A 360 past somebody ends where the hand ends it.
	for much: float in [0.0, 1.0]:
		Magnet.strength = much
		_place(10.0)
		a.mem.clear()
		a.pad.intent.yaw = 0.0
		for i in 10:
			await get_tree().physics_frame
		a.velocity.y = 11.2
		await get_tree().physics_frame
		await get_tree().physics_frame
		for i in 30:
			a.pad.intent.yaw = wrapf(a.pad.intent.yaw + TAU / 30.0, -PI, PI)
			await get_tree().physics_frame
		print("%s a 360 with strength %d: counts %s, off by %.1f degrees" % ["OK  " if a.mem.get("spun", false) else "BAD ", much, a.mem.get("spun", false), rad_to_deg(absf(angle_difference(a.pad.intent.yaw, 0.0)))])
	print("DONE")
	get_tree().quit()


func _place(far: float) -> void:
	a.global_position = Vector3(0, 0.1, far * 0.5)
	v.global_position = Vector3(0, 0.1, -far * 0.5)
	a.velocity = Vector3.ZERO
	a.pad.intent.pitch = -0.08


## Percent of the time on the body, and how many of the shots that could have been fired would have hit: rifle, pistols.
func _follow(far: float, speed: float, much: float) -> Array:
	Magnet.strength = much
	seed(5)
	_place(far)
	a.mem.clear()
	var old: Array[Vector3] = []
	var side := 1.0
	var turn := 0.0
	var hand := Vector2.ZERO
	var n := 0
	var on := 0
	var hits := [0, 0]
	for i in 1500:
		turn -= 1.0 / 60.0
		if turn <= 0.0 or absf(v.global_position.x) > 7.0 and v.global_position.x * side > 0.0:
			side = -signf(v.global_position.x) if absf(v.global_position.x) > 7.0 else -side
			turn = randf_range(0.4, 1.1)
		v.global_position += Vector3(side * speed / 60.0, 0, 0)
		v.velocity = Vector3.ZERO
		v.health = 100.0
		old.append(v.center())
		if old.size() > LATE:
			old.pop_front()
		await get_tree().process_frame
		var cam := view.cam
		# Turns towards where they were a moment ago, never quite steadily.
		hand = hand.lerp(Vector2(randfn(0.0, 0.035), randfn(0.0, 0.02)), 0.06)
		var to := old[0] - cam.global_position
		var it := a.pad.intent
		it.yaw += (angle_difference(it.yaw, atan2(-to.x, -to.z)) + hand.x) * 0.14
		it.pitch += (atan2(to.y, Vector2(to.x, to.z).length()) + hand.y - it.pitch) * 0.14
		if i < 60:
			continue
		n += 1
		on += int(_hits(Vector2.ZERO))
		for k in 2:
			hits[k] += int(_hits(Vector2.from_angle(randf() * TAU) * sqrt(randf()) * deg_to_rad([3.2, 1.9][k])))
	return [roundi(100.0 * on / n), roundi(100.0 * hits[0] / n), roundi(100.0 * hits[1] / n)]


func _hits(off: Vector2) -> bool:
	return a.def.under_sight(a, off, 0.0).v == v
