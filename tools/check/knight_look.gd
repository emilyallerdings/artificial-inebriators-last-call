extends Node3D
## The Roaring Knight from close by, standing, flying ahead and to the side, and from behind like his player sees him:
##   godot --path . res://tools/check/knight_look.tscn -- --windowed --out=folder [--map=last_call]
## --hand: the finger gun instead, from three sides.


func _ready() -> void:
	Game.rules.map = Game.args.get("map", "last_call")
	Game.seats.clear()
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	var d: FighterDef = Game.def("roaring_knight")
	var c := Camera3D.new()
	add_child(c)
	c.fov = 50
	c.make_current()
	if Game.args.has("hand"):
		var h := d.make_body()
		add_child(h)
		h.setup(d)
		d.dress(null, h)
		h.position = Vector3(0, -0.6, 3)
		h.play(d.special.anim)
		h.clip_rate = 0.0
		h.clip_t = 0.4
		for i in 40:
			h.animate(1.0 / 60.0, Vector3.ZERO, "ground", 0.0)
			await get_tree().process_frame
		var sk := h.poser.sk
		var hand := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("DEF-hand.R")).origin
		c.fov = 30
		for w: Array in [["left", Vector3(-1.5, 0.15, -0.2)], ["right", Vector3(1.5, 0.2, -0.2)], ["top", Vector3(-0.5, 1.4, 0.3)], ["ahead", Vector3(-0.5, 0.3, -1.4)]]:
			c.look_at_from_position(hand + (w[1] as Vector3), hand + Vector3(0, 0, -0.1))
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/hand_%s.png" % [Game.args.get("out", "user://"), w[0]])
		get_tree().quit()
		return
	for t: Array in [["front", Vector3.ZERO, Vector3(-1.2, 1.4, -4.2), 0], ["side", Vector3.ZERO, Vector3(-4.2, 1.2, 0), 0], ["back", Vector3.ZERO, Vector3(0.8, 2.2, 4.5), 0], ["ahead", Vector3(0, 0, -8), Vector3(-4.5, 1.6, 1.5), 0],
			["behind", Vector3(0, 0, -8), Vector3(0.8, 2.2, 4.5), 0], ["strafe", Vector3(6, 0, 0), Vector3(0.8, 2.2, 4.5), 0], ["far", Vector3(0, 0, -8), Vector3(-13, 5, 6), 0], ["blue", Vector3.ZERO, Vector3(-1.2, 1.4, -4.2), 1], ["pose0", Vector3.ZERO, Vector3(0.3, 1.2, -4.6), 0], ["pose1", Vector3.ZERO, Vector3(0.3, 1.2, -4.6), 0], ["pose2", Vector3.ZERO, Vector3(0.3, 1.2, -4.6), 0], ["pose3", Vector3.ZERO, Vector3(0.3, 1.2, -4.6), 0], ["pose4", Vector3.ZERO, Vector3(0.3, 1.2, -4.6), 0], ["stance", Vector3.ZERO, Vector3(-4.6, 1.2, -1.2), 0], ["static", Vector3.ZERO, Vector3(-4.6, 1.2, -1.2), 0], ["point", Vector3.ZERO, Vector3(-4.6, 1.2, -1.2), 0]]:
		if Game.args.has("only") and t[0] not in Game.args.only.split(","):
			continue
		var b := d.make_body()
		add_child(b)
		b.setup(d)
		d.dress(null, b)
		b.wear(t[3])
		if t[0].begins_with("pose"):
			b.stance.merge(d.Frames.pose(d.POSES[int(t[0].right(1))]), true)
			b.get_meta("sword").visible = d.POSES[int(t[0].right(1))] not in d.Frames.BARE
		if t[0] == "point":
			b.play(d.special.anim)
			b.clip_rate = 0.0
			b.clip_t = 0.4
		if t[0] == "static":
			(func() -> void: b.get_meta("ink").crackle(9.0)).call_deferred()
		var at := Vector3(0, -0.6, 3) - (t[1] as Vector3) * 0.9
		b.position = at
		b.reset_physics_interpolation()
		var secs := 0.0
		while secs < 0.9:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			secs += dt
			at += (t[1] as Vector3) * dt
			b.position = at
			b.reset_physics_interpolation()
			b.animate(dt, t[1], "ground", 0.0)
			c.look_at_from_position(at + (t[2] as Vector3), at + Vector3(0, 1.25, 0))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/knight_%s.png" % [Game.args.get("out", "user://"), t[0]])
		b.queue_free()
	get_tree().quit()
