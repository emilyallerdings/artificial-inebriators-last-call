class_name NeonSign
extends Control
## Words as a neon tube: a white-hot core, a coloured rim and a soft glow. Large ones flicker now and then.

var text := ""
var px := 90
var color := Look.PINK
var align := HORIZONTAL_ALIGNMENT_LEFT
var flicker := false
var _power := 1.0
var _wait := 2.0


static func make(text_: String, px_: int, color_ := Look.PINK, flicker_ := false) -> NeonSign:
	var n := NeonSign.new()
	n.text = text_
	n.px = px_
	n.color = color_
	n.flicker = flicker_
	n.mouse_filter = MOUSE_FILTER_IGNORE
	n.set_process(flicker_)
	return n


func say(t: String) -> void:
	text = t
	queue_redraw()


func _process(dt: float) -> void:
	_wait -= dt
	var p := 1.0
	if _wait < 0.0:
		_wait = randf_range(3.0, 9.0)
	elif _wait < 0.22:
		p = 0.35 if fmod(_wait, 0.09) < 0.045 else 0.9
	if p != _power:
		_power = p
		queue_redraw()


func _draw() -> void:
	var f := Type.sign()
	var at := Vector2(0, px * 0.92)
	var w := size.x if align != HORIZONTAL_ALIGNMENT_LEFT else -1.0
	draw_string(f, at + Vector2(px * 0.035, px * 0.05), text, align, w, px, Color(0, 0, 0, 0.55))
	for i in 7:
		var k := 1.0 - i / 7.0
		draw_string_outline(f, at, text, align, w, px, int(px * (0.08 + 0.5 * k * k)), Color(color, (0.035 + 0.05 * (1.0 - k)) * _power))
	draw_string_outline(f, at, text, align, w, px, maxi(int(px * 0.07), 3), Color(color, 0.95).darkened(0.12 + 0.5 * (1.0 - _power)))
	draw_string(f, at, text, align, w, px, color.lerp(Color.WHITE, 0.82 * _power))
