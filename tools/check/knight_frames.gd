extends Node3D
## The Roaring Knight's poses (src/roster/parts/knight_frames.gd) as pictures, each from where its sprite is seen, to put next to them:
##   godot --path . --resolution 400x400 res://tools/check/knight_frames.tscn -- --windowed --nosteam --out=folder [--only=idle,point] [--from=slant|behind]

const Frames := preload("res://src/roster/parts/knight_frames.gd")


func _ready() -> void:
	var d: FighterDef = Game.def("roaring_knight")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("707888")
	add_child(env)
	var c := Camera3D.new()
	add_child(c)
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = float(Game.args.get("size", "3.7"))
	c.make_current()
	var b := d.make_body()
	add_child(b)
	b.setup(d)
	d.dress(null, b)
	(b.get_meta("ink") as Node3D).visible = false # Without the echoes.
	for i in 10:
		await get_tree().process_frame
	for n: String in Frames.FRAMES:
		if Game.args.has("only") and n not in Game.args.only.split(","):
			continue
		b.get_meta("sword").visible = n not in Frames.BARE
		b.play(Clip.make(9.0, [[0.0, Frames.pose(n)]], {"jumps": true, "aims": false}))
		for i in 3:
			b.animate(0.1, Vector3.ZERO, "ground", 0.0)
			await get_tree().process_frame
		var eye := Vector3(0, 0, -8) if Frames.FRAMES[n].has("front") else Vector3(-8, 0, 0)
		if Game.args.get("from", "") == "slant": # Not where the sprite is seen from: does the pose make sense in the round?
			eye = Vector3(-5.5, 1.5, -5.5)
		elif Game.args.get("from", "") == "behind": # As his player sees him.
			eye = Vector3(1.4, 2.6, 7.4)
		c.look_at_from_position(eye + Vector3(0, 1.2, 0), Vector3(0, 1.2, 0))
		c.reset_physics_interpolation()
		if Game.args.has("measure"): # How far each limb is off, in degrees.
			var sk := b.poser.sk
			var out: PackedStringArray = [n]
			for j: Array in [["arm_l", "upper_arm.L", "forearm.L"], ["fore_l", "forearm.L", "hand.L"], ["arm_r", "upper_arm.R", "forearm.R"], ["fore_r", "forearm.R", "hand.R"], ["leg_l", "thigh.L", "shin.L"], ["leg_r", "thigh.R", "shin.R"]]:
				var way := sk.get_bone_global_pose(sk.find_bone("DEF-" + j[2])).origin - sk.get_bone_global_pose(sk.find_bone("DEF-" + j[1])).origin
				var rest := sk.get_bone_global_rest(sk.find_bone("DEF-" + j[2])).origin - sk.get_bone_global_rest(sk.find_bone("DEF-" + j[1])).origin
				out.append("%s %d (rest %s)" % [j[0], rad_to_deg(way.angle_to(Frames._way(Frames.FRAMES[n][j[0]]))), rest.normalized().snapped(Vector3.ONE * 0.01)])
			print("OFF ", " ".join(out))
		for i in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [Game.args.get("out", "user://"), n])
	get_tree().quit()
