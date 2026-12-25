class_name Menus
extends Node
## Starts first and runs everything around the fights: the screens, and one match after another.

var last_device := Pad.KBM ## Who touched something last: that person sits down first.
var arena: Arena
var split: Split
var backdrop: Backdrop

var _under := CanvasLayer.new() ## The match.
var _layer := CanvasLayer.new() ## The menus.
var _root := Control.new()
var _stack: Array[MenuScreen] = []
var _run := 0 ## Counts matches, so a match that was called off stops loading.
var _toast: Label
var _toast_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_under.layer = 1
	_layer.layer = 10
	add_child(_under)
	add_child(_layer)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Look.theme()
	_layer.add_child(_root)
	_toast = Look.label("", 32, Look.CREAM, Type.bold())
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.position.y -= 120
	_toast.add_theme_stylebox_override("normal", Look.slab(Color(0.03, 0.015, 0.04, 0.94), Look.TEAL))
	_toast.visible = false
	_toast.z_index = 50
	_root.add_child(_toast)
	Net.entered.connect(_entered)
	Net.match_starting.connect(_load_match)
	Net.match_ready.connect(_countdown)
	Net.match_ended.connect(_match_ended)
	Net.closed.connect(_closed)
	Net.said.connect(toast)
	Net.steam.asked_to_join.connect(func(lobby: int) -> void: _go_online(func() -> void: Net.join_lobby(lobby)))
	Net.steam.invited.connect(_invited)
	Input.joy_connection_changed.connect(_pad_changed)
	if not Game.args.has("nosteam") and DisplayServer.get_name() != "headless":
		Net.steam.start()
	var wait := LoadingScreen.new()
	wait.word = "LAST CALL"
	open(wait)
	_title.call_deferred()


func _title() -> void:
	for i in 3:
		await get_tree().process_frame
	_need_backdrop()
	home()


func _need_backdrop() -> void:
	if backdrop == null and DisplayServer.get_name() != "headless":
		backdrop = Backdrop.new()
		_root.add_child(backdrop)
		_root.move_child(backdrop, 0)
		var ids := Game.fighters().filter(func(id: String) -> bool: return ResourceLoader.exists("res://assets/fighters/%s.glb" % id))
		ids.shuffle()
		if "jotaro" in ids:
			ids.erase("jotaro")
			ids.push_front("jotaro")
		backdrop.fill("last_call" if "last_call" in Game.maps() else Game.maps()[0], ids)
	Sfx.music("menu")


# --- Screens ---------------------------------------------------------------------------------------------------------

func top() -> MenuScreen:
	return _stack.back() if not _stack.is_empty() else null


func open(s: MenuScreen) -> void:
	if top():
		top().keep_focus()
		top().visible = false
	_stack.append(s)
	s.menus = self
	_root.add_child(s)
	_root.move_child(_toast, -1)
	s.build()
	_settle()


func back() -> void:
	if _stack.size() < 2:
		return
	Sfx.ui("ui_back")
	_stack.pop_back().queue_free()
	top().visible = true
	_settle()


func home() -> void:
	_close_all()
	open(TitleScreen.new())


func _close_all() -> void:
	for s in _stack:
		s.visible = false
		s.queue_free()
	_stack.clear()


func _settle() -> void:
	if backdrop:
		backdrop.calm(top().calm)
	top().take_focus.call_deferred()


func toast(text: String) -> void:
	_toast.text = text
	_toast.visible = text != ""
	_toast.reset_size()
	_toast_t = 4.5


## A question or a message on top of everything. answers: [[text, callable], ...]
func ask(title: String, text: String, answers: Array) -> void:
	open(AskScreen.make(title, text, answers))


func _process(dt: float) -> void:
	if _toast.visible:
		_toast_t -= dt
		_toast.modulate.a = clampf(_toast_t * 2.0, 0.0, 1.0)
		_toast.visible = _toast_t > 0.0


func _input(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventMouseButton:
		last_device = Pad.KBM
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.6):
		last_device = e.device
	if _fighting():
		var pause: bool = e.is_action_pressed(&"ui_cancel") and e is InputEventKey or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START)
		if pause:
			get_viewport().set_input_as_handled()
			_pause()


func _unhandled_input(e: InputEvent) -> void:
	if top() and Look.pushed(e, &"ui_cancel") and not e.is_echo():
		get_viewport().set_input_as_handled()
		top().back()
	elif top() and get_viewport().gui_get_focus_owner() == null:
		for a: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]:
			if Look.pushed(e, a):
				top().take_focus()


# --- Sitting down ----------------------------------------------------------------------------------------------------

func play_here() -> void:
	_sit_alone()
	open(LobbyScreen.make("PLAY"))


func versus_cpu() -> void:
	_sit_alone()
	for i in 3:
		Net.add_bot(i + 1)
	open(LobbyScreen.make("VERSUS CPU"))


