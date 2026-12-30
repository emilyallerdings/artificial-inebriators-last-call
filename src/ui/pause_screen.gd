class_name PauseScreen
extends MenuScreen

var who: Fighter ## Whoever pressed the button: it is their moves that are listed.


static func make(by: Fighter) -> PauseScreen:
	var s := PauseScreen.new()
	s.who = by
	return s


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
	_move_list()


## What every button does for whoever paused. The first person on this PC if nobody in particular did.
func _move_list() -> void:
	var arena: Arena = get_tree().root.find_child("Arena", true, false)
	if arena == null:
		return
	var here := arena.fighters.filter(func(f: Fighter) -> bool: return f.pad != null)
	if here.is_empty():
		return
	if not is_instance_valid(who) or who.pad == null:
		who = here[0]
	var d := who.def
	put(Look.label(d.name if here.size() < 2 else "P%d  %s" % [here.find(who) + 1, d.name], 54, d.color, Type.bold()), 800, 250, 1000, 64)
	var y := 330.0
	for slot: int in [0, 1, 2, 4, 5, 3]:
		var m := d.pick(who, slot, 0)
		if m == null:
			continue
		var wait := "  %d s" % ceili(m.cooldown) if m.cooldown > 0.0 else ("  when full" if slot == 3 else "")
		put(Look.label(Pad.label(who.pad.device, slot, m), 40, Look.AMBER, Type.bold()), 800, y, 120, 50)
		put(Look.label(m.name + wait, 36, Look.CREAM, Type.bold()), 930, y - 2, 880, 46)
		var l := Look.label(m.info, 27)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		put(l, 930, y + 42, 880, 60)
		y += 108.0


func back() -> void:
	Sfx.ui("ui_back")
	menus.resume()


func _input(e: InputEvent) -> void:
	if visible and e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		back()


func _quit() -> void:
	menus.quit_match()
