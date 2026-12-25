class_name Hud
extends Control
## What one person needs during a fight and nothing else: health, three moves, ultimate, score, time, words.

var BOLD := Type.bold()
var SEMI := Type.semi()
const INK := Color(0.05, 0.035, 0.08, 0.72)

var view: View
var f: Fighter
var arena: Arena
var _lag := 1.0
var _hurt := 0.0
var _mark := 0.0
var _mark_big := false
var _text := ""
var _text_color := Color.WHITE
var _text_t := 9.0
var _feed: Array = []
var _panel := Control.new() ## Health, moves, score: redrawn some twenty times a second, which looks the same and costs a third.
var _panel_wait := 0.0
var _on: Control = self ## What the drawing helpers draw on.
var _hidden := {} ## seat -> [behind a wall, time to look again]


func setup(v: View) -> void:
	view = v
	f = v.f
	arena = v.arena
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	_panel.mouse_filter = MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(PRESET_FULL_RECT)
	_panel.draw.connect(_draw_panel)
	_panel_wait = 0.012 * f.seat
	add_child(_panel)
	arena.announced.connect(func(t: String, c: Color) -> void: say(t, c))
	arena.knocked_out.connect(_ko)


func say(text: String, color: Color) -> void:
	_text = text
	_text_color = color
	_text_t = 0.0


func _ko(v: Fighter, a: Fighter, how: String) -> void:
	var verb: String = {"fall": "threw out", "wall": "flattened", "map": "fed to the bar"}.get(how, "knocked out")
	if a and a != v:
		_feed.append([_who(a), a.color(), verb, _who(v), v.color(), 0.0])
	else:
		_feed.append(["", Color.WHITE, "", _who(v) + " knocked themselves out", v.color(), 0.0])
	if _feed.size() > 4:
		_feed.pop_front()
	if a == f and v != f:
		say("KNOCKOUT", f.def.color)
	elif v == f:
		say("KNOCKED OUT", Color("ff4d5e"))


func _who(x: Fighter) -> String:
	var n: String = Game.seats[x.seat].name
	return n if n != "" else x.def.name


func on_hit(h: Dictionary) -> void:
	if h.v == f.seat:
		_hurt = clampf(_hurt + h.d * 0.05, 0.0, 1.0)
		_panel_wait = 0.0
	if h.a == f.seat and h.v != f.seat:
		_mark = 1.0
		_mark_big = h.l


func _process(dt: float) -> void:
	var share := clampf(f.health / f.def.max_health(), 0.0, 1.0)
	_lag = maxf(share, _lag - dt * 0.45) if _lag > share else share
	_hurt = move_toward(_hurt, 0.0, dt * 1.6)
	_mark = move_toward(_mark, 0.0, dt * 5.0)
	_text_t += dt
	for e: Array in _feed:
		e[5] += dt
	_feed = _feed.filter(func(e: Array) -> bool: return e[5] < 4.5)
	queue_redraw()
	_panel_wait -= dt
	if _panel_wait <= 0.0:
		_panel_wait = 0.045
		_panel.queue_redraw()


func _u(x: float) -> float:
	return x * size.y / 1080.0 * (1.0 if size.y > 700.0 else 1.45)


func _label(font: Font, at: Vector2, text: String, px: float, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, wide := -1.0) -> void:
	var s := int(_u(px))
	_on.draw_string_outline(font, at, text, align, wide, s, int(maxf(_u(px * 0.16), 2.0)), Color(0.04, 0.03, 0.07, color.a * 0.8))
	_on.draw_string(font, at, text, align, wide, s, color)


func _bar(r: Rect2, share: float, color: Color, back := INK) -> void:
	var skew := r.size.y * 0.45
	if back.a > 0.0:
		_slab(r, skew, r.size.x, back)
	if share * r.size.x > 1.0:
		_slab(r, skew, r.size.x * share, color)


func _slab(r: Rect2, skew: float, w: float, color: Color) -> void:
	var p := r.position
	_on.draw_primitive(PackedVector2Array([p + Vector2(skew, 0), p + Vector2(skew + w, 0), p + Vector2(w, r.size.y), p + Vector2(0, r.size.y)]),
		PackedColorArray([color, color, color, color]), PackedVector2Array())


func _draw() -> void:
	if arena.phase == Arena.Phase.OVER:
		_words()
		return
	if _hurt > 0.01:
		for i in 6:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-_u(9.0) * i), Color(0.9, 0.05, 0.1, _hurt * 0.13 * (6 - i) / 3.0), false, _u(10.0))
	_names()
	_reticle()
	_words()


func _draw_panel() -> void:
	if arena.phase == Arena.Phase.OVER:
		return
	_on = _panel
	var m := _u(44.0)
	# Health, bottom left
	var share := clampf(f.health / f.def.max_health(), 0.0, 1.0)
	var hp := Rect2(m, size.y - m - _u(30), _u(360), _u(26))
	_bar(hp, _lag, Color(1, 1, 1, 0.75))
	var c := Color("ff3b4e").lerp(Color("ffc23d"), clampf(share * 2.0, 0, 1)).lerp(Color("4fe08a"), clampf(share * 2.0 - 1.0, 0, 1))
	_bar(hp, share, c, Color(0, 0, 0, 0))
	_label(BOLD, hp.position + Vector2(_u(4), -_u(10)), "%d" % ceili(f.health), 50, Color.WHITE)
	_label(SEMI, hp.position + Vector2(_u(78), -_u(12)), f.def.name, 26, f.color())
	_moves(m)
	_top()
	_on = self


