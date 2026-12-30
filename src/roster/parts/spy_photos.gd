extends RefCounted
## The Spy's file on somebody's mother: a folder that lands on the floor, and the photographs that come out of it. Only a show, but the same for everybody.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const COUNT := 18
const LIES := 4.0 ## Seconds.

static var _quads: Array[QuadMesh] = []


static func throw(c: Cast, from: Vector3, to: Vector3, secs: float) -> void:
	var fx := c.fx()
	var folder := Kit.model("spy_folder")
	fx.add_child(folder)
	folder.global_position = from
	folder.rotation = Vector3(-1.2, c.f.intent.yaw + 0.4, 0.3)
	var t := folder.create_tween()
	t.set_parallel()
	t.tween_property(folder, "global_position", to + Vector3.UP * 0.01, secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(folder, "rotation", Vector3(0, c.f.intent.yaw + 0.4, 0), secs)
	t.chain().tween_interval(LIES)
	t.chain().tween_property(folder, "scale", Vector3.ONE * 0.01, 0.25)
	t.chain().tween_callback(folder.queue_free)
	for i in COUNT:
		_photo(c, i, to, secs)


static func _photo(c: Cast, i: int, at: Vector3, wait: float) -> void:
	if _quads.is_empty():
		for k in 4:
			var m := StandardMaterial3D.new()
			m.albedo_texture = load("res://assets/weapons/spy_photos.png")
			m.uv1_scale = Vector3(0.25, 1, 1)
			m.uv1_offset = Vector3(0.25 * k, 0, 0)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.6
			var q := QuadMesh.new()
			q.size = Vector2(0.26, 0.26)
			q.material = m
			_quads.append(q)
	var n := MeshInstance3D.new()
	n.mesh = _quads[i % 4]
	n.layers = 2
	n.visible = false
	c.fx().add_child(n)
	var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + c.rng.randf() * 0.7) / COUNT)
	var out := at + way * c.rng.randf_range(0.6, 3.4)
	var wall := c.arena.ray(at + Vector3.UP * 0.6, out + Vector3.UP * 0.6)
	if not wall.is_empty():
		out = wall.position - way * 0.2
	out = Kit.floor_at(c.arena, out + Vector3.UP * 0.5) + Vector3.UP * (0.012 + i * 0.001)
	var high := c.rng.randf_range(0.7, 1.9)
	var secs := c.rng.randf_range(0.6, 1.1)
	var yaw := c.rng.randf() * TAU
	var spin := Vector3(c.rng.randf_range(4, 9), c.rng.randf_range(-3, 3), c.rng.randf_range(-6, 6))
	var t := n.create_tween()
	t.tween_interval(wait)
	t.tween_callback(func() -> void: n.visible = true)
	t.tween_method(func(x: float) -> void:
		var e := 1.0 - pow(1.0 - x, 2.0)
		n.global_position = at.lerp(out, e) + Vector3.UP * high * 4.0 * x * (1.0 - x) * (1.0 - 0.3 * x)
		n.rotation = Vector3(-PI * 0.5, yaw, 0) + spin * pow(1.0 - x, 1.5), 0.0, 1.0, secs)
	t.tween_interval(LIES - secs)
	t.tween_property(n, "scale", Vector3.ONE * 0.01, 0.25)
	t.tween_callback(n.queue_free)
