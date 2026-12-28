class_name OptionsScreen
extends MenuScreen


func build() -> void:
	if menus.arena:
		var shade := ColorRect.new()
		shade.color = Color(0.03, 0.015, 0.045, 0.86)
		shade.set_anchors_preset(PRESET_FULL_RECT)
		add_child(shade)
		move_child(shade, 0)
	heading("OPTIONS")
	var s := Game.settings
	var left := [
		["SOUND"], ["Everything", "volume_Master"], ["Music", "volume_Music"], ["Effects", "volume_Sfx"], ["Voices", "volume_Voice"], ["Menus", "volume_Ui"],
		["YOU"],
	]
	var y := 180.0
	for e: Array in left:
		if e.size() == 1:
			y += 14.0
			put(Look.label(e[0], 34, Look.AMBER, Type.bold()), 130, y, 400, 44)
			y += 56.0
			continue
		var r := PickRow.slider(e[0], float(s[e[1]]), func(v: float) -> void: _save(e[1], v))
		put(r, 130, y, 780, 56)
		if first == null:
			first = r
		y += 66.0
	var name_box := LineEdit.new()
	name_box.text = s.name
	name_box.placeholder_text = Net.steam.my_name if Net.steam.my_name != "" else "Your name"
	name_box.max_length = 18
	name_box.text_changed.connect(func(t: String) -> void: s.name = t)
	put(name_box, 130, y, 780, 60)
	y = 194.0
	put(Look.label("CONTROLS", 34, Look.AMBER, Type.bold()), 1010, y, 400, 44)
	y += 56.0
	for r: PickRow in [PickRow.slider("Mouse speed", s.mouse_speed, func(v: float) -> void: _save("mouse_speed", v), 0.1, 3.0),
			PickRow.slider("Stick speed", s.pad_speed, func(v: float) -> void: _save("pad_speed", v), 0.3, 2.5),
			_toggle("Up is down", "invert_y"), _toggle("Steam (next start)", "steam")]:
		put(r, 1010, y, 780, 56)
		y += 66.0
	y += 14.0
	put(Look.label("PICTURE", 34, Look.AMBER, Type.bold()), 1010, y, 400, 44)
	y += 56.0
	for r: PickRow in [PickRow.choice("Quality", ["LOW", "MEDIUM", "HIGH"], int(s.quality), func(v: int) -> void: _save("quality", v)),
			PickRow.slider("Camera shake", s.shake, func(v: float) -> void: _save("shake", v), 0.0, 1.5),
			_toggle("Fullscreen", "fullscreen"), _toggle("Wait for the screen (vsync)", "vsync")]:
		put(r, 1010, y, 780, 56)
		y += 66.0
	if menus.arena:
		put(Look.label("Quality changes with the next match.", 26, Look.DIM), 1010, y, 780, 40)
	put(Look.button("DONE", back, ""), 130, 940, 300, 70)


func _toggle(title: String, key: String) -> PickRow:
	return PickRow.choice(title, ["OFF", "ON"], int(bool(Game.settings[key])), func(v: int) -> void: _save(key, v == 1))


func _save(key: String, v: Variant) -> void:
	Game.settings[key] = v
	Game.apply_settings()


func back() -> void:
	Game.save_settings()
	super()
