extends Node3D
## Pictures of the ground breaking: godot --path . res://tools/check/quake.tscn -- --windowed --map=pier --power=1 --radius=12 --out=folder [--wall=1]


func _ready() -> void:
	var a: Dictionary = Game.args
	Game.rules.map = a.get("map", "last_call")
	Game.seats.clear()
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	var power := float(a.get("power", 1.0))
	var radius := float(a.get("radius", 4.8 + 7.2 * power))
	var c := Camera3D.new()
	add_child(c)
	c.fov = 74
	await get_tree().create_timer(1.0).timeout
	var seismic: GDScript = load("res://src/roster/parts/seismic.gd")
	seismic.prepare()
	var p: PackedFloat64Array = str(a.get("at", "0,0,0")).split_floats(",")
	var s := arena.ray(Vector3(p[0], p[1] + 3.0, p[2]), Vector3(p[0], p[1] - 20.0, p[2]))
	if a.has("wall"):
		s = arena.ray(s.position + Vector3.UP * 1.5, s.position + Vector3(40, 1.5, 0))
	if s.is_empty():
		print("NOTHING THERE")
		get_tree().quit()
		return
	var at: Vector3 = s.position
	var n: Vector3 = s.normal
	if a.has("wall"):
		c.look_at_from_position(at + n * 7.0 + Vector3(0, 1.0, 3), at)
	else:
		c.look_at_from_position(at + Vector3(0.6, 2.6, 0) + Vector3(0, 0.12, 1) * maxf(radius * 0.75, 4.5), at + Vector3.UP * 0.6)
	c.make_current()
	await get_tree().create_timer(0.3).timeout
	Engine.time_scale = 0.12 # Reading a picture back takes a while.
	var t0 := Time.get_ticks_usec()
	seismic.hit(arena, at, n, radius, power)
	print("CALL %.2f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	if a.has("time"): # How long a call takes once everything is warm.
		await get_tree().create_timer(0.2).timeout
		t0 = Time.get_ticks_usec()
		seismic._survey(arena, at, Basis.IDENTITY, radius)
		var t1 := Time.get_ticks_usec()
		seismic._looks(arena, at, n)
		var t2 := Time.get_ticks_usec()
		seismic._lay(arena, at, n, radius, power)
		print("SURVEY %d, LOOKS %d, LAY %d us" % [t1 - t0, t2 - t1, Time.get_ticks_usec() - t2])
		for i in 4:
			await get_tree().create_timer(0.2).timeout
			t0 = Time.get_ticks_usec()
			seismic.hit(arena, at, n, radius, power)
			print("AGAIN %.2f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var age := 0.0
	for want: float in [0.07, 0.18, 0.4, 0.8, 1.6, 3.0]:
		while age < want:
			await get_tree().process_frame
			age += get_process_delta_time()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/q_%03d.png" % [a.get("out", "user://"), int(want * 100)])
	await get_tree().create_timer(2.5).timeout
	print("LEFT ", arena.fx.get_child_count())
	get_tree().quit()
