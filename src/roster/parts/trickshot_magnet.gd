extends RefCounted
## Aim help for whoever plays the 360 noscoper: people run faster than anybody can follow. It leans the crosshair towards somebody close to it and
## carries it along with part of how they move. Where in the crosshair the shot goes is none of its business, and neither are heads: up and down
## it only finds the body. Nothing happens while the player does nothing, looks round quickly or is busy with a 360.

const Streaks := preload("res://src/roster/parts/trickshot_streaks.gd")
const CATCH := 7.5 ## Degrees beside somebody where it begins...
const FULL := 2.5 ## ...and where it is as strong as it gets.
const LOSE := 10.0 ## Lets go of the one it has beyond this.
const FAR := 45.0 ## Metres.
const FOLLOWS := 0.3 ## Share of their movement across the screen that needn't be followed by hand.
const PULLS := 1.6 ## Share of the gap closed in a second...
const PULL_MOST := 8.0 ## ...but no more degrees than this.
const HOLDS := 0.14 ## How much slower looking around gets on top of somebody.
const IN_AIR := 1.6 ## In the air it follows and pulls this much harder...
const IN_AIR_WIDER := 3.0 ## ...and begins and lets go so many degrees farther out.
const FLICK := 260.0 ## Degrees a second from which on he is left alone.

static var strength := 1.0 ## All of it at once: 0 is without, 2 nearly aims by itself.


static func lean(f: Fighter, v: View, dt: float) -> void:
	var m := f.mem
	if f.pad == null or v.own != f or dt <= 0.0:
		return
	var it := f.pad.intent
	var was: Vector2 = m.get("magnet_was", Vector2(it.yaw, it.pitch))
	var by := Vector2(angle_difference(was.x, it.yaw), it.pitch - was.y)
	m.magnet_was = Vector2(it.yaw, it.pitch)
	var speed := rad_to_deg(by.length()) / dt
	m.magnet_busy = 0.3 if speed > 1.0 or it.held & (Intent.ATTACK | Intent.SPECIAL | Intent.TRICK | Intent.GADGET) or f.cast != null else maxf(m.get("magnet_busy", 0.0) - dt, 0.0)
	var turning: bool = absf(m.get("turned", 0.0)) > 0.6 and not m.get("spun", false)
	if strength <= 0.0 or m.magnet_busy <= 0.0 or turning or speed > FLICK or f.pad.blocked or not f.arena.running() or f.state != Fighter.S.FREE or Streaks.eye(f) != "":
		m.erase("magnet_on")
		return
	var up := not f.grounded()
	var wider := IN_AIR_WIDER if up else 0.0
	var from := v.cam.global_position
	var ahead := -v.cam.global_basis.z
	var on: Fighter = null
	var at := Vector3.ZERO
	var off := INF
	for e in f.arena.enemies(f):
		if e.flag("unseen") or e.untouchable() or e.center().distance_to(f.center()) > FAR or (e.center() - f.center()).dot(ahead) < 0.5:
			continue
		var spot := _body(e, from, ahead)
		var gap := rad_to_deg(ahead.angle_to(spot - from))
		var kept: bool = m.get("magnet_on", -1) == e.seat
		if gap > (LOSE if kept else CATCH) + wider or gap - (2.0 if kept else 0.0) >= off or f.arena.wall_between(f.center(), spot):
			continue
		on = e
		at = spot
		off = gap - (2.0 if kept else 0.0)
	if on == null:
		m.erase("magnet_on")
		return
	var gap := ahead.angle_to(at - from)
	var much := strength * (1.0 - smoothstep(FULL, LOSE + wider, rad_to_deg(gap))) * (1.0 - smoothstep(FAR * 0.6, FAR, at.distance_to(from)))
	var hard := much * (IN_AIR if up else 1.0) # Looking around gets no slower for it.
	# Where they are, seen from him and not from the camera: that one swings round him when he turns.
	var way := on.get_global_transform_interpolated().origin - f.get_global_transform_interpolated().origin
	var bearing := Vector2(atan2(-way.x, -way.z), atan2(way.y, maxf(Vector2(way.x, way.z).length(), 1.0)))
	if m.get("magnet_on", -1) == on.seat:
		var seen: Vector2 = m.magnet_way
		var most := deg_to_rad(150.0) * dt # Nobody runs round him faster than that. A dash or a teleport shakes it off.
		var go := Vector2(angle_difference(seen.x, bearing.x), bearing.y - seen.y)
		if go.length() < most:
			it.yaw += go.x * FOLLOWS * hard
			it.pitch += go.y * FOLLOWS * 0.6 * hard
	m.magnet_on = on.seat
	m.magnet_way = bearing
	# Towards the body, but no farther than its edge.
	var to := at - from
	var need := Vector2(angle_difference(it.yaw, atan2(-to.x, -to.z)), atan2(to.y, Vector2(to.x, to.z).length()) - it.pitch)
	var edge := atan2(on.radius() * 0.5, to.length())
	if need.length() > edge:
		var step := (need * (1.0 - edge / need.length())) * (1.0 - exp(-PULLS * dt))
		step = step.limit_length(deg_to_rad(PULL_MOST) * dt) * hard
		it.yaw += step.x
		it.pitch += step.y * 0.7
	it.yaw = wrapf(it.yaw, -PI, PI)
	it.pitch = clampf(it.pitch, -1.2, 1.05)
	f.pad.fine *= 1.0 - HOLDS * much
	m.magnet_was = Vector2(it.yaw, it.pitch)


## The point of somebody's body, from the knees to the neck, that is closest to where he looks.
static func _body(e: Fighter, from: Vector3, ahead: Vector3) -> Vector3:
	var feet := e.get_global_transform_interpolated().origin
	var tall := e.def.height * e.size()
	return Geometry3D.get_closest_points_between_segments(feet + Vector3.UP * tall * 0.3, feet + Vector3.UP * tall * 0.8, from, from + ahead * FAR * 1.5)[0]
