class_name LobbyScreen
extends MenuScreen
## Everything before a match on one screen: who plays, as whom, and the rules.
## One person steers (mouse, arrows or the pad that opened it). Everybody else with a pad presses A to sit down and then
## moves a marker of their own over the fighters. Everybody picks a fighter and then says they are ready, which locks it in;
## the fight waits until all of them have, online too (Net.set_ready).

const Ranks := preload("res://src/ui/ranks.gd")
const ROWS := 4

var title := "PLAY"
var leader := Pad.KBM
var picked := 0 ## The seat the next click on a fighter is for.
var looking := "random" ## The fighter in the big picture.
var _looker := -1

var _columns := 8
var _tiles: Array[FighterTile] = []
var _cards: Array[SeatCard] = []
var _stage := DollStage.new()
var _voice: AudioStreamPlayer ## Whoever was picked last, saying something.
var _said := {} ## fighter -> what they said last
var _question: NeonSign
var _name: NeonSign
var _tag: Label
var _moves: Array[Label] = []
var _kit: Button ## Switches to the fighter's other set of moves, for those who have one.
var _rows := {}
var _map: MapCard
var _mode_info: Label
var _go: Button
var _ready_up: Button
var _note: Label
var _stick := {} ## pad -> last push of its stick
var _maps: Array[String] = []


static func make(title_: String) -> LobbyScreen:
	var s := LobbyScreen.new()
	s.title = title_
	return s


func build() -> void:
	leader = menus.last_device
	heading(title, 44, 14, 78)
	_note = Look.label("", 30, Look.DIM)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	put(_note, 900, 44, 976, 44)
	_fighter_side()
	_grid()
	_rules()
	for i in Net.PLACES:
		var c := SeatCard.new()
		c.lobby = self
		c.i = i
		put(c, 44 + i * 193, 822, 185, 186)
		_cards.append(c)
	_ready_up = put(Look.button("READY UP", toggle_ready, ""), 1594, 822, 282, 90) as Button
	_ready_up.add_theme_font_override("font", Type.sign())
	_ready_up.add_theme_stylebox_override("hover", _flat_lit())
	_ready_up.add_theme_stylebox_override("focus", _flat_lit())
	_go = put(Look.button("FIGHT!", _start, ""), 1594, 918, 282, 90) as Button
	_go.add_theme_font_override("font", Type.sign())
	_go.add_theme_stylebox_override("normal", Look.slab(Color("b01760"), Look.CREAM, 0.0))
	_go.add_theme_stylebox_override("hover", _flat_lit())
	_go.add_theme_stylebox_override("focus", _flat_lit())
	put(Look.button("BACK", back, ""), 44, 1022, 185, 46)
	var hint := Look.label("Sit down:  A on a pad" + ("" if leader == Pad.KBM else ",  Space on the keyboard (choose with WASD)") + "      Ready up:  A again%s      Unready, leave:  B" % ("" if leader == Pad.KBM else ", you: Start"), 27, Look.DIM)
	put(hint, 250, 1024, 1100, 40)
	if not Net.alone() and Net.is_host():
		if Net.link == Net.Link.STEAM:
			put(Look.button("INVITE FRIENDS", func() -> void: menus.open(InviteScreen.new())), 1594, 1022, 282, 46)
		else:
			var a := _addresses()
			hint.text = "Others join with this address:  %s" % ("  or  ".join(a) if not a.is_empty() else "(no network found)")
	Net.changed.connect(refresh)
	Net.match_starting.connect(_hush)
	picked = maxi(Net.seat_of(leader), 0)
	refresh()
	look_at_fighter(Net.seats[picked].fighter)
	for t in _tiles:
		if t.id == Net.seats[picked].fighter:
			first = t


static func _flat_lit() -> StyleBoxFlat:
	var s := Look.lit()
	s.skew = Vector2.ZERO
	return s


