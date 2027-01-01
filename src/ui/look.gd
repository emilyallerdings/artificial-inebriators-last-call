class_name Look
extends RefCounted
## The menus' style in one place: dark wine-coloured glass, warm bar light on whatever is picked, neon for headlines.

const INK := Color("0c0710")
const GLASS := Color(0.075, 0.035, 0.09, 0.84)
const GLASS_LIGHT := Color(0.2, 0.09, 0.2, 0.86)
const PINK := Color("ff3f9b")
const AMBER := Color("ffb347")
const TEAL := Color("35d6ff")
const CREAM := Color("fff1dc")
const DIM := Color(1, 0.945, 0.863, 0.62)
const RED := Color("ff4d5e")

static var _theme: Theme
static var _pictures := {}


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = Type.semi()
	t.default_font_size = 30
	t.set_color("font_color", "Label", CREAM)
	t.set_font("font", "Button", Type.bold())
	t.set_font_size("font_size", "Button", 34)
	for pair: Array in [["font_color", CREAM], ["font_hover_color", INK], ["font_focus_color", INK], ["font_pressed_color", INK], ["font_hover_pressed_color", INK], ["font_disabled_color", Color(CREAM, 0.35)]]:
		t.set_color(pair[0], "Button", pair[1])
	t.set_stylebox("normal", "Button", slab(GLASS, PINK))
	t.set_stylebox("hover", "Button", lit())
	t.set_stylebox("focus", "Button", lit())
	t.set_stylebox("pressed", "Button", lit(CREAM))
	t.set_stylebox("hover_pressed", "Button", lit(CREAM))
	t.set_stylebox("disabled", "Button", slab(Color(GLASS, 0.5), Color(CREAM, 0.15)))
	t.set_stylebox("normal", "LineEdit", slab(Color(0.03, 0.015, 0.04, 0.92), TEAL, 0.0))
	t.set_stylebox("focus", "LineEdit", slab(Color(0.1, 0.05, 0.12, 0.95), AMBER, 0.0))
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_color("font_placeholder_color", "LineEdit", Color(CREAM, 0.4))
	t.set_color("caret_color", "LineEdit", AMBER)
	t.set_font_size("font_size", "LineEdit", 32)
	t.set_stylebox("panel", "PanelContainer", panel())
	var bar := StyleBoxFlat.new()
	bar.bg_color = Color(1, 1, 1, 0.06)
	bar.set_content_margin_all(5)
	var grab := StyleBoxFlat.new()
	grab.bg_color = PINK
	t.set_stylebox("scroll", "VScrollBar", bar)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)
	_theme = t
	return t


static func slab(color: Color, edge: Color, skew := 0.12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.skew = Vector2(skew, 0)
	s.border_color = edge
	s.border_width_left = 5
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.content_margin_top = 6
	s.content_margin_bottom = 8
	return s


static func lit(color := AMBER) -> StyleBoxFlat:
	var s := slab(color, CREAM)
	s.shadow_color = Color(color, 0.32)
	s.shadow_size = 16
	return s


static func panel(color := GLASS, edge := PINK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = edge
	s.border_width_top = 4
	s.set_corner_radius_all(3)
	s.set_content_margin_all(24)
	return s


static func label(text: String, px := 30, color := CREAM, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A button that the mouse, the arrow keys and a pad all pick the same way.
static func button(text: String, press: Callable, sound := "ui_click") -> Button:
	var b := Button.new()
	b.text = text
	wire(b)
	b.pressed.connect(func() -> void:
		if sound != "":
			Sfx.ui(sound)
		press.call())
	return b


static func wire(c: Control) -> void:
	c.focus_mode = Control.FOCUS_ALL
	c.mouse_entered.connect(func() -> void:
		if c.focus_mode == Control.FOCUS_ALL and not (c is Button and (c as Button).disabled):
			c.grab_focus())
	c.focus_entered.connect(func() -> void: Sfx.ui("ui_move", -6.0))


## A press of a menu action, once per push of a stick.
static func pushed(e: InputEvent, action: StringName) -> bool:
	if e is InputEventJoypadMotion:
		return e.is_action(action) and Input.is_action_just_pressed(action)
	return e.is_action_pressed(action, true)


## The largest size up to px at which the text fits.
static func fit(font: Font, text: String, px: int, wide: float) -> int:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return px if w <= wide else maxi(int(px * wide / w), 9)


static func write(on: CanvasItem, font: Font, at: Vector2, text: String, px: int, color: Color, wide := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	on.draw_string(font, at, text, align, wide, px if wide < 0 else fit(font, text, px, wide), color)


static func face(id: String) -> Texture2D:
	return _picture("res://assets/ui/faces/%s.png" % id)


static func rank(letter: String) -> Texture2D:
	return _picture("res://assets/ui/ranks/%s.png" % letter)


static func map_picture(id: String) -> Texture2D:
	return _picture("res://assets/ui/maps/%s.jpg" % id)


## Kept: what is only drawn, and not held by anything, would be thrown away before it reaches the screen.
static func _picture(path: String) -> Texture2D:
	if not _pictures.has(path):
		_pictures[path] = load(path) if ResourceLoader.exists(path) else null
	return _pictures[path]


static func place(c: Control, x: float, y: float, w: float, h: float) -> Control:
	c.custom_minimum_size = Vector2(w, h)
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)
	return c
