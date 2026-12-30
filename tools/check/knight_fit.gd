extends Node3D
## Many Roaring Knights at once, each in a pose somebody else asks for: knight_fit.py looks for the pose that covers a sprite best.
##   godot --path . res://tools/check/knight_fit.tscn -- --windowed --nosteam --port=7788
## Gets a line of JSON, a list of frames like those in knight_frames.gd, and answers with the picture, grey, one byte a pixel, SIDE x SIDE tiles.

const Frames := preload("res://src/roster/parts/knight_frames.gd")
const SIDE := 6
const TILE := 160 ## Pixels.
const PPM := 31.0 ## Pixels a metre, as in the sprites.


func _ready() -> void:
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var d: FighterDef = Game.def("roaring_knight")
	var vp := SubViewport.new()
	vp.size = Vector2i.ONE * SIDE * TILE
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.positional_shadow_atlas_size = 0
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.5, 0.5)
	vp.add_child(env)
	var c := Camera3D.new()
	vp.add_child(c)
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = SIDE * TILE / PPM
	c.position = Vector3(0, 0, 20)
	c.make_current()
	var all: Array[Body] = []
	for i in SIDE * SIDE:
		var b := d.make_body()
		vp.add_child(b)
		b.setup(d)
		d.dress(null, b)
		b.get_meta("ink").queue_free()
		b.position = Vector3((i % SIDE - (SIDE - 1) * 0.5) * TILE / PPM, ((SIDE - 1) * 0.5 - i / SIDE) * TILE / PPM - 1.2, 0)
		all.append(b)
	var server := TCPServer.new()
	server.listen(int(Game.args.get("port", "7788")), "127.0.0.1")
	while not server.is_connection_available():
		await get_tree().process_frame
	var peer := server.take_connection()
	peer.set_no_delay(true)
	var text := PackedByteArray()
	while true:
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			break
		var n := peer.get_available_bytes()
		if n > 0:
			text.append_array(peer.get_data(n)[1])
		if text.is_empty() or text[-1] != 10:
			await get_tree().process_frame
			continue
		var list: Array = JSON.parse_string(text.get_string_from_utf8())
		text.clear()
		for i in all.size():
			var b := all[i]
			b.visible = i < list.size()
			if not b.visible:
				continue
			var f: Dictionary = list[i]
			b.rotation.y = PI if f.has("front") else PI * 0.5
			b.get_meta("sword").visible = f.get("sword", true)
			b.now = Frames._joints(f)
			b.now.hips_at = Vector3.ZERO
			b.poser.apply(b.now)
			b.posed.emit(0.0)
		for i in 2:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_L8)
		peer.put_data(img.get_data())
	get_tree().quit()