func _addresses() -> Array:
	return Array(IP.get_local_addresses()).filter(func(a: String) -> bool: return a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172.")).slice(0, 2)


# --- Left: the fighter -----------------------------------------------------------------------------------------------

func _fighter_side() -> void:
	put(_stage, 34, 104, 600, 560)
	_question = put(NeonSign.make("?", 300, Look.TEAL), 34, 190, 600, 360) as NeonSign
	_question.align = HORIZONTAL_ALIGNMENT_CENTER
	_name = put(NeonSign.make("", 74, Look.AMBER), 48, 566, 600, 90) as NeonSign
	_tag = put(Look.label("", 30, Look.CREAM), 52, 650, 580, 36) as Label
	for i in 6:
		var l := put(Look.label("", 25, Color(Look.CREAM, 0.85)), 52 + (i % 2) * 302, 690 + (i / 2) * 27, 296, 32) as Label
		l.clip_text = true
		_moves.append(l)
	_kit = put(Look.button("", func() -> void: switch_kit(picked), ""), 48, 108, 330, 46) as Button
	_kit.add_theme_font_size_override("font_size", 25)


## Between the two sets of moves of whoever sits there (see Game.KITS). Nothing happens for a fighter with only one.
func switch_kit(seat: int) -> void:
	var s := Net.seats[seat]
	if s.kind == Game.Kind.EMPTY or not Game.KITS.has(s.fighter) or not Net.may(seat) or locked(seat):
		return
	Sfx.ui("ui_click")
	Net.set_kit(seat, 1 - int(s.kit))
	look_at_fighter(s.fighter, seat)
	_cards[seat].pop()


## The colours the seat being filled gets if it takes this fighter.
func _alt(id: String) -> int:
	var list := Net.seats.duplicate(true)
	list[picked].fighter = id
	return Game.alt_of(list, picked) if id != "random" else 0


## seat: whose set of moves to list, if the fighter has two; otherwise the one being filled.
func look_at_fighter(id: String, seat := -1) -> void:
	looking = id
	_looker = seat
	_stage.browse(id, _alt(id))
	var d := Game.def(id, Net.seats[seat if seat >= 0 else picked].kit) if id != "random" else null
	_question.visible = d == null
	_stage.visible = d != null # Nothing but a pedestal, much too close.
	_name.color = d.color if d else Look.TEAL
	var n := d.name if d else "RANDOM"
	_name.px = Look.fit(Type.sign(), n, 74, 560)
	_name.say(n)
	_tag.text = d.tagline if d else "Somebody nobody picked."
	if d == null and _nobody_yet(seat if seat >= 0 else picked):
		_name.px = Look.fit(Type.sign(), "PICK A FIGHTER", 74, 560)
		_name.say("PICK A FIGHTER")
		_tag.text = "Or RANDOM, for a surprise."
	var list := [d.attack[0] if not d.attack.is_empty() else null, d.special, d.trick, d.power, d.gadget, d.ult] if d else []
	var px := 25
	var device: int = Net.seats[picked].device if Net.seats[picked].kind == Game.Kind.HUMAN else Pad.KBM
	for i in 6:
		var m: Move = list[i] if i < list.size() else null
		_moves[i].text = "%s   %s" % [Pad.label(device, [0, 1, 2, 4, 5, 3][i], m), m.name] if m else ""
		px = mini(px, Look.fit(Type.semi(), _moves[i].text, 25, 290))
	for l in _moves:
		l.add_theme_font_size_override("font_size", px)


# --- Middle: the fighters --------------------------------------------------------------------------------------------

func _grid() -> void:
	var ids := Game.fighters()
	ids.append("random")
	_columns = maxi(ceili(ids.size() / float(ROWS)), 8)
	var wide := 811.0 / _columns
	for i in ids.size():
		var t := FighterTile.new()
		t.lobby = self
		t.id = ids[i]
		put(t, 658 + (i % _columns) * wide, 112 + (i / _columns) * 172, wide - 5, 166)
		Look.wire(t)
		t.focus_entered.connect(func() -> void: look_at_fighter(t.id))
		t.pressed.connect(func() -> void: _choose(t.id))
		_tiles.append(t)
	first = _tiles.back()


func _choose(id: String) -> void:
	if not Net.may(picked) or Net.seats[picked].kind == Game.Kind.EMPTY or locked(picked):
		Sfx.ui("ui_error")
		if locked(picked):
			menus.toast("You are ready. Press UNREADY to change your fighter." if Net.seats[picked].device == leader else "Player %d is ready and has to unready first (%s)." % [picked + 1, "Backspace" if Net.seats[picked].device == Pad.KBM else "B"])
		return
	Sfx.ui("ui_confirm")
	Net.choose(picked, id)
	if id == "random":
		look_at_fighter(id)
	_cards[picked].pop()
	_stage.dolls[0].pose()
	_speak(id)


# --- Right: the rules ------------------------------------------------------------------------------------------------

func _rules() -> void:
	_maps = Game.maps()
	_maps.append("random")
	_map = put(MapCard.new(), 1488, 112, 388, 218) as MapCard
	_mode_info = put(Look.label("", 25, Look.DIM), 1490, 768, 390, 34) as Label
	var names := _maps.map(func(id: String) -> String: return map_name(id))
	var y := 340.0
	for e: Array in [["map", "Map", names, _maps, 0.24], ["mode", "Mode", Game.MODE_NAMES, [0, 1, 2, 3], 0.3], ["minutes", "Minutes", ["2", "3", "4", "6", "10"], [2, 3, 4, 6, 10], 0.5],
			["lives", "Lives", ["1", "2", "3", "5"], [1, 2, 3, 5], 0.5], ["drinks", "Drinks", ["OFF", "ON"], [false, true], 0.5], ["hazards", "Map gimmick", ["OFF", "ON"], [false, true], 0.5],
			["cutscene", "Cutscene", ["OFF", "ON"], [false, true], 0.5]]: # Only shown for Gorilla World.
		var r := PickRow.choice(e[1], e[2], 0, func(v: Variant) -> void: Net.set_rule(e[0], v), e[3])
		r.split_at = e[4]
		put(r, 1488, y, 388, 54)
		_rows[e[0]] = r
		y += 60.0


static var _map_names := {}


static func map_name(id: String) -> String:
	if id == "random":
		return "RANDOM"
	_learn(id)
	return _map_names[id][0]


static func map_info(id: String) -> String:
	if id == "random":
		return "Any of them."
	_learn(id)
	return _map_names[id][1]


## A map only knows its name once it is built, which is a lot of work, so its picture's little text file says it too.
static func _learn(id: String) -> void:
	if _map_names.has(id):
		return
	var src := FileAccess.get_file_as_string("res://assets/ui/maps/names.json")
	var all: Variant = JSON.parse_string(src) if src != "" else null
	if all is Dictionary:
		for k: String in all:
			_map_names[k] = all[k]
	if not _map_names.has(id):
		_map_names[id] = [id.capitalize(), ""]


func _start() -> void:
	if Net.problem() != "":
		Sfx.ui("ui_error")
		menus.toast(Net.problem())
	elif not Net.unready().is_empty():
		var late := Net.unready()
		Sfx.ui("ui_error")
		menus.toast("Not ready yet:  %s" % ",  ".join(late.map(func(i: int) -> String: return Net.seats[i].name)))
		for i in late:
			_cards[i].pop()
	else:
		Sfx.ui("ui_confirm")
		Net.start_match()


# --- Keeping up ------------------------------------------------------------------------------------------------------

func refresh() -> void:
	if Net.seats[picked].kind == Game.Kind.EMPTY or not Net.may(picked):
		var own := Net.seat_of(leader)
		if own >= 0:
			picked = own
		else: # Only looking on: any seat they may change.
			for i in Net.PLACES:
				if Net.seats[i].kind != Game.Kind.EMPTY and Net.may(i):
					picked = i
					break
	for c in _cards:
		c.refresh()
	for t in _tiles:
		t.queue_redraw()
	var chosen: Dictionary = Net.seats[picked]
	_kit.visible = chosen.kind != Game.Kind.EMPTY and Game.KITS.has(chosen.fighter) and Net.may(picked)
	if _kit.visible:
		_kit.text = "MOVES:  %s" % Game.KITS[chosen.fighter][int(chosen.kit)]
		_kit.disabled = locked(picked)
	if Game.KITS.has(looking) or looking == "random": # The host's answer can take a moment.
		look_at_fighter(looking, _looker)
	var host := Net.is_host()
	for k: String in _rows:
		var r: PickRow = _rows[k]
		r.set_enabled(host and (k != "lives" or Net.rules.mode == Game.Mode.LAST_CALL))
		r.show_index(maxi(r.values.find(Net.rules[k]), 0))
	_rows.cutscene.visible = Net.rules.map in ["gorilla_world", "random"]
	_rows.cutscene.set_enabled(host and Net.rules.hazards) # Without the map gimmick the child never comes.
	_map.show_map(Net.rules.map)
	_mode_info.text = Game.MODE_INFO[Net.rules.mode]
	_mode_info.add_theme_font_size_override("font_size", Look.fit(Type.semi(), _mode_info.text, 26, 386))
	var late := Net.unready().size()
	_go.disabled = not host
	_go.text = ("FIGHT!" if host else "HOST STARTS") if late == 0 else "%d / %d READY" % [Net._people() - late, Net._people()]
	_go.add_theme_font_size_override("font_size", 64 if host and late == 0 else 42)
	_go.modulate.a = 1.0 if late == 0 else 0.55 # Still says who is missing when it is pressed.
	var own := Net.seat_of(leader)
	_ready_up.visible = own >= 0
	if own >= 0:
		var done := locked(own)
		_ready_up.text = "UNREADY" if done else "READY UP"
		_ready_up.add_theme_font_size_override("font_size", 46 if done else 58)
		_ready_up.add_theme_stylebox_override("normal", Look.slab(Look.GLASS_LIGHT if done else Color("1c8a4c"), Look.CREAM, 0.0))
		_ready_up.modulate.a = 1.0 if Net.seats[own].picked else 0.55
	if Net.alone():
		_note.text = ""
	else:
		var n := Net.machines()
		_note.text = "%s   -   %s" % ["Your table" if host else "At a friend's table", "nobody else here yet" if n == 1 else "%d PCs connected" % n]


## Somebody pressed on a seat.
func press_seat(i: int) -> void:
	var s := Net.seats[i]
	if s.kind == Game.Kind.EMPTY:
		if Net.seat_of(leader) < 0 and not Net.watching:
			Net.sit(leader)
		elif Net.is_host():
			Net.add_bot(i)
			picked = i
			refresh()
		else:
			return
		Sfx.ui("ui_confirm")
	elif Net.may(i):
		picked = i
		Sfx.ui("ui_click")
		look_at_fighter(s.fighter)
		refresh()
		_cards[i].pop()
	else:
		Sfx.ui("ui_error")


func back() -> void:
	if Net.alone():
		Sfx.ui("ui_back")
		menus.leave_table()
	else:
		menus.ask("LEAVE THE TABLE?", "Everybody else goes home too." if Net.is_host() else "The others can play on without you.",
			[["LEAVE", menus.leave_table], ["STAY", menus.back]])


# --- The other people's pads -----------------------------------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventKey:
		if leader != Pad.KBM and e.pressed and not e.echo:
			_key(e.physical_keycode)
		return
	if not (e is InputEventJoypadButton or e is InputEventJoypadMotion):
		return
	if e.device == leader:
		if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
			get_viewport().set_input_as_handled()
			toggle_ready()
		return
	get_viewport().set_input_as_handled()
	var seat := Net.seat_of(e.device)
	if e is InputEventJoypadButton and e.pressed:
		if seat < 0:
			if e.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]:
				Net.sit(e.device)
				Sfx.ui("ui_confirm")
			return
		match e.button_index:
			JOY_BUTTON_A, JOY_BUTTON_START: _lock(seat)
			JOY_BUTTON_B: _undo(seat)
			JOY_BUTTON_Y:
				if not locked(seat):
					Net.choose(seat, "random")
			JOY_BUTTON_X: switch_kit(seat)
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER: Net.set_team(seat, 1 - int(Net.seats[seat].team))
			JOY_BUTTON_DPAD_LEFT: _walk(seat, Vector2i(-1, 0))
			JOY_BUTTON_DPAD_RIGHT: _walk(seat, Vector2i(1, 0))
			JOY_BUTTON_DPAD_UP: _walk(seat, Vector2i(0, -1))
			JOY_BUTTON_DPAD_DOWN: _walk(seat, Vector2i(0, 1))
	elif e is InputEventJoypadMotion and seat >= 0 and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var v := Vector2(Input.get_joy_axis(e.device, JOY_AXIS_LEFT_X), Input.get_joy_axis(e.device, JOY_AXIS_LEFT_Y))
		var push := Vector2i.ZERO
		if v.length() > 0.6:
			push = Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y)))
		if push != _stick.get(e.device, Vector2i.ZERO):
			_stick[e.device] = push
			if push != Vector2i.ZERO:
				_walk(seat, push)


