extends Node
## Walks through every menu and takes pictures:  -- --windowed --nosteam --shy --menus --out=folder
##   --only=pick --pick=id  the character select with this one chosen    --only=title,lobby,...  just these    --fighter=id  who is on the results screen    --views=2,3,4  a match with that many people on this PC instead


var menus: Menus


func _ready() -> void:
	menus = Menus.new()
	menus.name = "Menus"
	get_parent().add_child.call_deferred(menus)
	await get_tree().create_timer(2.5).timeout
	if Game.args.has("pauses"):
		await _pauses()
	elif Game.args.has("views"):
		for n in str(Game.args.views).split(","):
			await _views(int(n))
	else:
		await _screens()
	get_tree().quit()


func _want(n: String) -> bool:
	return not Game.args.has("only") or n in str(Game.args.only).split(",")


func _shot(n: String, wait := 0.7) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [Game.args.get("out", "user://"), n]
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", path, " fps ", Engine.get_frames_per_second())


func _screens() -> void:
	var ids := Game.fighters()
	if _want("title"):
		await _shot("title", 1.0)
	if Game.args.has("fronts"): # Everybody once in front of the main menu:  --only=none --fronts=0,2 for the first half of them
		var part := str(Game.args.fronts).split(",")
		for i in range(int(part[0]), ids.size(), int(part[1])):
			menus.backdrop.free()
			menus.backdrop = Backdrop.new()
			menus._root.add_child(menus.backdrop)
			menus._root.move_child(menus.backdrop, 0)
			menus.backdrop.fill("last_call", [ids[i], ids[(i + 5) % ids.size()], ids[(i + 11) % ids.size()], ids[(i + 17) % ids.size()]])
			await _shot("front_" + ids[i], 0.5)
	if _want("koishi"): # Her new moves, and nothing to switch to the old ones.
		menus.versus_cpu()
		var k := menus.top() as LobbyScreen
		k._choose("koishi")
		k.look_at_fighter("koishi")
		await _shot("koishi", 1.4)
		k.switch_kit(k.picked)
		await get_tree().create_timer(0.2).timeout
		print("KOISHI switch shown: ", k._kit.visible, "  kit ", Net.seats[k.picked].kit, "  plays ", Game.def("koishi").get_script().resource_path, "  old ones kept ", Game.def("koishi", 1).get_script().resource_path)
		menus.leave_table()
	if Game.args.has("pick"):
		menus.versus_cpu()
		var t := menus.top() as LobbyScreen
		await get_tree().create_timer(0.5).timeout
		t._choose(str(Game.args.pick))
		t.look_at_fighter(str(Game.args.pick))
		await _shot("pick_" + str(Game.args.pick), 1.6)
		menus.leave_table()
	if _want("patch"):
		menus.open(PatchScreen.new())
		var p := menus.top() as PatchScreen
		for i in PatchNotes.BUILDS.size():
			p._tabs[i].grab_focus()
			await _shot("patch_%d" % i, 0.4)
		p._tabs[0].grab_focus()
		await get_tree().process_frame
		p._scroll.grab_focus()
		Input.action_press("ui_down")
		await get_tree().create_timer(0.6).timeout
		Input.action_release("ui_down")
		await _shot("patch_down", 0.2)
		print("PATCH scrolled to ", p._scroll.scroll_vertical, ", focus on the text: ", p._scroll.has_focus(), ", picked ", p.picked)
		menus.back()
	if _want("options"):
		menus.open(OptionsScreen.new())
		await _shot("options")
		menus.back()
	if _want("help"):
		menus.open(HelpScreen.new())
		await _shot("help")
		menus.back()
	if _want("online"):
		menus.open(OnlineScreen.new())
		Net.steam.found = {5: {"lobby": 5, "who": "A friend", "version": Net.version(), "state": "table", "people": "3"}, 6: {"lobby": 6, "who": "Another friend", "version": Net.version(), "state": "match", "people": "2"},
			7: {"lobby": 7, "who": "Third friend", "version": "0.0", "state": "table", "people": "1"}}
		(menus.top() as OnlineScreen)._refresh()
		await _shot("online")
		menus.back()
	if _want("lobby"):
		menus.versus_cpu()
		if Game.args.has("map"):
			Net.set_rule("map", Game.args.map)
		await _shot("lobby_cpu", 0.4)
		Net.choose(0, ids[1])
		(menus.top() as LobbyScreen).look_at_fighter(ids[1])
		Net.sit(0, ids[3])
		Net.sit(1, ids[4])
		Net.set_rule("mode", Game.Mode.TEAMS)
		await _shot("lobby_full", 1.4)
		menus.leave_table()
	if _want("kit") and Game.KITS.has("koishi"): # The switch between a fighter's two sets of moves.
		menus.versus_cpu()
		var l := menus.top() as LobbyScreen
		l._choose("koishi")
		l.look_at_fighter("koishi")
		await _shot("kit_0", 1.4)
		l._kit.pressed.emit()
		print("KIT ", Net.seats[l.picked].kit, "  ", l._moves.map(func(m: Label) -> String: return m.text))
		await _shot("kit_1", 0.5)
		var from: Control = l._tiles[0]
		print("KIT left of the first fighter: ", from.find_valid_focus_neighbor(SIDE_LEFT) == l._kit)
		l._choose("miku")
		print("KIT switch shown for somebody with one set: ", l._kit.visible)
		l._choose("koishi")
		Net.start_match()
		while not Net.fighting:
			await get_tree().process_frame
		var who := menus.arena.fighters.filter(func(f: Fighter) -> bool: return f.pad != null)[0] as Fighter
		print("KIT in the match: ", who.def.id, ", ", who.def.special.name)
		await _shot("kit_match", 1.0)
		menus.leave_table()
	if _want("ask"):
		menus.ask("NO CONNECTION", "The host has left, so the table is closed.", [["OK", menus.back]])
		await _shot("ask")
		menus.back()
	if _want("results"):
		menus.versus_cpu()
		Net.choose(0, str(Game.args.get("fighter", ids[0])))
		Net.start_match()
		while not Net.fighting:
			await get_tree().process_frame
		await _shot("countdown", 0.3)
		await get_tree().create_timer(4.0).timeout
		menus._pause(Pad.KBM)
		await _shot("pause", 0.3)
		menus.resume()
		menus.arena.scores.assign([5, 3, 2, 1])
		menus.arena._finish()
		await _shot("results", 4.2)


