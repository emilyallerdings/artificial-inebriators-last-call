class_name LoadingScreen
extends MenuScreen
## Black, one neon word, and a glass filling up.

var word := ""
var _line := ""
var _t := 0.0


func back() -> void:
	pass


func say(line: String) -> void:
	_line = line


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Look.INK)
	var c := size * 0.5
	var f := Type.sign()
	var px := 130
	var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := c + Vector2(-w * 0.5, 40)
	for i in 6:
		draw_string_outline(f, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 14 + i * i * 3, Color(Look.PINK, 0.06))
	draw_string_outline(f, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 9, Look.PINK)
	draw_string(f, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("ffe3f0"))
	if _line != "":
		draw_string(Type.semi(), Vector2(0, c.y + 150), _line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Look.DIM)
	else:
		for i in 5:
			var k := 0.5 + 0.5 * sin(_t * 5.0 - i * 0.7)
			draw_circle(c + Vector2((i - 2) * 34, 140), 6.0 + 4.0 * k, Color(Look.AMBER, 0.3 + 0.7 * k))