## The keyboard, while somebody with a pad steers: Space sits down and gets ready, WASD chooses, Backspace undoes.
func _key(k: int) -> void:
	var seat := Net.seat_of(Pad.KBM)
	var ways := {KEY_W: Vector2i(0, -1), KEY_S: Vector2i(0, 1), KEY_A: Vector2i(-1, 0), KEY_D: Vector2i(1, 0)}
	if k == KEY_SPACE:
		if seat < 0:
			Net.sit(Pad.KBM)
			Sfx.ui("ui_confirm")
		else:
			_lock(seat)
	elif seat >= 0 and k == KEY_BACKSPACE:
		_undo(seat)
	elif seat >= 0 and k == KEY_E:
		switch_kit(seat)
	elif seat >= 0 and ways.has(k):
		_walk(seat, ways[k])
	else:
		return
	get_viewport().set_input_as_handled()


## Somebody else at this PC, with controls of their own instead of the button.
func chooses(seat: int) -> bool:
	var s := Net.seats[seat]
	return s.kind == Game.Kind.HUMAN and s.peer == Net.me() and s.device != leader


## Ready, so their fighter is settled. On every PC.
func locked(seat: int) -> bool:
	return Net.seats[seat].kind == Game.Kind.HUMAN and Net.seats[seat].ready


