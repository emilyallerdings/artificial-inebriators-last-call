class_name Split
extends Control
## The match on screen: one view per person at this PC (one to four), or one following the fight if only bots play here.
## Holds the mouse for whoever plays with it, and lowers the picture quality as views are added.

const GAP := 4.0
const LINE := Color("140a18")

var arena: Arena
var views: Array[View] = []
var people: Array[Fighter] = [] ## Who each view belongs to (null: just watching).
var paused := false:
	set(v):
		paused = v
		_hold_mouse()
var over := false
var demo := false ## Nobody asked for this match: looks at everybody in turn, and leaves the mouse alone.

var _cells: Array[Control] = []
var _scale_3d := 1.0
var _slow := 0.0
var _warm := 3.0
var _dead_for := {}
var _swap := 0.0
var _turn := 0.0
var _letting_go := {} ## Whoever just left the jukebox -> for how long they are still waited for. See _hands_free.


func setup(arena_: Arena) -> void:
	arena = arena_
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in arena.fighters.size():
		var s: Dictionary = Game.seats[i]
		if s.kind == Game.Kind.HUMAN and s.peer == multiplayer.get_unique_id():
			people.append(arena.fighters[i])
	if people.is_empty():
		people.append(null)
	for i in people.size():
		var cell := Control.new()
		cell.clip_contents = true
		cell.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(cell)
		_cells.append(cell)
		var v := View.new()
		cell.add_child(v)
		v.setup(arena, people[i] if people[i] else arena.fighters[0])
		v.own = people[i]
		views.append(v)
	if people.size() == 3:
		var board := ScoreBoard.new()
		add_child(board)
		board.setup(arena)
		_cells.append(board)
	get_viewport().disable_3d = true
	_quality()
	resized.connect(_layout)
	_layout()
	_hold_mouse()
	arena.at_jukebox.connect(_jukebox)
	arena.finished.connect(func(_r: Array) -> void:
		over = true
		_hold_mouse())


func _exit_tree() -> void:
	get_viewport().disable_3d = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _layout() -> void:
	var n := _cells.size()
	var cols := 1 if n == 1 else 2
	var rows := 1 if n <= 2 else 2
	var w := (size.x - GAP * (cols - 1)) / cols
	var h := (size.y - GAP * (rows - 1)) / rows
	# The interface is laid out in 1080p units; the picture inside is drawn in the screen's own pixels.
	var k := maxf(get_viewport().get_screen_transform().get_scale().x, 0.1)
	for i in n:
		_cells[i].position = Vector2((i % cols) * (w + GAP), (i / cols) * (h + GAP))
		_cells[i].size = Vector2(w, h)
		if i < views.size():
			views[i].scale = Vector2.ONE / k
			views[i].size = Vector2(w, h) * k
			views[i].hud.set_deferred(&"size", views[i].size)


# --- Quality ---------------------------------------------------------------------------------------------------------

