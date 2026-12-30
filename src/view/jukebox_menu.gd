class_name JukeboxMenu
extends Control
## What the jukebox in the bar shows to whoever hit it: every song there is. It lies over that person's own picture only, and the fight
## goes on around them. They stand still while they choose (Split blocks their controls), and being hit pulls them out of it.
## Reads its keys itself instead of using the menus' focus, because in split screen two people can stand at the jukebox at once.

signal closed(by_hand: bool) ## by_hand: with a button, which is still down.

const ROW := 58.0
const WIDE := 980.0
const CALM := 0.45 ## Seconds in which a click doesn't count: whoever hits something mostly clicks more than once.
const FIRST := 0.38 ## How long a stick is held before it runs on, and then how fast.
const NEXT := 0.075

var f: Fighter
var arena: Arena
var tunes: Array[Dictionary] = []
var at := 0 ## The song that is picked out.
var top := 0 ## The first one in sight.

var _age := 0.0
var _from := Vector3.ZERO
var _pushed := 0
var _wait := 0.0
var _gone := false


static func make(who: Fighter) -> JukeboxMenu:
	var m := JukeboxMenu.new()
	m.f = who
	m.arena = who.arena
	m.tunes = Tunes.all()
	m._from = who.global_position
	m.at = maxi(Tunes.find(Sfx.tune), 0)
	return m


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_fill()
	_follow(true)


## A View is a container, which leaves the size of what lies in it alone.
func _fill() -> void:
	size = (get_parent() as Control).size


# --- Keys ------------------------------------------------------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if _gone or not is_instance_valid(f) or f.pad == null:
		return
	var mine := false
	if f.pad.device == Pad.KBM:
		mine = _mouse(e) if e is InputEventMouse else (e is InputEventKey and _key(e as InputEventKey))
	elif e is InputEventJoypadButton and e.device == f.pad.device:
		mine = _button(e as InputEventJoypadButton)
	if mine and is_inside_tree():
		get_viewport().set_input_as_handled()


func _key(e: InputEventKey) -> bool:
	if not e.pressed:
		return false
	match e.physical_keycode:
		KEY_UP, KEY_W: step(-1)
		KEY_DOWN, KEY_S: step(1)
		KEY_PAGEUP, KEY_A, KEY_LEFT: step(-_rows(), false)
		KEY_PAGEDOWN, KEY_D, KEY_RIGHT: step(_rows(), false)
		KEY_HOME: step(-tunes.size(), false)
		KEY_END: step(tunes.size(), false)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			if not e.echo:
				pick()
		KEY_ESCAPE, KEY_BACKSPACE, KEY_Q:
			if not e.echo:
				close(true)
		_: return false
	return true


func _button(e: InputEventJoypadButton) -> bool:
	if not e.pressed:
		return false
	match e.button_index:
		JOY_BUTTON_A: pick()
		JOY_BUTTON_B, JOY_BUTTON_START: close(true)
		JOY_BUTTON_LEFT_SHOULDER: step(-_rows(), false)
		JOY_BUTTON_RIGHT_SHOULDER: step(_rows(), false)
		_: return false
	return true


func _mouse(e: InputEvent) -> bool:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return false
	var p := (make_input_local(e) as InputEventMouse).position
	var row := _row_at(p)
	if e is InputEventMouseMotion:
		if row >= 0 and row != at:
			at = row
			Sfx.ui("ui_move", -6.0)
		return false
	var b := e as InputEventMouseButton
	if b == null or not b.pressed:
		return false
	match b.button_index:
		MOUSE_BUTTON_WHEEL_UP: _scroll(-3, p)
		MOUSE_BUTTON_WHEEL_DOWN: _scroll(3, p)
		MOUSE_BUTTON_LEFT:
			if _age > CALM:
				if row >= 0:
					at = row
					pick()
				elif not _panel().has_point(p):
					close(true)
		MOUSE_BUTTON_RIGHT:
			if _age > CALM:
				close(true)
	return true


## The stick and the D-pad, which run on while they are held.
func _stick(dt: float) -> void:
	var d := f.pad.device
	if d == Pad.KBM:
		return
	var y := Pad.stick_of(d, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y).y
	var way := int(y > 0.5 or Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN)) - int(y < -0.5 or Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP))
	_wait -= dt
	if way != _pushed:
		_pushed = way
		_wait = 0.0
	elif _wait > 0.0:
		return
	else:
		step(way)
		_wait = NEXT
		return
	if way != 0:
		step(way)
		_wait = FIRST


# --- Choosing --------------------------------------------------------------------------------------------------------

## round_: past the end it goes on at the other one.
func step(by: int, round_ := true) -> void:
	if by == 0:
		return
	at = posmod(at + by, tunes.size()) if round_ else clampi(at + by, 0, tunes.size() - 1)
	Sfx.ui("ui_move", -6.0)
	_follow()


func pick() -> void:
	if _gone:
		return
	arena.choose_tune(f, tunes[at].file)
	close(true)


func close(by_hand := false) -> void:
	if _gone:
		return
	_gone = true
	if by_hand:
		Sfx.ui("ui_back")
	closed.emit(by_hand)
	queue_free()


func on_hit(h: Dictionary) -> void:
	if h.v == f.seat and float(h.d) > 0.0:
		close()


func _process(dt: float) -> void:
	if _gone:
		return
	if not is_instance_valid(f) or not f.alive() or not arena.running() or f.pad == null or f.global_position.distance_to(_from) > 2.5:
		close()
		return
	_age += dt
	_fill()
	_stick(dt)
	queue_redraw()


# --- Drawing ---------------------------------------------------------------------------------------------------------

