class_name Hud
extends Control
## What one person needs during a fight and nothing else: health, moves with their buttons, score, time, words.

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
var _found: Array = [] ## The last item they picked up, and for how long that has been up.
var _theft: Array = [] ## Whoever stole a knockout, who was knocked out, whose it was, and for how long that has been up.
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
	arena.tune_chosen.connect(func(who: Fighter, title: String) -> void: _add([_who(who), who.color(), "put on", title, Look.AMBER, 0.0]))
	if arena.loot:
		arena.loot.got.connect(func(who: Fighter, item: String) -> void: _found = [item, 0.0] if who == f else _found)
	arena.stolen.connect(func(thief: Fighter, robbed: Fighter, v: Fighter) -> void: _theft = [thief, v, robbed, 0.0])


func say(text: String, color: Color) -> void:
	_text = text
	_text_color = color
	_text_t = 0.0


func _add(e: Array) -> void:
	_feed.append(e)
	if _feed.size() > 4:
		_feed.pop_front()


func _ko(v: Fighter, a: Fighter, how: String) -> void:
	var verb: String = {"fall": "threw out", "wall": "flattened", "map": "fed to the bar", "heart": "gave a heart attack to", "car": "fed to the RX-7", "nuke": "nuked", "child": "gets the credit: a child was hit by"}.get(how, "knocked out")
	if a and a != v:
		_add([_who(a), a.color(), verb, _who(v), v.color(), 0.0])
	else:
		_add(["", Color.WHITE, "", _who(v) + (" hit a child" if how == "child" else " knocked themselves out"), v.color(), 0.0])
	if a == f and v != f:
		say("KNOCKOUT", f.def.color)
	elif v == f:
		say("YOU HIT A CHILD" if how == "child" else "KNOCKED OUT", Color("ff4d5e"))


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
	var share := clampf(f.health / f.whole(), 0.0, 1.0)
	_lag = maxf(share, _lag - dt * 0.45) if _lag > share else share
	_hurt = move_toward(_hurt, 0.0, dt * 1.6)
	_mark = move_toward(_mark, 0.0, dt * 5.0)
	_text_t += dt
	if not _found.is_empty():
		_found[1] += dt
		if _found[1] > 3.5:
			_found = []
	for e: Array in _feed:
		e[5] += dt
	if not _theft.is_empty():
		_theft[3] += dt
		if _theft[3] > THEFT_FOR:
			_theft = []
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


## What a move that is ready would give back, next to the health that is left.
func _back(r: Rect2, v: Fighter) -> void:
	var back := v.def.gives_back(v)
	var whole := v.whole()
	var most := v.def.most(v)
	if v.cover() > 0.0: # A strip on top of it.
		var tall := r.size.y * 0.36
		_slab(Rect2(r.position + Vector2(tall * 0.45, -tall), Vector2(r.size.x, tall)), tall * 0.45, minf(v.cover() / whole, 1.0) * r.size.x, Color("8fd8ff"))
	if most < whole: # What they can't get back any more.
		_slab(Rect2(r.position + Vector2(most / whole * r.size.x, 0), r.size), r.size.y * 0.45, (1.0 - most / whole) * r.size.x, Color(0.36, 0.35, 0.38))
	if back <= 0.5:
		return
	var from := clampf(v.health / whole, 0.0, 1.0)
	var wide := minf(back / whole, 1.0 - from) * r.size.x
	_slab(Rect2(r.position + Vector2(from * r.size.x, 0), r.size), r.size.y * 0.45, wide, Color("b14dff").lerp(Color("e2b8ff"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009)))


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
	var own := f.def.sights(f, self) if f.alive() else 0
	if own < 2:
		_names()
		if arena.map.pointers:
			_pointers()
	_reticle(own == 0)
	_mash()
	_shopping()
	_steal()
	_words()


