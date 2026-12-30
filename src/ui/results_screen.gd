class_name ResultsScreen
extends MenuScreen
## The best three on bar tables, everybody's numbers, and one button to go again.

var results: Array = []
var _stage := DollStage.new()
var _winners: Array[Doll] = []
var _t := 0.0
var _cheer: Clip
var _turn := 0


static func make(r: Array) -> ResultsScreen:
	var s := ResultsScreen.new()
	s.results = r
	return s


func build() -> void:
	var back_wall := TextureRect.new()
	back_wall.set_anchors_preset(PRESET_FULL_RECT)
	back_wall.mouse_filter = MOUSE_FILTER_IGNORE
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color("4a1540"))
	g.gradient.set_color(1, Color("0a050d"))
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.3, 0.45)
	g.fill_to = Vector2(0.95, 0.95)
	back_wall.texture = g
	back_wall.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(back_wall)
	move_child(back_wall, 0)
	_cheer = Clip.make(1.5, [
		[0.0, {}], [0.22, {"hips_at": [0, -0.16, 0], "leg_l": [34, 10], "leg_r": [22, 12], "shin_l": 52, "shin_r": 48, "spine": 14, "arm_l": [-20, 30], "arm_r": [-20, 30]}],
		[0.42, {"hips_at": [0, 0.03, 0], "spine": -8, "chest": -10, "head": -14, "arm_l": [20, 40], "fore_l": 100, "arm_r": [168, 14], "fore_r": 8}],
		[1.15, {"hips_at": [0, 0.0, 0], "spine": -6, "chest": [-8, 8], "head": -10, "arm_l": [20, 40], "fore_l": 100, "arm_r": [160, 18], "fore_r": 24}], [1.5, {}]], {"aims": false})
	put(_stage, -40, 110, 1090, 960)
	_podium()
	heading(_headline(), 60, 30, 104).color = Game.color_of(results[0].seat) if not results.is_empty() else Look.PINK
	_table()
	if Net.is_host():
		first = put(Look.button("AGAIN", menus.again, "ui_confirm"), 1060, 930, 380, 84)
		put(Look.button("CHANGE", Net.end_match), 1470, 930, 380, 84)
	else:
		put(Look.label("The host picks what happens next.", 32, Look.DIM), 1064, 880, 780, 44)
		first = put(Look.button("LEAVE THE TABLE", _leave), 1060, 930, 380, 84)


func back() -> void:
	if Net.is_host():
		Net.end_match()
	else:
		_leave()


func _leave() -> void:
	menus.ask("LEAVE THE TABLE?", "The others can play on without you.", [["LEAVE", menus.quit_match], ["STAY", menus.back]])


func _who(seat: int) -> String:
	var s: Dictionary = Game.seats[seat]
	return s.name if s.name != "" else Game.def(s.fighter).name


func _team_points(team: int) -> int:
	var n := 0
	for r: Dictionary in results:
		if Game.seats[r.seat].team == team:
			n += r.score
	return n


func _headline() -> String:
	if results.is_empty():
		return "LAST CALL"
	if Game.rules.mode == Game.Mode.TEAMS:
		var red := _team_points(0)
		var blue := _team_points(1)
		return "A DRAW" if red == blue else ("RED WINS" if red > blue else "BLUE WINS")
	if Game.rules.mode != Game.Mode.LAST_CALL and results.size() > 1 and results[0].score == results[1].score and results[0].falls == results[1].falls:
		return "A DRAW"
	return "%s WINS" % _who(results[0].seat).to_upper()


func _order() -> Array:
	var l := results.duplicate()
	if Game.rules.mode == Game.Mode.TEAMS and _team_points(0) != _team_points(1):
		var best := 0 if _team_points(0) > _team_points(1) else 1
		var win := l.filter(func(r: Dictionary) -> bool: return Game.seats[r.seat].team == best)
		return win + l.filter(func(r: Dictionary) -> bool: return Game.seats[r.seat].team != best)
	return l


func _podium() -> void:
	var spots := [[Vector3(0, 0.55, 0), 0.95, 0.0], [Vector3(1.95, 0.0, 0.35), 0.8, 14.0], [Vector3(-1.95, -0.25, 0.35), 0.8, -14.0]]
	var l := _order()
	for i in mini(3, l.size()):
		var c := Game.color_of(l[i].seat)
		_stage.pedestal(spots[i][0], spots[i][1], 1.4, c)
		var d := _stage.add_doll(spots[i][0], spots[i][2])
		d.show_fighter(Game.seats[l[i].seat].fighter, Game.alt_of(Game.seats, l[i].seat))
		d.rests = i > 0
		_winners.append(d)
	_stage.cam.fov = 32.0
	_stage.cam.look_at_from_position(Vector3(0, 1.8, -9.6), Vector3(0, 1.05, 0))


## The winner cheers twice, does something of their own, and again. The others only do what they do anyway.
func _process(dt: float) -> void:
	if _winners.is_empty() or _winners[0].body == null or _winners[0].body.clip != null:
		return
	_t += dt
	if _t < 0.9:
		return
	_t = 0.0
	_turn += 1
	if _turn % 3 == 0:
		_winners[0].act()
	else:
		var own := Game.def(Game.seats[_order()[0].seat].fighter).cheer()
		_winners[0].body.play(own if own else _cheer)


func _table() -> void:
	var life: bool = Game.rules.mode == Game.Mode.LAST_CALL
	var heads := ["LIVES" if life else ("POINTS" if Game.rules.mode == Game.Mode.KING else "KOs"), "KO'D", "DAMAGE"]
	for i in 3:
		var h := Look.label(heads[i], 27, Look.AMBER, Type.bold())
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		put(h, 1430 + i * 140, 178, 130, 36)
	var y := 220.0
	var n := 1
	for r: Dictionary in _order():
		var c := Game.color_of(r.seat)
		var p := Panel.new()
		var box := Look.slab(Color(c.darkened(0.72), 0.86), c, 0.0)
		box.border_width_left = 8
		p.add_theme_stylebox_override("panel", box)
		put(p, 1060, y, 790, 74)
		put(Look.label(str(n), 44, c.lightened(0.35), Type.sign()), 1086, y + 8, 40, 56)
		var who := _who(r.seat)
		var l := Look.label(who, Look.fit(Type.bold(), who, 36, 280), Look.CREAM, Type.bold())
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		put(l, 1134, y + 2, 300, 70)
		var v := [r.lives if life else r.score, r.falls, roundi(r.damage)]
		for i in 3:
			var num := Look.label(str(v[i]), 40 if i == 0 else 34, Look.CREAM if i == 0 else Look.DIM, Type.bold())
			num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			put(num, 1420 + i * 140, y + 2, 130, 70)
		y += 82.0
		n += 1
