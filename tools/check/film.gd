extends Node3D
## Pictures of the filmed fighter (FilmBody) from eight sides in every action: res://tools/check/film.tscn -- --nosteam --out=folder

func _ready() -> void:
	var out := "user://"
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--out="):
			out = x.trim_prefix("--out=")
	DisplayServer.window_set_size(Vector2i(1500, 1000))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("6f7f95")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("aab4c8")
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	add_child(ground)
	var def := Game.def("jerma")
	var rows := [["idle", 2], ["run", 1], ["run", 6], ["jab", 3], ["kick", 4], ["point", 4], ["taunt", 6], ["wheel", 2], ["wheel", 5], ["summon", 5], ["open", 3], ["open", 6], ["get", 5], ["laugh", 2], ["hurt", 2]]
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 14
	cam.look_at_from_position(Vector3(0, 9, 40), Vector3(0, 0.2, -1.5))
	cam.make_current()
	for page in 3:
		var bodies := []
		for r in 5:
			for i in 8:
				var b: FilmBody = def.make_body()
				add_child(b)
				b.setup(def)
				if page == 2 and r > 1:
					b._mat.set_shader_parameter("stain", 1.0)
				if page == 1:
					b.wear(r)
				b.position = Vector3((i - 3.5) * 1.75, 0, 6.0 - r * 4.4)
				var to := cam.position - b.position
				b.rotation.y = atan2(-to.x, -to.z) + i * TAU / 8.0
				b._turn(rows[page * 5 + r][0], rows[page * 5 + r][1])
				if page == 1 and r == 0:
					b.turner.rotation.x = i * TAU / 8.0
					b.turner.position = Vector3(0, 0.9, 0) - b.turner.basis * Vector3(0, 0.9, 0)
				bodies.append(b)
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/film_%d.png" % [out, page])
		for b: Node in bodies:
			b.free()
	get_tree().quit()