func _draw_panel() -> void:
	if arena.phase == Arena.Phase.OVER:
		return
	_on = _panel
	var m := _u(44.0)
	# Health, bottom left
	var share := clampf(f.health / f.whole(), 0.0, 1.0)
	var hp := Rect2(m, size.y - m - _u(30), _u(360), _u(26))
	_bar(hp, _lag, Color(1, 1, 1, 0.75))
	var c := Color("ff3b4e").lerp(Color("ffc23d"), clampf(share * 2.0, 0, 1)).lerp(Color("4fe08a"), clampf(share * 2.0 - 1.0, 0, 1))
	_bar(hp, share, c, Color(0, 0, 0, 0))
	_back(hp, f)
	_label(BOLD, hp.position + Vector2(_u(4), -_u(10)), "%d" % ceili(f.health), 50, Color.WHITE)
	_label(SEMI, hp.position + Vector2(_u(78), -_u(12)), f.def.name, 26, f.color())
	if f.cover() > 0.0:
		_label(BOLD, hp.position + Vector2(hp.size.x + _u(16), _u(24)), "+%d" % ceili(f.cover()), 36, Color("8fd8ff"))
	var pool := f.def.pool(f)
	if not pool.is_empty(): # What they carry, above the health.
		var r := Rect2(m + _u(9), hp.position.y - _u(84), _u(250), _u(17))
		_bar(r, pool[1], pool[2])
		_label(SEMI, r.position + Vector2(r.size.x + _u(16), _u(17)), "%s %s" % [pool[0], pool[3] if pool.size() > 3 else str(roundi(pool[1] * 100.0))], 24, pool[2])
	_items(m, hp.position.y - _u(96 if pool.is_empty() else 116))
	_moves(m)
	_top()
	_on = self


## What they carry until they are knocked out, and what the newest of it does.
func _items(m: float, foot: float) -> void:
	if arena.loot == null:
		return
	var bag := arena.loot.bags[f.seat]
	var wide := _u(52)
	var y := foot - wide
	var i := 0
	for id: String in bag:
		var r := Rect2(m + _u(9) + i % 7 * (wide + _u(5)), y - i / 7 * (wide + _u(5)), wide, wide)
		_on.draw_rect(r, INK)
		_on.draw_texture_rect(Loot.picture(id), r.grow(-_u(3)), false)
		_on.draw_rect(r, Color(Loot.COLORS[Loot.ITEMS[id][2]], 0.8), false, _u(2.0))
		if bag[id] > 1:
			_label(BOLD, r.position + Vector2(_u(24), wide - _u(4)), "x%d" % bag[id], 23, Color.WHITE)
		i += 1
	if not _found.is_empty():
		var it: Array = Loot.ITEMS[_found[0]]
		var top := y - maxi(i - 1, 0) / 7 * (wide + _u(5))
		var a := clampf((3.5 - _found[1]) * 3.0, 0.0, 1.0)
		_label(BOLD, Vector2(m + _u(9), top - _u(44)), it[0], 32, Color(Loot.COLORS[it[2]], a))
		_label(SEMI, Vector2(m + _u(9), top - _u(14)), it[1], 25, Color(1, 1, 1, a))


