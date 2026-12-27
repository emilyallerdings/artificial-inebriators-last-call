extends Node
## Takes the small pictures the menus use: a portrait of every fighter and a view of every map. Run it again when somebody
## new arrives:  -- --windowed --faces            all of them
##               -- --windowed --faces=miku,sans  only these (fighters or maps)
##               add --bare to leave out what they hold, if it hides the face
## then import once (--headless --import). Pictures go to assets/ui.


func _ready() -> void:
	var only: PackedStringArray = [] if Game.args.faces == "1" else str(Game.args.faces).split(",")
	DirAccess.make_dir_recursive_absolute("res://assets/ui/faces")
	DirAccess.make_dir_recursive_absolute("res://assets/ui/maps")
	for id in Game.fighters():
		# Without a body of their own they would get somebody else's picture.
		if (only.is_empty() or id in only) and (Game.def(id).placeholder or ResourceLoader.exists("res://assets/fighters/%s.glb" % id)):
			await _face(id)
	var file := "res://assets/ui/maps/names.json"
	var names: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else {}
	for id: String in names.keys():
		if id not in Game.maps():
			names.erase(id)
	for id in Game.maps():
		if only.is_empty() or id in only:
			names[id] = await _map(id)
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(JSON.stringify(names, "\t", true) + "\n")
	f.close()
	get_tree().quit()


func _face(id: String) -> void:
	var s := DollStage.new()
	add_child(s)
	s.size = Vector2(384, 560)
	var d := s.add_doll(Vector3.ZERO, 20.0)
	if d.show_fighter(id):
		if Game.args.has("bare") and d.body:
			for held: Node3D in d.body.sockets.values():
				held.visible = false
		for i in 12:
			await get_tree().process_frame
		var top := d.def.height
		if d.body.poser:
			var sk := d.body.poser.sk
			var head := sk.find_bone("DEF-head")
			for b in sk.get_bone_count():
				if head < 0 and sk.get_bone_name(b).to_lower().contains("head"):
					head = b
			if head >= 0:
				top = (sk.global_transform * sk.get_bone_global_pose(head)).origin.y + d.def.height * 0.2
		var h := d.def.height * 0.78
		var mid := top - h * 0.42
		s.cam.fov = 24.0
		s.cam.look_at_from_position(Vector3(0, mid + 0.1, -h / (2.0 * tan(deg_to_rad(12.0)))), Vector3(0, mid, 0))
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var pic := s.port.get_texture().get_image()
		pic.resize(192, 280, Image.INTERPOLATE_LANCZOS)
		pic.save_png("res://assets/ui/faces/%s.png" % id)
		print("FACE ", id)
	s.queue_free()


func _map(id: String) -> Array:
	var port := SubViewport.new()
	port.own_world_3d = true
	port.size = Vector2i(1280, 720)
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	port.positional_shadow_atlas_size = 4096
	add_child(port)
	var m: ArenaMap = load("res://src/maps/%s.gd" % id).new()
	port.add_child(m)
	m.build()
	var c := Camera3D.new()
	port.add_child(c)
	c.fov = 60.0
	c.look_at_from_position(m.orbit, Vector3(0, 1.0, 0))
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pic := port.get_texture().get_image()
	pic.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	pic.convert(Image.FORMAT_RGB8)
	pic.save_jpg("res://assets/ui/maps/%s.jpg" % id, 0.9)
	print("MAP ", id)
	port.queue_free()
	return [m.title, m.info]
