extends RefCounted
## The 360 noscoper's crosshairs, drawn on the interface: four lines around the place where a shot may go, the ladder of the grenade launcher,
## and what the cameras of his streaks show. And in first person a picture
## of his rifle, given by the owner of the game, as few pixels as it has.

const Streaks := preload("res://src/roster/parts/trickshot_streaks.gd")
const GUN := "res://assets/ui/intervention_lowres.png"
const RED := Color(1.0, 0.12, 0.08)
const HUDDY := Color(0.86, 1.0, 0.86, 0.95)


static func draw(f: Fighter, h: Hud, spread: float) -> int:
	var eye := Streaks.eye(f)
	if eye == "missile" or eye == "chopper":
		_thermal(f, h, eye)
		return 2
	if eye == "car":
		_note(h, "%s   DETONATE" % _key(f, 0), 0.8)
		_brackets(h, h.size * 0.5, h._u(26.0), Color(1, 1, 1, 0.55), h._u(2.0))
		return 1
	var slot := f.cast.slot if f.cast else -1
	if slot == 3 and f.cast.data.has("ghost"):
		_note(h, "%s   PLACE SENTRY GUN" % _key(f, 0) if f.cast.data.get("good", false) else "CAN'T PLACE IT HERE", 0.72)
	if slot == 5:
		_ladder(h)
		return 1
	var first: float = f.mem.get("first", 0.0)
	if first > 0.4:
		_gun(f, h, first)
	_cross(h, spread, f.mem.get("spun", false))
	if slot == 1 and first >= 1.0 and not f.cast.released and not f.cast.data.has("shot"): # Held: it waits for him.
		_note(h, "LET GO TO FIRE", 0.72)
	if f.mem.get("spun", false):
		h._label(h.BOLD, h.size * 0.5 + Vector2(-h._u(150), h._u(118)), "360!  x3.6", 34, Color("9fff3a"), HORIZONTAL_ALIGNMENT_CENTER, h._u(300))
	return 1


static func _key(f: Fighter, slot: int) -> String:
	return "[%s]" % Pad.label(f.pad.device if f.pad else Pad.KBM, slot)


static func _note(h: Hud, text: String, y: float) -> void:
	h._label(h.BOLD, Vector2(0, h.size.y * y), text, 34, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, h.size.x)


## How far from the middle a shot this many degrees off lands on the screen.
static func _gap(h: Hud, degrees: float) -> float:
	return tan(deg_to_rad(degrees)) / tan(deg_to_rad(h.view.cam.fov * 0.5)) * h.size.y * 0.5


## Four thin lines that open and close with the aim, and nothing in the middle.
static func _cross(h: Hud, spread: float, spun: bool) -> void:
	var at := h.size * 0.5
	var gap := maxf(_gap(h, spread), h._u(5.0))
	var long := h._u(21.0)
	var c := Color("b8ff5a") if spun else Color(1, 1, 1, 0.92)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		h.draw_line(at + d * (gap - 1.5), at + d * (gap + long + 1.5), Color(0, 0, 0, 0.55), h._u(5.0))
		h.draw_line(at + d * gap, at + d * (gap + long), c, h._u(2.4))


## Lines of a launcher's sight, one under the other and shorter and shorter: how far it falls.
static func _ladder(h: Hud) -> void:
	var at := h.size * 0.5
	var c := Color(1, 1, 1, 0.92)
	for pass_ in 2:
		var ink := Color(0, 0, 0, 0.55) if pass_ == 0 else c
		var w := h._u(5.0 if pass_ == 0 else 2.4)
		h.draw_line(at + Vector2(-h._u(62), 0), at + Vector2(-h._u(17), 0), ink, w)
		h.draw_line(at + Vector2(h._u(17), 0), at + Vector2(h._u(62), 0), ink, w)
		h.draw_line(at + Vector2(0, h._u(12)), at + Vector2(0, h._u(158)), ink, w)
		for i in 4:
			var y := h._u(38.0 + i * 36.0)
			var half := h._u(36.0 - i * 7.0)
			h.draw_line(at + Vector2(-half, y), at + Vector2(half, y), ink, w)
		h.draw_arc(at, h._u(5.0), 0.0, TAU, 16, ink, w, true)
	for i in 4:
		h._label(h.SEMI, at + Vector2(h._u(46), h._u(45.0 + i * 36.0)), str((i + 1) * 10), 18, Color(1, 1, 1, 0.75))


