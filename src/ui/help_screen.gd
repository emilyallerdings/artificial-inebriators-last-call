class_name HelpScreen
extends MenuScreen

const RULES := [
	["Knock them out", "Empty their health, or throw them off the map. The more hurt they are, the further they fly."],
	["Dodge", "Nothing touches you for a moment. Dodge at the very last moment and you get part of your ultimate."],
	["Throw things", "Hit a keg, crate or stool and it flies where you aim."],
	["Grab the drink", "One appears every few seconds. Each does something different, and milk heals."],
	["Watch the map", "Every map has one nasty trick. You always get a warning."],
]
const CONTROLS := [
	["Move", "W A S D", "Left stick"], ["Aim", "Mouse", "Right stick"], ["Attack", "Left click", "X or RT"], ["Special", "Right click", "LT"],
	["Trick", "E", "RB"], ["Ultimate (when full)", "Q", "Y"], ["Jump, twice", "Space", "A"], ["Dodge", "Shift", "B or LB"], ["Taunt", "T", "D-pad up"], ["Pause", "Esc", "Start"],
]


func build() -> void:
	heading("HOW TO PLAY")
	var y := 180.0
	for r: Array in RULES:
		put(Look.label(r[0], 44, Look.AMBER, Type.bold()), 130, y, 800, 54)
		var l := Look.label(r[1], 32)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		put(l, 130, y + 52, 740, 84)
		y += 146.0
	put(Look.label("Keyboard and mouse", 30, Look.AMBER, Type.bold()), 1330, 186, 280, 40)
	put(Look.label("Pad", 30, Look.AMBER, Type.bold()), 1630, 186, 200, 40)
	y = 234.0
	for c: Array in CONTROLS:
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", Look.slab(Look.GLASS, Look.PINK, 0.0))
		p.mouse_filter = MOUSE_FILTER_IGNORE
		put(p, 1010, y, 800, 58)
		put(Look.label(c[0], 32, Look.CREAM, Type.bold()), 1036, y + 9, 290, 40)
		put(Look.label(c[1], 32), 1330, y + 9, 280, 40)
		put(Look.label(c[2], 32), 1630, y + 9, 180, 40)
		y += 66.0
	first = put(Look.button("GOT IT", back, ""), 130, 940, 300, 70)