func _u(x: float) -> float:
	return x * minf(size.y / 1080.0 * (1.0 if size.y > 700.0 else 1.45), size.x / (WIDE + 60.0))


func _rows() -> int:
	return clampi(int((size.y * 0.94 - _u(260.0)) / _u(ROW)), 3, tunes.size())


func _panel() -> Rect2:
	var s := Vector2(_u(WIDE), _u(250.0) + _rows() * _u(ROW))
	return Rect2((size - s) * 0.5, s)


func _list() -> Rect2:
	var p := _panel()
	return Rect2(p.position + Vector2(_u(40), _u(160)), Vector2(p.size.x - _u(80), _rows() * _u(ROW)))


func _row_at(p: Vector2) -> int:
	var l := _list()
	return top + int((p.y - l.position.y) / _u(ROW)) if l.has_point(p) else -1


func _scroll(by: int, p: Vector2) -> void:
	top = clampi(top + by, 0, tunes.size() - _rows())
	var row := _row_at(p)
	at = row if row >= 0 else clampi(at, top, top + _rows() - 1)


## Keeps the one that is picked out in sight.
func _follow(middle := false) -> void:
	var n := _rows()
	if middle:
		top = at - n / 2
	top = clampi(clampi(top, at - n + 1, at), 0, tunes.size() - n)


func _draw() -> void:
	if _u(27.0) < 4.0: # Before the picture has its size.
		return
	top = clampi(top, 0, tunes.size() - _rows())
	var p := _panel()
	var glow := 0.75 + 0.25 * sin(_age * 3.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.015, 0.045, 0.35))
	_tube(p, _u(46), Look.PINK, glow, Color(0.075, 0.035, 0.09, 0.95))
	_tube(p.grow(-_u(13)), _u(36), Look.TEAL, 1.0, Color.TRANSPARENT)
	Look.write(self, Type.sign(), p.position + Vector2(0, _u(98)), "JUKEBOX", int(_u(80)), Look.PINK.lerp(Color.WHITE, 0.25 * glow), p.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var now := Tunes.find(Sfx.tune)
	var on := "Now playing: %s" % tunes[now].title if now >= 0 else ""
	Look.write(self, Type.semi(), p.position + Vector2(_u(40), _u(140)), on, int(_u(29)), Look.TEAL, p.size.x - _u(80), HORIZONTAL_ALIGNMENT_CENTER)
	var l := _list()
	for i in _rows():
		_song(top + i, Rect2(l.position + Vector2(0, i * _u(ROW)), Vector2(l.size.x - _u(20), _u(ROW))), now)
	var bar := Rect2(l.end.x - _u(8), l.position.y, _u(8), l.size.y)
	draw_rect(bar, Color(1, 1, 1, 0.08))
	draw_rect(Rect2(bar.position + Vector2(0, bar.size.y * top / tunes.size()), Vector2(bar.size.x, bar.size.y * _rows() / tunes.size())), Look.PINK)
	var help := "Click or Enter: play      Wheel or W / S: look through      Esc: leave" if f.pad and f.pad.device == Pad.KBM else "A: play      Stick: look through      LB / RB: page      B: leave"
	Look.write(self, Type.semi(), Vector2(p.position.x + _u(40), p.end.y - _u(38)), help, int(_u(27)), Look.DIM, p.size.x - _u(80), HORIZONTAL_ALIGNMENT_CENTER)


func _song(i: int, r: Rect2, now: int) -> void:
	var t := tunes[i]
	var here := i == at
	if here:
		draw_rect(r.grow_individual(0, -_u(2), 0, -_u(2)), Look.AMBER)
	elif i % 2 == 0:
		draw_rect(r, Color(1, 1, 1, 0.035))
	var ink := Look.INK if here else (Look.TEAL if i == now else Look.CREAM)
	var y := r.position.y + _u(41)
	var x := r.position.x
	Look.write(self, Type.bold(), Vector2(x + _u(16), y), "%s%d" % ["ABCDEFGH"[i / 10], i % 10], int(_u(31)), ink if here else Look.PINK)
	if i == now: # Three bars that jump.
		for b in 3:
			var h := _u(8.0 + 16.0 * absf(sin(_age * (5.0 + b * 1.7) + b)))
			draw_rect(Rect2(x + _u(74 + b * 9), y - h, _u(6), h), ink)
	Look.write(self, Type.bold(), Vector2(x + _u(112), y), t.title, int(_u(35)), ink, _u(440))
	Look.write(self, Type.semi(), Vector2(x + _u(565), y), t.from, int(_u(28)), Color(ink, 0.8), _u(220))
	Look.write(self, Type.semi(), Vector2(x, y), "%d:%02d" % [int(t.secs) / 60, int(t.secs) % 60], int(_u(28)), Color(ink, 0.8), r.size.x - _u(16), HORIZONTAL_ALIGNMENT_RIGHT)


## A frame of bent neon, round at the top like the jukebox itself.
func _tube(r: Rect2, round_: float, color: Color, power: float, fill: Color) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.draw_center = fill.a > 0.0
	s.border_color = color.lerp(Color.WHITE, 0.2 * power)
	s.set_border_width_all(int(maxf(_u(5), 2.0)))
	s.corner_radius_top_left = int(round_ * 2.0)
	s.corner_radius_top_right = int(round_ * 2.0)
	s.corner_radius_bottom_left = int(round_ * 0.4)
	s.corner_radius_bottom_right = int(round_ * 0.4)
	s.shadow_color = Color(color, 0.28 * power)
	s.shadow_size = int(_u(20)) if fill.a > 0.0 else 0
	draw_style_box(s, r)
