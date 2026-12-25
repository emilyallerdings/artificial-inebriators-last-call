class_name PauseScreen
extends MenuScreen


func build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.015, 0.045, 0.72)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	add_child(shade)
	move_child(shade, 0)
	heading("PAUSED" if Net.alone() else "THE FIGHT GOES ON", 120, 170, 130)
	var list := [["BACK TO THE FIGHT", menus.resume], ["OPTIONS", func() -> void: menus.open(OptionsScreen.new())]]
	if Net.is_host():
		list.append(["END THE MATCH", Net.end_match])
	list.append(["QUIT TO TITLE" if Net.alone() else "LEAVE THE TABLE", _quit])
	var y := 390.0
	for e: Array in list:
		var b := Look.button(e[0], e[1])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 46)
		put(b, 126, y, 520, 72)
		if first == null:
			first = b
		y += 86.0


func back() -> void:
	Sfx.ui("ui_back")
	menus.resume()


func _input(e: InputEvent) -> void:
	if visible and e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		back()


func _quit() -> void:
	menus.quit_match()