## --pauses: three people on this PC; the second controller pauses, then the keyboard, then the first controller.
func _pauses() -> void:
	Net.clear_table()
	for i in 3:
		Net.sit(i - 1, ["epic_gamer", "foxtrot", "suika"][i])
	Net.start_match()
	while not Net.fighting:
		await get_tree().process_frame
	await get_tree().create_timer(5.0).timeout
	var a := menus.arena.fighters
	var s := a[2]
	s.begin_dodge(Vector3.FORWARD)
	a[0].begin_dodge(Vector3.FORWARD)
	a[1].begin_dodge(Vector3.FORWARD)
	await _shot("dash", 0.13)
	for device: int in [1, Pad.KBM, 0]:
		var e: InputEvent
		if device == Pad.KBM:
			e = InputEventKey.new()
			e.keycode = KEY_ESCAPE
			e.physical_keycode = KEY_ESCAPE
		else:
			e = InputEventJoypadButton.new()
			e.device = device
			e.button_index = JOY_BUTTON_START
		e.pressed = true
		Input.parse_input_event(e)
		await get_tree().create_timer(0.3).timeout
		var top := menus.top() as PauseScreen
		print("PAUSED by %d: %s" % [device, top.who.def.name if top else "nothing"])
		await _shot("pause_%d" % device, 0.3)
		menus.resume()
		await get_tree().create_timer(0.3).timeout


