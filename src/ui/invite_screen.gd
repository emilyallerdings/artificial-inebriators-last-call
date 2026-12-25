class_name InviteScreen
extends MenuScreen


func build() -> void:
	heading("INVITE FRIENDS")
	put(Look.label("They need the game open. The invitation shows up in it and in the Steam chat.", 30, Look.DIM), 130, 150, 1200, 40)
	var box := ScrollContainer.new()
	box.follow_focus = true
	put(box, 130, 210, 900, 690)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	box.add_child(list)
	for f: Array in Net.steam.online_friends():
		var b := Look.button(f[1], func() -> void: pass, "ui_confirm")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(860, 64)
		b.pressed.connect(func() -> void:
			Net.steam.invite(f[0])
			b.text = "%s   -   invited" % f[1])
		list.add_child(b)
		if first == null:
			first = b
	if first == null:
		put(Look.label("None of your Steam friends are online right now.", 36), 130, 230, 900, 50)
	var done := put(Look.button("DONE", back, ""), 130, 940, 300, 70)
	if first == null:
		first = done
