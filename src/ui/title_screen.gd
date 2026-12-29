class_name TitleScreen
extends MenuScreen


func _init() -> void:
	super()
	calm = false


func build() -> void:
	var top_line := Look.label("ARTIFICIAL INEBRIATORS", 58, Look.AMBER, Type.bold())
	put(top_line, 118, 92, 900, 70)
	put(NeonSign.make("LAST CALL", 226, Look.PINK, true), 106, 128, 1100, 270)
	var y := 432.0
	for e: Array in [["PLAY", menus.play_here], ["VERSUS CPU", menus.versus_cpu], ["ONLINE", func() -> void: menus.open(OnlineScreen.new())],
			["ATTACK SHOWCASE", func() -> void: menus.open(ShowcaseScreen.new())],
			["OPTIONS", func() -> void: menus.open(OptionsScreen.new())], ["HOW TO PLAY", func() -> void: menus.open(HelpScreen.new())],
			["PATCH NOTES", func() -> void: menus.open(PatchScreen.new())], ["QUIT", func() -> void: get_tree().quit()]]:
		var b := Look.button(e[0], e[1], "ui_confirm")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 46)
		b.add_theme_stylebox_override("normal", Look.slab(Color(Look.GLASS, 0.55), Color(Look.PINK, 0.9)))
		put(b, 120, y, 440, 64)
		if first == null:
			first = b
		y += 73.0
	put(Look.label("Renderer: " + renderer(), 26, Look.DIM), 124, 1020, 600, 40)
	_updates()


func back() -> void:
	pass


## What the picture is really drawn with. Godot falls back to another one when the wanted one doesn't work on this computer.
static func renderer() -> String:
	var driver := RenderingServer.get_current_rendering_driver_name()
	return {"d3d12": "DirectX 12", "vulkan": "Vulkan", "metal": "Metal", "opengl3": "OpenGL", "opengl3_angle": "OpenGL (ANGLE)", "opengl3_es": "OpenGL ES"}.get(driver, driver)


## The updater, if this build has one: one line in the corner, and a button that looks for a new build. Once one is ready,
## the button to install it takes its place.
func _updates() -> void:
	var up := get_node_or_null("/root/Updater")
	if up == null or int(up.get("build")) == 0:
		return
	var line := Look.label("", 26, Look.DIM)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	put(line, 1000, 1020, 860, 40)
	var go := Look.button("RESTART AND UPDATE", func() -> void: up.call("install_and_restart"))
	put(go, 1440, 940, 420, 64)
	var look := Look.button("CHECK FOR UPDATES", func() -> void: up.call("check"))
	put(look, 1440, 940, 420, 64)
	var key := LineEdit.new()
	key.placeholder_text = "Update key"
	key.secret = true
	put(key, 1440, 940, 420, 64)
	key.text_submitted.connect(func(t: String) -> void:
		if up.call("use_key", t):
			key.text = ""
		else:
			Sfx.ui("ui_error"))
	var show := func(_t: Variant = null, _p: Variant = null) -> void:
		var focused := look.has_focus() or go.has_focus() or key.has_focus()
		line.text = "%s   Build %d" % [up.get("text"), up.get("build")]
		go.visible = int(up.get("ready_build")) > 0
		key.visible = bool(up.get("needs_key")) and not go.visible
		look.visible = bool(up.call("can_check")) and not go.visible and not key.visible
		if focused: # They swap places: a controller must not be left with nothing picked.
			for c: Control in [go, key, look]:
				if c.visible and not c.has_focus():
					c.grab_focus()
	up.connect("changed", show)
	tree_exiting.connect(func() -> void: up.disconnect("changed", show))
	show.call()