## Every attack with the button for it, and the seconds until it is ready again.
func _moves(m: float) -> void:
	var w := _u(92.0)
	var h := _u(82.0)
	var x := size.x - m - w
	var y := size.y - m - h - _u(4)
	for slot: int in [3, 5, 4, 2, 1, 0]:
		var mv := f.def.pick(f, slot, f._step if slot == 0 and f._step_left > 0.0 else 0)
		if mv == null:
			continue
		var r := Rect2(x, y, w, h)
		var c := f.def.color
		var wait: float = f.cooldowns[slot]
		var ready := wait <= 0.0 if slot != 3 else f.ult >= 100.0
		ready = ready and f.def.ready(f, slot)
		var using := f.cast != null and f.cast.slot == slot
		_on.draw_rect(r, INK)
		if slot == 3 and not ready:
			var up := h * f.ult / 100.0
			_on.draw_rect(Rect2(x, y + h - up, w, up), Color(c, 0.38))
		elif not ready:
			var up := h * clampf(1.0 - wait / f.cooldown_full[slot], 0.0, 1.0)
			_on.draw_rect(Rect2(x, y + h - up, w, up), Color(1, 1, 1, 0.14))
		elif slot == 3:
			_on.draw_rect(r, Color(c, 0.4 + 0.3 * sin(Time.get_ticks_msec() * 0.008)))
		else:
			_on.draw_rect(r, Color(c, 0.5 if using else 0.2))
		var heat := f.def.gauge(f, slot)
		if heat > 0.0 and ready:
			var hot := Color("ffb03a").lerp(Color("ff2a1c"), heat)
			if heat > 0.75:
				hot = hot.lerp(Color.WHITE, 0.25 + 0.25 * sin(Time.get_ticks_msec() * 0.025))
			_on.draw_rect(Rect2(x, y + h * (1.0 - heat), w, h * heat), Color(hot, 0.8))
		_on.draw_rect(r, Color(c, 1.0) if ready else Color(1, 1, 1, 0.28), false, _u(3.0))
		var mid := r.get_center() + Vector2(0, _u(7))
		if ready:
			_center(mid, mv.icon, _fit(mv.icon, 32, w - _u(10)), Color.WHITE)
		elif slot != 3 and wait <= 0.0: # Something else is missing.
			_center(mid, mv.icon, _fit(mv.icon, 32, w - _u(10)), Color(1, 1, 1, 0.35))
		elif slot == 3:
			_center(mid, "%d%%" % int(f.ult), 30, Color(1, 1, 1, 0.85))
		else:
			_center(mid, ("%.1f" % wait) if wait < 3.0 else str(ceili(wait)), 42, Color.WHITE)
		var stage := f.def.stage(f, slot)
		if stage.y > 1: # A little bar for each stage of it.
			var gap := _u(5.0)
			var wide := (w - gap * (stage.y + 1)) / stage.y
			for i in stage.y:
				var on := i < stage.x
				_on.draw_rect(Rect2(x + gap + (wide + gap) * i, y + h - _u(14), wide, _u(8)), (Color("ff8ad8") if stage.x == stage.y else Color.WHITE) if on else Color(0, 0, 0, 0.6))
		# The button, on a light key cap over the top edge.
		var on_pad := f.pad != null and f.pad.device != Pad.KBM
		var key := ("AUTO" if slot != 2 else "A" if on_pad else "SPACE") if mv.passive else Pad.label(f.pad.device if f.pad else Pad.KBM, slot, mv)
		var cap := Rect2(x + w * 0.5 - _u(27), y - _u(19), _u(54), _u(30))
		_on.draw_rect(cap, Color("fff1da") if ready else Color("a39a94"))
		_center(cap.get_center(), key, _fit(key, 25, cap.size.x - _u(6)), Color("1a1020"))
		_center(Vector2(x + w * 0.5, y + h + _u(15)), mv.name, _fit(mv.name, 21, w + _u(4)), Color(1, 1, 1, 0.95 if ready else 0.6))
		x -= w + _u(10)


## The size up to px at which the text fits.
func _fit(text: String, px: float, wide: float) -> float:
	var have := BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(_u(px))).x
	return px if have <= wide else px * wide / have


