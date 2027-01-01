extends Node
## The jukebox in the bar: who opens it and who doesn't, choosing with real key, mouse and pad events, and every song on the list. Prints OK or BAD.
##   godot --headless --path . --fixed-fps 60 res://tools/check/jukebox.tscn -- --nosteam --menus [--part=list|two|1|2|3|4|5]   (the parts can run side by side)
##   in a window with --windowed --shy --out=folder: pictures, alone and with two people on this PC

const SPOT := Vector3(-4.6, 0.1, 16.1) ## Right in front of it.

var menus: Menus
var arena: Arena
var f: Fighter
var bad := 0
var roll := 100 ## Every use of a move has a number of its own.


func say(what: String, good: bool, more: Variant = "") -> void:
	bad += int(not good)
	print("%s  %s  %s" % ["OK " if good else "BAD", what, more])


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
	await get_tree().process_frame


func menu(i := 0) -> JukeboxMenu:
	var m: Variant = menus.split.views[i].jukebox
	return m if is_instance_valid(m) else null


func fight(ids: Array, people := 1) -> void:
	menus.versus_cpu()
	for i in Net.seats.size():
		Net.seats[i] = Game.seat(Game.Kind.HUMAN if i < people else Game.Kind.BOT, ids[i], {"device": i - 1}) if i < ids.size() else Game.seat(Game.Kind.EMPTY)
	Net.rules.merge({"mode": Game.Mode.BRAWL, "map": "last_call", "minutes": 9999, "drinks": false, "hazards": false}, true)
	Net.start_match()
	while menus.arena == null or not menus.arena.running():
		await get_tree().process_frame
	arena = menus.arena
	for x in arena.fighters:
		x.bot = null
		x.intent.move = Vector3.ZERO # Or they go on walking the way the bot last wanted to.
		x.intent.set_buttons(0)
	f = arena.fighters[0]
	await ticks(10)


func stand(who: Fighter, at := SPOT, yaw := PI) -> void:
	who.stop_cast()
	who.state = Fighter.S.FREE
	who.cooldowns.fill(0.0)
	who.health = who.def.max_health()
	who.velocity = Vector3.ZERO
	who.global_position = at
	who.pad.intent.yaw = yaw
	who.pad.intent.pitch = 0.0
	await ticks(20)
	arena._steady.clear()


func hit(who: Fighter, slot := 0) -> void:
	roll += 1
	arena.cast_move.rpc(who.seat, slot, 0, who.global_position, who.pad.intent.yaw, 0.0, -1, roll)
	await ticks(25)


func shut() -> void:
	for i in menus.split.views.size():
		if menu(i):
			menu(i).close()
	await ticks(3)


