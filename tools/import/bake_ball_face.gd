extends SceneTree
## The face on the ball he rolls up into: a flat, unlit picture of the front of his own head, which exe_skin.gdshader lays over half the ball.
##   godot --path <project with out/rewrite_sonic.glb imported> --windowed -s <this file> -- <picture.png>

const SIDE := 0.6 ## Metres the picture shows.
const MID := 1.262


func _initialize() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(256, 256)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.own_world_3d = true
	root.add_child(v)
	var n: Node3D = load("res://out/rewrite_sonic.glb").instantiate()
	v.add_child(n)
	var fur := Color.BLUE
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var mat: StandardMaterial3D = m.mesh.surface_get_material(0).duplicate()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.set_surface_override_material(0, mat)
		if mat.resource_name == "Fur":
			fur = mat.albedo_color
		m.visible = mat.resource_name not in ["Gloves", "Shoes", "Buckle"]
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = fur
	v.add_child(w)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = SIDE
	v.add_child(c)
	c.position = Vector3(0, MID, 4)
	c.current = true
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := v.get_texture().get_image()
	for y in 256: # His belly shows below the chin, and the insides of the ears above.
		for x in 256:
			var at := Vector2(x - 127.5, 127.5 - y) / 128.0
			if at.length() > 0.97 or at.y * SIDE * 0.5 + MID < 1.008:
				img.set_pixel(x, y, fur)
	img.save_png(OS.get_cmdline_user_args()[0])
	quit()
