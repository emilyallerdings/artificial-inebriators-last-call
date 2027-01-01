extends Node
## Picking and getting ready in the character select: nobody can start before everybody is ready. Prints OK or BAD.
##   godot --headless --path . res://tools/check/ready.tscn -- --nosteam --menus
##   two machines: the same twice, with --local --port=N and --host or --join=127.0.0.1
##   --out=folder: pictures (without --headless, with --windowed --shy)

var menus: Menus
var bad := 0


func _ready() -> void:
	menus = Menus.new()
	menus.name = "Menus"
	get_parent().add_child.call_deferred(menus)
	await get_tree().create_timer(1.0).timeout
	if Game.args.has("host"):
		await _host()
	elif Game.args.has("join"):
		await _join()
	else:
		await _here()
	print("READY %d wrong" % bad)
	get_tree().quit(int(bad > 0))


func _say(what: String, good: bool, more := "") -> void:
	bad += int(not good)
	print("%s  %s  %s" % ["OK " if good else "BAD", what, more])


func _table() -> LobbyScreen:
	return menus.top() as LobbyScreen


func _wait(what: String, until: Callable, secs := 25.0) -> void:
	var t := Time.get_ticks_msec()
	while not until.call() and Time.get_ticks_msec() - t < secs * 1000.0:
		await get_tree().process_frame
	_say(what, until.call())


func _shot(n: String) -> void:
	if not Game.args.has("out"):
		return
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [Game.args.out, n])


func _pad(device: int, button: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().process_frame


func _here() -> void:
	menus.versus_cpu()
	await get_tree().process_frame
	var l := _table()
	_say("nobody picked at first", not Net.seats[0].picked and not Net.seats[0].ready)
	await _shot("1_nobody")
	l.toggle_ready()
	_say("not ready without a fighter", not Net.seats[0].ready)
	l._start()
	_say("no start before a pick", not Net.playing)
	l._choose("vergil")
	_say("picked, not ready", Net.seats[0].picked and not Net.seats[0].ready)
	l._start()
	_say("no start before ready", not Net.playing)
	await _shot("2_picked")
	l._ready_up.pressed.emit()
	_say("ready", Net.seats[0].ready and l._ready_up.text == "UNREADY")
	l._choose("kled")
	Net.choose(0, "kled")
	_say("locked in", Net.seats[0].fighter == "vergil")
	l._ready_up.pressed.emit()
	l._choose("kled")
	_say("unready, can change", Net.seats[0].fighter == "kled" and not Net.seats[0].ready)
	l._ready_up.pressed.emit()
	# Somebody else at this PC.
	await _pad(3, JOY_BUTTON_A)
	var two := Net.seat_of(3)
	_say("a pad sits down, not ready", two > 0 and not Net.seats[two].ready)
	l._start()
	_say("waits for the pad", not Net.playing)
	await _pad(3, JOY_BUTTON_DPAD_LEFT)
	await _pad(3, JOY_BUTTON_A)
	var who: String = Net.seats[two].fighter
	_say("the pad is ready", Net.seats[two].ready and who != "random", who)
	await _pad(3, JOY_BUTTON_DPAD_LEFT)
	_say("and locked in", Net.seats[two].fighter == who)
	await _pad(3, JOY_BUTTON_B)
	_say("B: unready, still sitting", Net.seat_of(3) == two and not Net.seats[two].ready)
	await _pad(3, JOY_BUTTON_A)
	await _shot("3_ready")
	l._start()
	_say("everybody ready: it starts", Net.playing)
	await _wait("fighting", func() -> bool: return Net.fighting)
	Net.again()
	_say("AGAIN asks nobody", Net.playing)
	await _wait("fighting again", func() -> bool: return Net.fighting)
	Net.end_match()
	await get_tree().process_frame
	_say("CHANGE: nobody ready, same fighters", Net.unready() == ([0, two] as Array[int]) and Net.seats[0].fighter == "kled" and Net.seats[two].fighter == who and Net.seats[0].picked)
	_say("looks at the last fighter", _table().looking == "kled", _table().looking)
	_table()._start()
	_say("no start until ready again", not Net.playing)
	await _shot("4_change")
	menus.leave_table()


func _host() -> void:
	Net.open_lan()
	await _wait("the other one sits down", func() -> bool: return Net._people() == 2)
	var l := _table()
	l._choose("jotaro")
	l.toggle_ready()
	l._start()
	_say("waits for the other machine", not Net.playing)
	Net.set_ready(1, true)
	_say("the host can't say it for them", not Net.seats[1].ready)
	await _wait("they are ready", func() -> bool: return Net.seats[1].ready)
	await _wait("they are not any more", func() -> bool: return not Net.seats[1].ready)
	l._start()
	_say("waits again", not Net.playing)
	await _wait("they are ready with somebody else", func() -> bool: return Net.seats[1].ready and Net.seats[1].fighter == "kled")
	l._start()
	await _wait("fighting", func() -> bool: return Net.fighting)
	await get_tree().create_timer(1.0).timeout
	Net.end_match()
	_say("both unready", Net.unready().size() == 2)
	await get_tree().create_timer(3.0).timeout


func _join() -> void:
	await get_tree().create_timer(1.0).timeout
	Net.join_address("%s:%d" % [Game.args.join, int(Game.args.port)])
	await _wait("at the table", func() -> bool: return Net.seat_of(Pad.KBM) > 0 and menus.top() is LobbyScreen)
	var l := _table()
	var me := Net.seat_of(Pad.KBM)
	_say("nothing picked", not Net.seats[me].picked)
	await _wait("sees the host get ready", func() -> bool: return Net.seats[0].ready)
	await get_tree().create_timer(1.0).timeout
	l._choose("vergil")
	await _wait("picked", func() -> bool: return Net.seats[me].picked)
	l.toggle_ready()
	await _wait("ready, and the button says so", func() -> bool: return Net.seats[me].ready and l._ready_up.text == "UNREADY")
	await get_tree().create_timer(1.0).timeout
	l.toggle_ready()
	await _wait("unready", func() -> bool: return not Net.seats[me].ready)
	await get_tree().create_timer(1.0).timeout
	l._choose("kled")
	await _wait("picked another", func() -> bool: return Net.seats[me].fighter == "kled")
	l.toggle_ready()
	await _wait("fighting", func() -> bool: return Net.fighting)
	await _wait("back at the table", func() -> bool: return not Net.playing and menus.top() is LobbyScreen)
	await get_tree().create_timer(0.5).timeout
	_say("unready, still on the last fighter", not Net.seats[me].ready and Net.seats[me].fighter == "kled" and _table().looking == "kled" and _table()._ready_up.text == "READY UP")