## The worst cut-out on the internet, at the hip. It comes up as his eyes arrive.
static func _gun(f: Fighter, h: Hud, first: float) -> void:
	var tex: Texture2D = Keep.file(GUN)
	if tex == null:
		return
	var run := Vector2(f.velocity.x, f.velocity.z).length() * float(f.grounded())
	var t := Time.get_ticks_msec() * 0.001
	var bob := Vector2(sin(t * 7.0), absf(cos(t * 7.0))) * h._u(1.5 * run)
	var back := 0.0
	if f.cast and f.cast.slot == 1 and f.cast.data.has("shot"):
		var x := (f.cast.t - 1.53) / 0.06
		back = x * exp(1.0 - x) if x > 0.0 else 0.0
	var s := Vector2(tex.get_size()) * (h.size.y * 0.62 / tex.get_height())
	var corner := Vector2(h.size.x * 0.43, h.size.y - s.y * 0.97)
	corner += Vector2(0, h.size.y * 0.75) * (1.0 - smoothstep(0.4, 0.95, first)) + bob + Vector2(h._u(46), h._u(60)) * back
	h.draw_set_transform(corner, -0.07 * back)
	RenderingServer.canvas_item_set_default_texture_filter(h.get_canvas_item(), RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
	h.draw_texture_rect(tex, Rect2(Vector2.ZERO, s), false)
	h.draw_set_transform(Vector2.ZERO)


# --- From above ------------------------------------------------------------------------------------------------------

static func _brackets(h: Hud, at: Vector2, r: float, c: Color, w: float) -> void:
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var p := at + Vector2(x, y) * r
			h.draw_line(p, p - Vector2(x * r * 0.45, 0), c, w)
			h.draw_line(p, p - Vector2(0, y * r * 0.45), c, w)


static func _thermal(f: Fighter, h: Hud, eye: String) -> void:
	var cam := h.view.cam
	var fit := h.size / Vector2(h.view.port.size)
	for v in f.arena.enemies(f): # A red box round everybody, walls or no walls.
		if v.flag("unseen"):
			continue
		var at := v.get_global_transform_interpolated().origin
		if cam.is_position_behind(at):
			continue
		var tall := v.def.height * v.size()
		var top := cam.unproject_position(at + Vector3.UP * tall) * fit
		var low := cam.unproject_position(at) * fit
		var mid := (top + low) * 0.5
		var far := cam.global_position.distance_to(at)
		var half := maxf(_gap(h, rad_to_deg(atan(tall * 0.62 / far))), h._u(15.0))
		h.draw_rect(Rect2(mid - Vector2.ONE * half, Vector2.ONE * half * 2.0), Color(0, 0, 0, 0.5), false, h._u(6.0))
		h.draw_rect(Rect2(mid - Vector2.ONE * half, Vector2.ONE * half * 2.0), RED, false, h._u(3.0))
	var c := h.size * 0.5
	var w := h._u(2.6)
	var th: Thing = f.cast.data[eye]
	if eye == "missile":
		_brackets(h, c, h._u(120.0), HUDDY, w)
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			h.draw_line(c + d * h._u(16), c + d * h._u(76), HUDDY, w)
		if not th.mem.get("fast", false):
			_note(h, "%s   BOOST" % _key(f, 0), 0.8)
		h._label(h.SEMI, Vector2(h.size.x * 0.1, h.size.y * 0.16), "PREDATOR  ALT %03d M" % maxi(int(th.global_position.y), 0), 28, HUDDY)
		return
	# The cannon: a wide frame, a gapped cross with ticks, the rounds' own numbers.
	h.draw_rect(Rect2(c - Vector2(h._u(74), h._u(50)), Vector2(h._u(148), h._u(100))), Color(HUDDY, 0.4), false, w)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		h.draw_line(c + d * h._u(12), c + d * h._u(130), HUDDY, w)
		var side := Vector2(d.y, d.x) * h._u(9.0)
		h.draw_line(c + d * h._u(130) - side, c + d * h._u(130) + side, HUDDY, w)
	_brackets(h, c, h.size.y * 0.36, Color(HUDDY, 0.6), w)
	var left := maxf(44.5 - f.cast.t, 0.0)
	h._label(h.SEMI, Vector2(h.size.x * 0.1, h.size.y * 0.16), "30MM   %s   FIRE" % _key(f, 0), 28, HUDDY)
	h._label(h.SEMI, Vector2(h.size.x * 0.1, h.size.y * 0.2), "TIME  %02d" % ceili(left), 28, HUDDY)
	h._label(h.SEMI, Vector2(h.size.x * 0.1, h.size.y * 0.24), "HULL  %02d" % ceili(maxf(th.health, 0.0)), 28, HUDDY if th.health > 25.0 else RED)
