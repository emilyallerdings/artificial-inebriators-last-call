extends Node3D
## The players' camera in numbers: how evenly it turns between ticks, and what it gets into on a map.
##   godot --headless --fixed-fps 144 --path . res://tools/check/camera.tscn -- --nosteam --on=meme_kit [--spots=150]
## The first line should say 0 still frames. IN: the camera touches the map. BEHIND: the map is between it and the head.
## SEEN THROUGH: something drawn, but not solid, is between it and the head (leaves, curtains and the like), with the names.

var arena: Arena
var view: View
var me: Fighter


func _ready() -> void:
	seed(5)
	Game.rules.merge({"mode": Game.Mode.BRAWL, "map": str(Game.args.get("on", "last_call")), "minutes": 9999, "drinks": false, "hazards": false}, true)
	Game.seats.assign([Game.seat(Game.Kind.HUMAN, "jotaro"), Game.seat(Game.Kind.BOT, "miku")])
	arena = Arena.new()
	add_child(arena)
	arena.setup()
	arena.fighters[1].bot = null
	arena.phase = Arena.Phase.FIGHT
	me = arena.fighters[0]
	if me.pad == null:
		me.pad = Pad.new()
	view = View.new()
	add_child(view)
	view.setup(arena, me)
	view.size = Vector2(1280, 720)
	for i in 60:
		await get_tree().physics_frame
	await _turning()
	await _walls()
	get_tree().quit()


func _turning() -> void:
	var was := 0.0
	var steps: Array[float] = []
	for i in 300:
		if me.pad.has_method("turn_mouse"):
			me.pad.turn_mouse(Vector2(6, 0))
		else:
			me.pad.set("mouse", me.pad.get("mouse") + Vector2(6, 0))
		await get_tree().process_frame
		var now := view.cam.global_rotation.y
		if i > 5:
			steps.append(rad_to_deg(absf(angle_difference(was, now))))
		was = now
	print("TURNING  %d of %d frames still, steps %.2f to %.2f degrees" % [steps.filter(func(s: float) -> bool: return s < 0.01).size(), steps.size(), steps.min(), steps.max()])


func _walls() -> void:
	var space := get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.17 # The corners of the near plane.
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1 | 4 | 8
	var drawn := []
	for m: MeshInstance3D in arena.map.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.is_visible_in_tree():
			drawn.append([m, m.global_transform * m.get_aabb(), null])
	var spots := _spots(int(Game.args.get("spots", 150)))
	var inside := 0
	var behind := 0
	var through := 0
	var close := 0
	var n := 0
	var names := {}
	var pics := int(Game.args.get("shots", 0)) # In a window: pictures of the tightest views, to --out.
	var odd := 0
	for at in spots:
		q.transform.origin = at + Vector3.UP
		q.collision_mask = 8
		if not space.intersect_shape(q, 1).is_empty():
			odd += 1
			continue
		q.collision_mask = 1 | 4 | 8
		me.spawn(at, randf_range(-PI, PI))
		view._pivot = at + Vector3.UP * 2.0
		for i in 12:
			await get_tree().process_frame
		for turn in 8:
			me.pad.intent.yaw = wrapf(me.pad.intent.yaw + PI / 4.0, -PI, PI)
			me.pad.intent.pitch = [-0.9, -0.12, 0.7][turn % 3]
			if turn % 2: # Somebody hits them.
				view._kick = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 0.5
			await get_tree().process_frame
			if not me.alive():
				break
			n += 1
			var cam := view.cam.global_position
			var head := me.get_global_transform_interpolated().origin + Vector3.UP * me.def.height * 0.8
			q.transform.origin = cam
			inside += int(not space.intersect_shape(q, 1).is_empty())
			var wall := arena.wall_between(head, cam)
			behind += int(wall)
			close += int(cam.distance_to(head) < 1.0)
			if pics > 0 and cam.distance_to(head) < 1.0:
				pics -= 1
				await RenderingServer.frame_post_draw
				view.port.get_texture().get_image().save_png("%s/%s_%d.png" % [Game.args.get("out", "user://"), Game.rules.map, pics])
			if wall:
				if Game.args.has("tell"):
					print("  BEHIND at %s head %s cam %s %s" % [at, head, cam, arena.ray(head, cam).get("collider")])
				continue
			for d in drawn:
				if (d[1] as AABB).grow(0.05).intersects_segment(head, cam):
					if d[2] == null:
						d[2] = (d[0] as MeshInstance3D).mesh.generate_triangle_mesh()
					var inv := (d[0] as MeshInstance3D).global_transform.affine_inverse()
					if d[2] and (d[2] as TriangleMesh).intersect_segment(inv * head, inv * cam):
						through += 1
						var it: MeshInstance3D = d[0]
						var m := it.get_active_material(0)
						var what := "%s %s %s" % [it.name, (it.mesh.get_aabb().size * it.global_basis.get_scale()).snapped(Vector3.ONE * 0.1), m.resource_path if m and m.resource_path else m.shader.resource_path if m is ShaderMaterial and m.shader else "alpha %.2f" % m.albedo_color.a if m is BaseMaterial3D and m.transparency else "opaque"]
						names[what] = int(names.get(what, 0)) + 1
						break
	var most := names.keys()
	most.sort_custom(func(a: String, b: String) -> bool: return names[a] > names[b])
	print("%s: %d places inside stairs and the like left out, %d views  IN %d  BEHIND %d  SEEN THROUGH %d  nearer than 1 m %d   %s" % [Game.rules.map, odd, n, inside, behind, through, close, most.slice(0, 5).map(func(k: String) -> String: return "%s %d" % [k, names[k]])])


## Places to stand, near where fighters start, often close to walls.
func _spots(count: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var from: Array = arena.map.spawns.duplicate()
	for i in count * 40:
		if out.size() >= count:
			break
		var o: Vector3 = (from + out).pick_random()
		var to := o + Vector3.UP * 1.0 + Vector3(randf_range(-9, 9), randf_range(0, 2), randf_range(-9, 9))
		var hit := arena.ray(o + Vector3.UP, to)
		if not hit.is_empty(): # Right against that wall.
			to = hit.position + hit.normal * 0.5
		var floor_ := arena.ray(to, to + Vector3.DOWN * 8.0)
		if not floor_.is_empty() and floor_.normal.y > 0.8 and floor_.position.y > arena.map.kill_y + 1.0:
			out.append(floor_.position + Vector3.UP * 0.05)
	return out
