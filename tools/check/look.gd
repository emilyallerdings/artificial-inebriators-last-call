extends Node3D
## Close pictures of one fighter in a map, front and back: godot --path . res://tools/check/look.tscn -- --windowed --id=zangief --map=last_call --out=folder
## --why=1 also takes one picture for every switched-off light, to find out what causes a wrong shine.


func _ready() -> void:
	var a: Dictionary = Game.args
	Game.rules.map = a.get("map", "last_call")
	Game.seats.clear()
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	var bodies: Array[Body] = []
	var ids: PackedStringArray = str(a.get("id", "zangief")).split(",")
	for i in ids.size():
		var d: FighterDef = Game.def(ids[i]) if Game.has_method("def") else FighterDef.new()
		if d == null:
			d = FighterDef.new()
			d.id = ids[i]
		var b := d.make_body()
		add_child(b)
		b.setup(d)
		for n: Node3D in b.model.find_children("Mystic*", "MeshInstance3D", true, false): # The PK'er's second outfit.
			n.visible = false
		b.position = Vector3((i - (ids.size() - 1) * 0.5) * 1.7, -0.6, 1.0)
		bodies.append(b)
	var c := Camera3D.new()
	add_child(c)
	c.fov = 34
	c.look_at_from_position(Vector3(0, 0.9, 1.0 + 4.6 + ids.size() * 0.9), Vector3(0, 0.35, 1.0))
	c.make_current()
	await get_tree().create_timer(1.0).timeout
	await _shot("front")
	for b in bodies:
		b.rotation_degrees.y = 180
	await _shot("back")
	if a.has("why"):
		for n in arena.find_children("*", "VisualInstance3D", true, false):
			if n is Light3D and n.light_energy > 1.0 or n is DirectionalLight3D or n is ReflectionProbe or n is SpotLight3D:
				n.visible = false
				await _shot("no_%s_%s" % [n.get_class(), str(n.global_position.round())])
				n.visible = true
		for f: Array in [["metallic_specular", 0.0], ["normal_enabled", false], ["roughness_texture", null], ["metallic_texture", null], ["next_pass", null]]:
			for b in bodies:
				for m in b.materials:
					m.set(f[0], f[1])
			await _shot("and_" + str(f[0]))
	get_tree().quit()


func _shot(what: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img = img.get_region(Rect2i(img.get_width() / 5, 0, img.get_width() * 3 / 5, img.get_height()))
	img.save_png("%s/%s.png" % [Game.args.get("out", "user://"), what])
	print("SHOT ", what)