func _sit_alone() -> void:
	Net.leave()
	Net.clear_table()
	Net.sit(last_device)


## From an invite: drops whatever is going on.
func _go_online(join: Callable) -> void:
	_stop_match()
	_need_backdrop()
	home()
	open(OnlineScreen.new())
	Net.my_devices = [last_device]
	join.call()


func _entered() -> void:
	if Net.is_host():
		Net.clear_table()
		Net.sit(last_device)
	while _stack.size() > 1 and not top() is OnlineScreen:
		_stack.pop_back().queue_free()
	open(LobbyScreen.make("ONLINE"))


func _closed(text: String) -> void:
	_stop_match()
	_need_backdrop()
	home()
	open(OnlineScreen.new())
	ask("NO CONNECTION", text, [["OK", back]])
	Sfx.ui("ui_error")


func _invited(who: String, lobby: int) -> void:
	Sfx.ui("ui_confirm")
	if arena or top() is AskScreen:
		toast("%s invites you to their table. Find them under Online." % who)
	else:
		ask("INVITATION", "%s wants you at their table." % who, [["JOIN", func() -> void: _go_online(func() -> void: Net.join_lobby(lobby))], ["NOT NOW", back]])


func leave_table() -> void:
	Net.leave()
	Net.clear_table()
	home()


# --- Matches ---------------------------------------------------------------------------------------------------------

func _load_match() -> void:
	_stop_match()
	_run += 1
	var run := _run
	_close_all()
	var wait := LoadingScreen.new()
	wait.word = "POURING..."
	open(wait)
	if backdrop:
		backdrop.queue_free()
		backdrop = null
	Sfx.music("")
	await get_tree().process_frame
	await get_tree().process_frame
	# The big files come in on the side, so the picture keeps moving and the connection stays alive.
	var files := {}
	for s in Game.seats:
		var path := "res://assets/fighters/%s.glb" % s.fighter
		if ResourceLoader.exists(path) and not files.has(path):
			files[path] = null
			ResourceLoader.load_threaded_request(path)
	for path: String in files:
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			files[path] = ResourceLoader.load_threaded_get(path)
	if run != _run or not Net.playing:
		return
	arena = Arena.new()
	get_parent().add_child(arena)
	arena.setup()
	arena.finished.connect(_over)
	split = Split.new()
	split.process_mode = Node.PROCESS_MODE_PAUSABLE
	_under.add_child(split)
	split.setup(arena)
	# A few frames behind the curtain, so shaders are ready before the bell.
	for i in 8:
		await get_tree().process_frame
	if run != _run or not Net.playing:
		return
	if Game.args.has("slow"): # tools/check/net.sh late
		await get_tree().create_timer(float(Game.args.slow)).timeout
	wait.say("WAITING FOR THE OTHERS..." if not Net.alone() else "")
	Net.loaded()


func _countdown() -> void:
	var run := _run
	_close_all()
	for n: int in [3, 2, 1]:
		if run != _run or arena == null:
			return
		arena.announced.emit(str(n), Look.CREAM)
		Sfx.ui("announcer/" + ["one", "two", "three"][n - 1])
		await get_tree().create_timer(0.85, false).timeout
	if run == _run and arena and Net.is_host():
		arena.begin.rpc()


func _fighting() -> bool:
	return arena != null and _stack.is_empty() and arena.phase != Arena.Phase.OVER


func _pause() -> void:
	get_tree().paused = Net.alone()
	split.paused = true
	open(PauseScreen.new())


func resume() -> void:
	get_tree().paused = false
	_close_all()
	if split:
		split.paused = false


func _over(results: Array) -> void:
	var run := _run
	if not _stack.is_empty():
		resume()
	split.over = true
	Sfx.music("")
	await get_tree().create_timer(2.6).timeout
	if run != _run or arena == null:
		return
	split.visible = false
	open(ResultsScreen.make(results))
	Sfx.music("menu")


func again() -> void:
	Net.again()


func _match_ended() -> void:
	_stop_match()
	_close_all()
	_need_backdrop()
	open(TitleScreen.new())
	open(LobbyScreen.make("PLAY" if Net.alone() else "ONLINE"))


func _stop_match() -> void:
	_run += 1
	get_tree().paused = false
	if split:
		_under.remove_child(split)
		split.queue_free()
		split = null
	if arena:
		# Out of the tree at once: the next one needs its name.
		arena.get_parent().remove_child(arena)
		arena.queue_free()
		arena = null


func _pad_changed(device: int, on: bool) -> void:
	if not on and _fighting() and split.people.any(func(f: Fighter) -> bool: return f and f.pad and f.pad.device == device):
		_pause()
		toast("A controller was unplugged.")


func quit_match() -> void:
	_stop_match()
	_need_backdrop()
	leave_table()
