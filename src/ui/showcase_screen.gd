class_name ShowcaseScreen
extends MenuScreen
## Attack showcase: pick a fighter on the left and an attack on the right, and watch it land on a sandbag.
## 1 to 6 play an attack, Page Up and Page Down (LB and RB on a pad) change the fighter.
## Dragging with the mouse, or the right stick, turns the camera; the middle button, or pressing that stick, puts it back.

enum After { REPEAT, NEXT, STOP }

const SLOTS: Array[int] = [0, 1, 2, 4, 5, 3]
const DRAG := 0.005 ## Radians for each pixel.

var stage := ShowcaseStage.new()
var ids: Array[String] = []
var who := 0
var pick := -1 ## Index into SLOTS. -1: nothing picked yet, the fighter just stands there.
var after := After.REPEAT

var _device := Pad.KBM
var _people: Array[Button] = []
var _moves: Array[Button] = []
var _name: NeonSign
var _tag: Label
var _move: Label
var _info: Label
var _damage: Label
var _wait: Label
var _waits: Array[Label] = [] ## The cooldown on each button.
var _busy := false
var _form := 0 ## Who the fighter has turned into (Frank).
var _dragging := false
var _splats := HitSplats.new()


func build() -> void:
	calm = false
	_device = menus.last_device
	ids = Game.fighters()
	if menus.backdrop: # The ring needs the whole picture.
		menus.backdrop.queue_free()
		menus.backdrop = null
	add_child(stage)
	stage.done.connect(_done)
	_splats.stage = stage
	stage.struck.connect(_splats.add)
	add_child(_splats)
	move_child(_splats, 0)
	heading("SHOWCASE", 44, 14, 78)
	for i in ids.size():
		var b := Look.button(Game.def(ids[i]).name.to_upper(), func() -> void: show_fighter(i))
		b.clip_text = true
		put(b, 44 + (i % 2) * 214, 122 + (i / 2) * 56, 206, 50)
		b.add_theme_font_size_override("font_size", Look.fit(Type.bold(), b.text, 25, 152))
		_people.append(b)
	put(Look.button("BACK", back, ""), 44, 1014, 206, 50)
	_name = put(NeonSign.make("", 62), 1380, 22, 496, 76) as NeonSign
	_name.align = HORIZONTAL_ALIGNMENT_RIGHT
	_tag = put(Look.label("", 26, Look.CREAM), 1180, 100, 696, 34) as Label
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in SLOTS.size():
		var b := Look.button("", func() -> void: show_attack(i), "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		put(b, 1466, 156 + i * 72, 410, 64)
		_moves.append(b)
		var w := Look.label("", 28, Look.AMBER, Type.bold())
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		w.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(w)
		Look.place(w, 300, 0, 88, 64)
		_waits.append(w)
		b.focus_entered.connect(func() -> void: w.add_theme_color_override("font_color", b.get_theme_color("font_focus_color"))) # The button is amber then.
		b.focus_exited.connect(func() -> void: w.add_theme_color_override("font_color", Look.AMBER))
	var rows := [PickRow.choice("Then", ["REPEAT", "NEXT ATTACK", "STOP"], after, func(v: int) -> void: _set_after(v)),
		PickRow.choice("Speed", ["NORMAL", "SLOW", "VERY SLOW"], 0, func(v: float) -> void: Engine.time_scale = v, [1.0, 0.5, 0.2])]
	for i in rows.size():
		rows[i].split_at = 0.3
		put(rows[i], 1466, 612 + i * 66, 410, 58)
	var plate := Panel.new()
	plate.add_theme_stylebox_override("panel", Look.panel(Color(Look.GLASS, 0.78)))
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	put(plate, 500, 872, 920, 150)
	_move = put(Look.label("", 58, Look.CREAM, Type.bold()), 528, 880, 640, 70) as Label
	_info = put(Look.label("", 29, Color(Look.CREAM, 0.88)), 528, 960, 864, 44) as Label
	_damage = put(Look.label("", 40, Look.AMBER, Type.bold()), 1160, 876, 232, 50) as Label
	_damage.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wait = put(Look.label("", 26, Look.CREAM), 1112, 924, 280, 34) as Label
	_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var hint := put(Look.label("1 - 6  attack     Page Up / Down  fighter     Drag  turn camera     Middle click  reset" if _device == Pad.KBM else "LB / RB  fighter      Right stick  turn camera, press to reset", 25, Look.DIM), 500, 1030, 920, 36) as Label
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	first = _moves[0]
	show_fighter(0)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func back() -> void:
	stage.queue_free()
	menus._need_backdrop()
	menus.back()


## Nobody attacks until an attack is picked; slot starts one right away.
func show_fighter(i: int, slot := -1) -> void:
	who = posmod(i, ids.size())
	_splats.clear()
	stage.enter(ids[who])
	var d := stage.me.def
	_name.color = d.color
	_name.px = Look.fit(Type.sign(), d.name, 62, 486)
	_name.say(d.name)
	_tag.text = d.tagline
	for n in _people.size():
		var on := n == who
		_people[n].add_theme_stylebox_override("normal", Look.slab(Color(d.color.darkened(0.55), 0.95) if on else Look.GLASS, d.color if on else Look.PINK))
	_name_moves()
	if slot >= 0:
		show_attack(slot)
		return
	pick = -1
	_busy = false
	_say("PICK AN ATTACK", "Choose one on the right%s." % (", or press 1 to 6" if _device == Pad.KBM else ""))


## Writes on the buttons what they do for whoever the fighter is right now.
func _name_moves() -> void:
	_form = stage.me.mem.get("who", 0)
	for n in SLOTS.size():
		_moves[n].text = "%s   %s" % [Pad.label(_device, SLOTS[n], stage.me.def.pick(stage.me, SLOTS[n], 0)), _title(n)]
		_moves[n].add_theme_font_size_override("font_size", Look.fit(Type.bold(), _moves[n].text, 32, 278))
		var secs := _cooldown(n)
		_waits[n].text = _seconds(secs) if secs > 0.0 else "-"


func show_attack(i: int) -> void:
	pick = i
	var m := stage.me.def.pick(stage.me, SLOTS[i], 0)
	_say(_title(i), m.info if m else "")
	var secs := _cooldown(i)
	_wait.text = ("NO COOLDOWN" if secs <= 0.0 else "FULL IN " + _seconds(secs) if SLOTS[i] == 3 else "COOLDOWN " + _seconds(secs))
	_busy = true
	stage.tour = after == After.NEXT
	stage.play(SLOTS[i])


## Seconds until it can be used again, for an ultimate until it is full. 0: at once.
func _cooldown(i: int) -> float:
	var d := stage.me.def
	if SLOTS[i] == 3:
		return d.ult_time
	var m := d.pick(stage.me, SLOTS[i], 0)
	return m.cooldown if m else 0.0


static func _seconds(secs: float) -> String:
	return ("%d s" % roundi(secs)) if absf(secs - roundf(secs)) < 0.05 else "%.1f s" % secs


func _say(title: String, info: String) -> void:
	_wait.text = ""
	_move.text = title
	_move.add_theme_font_size_override("font_size", Look.fit(Type.bold(), _move.text, 58, 570))
	_info.text = info
	_info.add_theme_font_size_override("font_size", Look.fit(Type.semi(), _info.text, 29, 860))
	for n in _moves.size():
		_moves[n].add_theme_stylebox_override("normal", Look.slab(Color(Look.PINK.darkened(0.45), 0.95) if n == pick else Look.GLASS, Look.CREAM if n == pick else Look.PINK))


## The basic attack is a string of up to three with names of their own.
func _title(i: int) -> String:
	var d := stage.me.def
	if i > 0:
		var m := d.pick(stage.me, SLOTS[i], 0)
		return m.name if m else "-"
	var names: Array[String] = []
	for m: Move in d.string(stage.me):
		if not m.name in names:
			names.append(m.name)
	return " / ".join(names)


func _set_after(v: int) -> void:
	after = v as After
	if after != After.STOP and not _busy and pick >= 0:
		show_attack(pick)


func _done() -> void:
	_busy = false
	match after:
		After.REPEAT:
			if not stage.swaps(SLOTS[pick]): # Now it's up to whoever is watching which of the new attacks they want to see.
				show_attack(pick)
		After.NEXT:
			if pick + 1 < SLOTS.size():
				show_attack(pick + 1)
			else:
				show_fighter(who + 1, 0)


func _process(dt: float) -> void:
	if int(stage.me.mem.get("who", 0)) != _form:
		_name_moves()
	var n := stage.dealt()
	_damage.text = "%d DAMAGE" % roundi(n) if n > 0.0 else ""
	if visible and menus.last_device != Pad.KBM:
		var r := Pad.stick_of(menus.last_device, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
		var by := r * r.length() * Vector2(3.2, 2.0) * float(Game.settings.pad_speed) * dt / Engine.time_scale # As quick in slow motion.
		stage.turn_camera(-by.x, -by.y if Game.settings.invert_y else by.y)


## A drag goes on over the buttons, once it began beside them.
func _input(e: InputEvent) -> void:
	if not _dragging:
		return
	if e is InputEventMouseMotion:
		if not visible or not e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
			_dragging = false
			return
		stage.turn_camera(-e.relative.x * DRAG, e.relative.y * DRAG)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and not e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_dragging = false


func _unhandled_input(e: InputEvent) -> void:
	if not visible or not e.is_pressed() or e.is_echo():
		return
	var by := 0
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_dragging = true
		elif e.button_index == MOUSE_BUTTON_MIDDLE:
			stage.reset_camera()
	elif e is InputEventJoypadButton and e.button_index == JOY_BUTTON_RIGHT_STICK:
		stage.reset_camera()
	elif e is InputEventKey:
		var k: int = e.physical_keycode if e.physical_keycode else e.keycode
		if k >= KEY_1 and k <= KEY_6:
			show_attack(k - KEY_1)
			get_viewport().set_input_as_handled()
		by = int(k == KEY_PAGEDOWN) - int(k == KEY_PAGEUP)
	elif e is InputEventJoypadButton:
		by = int(e.button_index == JOY_BUTTON_RIGHT_SHOULDER) - int(e.button_index == JOY_BUTTON_LEFT_SHOULDER)
	if by:
		show_fighter(who + by)
		get_viewport().set_input_as_handled()
