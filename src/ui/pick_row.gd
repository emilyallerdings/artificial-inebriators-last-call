class_name PickRow
extends Control
## One line of settings: a name on the left, and a choice or a slider on the right. Left and right change it.

signal picked(value: Variant)

var title := ""
var options: Array = [] ## Texts. Empty: a slider.
var values: Array = [] ## What each choice stands for (default: its index).
var index := 0
var value := 0.0
var low := 0.0
var high := 1.0
var step := 0.05
var shows := "%d%%" ## How a slider's number is written; percent of 1.
var enabled := true
var split_at := 0.42 ## Where the right half starts.
var _drag := false


static func choice(title_: String, options_: Array, index_: int, done: Callable, values_ := []) -> PickRow:
	var r := PickRow.new()
	r.title = title_
	r.options = options_
	r.values = values_
	r.index = index_
	r.picked.connect(done)
	return r


static func slider(title_: String, value_: float, done: Callable, low_ := 0.0, high_ := 1.0, step_ := 0.05) -> PickRow:
	var r := PickRow.new()
	r.title = title_
	r.value = value_
	r.low = low_
	r.high = high_
	r.step = step_
	r.picked.connect(done)
	return r


func _ready() -> void:
	custom_minimum_size.y = maxf(custom_minimum_size.y, 52.0)
	Look.wire(self)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(queue_redraw)


func set_enabled(on: bool) -> void:
	if enabled != on:
		enabled = on
		focus_mode = FOCUS_ALL if on else FOCUS_NONE
		queue_redraw()


func show_index(i: int) -> void:
	if i != index:
		index = i
		queue_redraw()


func _change(by: int) -> void:
	if not enabled:
		return
	if options.is_empty():
		_set_value(value + step * by)
	else:
		index = posmod(index + by, options.size())
		picked.emit(values[index] if not values.is_empty() else index)
	Sfx.ui("ui_click", -4.0)
	queue_redraw()


func _set_value(v: float) -> void:
	v = clampf(snappedf(v, step), low, high)
	if not is_equal_approx(v, value):
		value = v
		picked.emit(value)
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if not enabled:
		return
	if Look.pushed(e, &"ui_left"):
		_change(-1)
	elif Look.pushed(e, &"ui_right"):
		_change(1)
	elif e.is_action_pressed(&"ui_accept") and not options.is_empty():
		_change(1)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if options.is_empty():
			_drag = e.pressed
			if _drag:
				_slide(e.position.x)
		elif e.pressed:
			_change(-1 if e.position.x < size.x * (split_at + 1.0) * 0.5 and e.position.x > size.x * split_at else 1)
	elif e is InputEventMouseMotion and _drag:
		_slide(e.position.x)
	else:
		return
	accept_event()


func _track() -> Rect2:
	return Rect2(size.x * split_at + 14, size.y * 0.5 - 6, size.x * (1.0 - split_at) - 118, 12)


func _slide(x: float) -> void:
	var t := _track()
	_set_value(lerpf(low, high, clampf((x - t.position.x) / t.size.x, 0.0, 1.0)))


func _draw() -> void:
	var on := has_focus()
	var r := Rect2(Vector2.ZERO, size)
	draw_style_box(Look.lit() if on else Look.slab(Look.GLASS, Color(Look.PINK, 0.8 if enabled else 0.25)), r)
	var ink := Look.INK if on else (Look.CREAM if enabled else Look.DIM)
	var base := size.y * 0.5 + 11
	Look.write(self, Type.semi(), Vector2(24, base), title, 30, ink if on else Color(ink, 0.8), size.x * split_at - 30)
	var x := size.x * split_at
	if options.is_empty():
		var t := _track()
		draw_rect(t, Color(0, 0, 0, 0.35))
		var k := (value - low) / (high - low)
		draw_rect(Rect2(t.position, Vector2(t.size.x * k, t.size.y)), Look.INK if on else Look.PINK)
		draw_rect(Rect2(t.position + Vector2(t.size.x * k - 6, -7), Vector2(12, 26)), Look.INK if on else Look.CREAM)
		draw_string(Type.bold(), Vector2(size.x - 100, base), shows % roundi(value * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, 80, 30, ink)
		return
	if enabled:
		for side: float in [-1.0, 1.0]:
			var c := Vector2(x + 12 if side < 0 else size.x - 26, size.y * 0.5)
			draw_colored_polygon(PackedVector2Array([c + Vector2(9 * side, 0), c + Vector2(-5 * side, -10), c + Vector2(-5 * side, 10)]), ink if on else Look.PINK)
	Look.write(self, Type.bold(), Vector2(x + 28, base), str(options[index]), 31, ink, size.x - x - 72, HORIZONTAL_ALIGNMENT_CENTER)