## A person who hasn't picked anybody yet.
func _nobody_yet(seat: int) -> bool:
	return Net.seats[seat].kind == Game.Kind.HUMAN and not Net.seats[seat].picked


## The one who steers: ready, or not any more.
func toggle_ready() -> void:
	var seat := Net.seat_of(leader)
	if seat < 0:
		return
	if locked(seat):
		Sfx.ui("ui_back")
		Net.set_ready(seat, false)
	elif _nobody_yet(seat):
		Sfx.ui("ui_error")
		menus.toast("Pick a fighter first.")
		_cards[seat].pop()
	else:
		_lock(seat)


## One of their quotes at random, never the same one twice in a row. Whoever was still talking stops.
func _speak(id: String) -> void:
	_hush()
	var all := Quotes.of(id)
	if all.is_empty():
		return
	var i := randi() % all.size()
	if all.size() > 1 and i == _said.get(id, -1):
		i = (i + randi_range(1, all.size() - 1)) % all.size()
	_said[id] = i
	_voice = Sfx.line(all[i][0], all[i][1], Game.def(id).voice_db)


func _hush() -> void:
	if is_instance_valid(_voice):
		_voice.stop()
		_voice.queue_free()
	_voice = null


func _exit_tree() -> void:
	_hush()


func _lock(seat: int) -> void:
	if locked(seat):
		return
	if _nobody_yet(seat): # With a pad the marker starts on RANDOM, so that is what they just confirmed.
		Net.choose(seat, "random")
	Net.set_ready(seat, true)
	Sfx.ui("ui_confirm")
	look_at_fighter(Net.seats[seat].fighter, seat)
	_stage.dolls[0].pose()
	if chooses(seat): # Whoever steers heard them when they picked.
		_speak(Net.seats[seat].fighter)
	_cards[seat].pop()


