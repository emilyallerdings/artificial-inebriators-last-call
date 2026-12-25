class_name AskScreen
extends MenuScreen
## A short message with one or two answers.

var _title := ""
var _text := ""
var _answers: Array = []


static func make(title: String, text: String, answers: Array) -> AskScreen:
	var s := AskScreen.new()
	s._title = title
	s._text = text
	s._answers = answers
	return s


func build() -> void:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Look.panel(Color(0.05, 0.025, 0.065, 0.94)))
	put(p, 460, 330, 1000, 400)
	heading(_title, 510, 352, 72)
	var l := Look.label(_text, 36)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	put(l, 512, 462, 896, 140)
	var x := 512.0
	for a: Array in _answers:
		var b := put(Look.button(a[0], a[1], ""), x, 630, 280, 66)
		if first == null:
			first = b
		x += 304.0


func back() -> void:
	(_answers.back()[1] as Callable).call()