func _moves(m: float) -> void:
	var r := _u(37.0)
	var y := size.y - m - r
	var x := size.x - m - r * 1.35
	# Ultimate: the big one in the corner
	var full := f.ult >= 100.0
	var at := Vector2(x, y - r * 0.35)
	var big := r * 1.35
	_on.draw_circle(at, big, INK)
	_on.draw_arc(at, big * 0.88, -PI * 0.5, -PI * 0.5 + TAU * f.ult / 100.0, 48, f.def.color, _u(8.0), true)
	if full:
		var p := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
		_on.draw_circle(at, big * 0.74, Color(f.def.color, 0.55 + 0.35 * p))
	_center(at, f.def.ult.icon if full and f.def.ult else "%d" % int(f.ult), 40 if full else 32, Color.WHITE)
	x -= big + r * 1.35
	for slot: int in [2, 1]:
		var mv := f.def.pick(f, slot, 0)
		if mv:
			var wait: float = f.cooldowns[slot]
			at = Vector2(x, y)
			_on.draw_circle(at, r, INK)
			if wait > 0.0:
				_on.draw_arc(at, r * 0.88, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - wait / f.cooldown_full[slot]), 40, Color(1, 1, 1, 0.55), _u(5.0), true)
				_center(at, "%d" % ceili(wait), 32, Color(1, 1, 1, 0.75))
			else:
				_on.draw_arc(at, r * 0.88, 0, TAU, 40, f.def.color, _u(5.0), true)
				_center(at, mv.icon, 30, Color.WHITE)
		x -= r * 2.35


func _center(at: Vector2, text: String, px: float, color: Color) -> void:
	var s := int(_u(px))
	var w := BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s)
	_on.draw_string(BOLD, at + Vector2(-w.x * 0.5, s * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, color)


func _reticle() -> void:
	var at := size * 0.5
	var on := is_instance_valid(f.target) and f._on_reticle(f.target)
	var c := Color("ff5a5a") if on else Color(1, 1, 1, 0.9)
	draw_circle(at, _u(5.0), Color(0, 0, 0, 0.45))
	draw_circle(at, _u(3.2), c)
	if _mark > 0.0:
		var far := _u(9.0 + (1.0 - _mark) * 7.0)
		for a in 4:
			var d := Vector2.from_angle(PI * 0.25 + a * PI * 0.5)
			draw_line(at + d * far, at + d * (far + _u(17.0 if _mark_big else 10.0)), Color(Color("ffcf4d") if _mark_big else Color.WHITE, _mark), _u(4.0), true)


func _names() -> void:
	for v in arena.fighters:
		if v == f or not v.alive() or not v.visible or v.flag("unseen"):
			continue
		var top := v.get_global_transform_interpolated().origin + Vector3.UP * (v.def.height * v.size() + 0.35)
		var far := view.cam.global_position.distance_to(top)
		if view.cam.is_position_behind(top) or far > 45.0 or _behind_wall(v):
			continue
		var at := view.cam.unproject_position(top) * (size / Vector2(view.port.size))
		var w := _u(lerpf(120.0, 60.0, clampf(far / 30.0, 0, 1)))
		_bar(Rect2(at - Vector2(w * 0.5, _u(9)), Vector2(w, _u(9))), v.health / v.def.max_health(), v.color())
		if far < 26.0:
			_label(SEMI, at - Vector2(w, _u(15)), _who(v), 21, Color(1, 1, 1, 0.92), HORIZONTAL_ALIGNMENT_CENTER, w * 2.0)


## Looked up ten times a second for each person.
func _behind_wall(v: Fighter) -> bool:
	var now := Time.get_ticks_msec()
	var known: Array = _hidden.get(v.seat, [false, 0])
	if now >= known[1]:
		known = [arena.wall_between(view.cam.global_position, v.center()), now + 90 + v.seat * 5]
		_hidden[v.seat] = known
	return known[0]


func _top() -> void:
	var secs := ceili(arena.left)
	_label(BOLD, Vector2(size.x * 0.5 - _u(100), _u(66)), "%d:%02d" % [secs / 60, secs % 60], 50, Color("ff6b6b") if secs <= 20 else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, _u(200))
	var order := range(arena.fighters.size())
	var life: bool = Game.rules.mode == Game.Mode.LAST_CALL
	var points := arena.lives if life else arena.scores
	order.sort_custom(func(a: int, b: int) -> bool: return points[a] > points[b])
	var x := _u(44)
	for n in mini(order.size(), 4):
		var i: int = order[n]
		var who := arena.fighters[i]
		var r := Rect2(x, _u(28), _u(64), _u(46))
		_bar(r, 1.0, Color(who.color().darkened(0.25), 0.9) if who == f else Color(who.color().darkened(0.55), 0.75))
		_label(BOLD, r.position + Vector2(_u(8), _u(37)), str(points[i]), 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, _u(64))
		x += _u(82)
	var y := _u(52)
	for e: Array in _feed:
		var a := clampf(4.5 - e[5], 0.0, 1.0)
		var parts := [[e[0], e[1]], [e[2], Color(0.9, 0.9, 0.95)], [e[3], e[4]]]
		var w := 0.0
		var s := int(_u(25))
		for p: Array in parts:
			w += SEMI.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, s).x + _u(8)
		var px := size.x - _u(44) - w
		for p: Array in parts:
			_label(SEMI, Vector2(px, y), p[0], 25, Color(p[1], a))
			px += SEMI.get_string_size(p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, s).x + _u(8)
		y += _u(33)


func _words() -> void:
	if _text_t > 1.5:
		return
	var k := 1.0 + 0.7 * pow(1.0 - minf(_text_t / 0.14, 1.0), 2.0)
	var a := clampf((1.5 - _text_t) * 4.0, 0.0, 1.0)
	var px := 92.0 * k
	_label(BOLD, Vector2(0, size.y * 0.3), _text, px, Color(_text_color, a), HORIZONTAL_ALIGNMENT_CENTER, size.x)