func key(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await ticks(2)


func mouse(b: MouseButton, at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = b
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await ticks(2)


func pad(b: JoyButton, device := 0) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.device = device
		e.pressed = down
		e.pressure = float(down)
		Input.parse_input_event(e)
		await ticks(2)


func shot(n: String) -> void:
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [Game.args.out, n])


func _ready() -> void:
	menus = Menus.new()
	menus.name = "Menus"
	get_parent().add_child.call_deferred(menus)
	await get_tree().create_timer(1.0).timeout
	if Game.args.has("out"):
		await _pictures()
	else:
		var part: String = Game.args.get("part", "")
		if part in ["", "list"]:
			_list()
			await _opening()
			await _choosing()
		if part in ["", "two"]:
			await _two()
		if part != "list" and part != "two":
			await _everybody(part)
	print("JUKEBOX %d wrong" % bad)
	get_tree().quit()


func _pictures() -> void:
	await fight(["jotaro", "miku"])
	await stand(f, SPOT + Vector3(0, 0, -0.3))
	await shot("room")
	await hit(f)
	await shot("menu")
	menu().step(17)
	await shot("menu_down")
	menu().pick()
	await shot("chosen")
	menus.quit_match()
	await fight(["jotaro", "dedede", "miku"], 2)
	await stand(f, SPOT + Vector3(-0.5, 0, 0))
	await stand(arena.fighters[1], SPOT + Vector3(6, 0, -5))
	await hit(f)
	await shot("split")


func _list() -> void:
	var files := {}
	for t in Tunes.all():
		files[t.file] = true
	var left: Array[String] = []
	var untitled: Array[String] = []
	for e: String in Sfx.index:
		if e.begins_with("music/"):
			for p: String in Sfx.index[e].files:
				var stem := p.get_file().get_basename()
				if not files.has(p) and not stem in Tunes.TWINS and (load("res://assets/audio/" + p) as AudioStream).get_length() >= Tunes.LEAST:
					left.append(p)
				if not Tunes.TITLES.has(stem) and not stem in Tunes.TWINS:
					untitled.append(p)
	say("nothing shorter is, and all are oggs", Tunes.all().all(func(t: Dictionary) -> bool: return t.secs >= Tunes.LEAST and str(t.file).ends_with(".ogg")))
	say("every song of half a minute or more is on the list", left.is_empty() and files.size() == Tunes.all().size(), "%d songs, left out %s" % [files.size(), left])
	say("each has a title", untitled.is_empty(), untitled)


func _opening() -> void:
	await fight(["jotaro", "miku"])
	var v := arena.fighters[1]
	v.global_position = Vector3(12, 0.1, 5)
	say("the bar's own song is on", Sfx.tune == "music/map_last_call_1.ogg", Sfx.tune)
	await stand(f)
	await ticks(30)
	say("standing there opens nothing", menu() == null)
	await hit(f)
	say("hitting it opens the list", menu() != null)
	say("they stand still while they choose", f.pad.blocked)
	await shut()
	say("closed again, they can move", menu() == null and not f.pad.blocked)
	await stand(f, SPOT, 0.0)
	await hit(f)
	say("not with the back to it", menu() == null)
	await stand(f, SPOT + Vector3(0, 0, -2.6))
	await hit(f)
	say("not from three metres off", menu() == null)
	v.global_position = SPOT + Vector3(0.3, 0, 0.45)
	await stand(f, SPOT + Vector3(-0.1, 0, -0.45))
	await hit(f)
	var d := v.global_position - f.global_position
	say("not when somebody is in front of the fist", menu() == null, "%.2v away, %d degrees" % [d, rad_to_deg(f.aim().slide(Vector3.UP).angle_to(d.slide(Vector3.UP)))])
	v.global_position = Vector3(12, 0.1, 5)
	await stand(f, SPOT + Vector3(-0.1, 0, -0.45))
	await hit(f)
	say("nor right after, while the fight is on", menu() == null)
	await ticks(90)
	await stand(f, SPOT + Vector3(-0.1, 0, -0.45))
	await hit(f)
	say("but from the same place once that is over", menu() != null)
	await shut()
	await stand(f)
	await hit(f)
	say("it opens every time", menu() != null)
	arena.report_hit(v, f, {"dmg": 4.0, "knock": 3.0}, Vector3.RIGHT, 0)
	await ticks(3)
	say("being hit closes it", menu() == null and not f.pad.blocked)
	# A computer player hits it.
	await stand(f, Vector3(12, 0.1, 5))
	v.global_position = SPOT
	v.intent.yaw = PI
	await ticks(10)
	arena.cast_move.rpc(1, 0, 0, SPOT, PI, 0.0, -1, 99)
	await ticks(25)
	say("a computer player opens nothing", menu() == null)
	v.global_position = Vector3(12, 0.1, 5)


func _choosing() -> void:
	await stand(f)
	await hit(f)
	var m := menu()
	say("starts at the song that is on", m.tunes[m.at].file == Sfx.tune)
	await key(KEY_S)
	await key(KEY_DOWN)
	await key(KEY_W)
	say("W and S go through the list", m.at == 1, m.at)
	await key(KEY_ENTER)
	await ticks(3)
	say("Enter plays it", Sfx.tune == Tunes.all()[1].file and Sfx._music.playing and menu() == null, Sfx.tune)
	say("the match goes on, not paused", menus.top() == null and not get_tree().paused)
	await stand(f)
	await hit(f)
	await key(KEY_ESCAPE)
	await ticks(3)
	say("Esc only closes the list", menu() == null and menus.top() == null and not f.pad.blocked)
	await key(KEY_ESCAPE)
	say("and pauses the next time", menus.top() is PauseScreen)
	menus.resume()
	await ticks(3)
	await stand(f)
	await hit(f)
	await ticks(30)
	m = menu()
	var l := m._list()
	var to: Transform2D = get_viewport().get_final_transform() * m.get_global_transform_with_canvas()
	await mouse(MOUSE_BUTTON_WHEEL_DOWN, to * l.get_center())
	var want := m.top + 2
	say("the wheel scrolls", m.top == clampi(m.tunes.size() - m._rows(), 0, 3) and m.top > 0, m.top)
	await mouse(MOUSE_BUTTON_LEFT, to * (l.position + Vector2(50, m._u(JukeboxMenu.ROW) * 2.5)))
	await ticks(3)
	say("a click plays what it is on", Sfx.tune == Tunes.all()[want].file and menu() == null, "%s, wanted %s" % [Sfx.tune, Tunes.all()[want].file])
	await ticks(20)
	say("and that click is no attack", f.cast == null and menu() == null and not f.pad.blocked)
	var wrong: Array[String] = []
	for t in Tunes.all():
		arena._ask_tune.rpc_id(1, 0, t.file)
		await ticks(2)
		if Sfx.tune != t.file or not Sfx._music.playing or not Sfx._music.stream.get("loop") or Sfx._music.stream.get_length() < 1.0:
			wrong.append(t.file)
		var shared: AudioStream = Keep.file("res://assets/audio/" + t.file)
		if t.file.contains("ult_") and shared.get("loop"):
			wrong.append("%s loops in the ultimate too" % t.file)
	say("every song plays and goes round", wrong.is_empty(), wrong)
	var before := Sfx.tune
	arena._ask_tune.rpc_id(1, 0, "../../src/main.gd")
	arena._ask_tune.rpc_id(1, 0, "music/nothing.ogg")
	await ticks(2)
	say("nonsense changes nothing", Sfx.tune == before)
	Sfx.step_back(true)
	arena._ask_tune.rpc_id(1, 0, Tunes.all()[0].file)
	await ticks(2)
	say("stays low under an ultimate's own song", Sfx._music.volume_db < -10.0, Sfx._music.volume_db)
	Sfx.step_back(false)
	await ticks(60)
	say("and comes back", Sfx._music.volume_db > -1.0, Sfx._music.volume_db)
	menus.quit_match()
	await ticks(5)
	say("the menu has its own music again", Sfx.tune == "music/menu_1.ogg", Sfx.tune)


## With every fighter's basic attack, whatever it is.
func _everybody(part: String) -> void:
	var no: Array[String] = []
	var ids := Game.all_fighters()
	if part != "": # one of five
		ids = ids.slice(ids.size() * (int(part) - 1) / 5, ids.size() * int(part) / 5)
	if Game.args.has("only"):
		ids.assign(str(Game.args.only).split(","))
	for i in range(0, ids.size(), 4): # Few at a time: this map is slow with many.
		var some := ids.slice(i, i + 4)
		await fight(some if some.size() > 1 else some + ["miku"]) # Nobody fights alone.
		for n in some.size():
			var who := arena.fighters[n]
			for x in arena.fighters:
				x.global_position = Vector3(-14 + x.seat * 3.5, 0.1, -14)
			if who.pad == null:
				who.pad = Pad.new(5)
			var got := [false]
			var see := func(w: Fighter) -> void: got[0] = got[0] or w == who
			arena.at_jukebox.connect(see)
			await stand(who)
			await hit(who)
			arena.at_jukebox.disconnect(see)
			await shut()
			who.stop_cast()
			print("    %s %s" % [some[n], got[0]])
			if not got[0]:
				no.append(some[n])
			if who != f:
				who.pad = null
		menus.quit_match()
		await ticks(3)
	say("all %d fighters can open it" % ids.size(), no.is_empty(), no)


func _two() -> void:
	await fight(["jotaro", "miku"], 2)
	var b := arena.fighters[1]
	await stand(f, SPOT + Vector3(-0.6, 0, 0))
	await stand(b, SPOT + Vector3(0.6, 0, -0.1))
	b.global_position = Vector3(12, 0.1, 5)
	await ticks(3)
	await hit(f)
	say("in split screen only in the picture of whoever hit it", menu(0) != null and menu(1) == null and not b.pad.blocked)
	b.global_position = SPOT + Vector3(0.7, 0, 0)
	b.pad.intent.yaw = PI
	await ticks(4)
	arena.at_jukebox.emit(b)
	await ticks(3)
	say("two can choose at once", menu(0) != null and menu(1) != null)
	var was := menu(0).at
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	say("a pad only moves its own list", menu(0).at == was and menu(1).at != was, [menu(0).at, menu(1).at])
	var want: String = Tunes.all()[menu(1).at].file
	await pad(JOY_BUTTON_A)
	say("A plays it, the other list stays open", Sfx.tune == want and menu(0) != null and menu(1) == null, Sfx.tune)
	await pad(JOY_BUTTON_START)
	say("Start still pauses for the other one", menus.top() is PauseScreen)