func _quality() -> void:
	var n := views.size()
	var q := int(Game.settings.quality)
	_scale_3d = [[0.67, 0.6, 0.55, 0.5], [0.85, 0.77, 0.67, 0.62], [1.0, 0.87, 0.77, 0.72]][q][n - 1]
	for v in views:
		v.port.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if _scale_3d < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
		v.port.scaling_3d_scale = _scale_3d
		v.port.positional_shadow_atlas_size = [1024, 2048, 4096][q] / (1 if n == 1 else 2)
		v.port.mesh_lod_threshold = 1.0 if n == 1 else 2.0
		if q == 0:
			v.port.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	for w: WorldEnvironment in arena.map.find_children("*", "WorldEnvironment", true, false):
		var e := w.environment
		if e == null:
			continue
		if n > 2 or q == 0 or (n == 2 and q == 1):
			if e.volumetric_fog_enabled and not e.fog_enabled:
				# Plain fog keeps the depth of the picture.
				e.fog_enabled = true
				e.fog_light_color = e.volumetric_fog_albedo * Color(0.35, 0.3, 0.4)
				e.fog_density = e.volumetric_fog_density * 0.25
			e.volumetric_fog_enabled = false
		if n > 1 or q == 0:
			e.ssr_enabled = false
			e.ssil_enabled = false
			e.sdfgi_enabled = false
		if n > 2 or q == 0:
			e.ssao_enabled = false
	# Shadows: everybody pays for each one again, so only the strongest lights keep theirs.
	var lights := arena.map.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.shadow_enabled)
	lights.sort_custom(func(a: Light3D, b: Light3D) -> bool: return _weight(a) > _weight(b))
	var keep: int = [[1, 1, 1, 1], [4, 2, 1, 1], [99, 4, 2, 2]][q][n - 1]
	for i in lights.size():
		if i >= keep:
			lights[i].shadow_enabled = false
		elif lights[i] is DirectionalLight3D and (n > 1 or q < 2):
			lights[i].directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			lights[i].directional_shadow_max_distance = 55.0


	# Most of a picture's cost is the number of things in it: small ones disappear when they are far away.
	if n > 1 or q == 0:
		var limits: Array = [[0.3, 24.0], [0.6, 34.0]] if n < 3 and q > 0 else [[0.3, 13.0], [0.7, 21.0], [1.3, 34.0]]
		for g: GeometryInstance3D in arena.map.find_children("*", "MeshInstance3D", true, false):
			var long := (g.global_transform.basis * g.get_aabb().size).length()
			if long < 0.7:
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for l: Array in limits:
				if long < l[0] and g.visibility_range_end <= 0.0:
					g.visibility_range_end = l[1]
	for v in views:
		RenderingServer.viewport_set_measure_render_time(v.port.get_viewport_rid(), true)


func _weight(l: Light3D) -> float:
	return l.light_energy * (100.0 if l is DirectionalLight3D else 1.0)


## If the graphics card still can't keep up, the picture gets a little coarser until it can.
func _keep_up(dt: float) -> void:
	_warm -= dt
	if _warm > 0.0 or _scale_3d <= 0.51:
		return
	var gpu := 0.0
	for v in views:
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(v.port.get_viewport_rid())
	_slow = _slow + dt if dt > 1.0 / 54.0 and gpu > 11.0 else maxf(_slow - dt * 0.7, 0.0)
	if _slow > 1.5:
		_slow = 0.0
		_warm = 1.0
		_scale_3d = maxf(_scale_3d * 0.88, 0.5)
		for v in views:
			v.port.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			v.port.scaling_3d_scale = _scale_3d


# --- Mouse and watching ----------------------------------------------------------------------------------------------

func _hold_mouse() -> void:
	for f in people:
		if f and f.pad:
			f.pad.blocked = paused or over or _choosing(f) or _letting_go.has(f)
	if not is_inside_tree() or DisplayServer.get_name() == "headless" or Game.args.has("shy"):
		return
	if demo:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		return
	var needed := people.any(func(f: Fighter) -> bool: return f == null or (f.pad != null and f.pad.device == Pad.KBM and not _choosing(f)))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if needed and not paused and not over and get_window().has_focus() else Input.MOUSE_MODE_VISIBLE


# --- Jukebox ---------------------------------------------------------------------------------------------------------

func _choosing(f: Fighter) -> bool:
	return views.any(func(v: View) -> bool: return v.own == f and is_instance_valid(v.jukebox))


func _jukebox(f: Fighter) -> void:
	var i := people.find(f)
	if i < 0 or paused or over or f.pad.blocked or views[i].f != f:
		return
	var v := views[i]
	v.jukebox = JukeboxMenu.make(f)
	v.add_child(v.jukebox)
	v.jukebox.closed.connect(func(by_hand: bool) -> void:
		v.jukebox = null
		if by_hand:
			_letting_go[f] = 1.0
		_hold_mouse())
	_hold_mouse()


## The button that chose the song must not be an attack as well, which would open the jukebox again: they get their controls back once
## they have let go of everything.
func _hands_free(dt: float) -> void:
	for f: Fighter in _letting_go.keys():
		_letting_go[f] -= dt
		if _letting_go[f] <= 0.0 or not f.pad.pressing():
			_letting_go.erase(f)
			_hold_mouse()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if arena:
			_hold_mouse()