func _center(at: Vector2, text: String, px: float, color: Color) -> void:
	var s := int(_u(px))
	var w := BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s)
	_on.draw_string(BOLD, at + Vector2(-w.x * 0.5, s * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, color)


func _reticle(dot := true) -> void:
	var at := size * 0.5
	var on := f.on_somebody()
	var c := Color("ff5a5a") if on else Color(1, 1, 1, 0.9)
	if dot:
		draw_circle(at, _u(5.0), Color(0, 0, 0, 0.45))
		draw_circle(at, _u(3.2), c)
	var left := f.def.steering(f)
	if left >= 0.0: # Looking around moves something: a ring round the reticle, for as long as it does.
		draw_arc(at, _u(30.0), 0.0, TAU, 40, Color(0, 0, 0, 0.4), _u(8.0), true)
		draw_arc(at, _u(30.0), -PI * 0.5, -PI * 0.5 + TAU * left, 40, f.def.color.lerp(Color.WHITE, 0.25), _u(5.0), true)
		_label(BOLD, at + Vector2(-_u(100), _u(64)), "STEER", 25, f.def.color.lerp(Color.WHITE, 0.4), HORIZONTAL_ALIGNMENT_CENTER, _u(200))
	if _mark > 0.0:
		var far := _u(9.0 + (1.0 - _mark) * 7.0)
		for a in 4:
			var d := Vector2.from_angle(PI * 0.25 + a * PI * 0.5)
			draw_line(at + d * far, at + d * (far + _u(17.0 if _mark_big else 10.0)), Color(Color("ffcf4d") if _mark_big else Color.WHITE, _mark), _u(4.0), true)


## What the item in a shop does that they are about to take.
func _shopping() -> void:
	var b := arena.loot.browsing(f) if arena.loot and f.alive() else null
	if b == null:
		return
	var it: Array = Loot.ITEMS[b.item]
	_label(BOLD, Vector2(0, size.y * 0.7), "%s: free" % it[0], 38, Loot.COLORS[it[2]], HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_label(SEMI, Vector2(0, size.y * 0.7 + _u(34)), it[1] + ". Stand here to take it.", 27, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, size.x)


## Somebody has hold of them, and there is a way out.
func _mash() -> void:
	if f.state != Fighter.S.HELD or not is_instance_valid(f.held_by) or f.held_by.def.struggle(f.held_by, f) <= 0.0:
		return
	var beat := 1.0 + 0.12 * absf(sin(Time.get_ticks_msec() * 0.02))
	var on_pad := f.pad != null and f.pad.device != Pad.KBM
	_label(BOLD, Vector2(0, size.y * 0.66), "MASH " + ("A" if on_pad else "SPACE"), 66.0 * beat, Color("ffe14d"), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if f.is_local:
		_bar(Rect2(size.x * 0.5 - _u(170), size.y * 0.66 + _u(22), _u(340), _u(22)), clampf(f.mash, 0.0, 1.0), Color("ffe14d"))


func _names() -> void:
	for v in arena.fighters:
		if v == f or not v.alive() or not v.visible or v.flag("unseen") or v.shut_in() >= 0 or f.shut_in() >= 0:
			continue
		if not _behind_wall(v):
			_name_over(v, v)
		for d: Node3D in v.get_meta("doubles", []): # Nobody is told which one is real.
			if not arena.wall_between(view.cam.global_position, d.middle()):
				_name_over(v, d)
	for p in arena.phantoms: # Nor here.
		if p.fooled == f and is_instance_valid(p.of) and not arena.wall_between(view.cam.global_position, p.center()):
			_name_over(p.of, p)


const FAR_OFF := 30.0 ## From here on somebody gets a pointer, unless their name can be seen over them anyway.
const NAMED := 45.0 ## So far off names can be read.

## Where people are who are far away: their face, how many metres, and at the edge of the screen an arrow towards them.
func _pointers() -> void:
	if not f.alive() or f.shut_in() >= 0:
		return
	var area := Rect2(size.x * 0.06, size.y * 0.17, size.x * 0.88, size.y * 0.57) # Clear of the scores, the health and the moves.
	var mid := area.get_center()
	var cam := view.cam.get_global_transform_interpolated()
	var placed: Array[Vector2] = []
	var all := arena.fighters.filter(func(v: Fighter) -> bool:
		return v != f and v.alive() and v.visible and not v.flag("unseen") and v.shut_in() < 0 and v.global_position.distance_to(f.global_position) > FAR_OFF \
			and v.get_meta("doubles", []).is_empty() and not arena.phantoms.any(func(p: Phantom) -> bool: return p.fooled == f and p.of == v)) # That would tell which one is real.
	all.sort_custom(func(a: Fighter, b: Fighter) -> bool: return a.global_position.distance_squared_to(f.global_position) < b.global_position.distance_squared_to(f.global_position))
	for v: Fighter in all:
		var top: Vector3 = v.get_global_transform_interpolated().origin + Vector3.UP * (v.def.height * v.size() + 0.35)
		var to := cam.affine_inverse() * top
		var at := Vector2.ZERO
		var inside := false
		if to.z < -0.1:
			at = view.cam.unproject_position(top) * (size / Vector2(view.port.size))
			inside = area.has_point(at)
			if Rect2(Vector2.ZERO, size).has_point(at) and top.distance_to(cam.origin) <= NAMED and not _behind_wall(v):
				continue
		else: # Behind: along the lower edge, on the side they are on.
			at = mid + Vector2(to.x, maxf(to.z, 0.0) + 0.01).normalized() * size.x
		var way := Vector2.DOWN
		if inside:
			at.y -= _u(44)
		else:
			way = (at - mid).normalized()
			var k := minf(area.size.x * 0.5 / maxf(absf(way.x), 0.001), area.size.y * 0.5 / maxf(absf(way.y), 0.001))
			at = mid + way * k
		var wide := _u(96)
		var side := Vector2(0, 1) if not inside and absf(at.x - mid.x) > area.size.x * 0.49 else Vector2(1, 0)
		var step := side * wide * (-1.0 if (at - mid).dot(side) > 0.0 else 1.0) # Towards the middle of the edge.
		for n in 8: # Nobody's on top of somebody else's.
			if placed.all(func(q: Vector2) -> bool: return absf(q.x - at.x) >= wide * 0.9 or absf(q.y - at.y) >= wide * 0.9):
				break
			at += step
		placed.append(at)
		_pointer(v.def.poses_as(v) if v.def.poses_as(v) else v, at, way, v.global_position.distance_to(f.global_position))


func _pointer(v: Fighter, at: Vector2, way: Vector2, far: float) -> void:
	var c := v.color().lightened(0.2)
	var half := _u(22)
	var box := Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0)
	var tip := at + way * _u(50)
	var across := way.orthogonal() * _u(13)
	var foot := at + way * _u(31)
	draw_colored_polygon(PackedVector2Array([tip + way * _u(4), foot + across * 1.35 - way * _u(3), foot - across * 1.35 - way * _u(3)]), INK)
	draw_colored_polygon(PackedVector2Array([tip, foot + across, foot - across]), c)
	draw_rect(box.grow(_u(3)), INK)
	draw_rect(box, v.color().darkened(0.55))
	var face := Look.face(v.def.id)
	if face: # The upper part of it: their head.
		draw_texture_rect_region(face, box, Rect2(0, 0, face.get_width(), face.get_width()))
	draw_rect(box, c, false, _u(3.0))
	var low := way.y > 0.5 # The arrow is where the metres would be.
	_label(BOLD, at + Vector2(-_u(60), -_u(30) if low else _u(46)), "%d m" % roundi(far), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, _u(120))


## Their health and name over them, or over somebody who looks like them.
func _name_over(v: Fighter, who: Node3D) -> void:
	var top := who.get_global_transform_interpolated().origin + Vector3.UP * (v.def.height * v.size() + 0.35)
	var far := view.cam.global_position.distance_to(top)
	if view.cam.is_position_behind(top) or far > NAMED:
		return
	if v.def.poses_as(v): # That is what everybody is meant to believe.
		v = v.def.poses_as(v)
	var at := view.cam.unproject_position(top) * (size / Vector2(view.port.size))
	var w := _u(lerpf(120.0, 60.0, clampf(far / 30.0, 0, 1)))
	_bar(Rect2(at - Vector2(w * 0.5, _u(9)), Vector2(w, _u(9))), v.health / v.whole(), v.color())
	_back(Rect2(at - Vector2(w * 0.5, _u(9)), Vector2(w, _u(9))), v)
	if far < 26.0:
		_label(SEMI, at - Vector2(w, _u(15)), _who(v), 21, Color(1, 1, 1, 0.92), HORIZONTAL_ALIGNMENT_CENTER, w * 2.0)
		if arena.loot: # What they carry, so that everybody knows whom to look out for.
			var bag := arena.loot.bags[v.seat]
			var s := _u(22)
			var x := at.x - bag.size() * s * 0.5
			for id: String in bag:
				draw_texture_rect(Loot.picture(id), Rect2(x, at.y - _u(62), s, s), false)
				x += s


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
	_label(BOLD, Vector2(size.x * 0.5 - _u(100), _u(66 if _theft.is_empty() else 84)), "%d:%02d" % [secs / 60, secs % 60], 50, Color("ff6b6b") if secs <= 20 else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, _u(200))
	var order := range(arena.fighters.size())
	var life: bool = Game.rules.mode == Game.Mode.LAST_CALL
	var points := arena.lives if life else arena.scores
	order.sort_custom(func(a: int, b: int) -> bool: return points[a] > points[b])
	var fits := maxi(int((size.x * 0.5 - _u(144)) / _u(82)), 1) # Next to the clock; the rest go into another row.
	for n in order.size(): # Everybody, the best first.
		var i: int = order[n]
		var who := arena.fighters[i]
		var r := Rect2(_u(44) + n % fits * _u(82), _u(28) + n / fits * _u(54), _u(64), _u(46))
		_bar(r, 1.0, Color(who.color().darkened(0.25), 0.9) if who == f else Color(who.color().darkened(0.55), 0.75))
		_label(BOLD, r.position + Vector2(_u(8), _u(37)), str(points[i]), 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, _u(64))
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


const THEFT_FOR := 4.5
const THEFT_TALL := 36.0

## Everybody sees it: one line at the very top, "somebody stole somebody's kill of somebody", with their faces.
func _steal() -> void:
	if _theft.is_empty() or not _theft.slice(0, 3).all(func(x: Variant) -> bool: return is_instance_valid(x)):
		return
	var t: float = _theft[3]
	var a := clampf(minf(t / 0.12, (THEFT_FOR - t) / 0.4), 0.0, 1.0)
	var thief: Fighter = _theft[0]
	var victim: Fighter = _theft[1]
	var robbed: Fighter = _theft[2]
	var parts := [thief, _who(thief), " stole ", robbed, _who(robbed) + "'s", " kill of ", victim, _who(victim)]
	var k := 1.0
	var w := 0.0
	for go in 2: # Once to measure it. Long names make all of it smaller, so that it stays between the scores and the news.
		var font := int(_u(23.0 * k))
		var tall := _u(THEFT_TALL * k)
		var icon := tall - _u(4.0)
		var x := (size.x - w) * 0.5
		if go == 1:
			draw_rect(Rect2(x - _u(12.0), 0.0, w + _u(24.0), tall), Color(0.05, 0.02, 0.07, 0.86 * a))
			draw_rect(Rect2(x - _u(12.0), tall, w + _u(24.0), _u(2.0)), Color(Look.PINK, a))
		var sum := 0.0
		var color := Color.WHITE
		for p: Variant in parts:
			if p is Fighter:
				color = p.color().lightened(0.25)
				if go == 1:
					var box := Rect2(x + sum, _u(2.0), icon, icon)
					draw_rect(box, Color(p.color().darkened(0.55), a))
					var face := Look.face(p.def.id)
					if face: # The upper part of it: their head.
						draw_texture_rect_region(face, box, Rect2(0, 0, face.get_width(), face.get_width()), Color(1, 1, 1, a))
				sum += icon + _u(6.0)
				continue
			if go == 1:
				_label(BOLD, Vector2(x + sum, tall * 0.5 + font * 0.36), p, 23.0 * k, Color(color, a))
			sum += BOLD.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, font).x
			color = Color(0.92, 0.92, 0.96)
		if go == 0:
			k = minf(1.0, size.x * 0.52 / sum)
			w = sum * k


func _words() -> void:
	if _text_t > 1.5:
		return
	var k := 1.0 + 0.7 * pow(1.0 - minf(_text_t / 0.14, 1.0), 2.0)
	var a := clampf((1.5 - _text_t) * 4.0, 0.0, 1.0)
	var px := 92.0 * k
	_label(BOLD, Vector2(0, size.y * 0.3), _text, px, Color(_text_color, a), HORIZONTAL_ALIGNMENT_CENTER, size.x)
