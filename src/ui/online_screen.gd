class_name OnlineScreen
extends MenuScreen
## Open a table for friends, or sit down at theirs.

var _list: VBoxContainer
var _state: Label
var _busy: Label
var _where: LineEdit
var _look := 0.0
var _shown := ""


func build() -> void:
	heading("ONLINE")
	var steam := Net.steam
	first = _big("OPEN A TABLE ON STEAM", "Friends can join from their friends list, or you invite them.", 180, func() -> void: Net.open_steam())
	var lan := _big("OPEN A TABLE ON THIS NETWORK", "For PCs in the same house.", 330, func() -> void: Net.open_lan())
	if not SteamLink.wanted():
		(first as Button).disabled = true
		first.focus_mode = Control.FOCUS_NONE
		first.modulate.a = 0.45
		first = lan
	put(Look.label("JOIN BY ADDRESS", 34, Look.AMBER, Type.bold()), 130, 500, 500, 44)
	_where = LineEdit.new()
	_where.placeholder_text = "192.168.1.20"
	_where.text_submitted.connect(func(_t: String) -> void: _join_address())
	put(_where, 130, 552, 500, 64)
	put(Look.button("JOIN", _join_address), 652, 552, 218, 64)
	_busy = Look.label("", 34, Look.AMBER)
	_busy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	put(_busy, 130, 680, 740, 130)
	put(Look.button("BACK", back, ""), 130, 940, 300, 70)
	put(Look.label("FRIENDS AT A TABLE NOW", 34, Look.AMBER, Type.bold()), 1010, 180, 700, 44)
	_state = Look.label("", 30, Look.DIM)
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	put(_state, 1010, 236, 780, 120)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 12)
	put(_list, 1010, 236, 780, 600)
	steam.start()
	steam.friends_found.connect(_refresh)
	Net.changed.connect(_refresh)
	_refresh()


func _big(text: String, info: String, y: float, press: Callable) -> Button:
	var b := Look.button("", press)
	put(b, 130, y, 740, 130)
	var t := Look.label(text, 46, Look.CREAM, Type.bold())
	var i := Look.label(info, 28, Look.DIM)
	b.add_child(t)
	b.add_child(i)
	t.position = Vector2(32, 16)
	i.position = Vector2(32, 76)
	var tint := func() -> void:
		var on := b.has_focus()
		t.add_theme_color_override("font_color", Look.INK if on else Look.CREAM)
		i.add_theme_color_override("font_color", Color(Look.INK, 0.8) if on else Look.DIM)
	b.focus_entered.connect(tint)
	b.focus_exited.connect(tint)
	return b


func _join_address() -> void:
	Net.my_devices = [menus.last_device]
	Net.join_address(_where.text)


func _process(dt: float) -> void:
	_look -= dt
	if _look <= 0.0 and visible:
		_look = 5.0
		Net.steam.look_for_friends()
		_refresh()


func _refresh() -> void:
	var steam := Net.steam
	_busy.text = Net.busy
	if not steam.found.is_empty():
		_state.text = ""
	elif not steam.on:
		_state.text = steam.why
	else:
		_state.text = "Nobody yet. This list looks again by itself."
	var now := str(steam.found.values())
	if now == _shown:
		return
	_shown = now
	for c in _list.get_children():
		c.queue_free()
	for f: Dictionary in steam.found.values():
		var same: bool = f.version == Net.version()
		var b := Look.button("%s   -   %s" % [f.who, ("%s at the table" % f.people if f.state == "table" else "in a match, you join after it") if same else "has a different build"], func() -> void:
			if same:
				Net.my_devices = [menus.last_device]
				Net.join_lobby(f.lobby)
			else:
				menus.ask("DIFFERENT BUILDS", Net.version_text(Net.version(), f.version), [["OK", menus.back]]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 72
		_list.add_child(b)


func back() -> void:
	if Net.busy != "":
		Net.leave()
		Sfx.ui("ui_back")
		_refresh()
	else:
		super()