func _process(dt: float) -> void:
	_keep_up(dt)
	_hands_free(dt)
	_swap -= dt
	for i in views.size():
		var own := people[i]
		var v := views[i]
		if own and (own.alive() or not _out(own)):
			if v.f != own:
				_watch(v, own)
			continue
		# Out for good, or only watching: follow whoever is still fighting.
		_dead_for[i] = 0.0 if v.f.alive() else float(_dead_for.get(i, 0.0)) + dt
		_turn = _turn + dt if arena.phase == Arena.Phase.FIGHT else 0.0
		if _dead_for[i] > 1.6 or (demo and _turn > 10.0 and not over):
			_dead_for[i] = 0.0
			_turn = 0.0
			_next(v, 1)
		queue_redraw()


func _out(f: Fighter) -> bool:
	return Game.rules.mode == Game.Mode.LAST_CALL and arena.lives[f.seat] <= 0


func watching(v: View) -> bool:
	var own := people[views.find(v)]
	return own == null or (_out(own) and v.f != own)


func _next(v: View, step: int) -> void:
	for n in range(1, arena.fighters.size() + 1):
		var f := arena.fighters[posmod(v.f.seat + n * step, arena.fighters.size())]
		if f.alive():
			_watch(v, f)
			return


func _watch(v: View, f: Fighter) -> void:
	v.f = f
	v.hud.f = f


func _unhandled_input(e: InputEvent) -> void:
	if paused or over or _swap > 0.0:
		return
	var step := 0
	if e is InputEventMouseButton and e.pressed:
		step = 1 if e.button_index == MOUSE_BUTTON_LEFT else (-1 if e.button_index == MOUSE_BUTTON_RIGHT else 0)
		if step != 0 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_hold_mouse()
	elif e is InputEventJoypadButton and e.pressed:
		step = 1 if e.button_index == JOY_BUTTON_A else 0
	if step == 0:
		return
	for i in views.size():
		if watching(views[i]):
			var own := people[i]
			if own == null or own.pad == null or (own.pad.device == Pad.KBM) == (e is InputEventMouseButton) and (own.pad.device == Pad.KBM or own.pad.device == e.device):
				_swap = 0.15
				_next(views[i], step)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), LINE)


## The fourth quarter when three people play: who is where.
class ScoreBoard:
	extends Control

	var arena: Arena
	var _t := 0.0

	func setup(a: Arena) -> void:
		arena = a
		mouse_filter = MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t -= dt
		if _t <= 0.0:
			_t = 0.2
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("100913"))
		var life: bool = Game.rules.mode == Game.Mode.LAST_CALL
		var points: Array = arena.lives if life else arena.scores
		var order := range(arena.fighters.size())
		order.sort_custom(func(a: int, b: int) -> bool: return points[a] > points[b] if points[a] != points[b] else arena.falls[a] < arena.falls[b])
		var u := size.y / 540.0
		var bold := Type.bold()
		var semi := Type.semi()
		draw_string(Type.sign(), Vector2(44, 62) * u, Game.MODE_NAMES[Game.rules.mode], HORIZONTAL_ALIGNMENT_LEFT, -1, int(46 * u), Color("ff3f9b"))
		draw_string(semi, Vector2(0, 58) * u, "lives" if life else ("points" if Game.rules.mode == Game.Mode.KING else "knockouts"), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 44 * u, int(26 * u), Color(1, 0.94, 0.86, 0.55))
		for n in order.size():
			var i: int = order[n]
			var f := arena.fighters[i]
			var y := (84 + n * 54) * u
			var c := f.color()
			draw_rect(Rect2(44 * u, y, size.x - 88 * u, 48 * u), Color(c.darkened(0.7), 0.75))
			draw_rect(Rect2(44 * u, y, 8 * u, 48 * u), c)
			var who: String = Game.seats[i].name if Game.seats[i].name != "" else f.def.name
			draw_string(semi, Vector2(68 * u, y + 35 * u), who, HORIZONTAL_ALIGNMENT_LEFT, size.x - 230 * u, int(32 * u), Color("fff1dc"))
			draw_string(bold, Vector2(44 * u, y + 37 * u), str(points[i]), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 104 * u, int(38 * u), Color.WHITE)