func _views(n: int) -> void:
	Net.clear_table()
	var ids: PackedStringArray = str(Game.args.get("seats", "jotaro,harambe,holler,kernel")).split(",")
	for i in n:
		Net.sit(i - 1, ids[i % ids.size()])
	for i in range(n, 8):
		Net.add_bot(i, ids[i % ids.size()])
	if Game.args.has("map"):
		Net.set_rule("map", Game.args.map)
	Net.start_match()
	while not Net.fighting:
		await get_tree().process_frame
	for f in menus.arena.fighters:
		if f.pad:
			f.bot = Bot.new(f, 1)
			f.pad = null
	await _shot("views_%d" % n, 9.0)
	for v in menus.split.views:
		RenderingServer.viewport_set_measure_render_time(v.port.get_viewport_rid(), true)
	var frames := Engine.get_frames_drawn()
	var t := Time.get_ticks_msec()
	await get_tree().create_timer(3.0).timeout
	print("VIEWS %d average fps %.1f, 3D scale %.2f" % [n, (Engine.get_frames_drawn() - frames) * 1000.0 / (Time.get_ticks_msec() - t), menus.split._scale_3d])
	for v in menus.split.views:
		var id := v.port.get_viewport_rid()
		print("  view: gpu %.1f ms, cpu %.1f ms, objects %d, draw calls %d" % [RenderingServer.viewport_get_measured_render_time_gpu(id), RenderingServer.viewport_get_measured_render_time_cpu(id),
			v.port.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME), v.port.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	print("  scripts %.1f ms, physics %.1f ms" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
	if Game.args.has("toggle"):
		await _toggle()
	if Game.args.has("profile"):
		await _profile()
	Net.end_match()
	await get_tree().create_timer(1.0).timeout


## --profile: what one call of each busy function costs, in microseconds.
func _profile() -> void:
	var a := menus.arena
	await get_tree().physics_frame
	var f := a.fighters[3]
	var v := menus.split.views[0]
	var time := func(what: String, times_a_second: float, job: Callable) -> void:
		var t := Time.get_ticks_usec()
		for i in 60:
			job.call()
		var us := (Time.get_ticks_usec() - t) / 60.0
		print("  %-34s %7.0f us  = %.1f ms a second" % [what, us, us * times_a_second / 1000.0])
	time.call("aimed_at (8 x 60)", 480.0, func() -> void: a.aimed_at(f))
	time.call("bot think (8 x 60)", 480.0, func() -> void: f.bot.think(1.0 / 60.0))
	time.call("body animate (8 x 60)", 480.0, func() -> void: f.body.animate(1.0 / 60.0, Vector3(6, 0, 0), "ground", 0.0))
	time.call("body fade", 480.0, func() -> void: f.body.fade(0.0))
	time.call("fighter tick (8 x 60)", 480.0, func() -> void: f._physics_process(1.0 / 60.0))
	time.call("  _timers", 480.0, func() -> void: f._timers(0.0))
	time.call("  _own_tick", 480.0, func() -> void: f._own_tick(1.0 / 60.0))
	time.call("  _show", 480.0, func() -> void: f._show(1.0 / 60.0))
	time.call("  _remember_buttons", 480.0, func() -> void: f._remember_buttons(0.0))
	time.call("def tick", 480.0, func() -> void: f.def.tick(f, 1.0 / 60.0))
	time.call("map tick", 60.0, func() -> void: a.map.tick(1.0 / 60.0))
	time.call("path", 16.0, func() -> void: a.path(f.global_position, a.fighters[0].global_position))
	time.call("move and slide", 480.0, func() -> void: f.move_and_slide())
	time.call("view process (per view 60)", 60.0, func() -> void: v._process(0.0))
	time.call("arena tick", 60.0, func() -> void: a._physics_process(0.0))
	time.call("poser", 480.0, func() -> void:
		if f.body.poser:
			f.body.poser.apply(f.body.now))
	var h := v.hud
	h.set_process(false)
	var parts := func() -> void:
		for part: String in ["_names", "_reticle", "_words"]:
			var t := Time.get_ticks_usec()
			for i in 10:
				h.callv(part, [])
			print("  interface %-24s %7.0f us" % [part, (Time.get_ticks_usec() - t) / 10.0])
	h.draw.connect(parts, CONNECT_ONE_SHOT)
	h.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	print("  nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))


## --toggle: frame rates with parts of the game switched off, to find out what a frame is spent on.
func _toggle() -> void:
	var a := menus.arena
	var rate := func(what: String) -> void:
		await get_tree().create_timer(0.4).timeout
		var n := Engine.get_frames_drawn()
		var t := Time.get_ticks_usec()
		await get_tree().create_timer(1.6).timeout
		print("  %-26s %.1f ms a frame" % [what, (Time.get_ticks_usec() - t) / 1000.0 / (Engine.get_frames_drawn() - n)])
	await rate.call("everything")
	menus.split.set_process(false)
	await rate.call("split script off")
	for v in menus.split.views:
		v.hud.visible = false
	await rate.call("no interface")
	for f in a.fighters:
		f.visible = false
	await rate.call("+ no fighters")
	a.map.visible = false
	await rate.call("+ no map")
	a.map.visible = true
	a.process_mode = Node.PROCESS_MODE_DISABLED
	await rate.call("map only, match frozen")
	for l: Light3D in a.map.find_children("*", "Light3D", true, false):
		l.shadow_enabled = false
	await rate.call("+ no shadows")
	a.map.visible = false
	await rate.call("+ no map")
	menus.split.visible = false
	await rate.call("+ no views")
	menus.split.visible = true
	menus.split.set_process(true)
	a.process_mode = Node.PROCESS_MODE_INHERIT
