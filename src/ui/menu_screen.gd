class_name MenuScreen
extends Control
## Base of every menu screen. Things are placed on a 1920 x 1080 sheet in the middle of the window.

var menus: Menus
var sheet := Control.new()
var first: Control ## Picked when the screen opens.
var calm := true ## Blurs what is behind.
var _kept: Control


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.size = Vector2(1920, 1080)
	add_child(sheet)
	resized.connect(func() -> void: sheet.position = ((size - sheet.size) * 0.5).round())


func build() -> void:
	pass


## Esc, or B on a pad.
func back() -> void:
	menus.back()


func put(c: Control, x: float, y: float, w: float, h: float) -> Control:
	sheet.add_child(c)
	Look.place(c, x, y, w, h)
	return c


func heading(text: String, x := 118.0, y := 34.0, px := 84) -> NeonSign:
	return put(NeonSign.make(text, px), x, y, 1200, px * 1.2) as NeonSign


func keep_focus() -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f and is_ancestor_of(f):
		_kept = f


func take_focus() -> void:
	var f := _kept if is_instance_valid(_kept) and _kept.is_visible_in_tree() else first
	if f and f.is_inside_tree() and f.focus_mode == FOCUS_ALL:
		f.grab_focus()
