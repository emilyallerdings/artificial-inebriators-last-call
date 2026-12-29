class_name PatchScreen
extends MenuScreen
## The patch notes: the builds on the left, what changed in the picked one on the right.

const SPEED := 1100.0 ## Pixels a second with a stick or the arrow keys.

var picked := -1
var _tabs: Array[Button] = []
var _scroll := ScrollContainer.new()
var _page: VBoxContainer
var _title: Label
var _tag: Label
var _date: Label


func build() -> void:
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", Look.panel(Color(0.05, 0.025, 0.065, 0.95)))
	put(box, 210, 70, 1500, 940)
	heading("PATCH NOTES", 262, 88, 76)
	put(_scroll, 646, 296, 1014, 668)
	var y := 214.0
	for i in PatchNotes.BUILDS.size():
		var b := Look.button(PatchNotes.title(i), func() -> void: _scroll.grab_focus())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 38)
		b.focus_entered.connect(_pick.bind(i))
		put(b, 262, y, 300, 66)
		b.focus_neighbor_right = b.get_path_to(_scroll)
		_tabs.append(b)
		y += 78.0
	var line := ColorRect.new()
	line.color = Color(Look.PINK, 0.5)
	line.mouse_filter = MOUSE_FILTER_IGNORE
	put(line, 600, 214, 3, 750)
	_title = put(Look.label("", 72, Look.AMBER, Type.bold()), 646, 196, 480, 84) as Label
	_tag = put(Look.label("", 26, Look.INK, Type.bold()), 960, 224, 10, 38) as Label
	_date = put(Look.label("", 30, Look.DIM), 1300, 222, 360, 40) as Label
	_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.focus_mode = FOCUS_ALL
	var back_ := put(Look.button("BACK", back, ""), 262, 896, 300, 68) as Button
	back_.focus_neighbor_right = back_.get_path_to(_scroll)
	for b in _tabs:
		b.focus_neighbor_left = NodePath(".")
	first = _tabs[0]
	_pick(0)


func _pick(i: int) -> void:
	if picked == i:
		return
	picked = i
	for k in _tabs.size(): # The picked one stays lit up while the notes have the focus.
		_tabs[k].add_theme_stylebox_override("normal", Look.slab(Look.GLASS_LIGHT, Look.AMBER) if k == i else Look.slab(Color(Look.GLASS, 0.5), Color(Look.PINK, 0.7)))
		_tabs[k].add_theme_color_override("font_color", Look.AMBER if k == i else Look.CREAM)
	_scroll.focus_neighbor_left = _scroll.get_path_to(_tabs[i])
	var data: Dictionary = PatchNotes.BUILDS[i]
	_title.text = PatchNotes.title(i)
	_date.text = data.date
	var mine: bool = UpdateConfig.build_number() > 0 and PatchNotes.number(i) == UpdateConfig.build_number()
	_tag.text = "YOU ARE PLAYING THIS" if mine else ("NEWEST" if i == 0 else "")
	_tag.visible = _tag.text != ""
	_tag.add_theme_stylebox_override("normal", _chip(Look.TEAL if mine else Look.AMBER))
	_tag.reset_size()
	_tag.position.x = _title.position.x + _title.get_theme_font("font").get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x + 28.0
	if _page:
		_page.queue_free()
		_scroll.remove_child(_page)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = SIZE_EXPAND_FILL
	_page.mouse_filter = MOUSE_FILTER_IGNORE
	_page.add_theme_constant_override("separation", 6)
	for part: Array in data.notes:
		var gap := Control.new()
		gap.custom_minimum_size.y = 0.0 if _page.get_child_count() == 0 else 16.0
		gap.mouse_filter = MOUSE_FILTER_IGNORE
		_page.add_child(gap)
		_page.add_child(Look.label(part[0], 38, Look.PINK.lightened(0.25), Type.bold()))
		for text: String in part[1]:
			_page.add_child(_line(text))
	_scroll.add_child(_page)
	_scroll.scroll_vertical = 0


static func _chip(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(4)
	s.content_margin_left = 12
	s.content_margin_right = 12
	return s


static func _line(text: String) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	var dot := ColorRect.new()
	dot.color = Look.AMBER
	dot.custom_minimum_size = Vector2(9, 9)
	dot.mouse_filter = MOUSE_FILTER_IGNORE
	var hold := MarginContainer.new() # Beside the first line, however many there are.
	hold.mouse_filter = MOUSE_FILTER_IGNORE
	hold.add_theme_constant_override("margin_top", 17)
	hold.add_theme_constant_override("margin_left", 6)
	hold.size_flags_vertical = SIZE_SHRINK_BEGIN
	hold.add_child(dot)
	row.add_child(hold)
	var l := Look.label(text, 30)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(l)
	return row


## The arrow keys, the D-pad and the left stick move the text while it has the focus, the right stick always.
func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var go := 0.0
	for d in Input.get_connected_joypads():
		var x := Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)
		if absf(x) > 0.25 and absf(x) > absf(go):
			go = x
	if _scroll.has_focus():
		go = clampf(go + Input.get_axis("ui_up", "ui_down"), -1.0, 1.0)
	if go != 0.0:
		_scroll.scroll_vertical += int(round(go * SPEED * dt))


## Up and down belong to the text while it has the focus.
func _input(e: InputEvent) -> void:
	if is_visible_in_tree() and _scroll.has_focus() and (e.is_action("ui_up") or e.is_action("ui_down")):
		get_viewport().set_input_as_handled()
