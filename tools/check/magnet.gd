extends Node3D
## The noscoper's aim help, with and without: a pretend player with a slow eye, some foresight and an unsteady hand follows somebody who runs to and fro.
##   --headless --fixed-fps 60 res://tools/check/magnet.tscn -- --nosteam

const Magnet := preload("res://src/roster/parts/trickshot_magnet.gd")
const LATE := 11 ## Ticks until the eye has seen it.

var arena: Arena
var a: Fighter
var v: Fighter
var view: View
var hover := false ## He hangs in the air.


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
	var tries: Array = [0.0, 1.0]
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--try="):
			tries = Array(s.trim_prefix("--try=").split_floats(","))
	for far: float in [8.0, 16.0]:
		for speed: float in [6.0, 9.0]:
			for idle: bool in [false, true]:
				var told := ""
				for much: float in tries:
					var got := await _follow(far, speed, much, idle)
					told += "   x%.2f: %2d%% %2d%% %2d%%" % [much, got[0], got[1], got[2]]
				print("at %2d m, running %2d m/s, %s (on the body, rifle, pistols)%s" % [far, speed, "only wiggling" if idle else "aiming       ", told])
	hover = true
	for far: float in [8.0, 16.0]:
		var told := ""
		for much: float in tries:
			var got := await _follow(far, 9.0, much, false)
			told += "   x%.2f: %2d%% %2d%% %2d%%" % [much, got[0], got[1], got[2]]
		print("in the air, at %2d m, running  9 m/s (on the body, rifle, pistols)%s" % [far, told])
	hover = false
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
	# In the air he looks around faster.
	Magnet.strength = 0.0
	var by := []
	for up: bool in [false, true]:
		_place(10.0)
		for i in 20:
			await get_tree().physics_frame
		if up:
			a.velocity.y = 11.2
		for i in 6:
			await get_tree().process_frame
		var was := a.pad.intent.yaw
		a.pad._turn(Vector2(0.1, 0.0))
		by.append(absf(angle_difference(was, a.pad.intent.yaw)))
	print("%s turning: %.3f on the ground, %.3f in the air" % ["OK  " if absf(by[0] - 0.1) < 0.001 and absf(by[1] - 0.1 * a.def.AIRY) < 0.001 else "BAD ", by[0], by[1]])
	# Through the nose of the missile he can look straight down, and not when he is himself again.
	_place(10.0)
	for i in 60:
		await get_tree().physics_frame
	a.mem.in_the_crate = 1
	arena.cast_move.rpc(a.seat, 3, 0, a.global_position, 0.0, 0.0, v.seat, 5)
	for i in 70:
		await get_tree().process_frame
	a.pad._turn(Vector2(0.0, 9.0))
	var low := a.pad.intent.pitch
	for i in 3:
		await get_tree().process_frame
	var th: Thing = a.cast.data.get("missile")
	print("%s the missile: looks %.0f degrees down and flies %.0f" % ["OK  " if low < -1.55 and th.velocity.normalized().y < -0.99 else "BAD ", -rad_to_deg(low), -rad_to_deg(asin(th.velocity.normalized().y))])
	a.stop_cast()
	for i in 5:
		await get_tree().process_frame
	a.pad._turn(Vector2(0.0, 9.0))
	print("%s and %.0f as himself" % ["OK  " if absf(a.pad.intent.pitch + 1.2) < 0.01 else "BAD ", -rad_to_deg(a.pad.intent.pitch)])
	print("DONE")
	get_tree().quit()


func _place(far: float) -> void:
	a.global_position = Vector3(0, 0.1, far * 0.5)
	v.global_position = Vector3(0, 0.1, -far * 0.5)
	a.velocity = Vector3.ZERO
	a.pad.intent.pitch = -0.08


## Percent of the time on the body, and how many of the shots that could have been fired would have hit: rifle, pistols.
func _follow(far: float, speed: float, much: float, idle: bool) -> Array:
	Magnet.strength = much
	seed(5)
	_place(far)
	a.mem.clear()
	a.pad.intent.yaw = 0.0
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
		if hover:
			a.global_position = Vector3(0, 2.0, far * 0.5)
			a.velocity = Vector3.ZERO
		v.health = 100.0
		old.append(v.center())
		if old.size() > LATE:
			old.pop_front()
		await get_tree().process_frame
		var cam := view.cam
		# Turns towards where they were a moment ago, never quite steadily.
		hand = hand.lerp(Vector2(randfn(0.0, 0.035), randfn(0.0, 0.02)), 0.06)
		# People see where somebody is heading and aim there, a bit short of it.
		var heading := (old[1] - old[0]) * 60.0 if old.size() > 1 else Vector3.ZERO
		var to := old[0] + heading * 0.26 - cam.global_position
		var it := a.pad.intent
		if idle:
			it.yaw += sin(i * 0.4) * 0.004
		else:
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
