extends Node3D
## Poses fighters in a map for pictures and for checking models: -- --showcase --map=last_call --out=folder


func _ready() -> void:
	var a: Dictionary = Game.args
	Game.rules.map = a.get("map", "last_call")
	Game.seats.clear()
	var arena := Arena.new()
	add_child(arena)
	arena.setup()
	var up := Vector3(0, -0.6, 0)
	var hit := {"arm_r": [96, 0], "fore_r": 0, "arm_l": [-15, 40], "fore_l": 105, "chest": [16, 40], "spine": [10, 12], "head": [-6, -40], "leg_l": [46, 6], "shin_l": 50, "leg_r": [-28, 8], "shin_r": 12, "hips_at": [0, -0.16, 0]}
	var fly := {"spine": [-30, 10], "chest": [-18, 0], "head": [-24, 0], "arm_l": [70, 60], "arm_r": [50, 80], "fore_l": 30, "fore_r": 40, "leg_l": [50, 16], "leg_r": [18, 18], "shin_l": 60, "shin_r": 40}
	var guard := {"arm_l": [58, 14], "arm_r": [44, 20], "fore_l": 95, "fore_r": 105, "chest": [6, 16], "leg_l": [30, 10], "shin_l": 34, "leg_r": [-18, 12], "shin_r": 30, "hips_at": [0, -0.1, 0]}
	var swing := {"arm_r": [150, 20], "fore_r": 50, "arm_l": [120, 0], "fore_l": 60, "chest": [-10, -20], "leg_l": [20, 14], "leg_r": [-10, 16]}
	var rifle := {"arm_r": [52, 14], "fore_r": 74, "arm_l": [74, -8], "fore_l": 34, "chest": [4, -20], "head": [2, 18], "leg_l": [24, 10], "leg_r": [-14, 12], "shin_l": 26, "shin_r": 20, "hips_at": [0, -0.08, 0]}
	var cast := {"arm_l": [150, 30], "arm_r": [70, 40], "fore_l": 20, "fore_r": 30, "chest": [-6, 14], "leg_l": [8, 4], "leg_r": [-4, 8]}
	var run := {"arm_l": [-50, 14], "arm_r": [52, 14], "fore_l": 70, "fore_r": 95, "spine": 16, "chest": [4, -10], "head": -14, "leg_l": [54, 4], "shin_l": 74, "leg_r": [-38, 4], "shin_r": 30, "foot_r": 30}
	_put("jotaro", Vector3(-3.1, 0, 1.6) + up, 100, {"arm_l": [-14, 20], "arm_r": [84, 6], "fore_l": 42, "fore_r": 8, "chest": [0, 24], "head": [4, -20]})
	var sp := _put("jotaro_star_platinum", Vector3(-1.8, 0.35, 1.5) + up, 98, hit)
	for m in sp.materials:
		m.emission_enabled = true
		m.emission = Color("7a45ff")
		m.emission_energy_multiplier = 0.35
	var chief := _put("master_chief", Vector3(0.75, 0.9, 1.35) + up, -80, fly)
	chief.rotation_degrees.z = 14
	_put("dedede", Vector3(3.9, 0, 0.9) + up, -115, swing, "dedede_hammer")
	_put("miku", Vector3(-4.7, 0, -1.9) + up, 140, cast)
	_put("flandre", Vector3(-0.6, 0, -1.9) + up, 170, run, "ember_brand")
	_put("freddy_fazbear", Vector3(2.0, 0, -1.6) + up, -160, guard)
	_put("trickshot", Vector3(4.6, 0, -2.4), -150, guard)
	var fx := arena.fx
	var c := Camera3D.new()
	add_child(c)
	c.fov = 52
	var p: PackedFloat64Array = str(a.get("cam", "0.1,0.35,6.6,0.5,0.8,0")).split_floats(",")
	c.look_at_from_position(Vector3(p[0], p[1], p[2]), Vector3(p[3], p[4], p[5]))
	c.attributes = CameraAttributesPractical.new()
	c.attributes.dof_blur_far_enabled = true
	c.attributes.dof_blur_far_distance = 11.0
	c.attributes.dof_blur_far_transition = 12.0
	c.attributes.dof_blur_amount = 0.05
	await get_tree().create_timer(1.2).timeout
	var at := Vector3(-0.35, 1.05, 1.45)
	fx.sparks(at, Vector3(1, 0.4, 0.2), Color("a66bff"), 34, 16.0)
	fx.sparks(at, Vector3(1, 0.2, 0.5), Color("ffd9a0"), 20, 13.0)
	fx.ring(at, 1.1, Color("8a5cff"), 0.5, Vector3(1, 0.1, 0.35))
	fx.light(at + Vector3(0, 0.3, 0.6), Color("b58aff"), 1.6, 7.0, 0.7)
	fx.dust(Vector3(-1.8, -0.6, 1.0), 10)
	await get_tree().create_timer(0.13).timeout
	await RenderingServer.frame_post_draw
	var path := "%s/showcase.png" % a.get("out", "user://")
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", path)
	get_tree().quit()


func _put(id: String, at: Vector3, yaw: float, pose: Dictionary, weapon := "") -> Body:
	var d := FighterDef.new()
	d.id = id
	d.height = {"dedede": 1.9, "miku": 1.62, "flandre": 1.45, "master_chief": 2.05, "jotaro": 1.95, "jotaro_star_platinum": 2.1, "freddy_fazbear": 2.0}.get(id, 1.83)
	var b := Body.new()
	add_child(b)
	b.setup(d)
	b.position = at
	b.rotation_degrees.y = -yaw
	if weapon != "":
		b.attach(weapon)
	var full := Body.STANCE.duplicate()
	full.merge(Clip.make(1, [[0, pose]]).keys[0][1], true)
	if b.poser:
		b.poser.apply(full)
	return b