## Not ready any more, or leaves the seat if there is none.
func _undo(seat: int) -> void:
	Sfx.ui("ui_back")
	if locked(seat):
		Net.set_ready(seat, false)
	else:
		Net.stand_up(seat)


func _walk(seat: int, way: Vector2i) -> void:
	if locked(seat):
		return
	var at := 0
	for i in _tiles.size():
		if _tiles[i].id == Net.seats[seat].fighter:
			at = i
	var to := at + way.x + way.y * _columns
	to = posmod(to, _tiles.size()) if way.y == 0 else (to if to >= 0 and to < _tiles.size() else at)
	Net.choose(seat, _tiles[to].id)
	Sfx.ui("ui_move", -4.0)
	look_at_fighter(_tiles[to].id, seat)
	_cards[seat].pop()


# --- Pieces ----------------------------------------------------------------------------------------------------------

class FighterTile:
	extends Button

	const RANK_PX := 29.0 ## How high the letters of the ranks are, the same for all.

	var lobby: LobbyScreen
	var id := ""

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # For the rank, drawn far below its size.
		for s: String in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		var on := has_focus()
		var r := Rect2(Vector2.ZERO, size)
		var d := Game.def(id) if id != "random" else null
		var c := d.color if d else Look.TEAL
		if on:
			draw_style_box(LobbyScreen._flat_lit(), r.grow(3))
		draw_rect(r, Color("150a1a"))
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
			PackedColorArray([Color(c.darkened(0.45), 0.9), Color(c.darkened(0.6), 0.9), Color(c.darkened(0.88), 0.9), Color(c.darkened(0.88), 0.9)]))
		var pic := Look.face(id)
		if pic:
			draw_texture_rect_region(pic, Rect2(0, 0, size.x, size.y - 30), Rect2(0, 0, pic.get_width(), pic.get_width() * (size.y - 30) / size.x))
		else:
			Look.write(self, Type.sign(), Vector2(0, 98), "?" if d == null else d.name.left(1), 78, Color(c.lightened(0.5), 0.9), size.x, HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(Rect2(0, size.y - 30, size.x, 30), Look.AMBER if on else Look.INK)
		Look.write(self, Type.bold(), Vector2(4, size.y - 8), (d.name if d else "RANDOM").to_upper(), 21, Look.INK if on else Look.CREAM, size.x - 8, HORIZONTAL_ALIGNMENT_CENTER)
		var rank := Ranks.letter(id)
		if rank:
			var wide := RANK_PX * rank.get_width() / rank.get_height()
			draw_texture_rect(rank, Rect2(size.x - wide - 2, 2, wide, RANK_PX), false, Color(1, 1, 1, 0.8))
		# Who has picked this one.
		var n := 0
		for i in Net.PLACES:
			var s := Net.seats[i]
			if s.kind == Game.Kind.HUMAN and s.fighter == id and (s.picked or lobby.chooses(i)): # A marker somebody moves shows from the start.
				var sc := LobbyScreen.seat_color(i)
				draw_rect(r.grow(-1.0 - n * 4.0), sc, false, 9.0 if lobby.locked(i) else 4.0)
				var at := Vector2(4 + n * 26, 4)
				draw_rect(Rect2(at, Vector2(24, 28)), sc)
				draw_string(Type.bold(), at + Vector2(0, 23), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 24, 24, Look.INK)
				n += 1


static func seat_color(i: int) -> Color:
	return Game.TEAM_COLORS[Net.seats[i].team] if Net.rules.mode == Game.Mode.TEAMS else Game.SEAT_COLORS[i]


class SeatCard:
	extends Control

	var lobby: LobbyScreen
	var i := 0
	var main := Button.new()
	var level: Button
	var gone: Button
	var team: Button
	var swap: Button ## Person or computer.
	var _pop := 0.0

	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		for s: String in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
			main.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		add_child(main)
		Look.place(main, 0, 0, 185, 146)
		Look.wire(main)
		main.pressed.connect(func() -> void: lobby.press_seat(i))
		main.draw.connect(_draw_main)
		main.focus_exited.connect(main.queue_redraw)
		main.focus_entered.connect(func() -> void:
			if Net.seats[i].kind != Game.Kind.EMPTY:
				lobby.look_at_fighter(Net.seats[i].fighter))
		level = _small("", func() -> void: Net.set_level(i, Net.seats[i].level + 1))
		level.gui_input.connect(func(e: InputEvent) -> void: # The other mouse button goes back.
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and not level.disabled:
				Sfx.ui("ui_click")
				Net.set_level(i, Net.seats[i].level - 1))
		team = _small("TEAM", func() -> void: Net.set_team(i, 1 - int(Net.seats[i].team)))
		swap = _small("", _swap)
		gone = _small("X", func() -> void:
			Net.stand_up(i)
			main.grab_focus())

	func _small(text: String, press: Callable) -> Button:
		var b := Look.button(text, press)
		b.add_theme_font_size_override("font_size", 23)
		for s: String in ["normal", "hover", "focus", "pressed"]:
			var box: StyleBoxFlat = Look.slab(Look.GLASS_LIGHT, Look.PINK, 0.0) if s == "normal" else LobbyScreen._flat_lit()
			box.set_content_margin_all(2)
			box.border_width_left = 0
			b.add_theme_stylebox_override(s, box)
		add_child(b)
		return b

	func _swap() -> void:
		if Net.seats[i].kind == Game.Kind.HUMAN:
			Net.make_cpu(i)
		else:
			Net.make_player(i, lobby.leader)
		lobby.press_seat(i)
		main.grab_focus()

	func refresh() -> void:
		var s := Net.seats[i]
		var teams: bool = Net.rules.mode == Game.Mode.TEAMS and s.kind != Game.Kind.EMPTY
		var bot: bool = s.kind == Game.Kind.BOT
		level.visible = bot
		level.disabled = not Net.is_host()
		level.text = str((["Veg", "S. Edge", "Sober", "Tipsy", "Drunk", "Slammed", "Blackout", "Liver"] if teams else Game.LEVELS)[s.level]).to_upper()
		gone.visible = s.kind != Game.Kind.EMPTY and (Net.may(i) or Net.is_host())
		team.visible = teams and (Net.may(i) or Net.is_host())
		team.text = "RED" if s.team == 0 else "BLUE"
		var own: bool = s.kind == Game.Kind.HUMAN and Net.is_host() and Net.mine(i)
		swap.visible = own or (bot and Net.is_host() and Net.seat_of(lobby.leader) < 0)
		swap.text = ("CPU" if teams else "MAKE CPU") if own else "PLAY"
		var x := 0.0
		var wide := 185.0 - (44.0 if gone.visible else 0.0)
		var parts := int(level.visible) + int(team.visible) + int(own)
		for b: Button in [level, team, swap]:
			if b.visible and (b != swap or own):
				b.add_theme_font_size_override("font_size", Look.fit(b.get_theme_font("font"), b.text, 23, wide / parts - 12))
				Look.place(b, x, 150, wide / parts - 4, 36)
				x += wide / parts
		if not own: # The person at this PC sits down here instead.
			Look.place(swap, 5, 72, 60, 34)
		Look.place(gone, 145, 150, 40, 36)
		main.queue_redraw()

	func pop() -> void:
		_pop = 1.0

	func _process(dt: float) -> void:
		if _pop > 0.0:
			_pop = maxf(_pop - dt * 5.0, 0.0)
			main.position.y = -12.0 * sin(_pop * PI)
			main.queue_redraw()

	func _draw_main() -> void:
		var s := Net.seats[i]
		var on := main.has_focus()
		var r := Rect2(Vector2.ZERO, main.size)
		if on:
			main.draw_style_box(LobbyScreen._flat_lit(), r.grow(3))
		if s.kind == Game.Kind.EMPTY:
			main.draw_rect(r, Color(0.05, 0.025, 0.06, 0.88))
			main.draw_rect(r.grow(-2), Color(Look.CREAM, 0.16), false, 2.0)
			var host := Net.is_host()
			Look.write(main, Type.bold(), Vector2(8, 74), "+ BOT" if host else "FREE", 38, Look.AMBER if on and host else Look.DIM, 169, HORIZONTAL_ALIGNMENT_CENTER)
			Look.write(main, Type.semi(), Vector2(8, 108), "or A to sit down", 23, Color(Look.DIM, 0.5), 169, HORIZONTAL_ALIGNMENT_CENTER)
			return
		var c := LobbyScreen.seat_color(i)
		var human: bool = s.kind == Game.Kind.HUMAN
		var d := Game.def(s.fighter) if s.fighter != "random" else null
		main.draw_rect(r, Color("150a1a"))
		main.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(r.size.x, 0), r.size, Vector2(0, r.size.y)]),
			PackedColorArray([Color(c, 0.6), Color(c, 0.35), Color(c, 0.05), Color(c, 0.12)]))
		var pic := Look.face(s.fighter)
		if pic:
			main.draw_texture_rect_region(pic, Rect2(62, 32, 123, 114), Rect2(0, pic.get_height() * 0.23, pic.get_width(), pic.get_width() * 114.0 / 123.0))
		else:
			Look.write(main, Type.sign(), Vector2(62, 116), "?" if d == null else d.name.left(1), 74, Color(1, 1, 1, 0.55), 123, HORIZONTAL_ALIGNMENT_CENTER)
		main.draw_rect(Rect2(0, 0, r.size.x, 32), c)
		Look.write(main, Type.bold(), Vector2(8, 25), "%d  %s" % [i + 1, s.name if human else "BOT"], 26, Look.INK, 168)
		var how := "BOT"
		if human:
			how = ("KEYS" if s.device == Pad.KBM else "PAD %d" % (s.device + 1)) if s.peer == Net.me() else "ONLINE"
			main.draw_string(Type.bold(), Vector2(9, 62), how, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, c.lightened(0.5))
		if s.kit == 1 and Game.KITS.has(s.fighter):
			main.draw_string(Type.bold(), Vector2(9, 112), "SET 2", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Look.AMBER)
		main.draw_rect(Rect2(0, 114, r.size.x, 32), Color(0, 0, 0, 0.55))
		Look.write(main, Type.bold(), Vector2(8, 138), d.name if d else ("Random" if s.picked or not human else "No fighter yet"), 26, Look.CREAM, 168)
		if human:
			var done := lobby.locked(i)
			main.draw_rect(Rect2(0, 80, r.size.x, 34), Color("3fdc7f") if done else Color(0.04, 0.02, 0.05, 0.85))
			Look.write(main, Type.bold(), Vector2(8, 106), "READY" if done else ("%s: READY UP" % ("SPACE" if s.device == Pad.KBM else "A") if lobby.chooses(i) else ("NOT READY" if s.picked else "CHOOSING")), 27, Look.INK if done else Look.AMBER, 169, HORIZONTAL_ALIGNMENT_CENTER)
		if lobby.picked == i and Net.may(i):
			main.draw_rect(r.grow(-2), Look.CREAM, false, 4.0)


class MapCard:
	extends Control

	var id := ""

	func show_map(id_: String) -> void:
		if id != id_:
			id = id_
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("1a0d22"))
		var pic := Look.map_picture(id)
		if pic:
			draw_texture_rect(pic, r, false)
		else:
			Look.write(self, Type.sign(), Vector2(0, 142), "?", 120, Look.TEAL, size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var clear := Color(0.03, 0.01, 0.04, 0.0)
		var full := Color(0.03, 0.01, 0.04, 0.92)
		draw_polygon(PackedVector2Array([Vector2(0, 70), Vector2(size.x, 70), size, Vector2(0, size.y)]), PackedColorArray([clear, clear, full, full]))
		draw_rect(Rect2(0, 0, size.x, 4), Look.PINK)
		Look.write(self, Type.sign(), Vector2(14, size.y - 60), LobbyScreen.map_name(id), 46, Look.CREAM, size.x - 28)
		var info := LobbyScreen.map_info(id)
		draw_multiline_string(Type.semi(), Vector2(14, size.y - 33), info, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 21, 2, Look.DIM)
