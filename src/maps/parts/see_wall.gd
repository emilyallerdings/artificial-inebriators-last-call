class_name SeeWall
extends MeshInstance3D
## The see-through wall that shows where a map ends (fence.gdshader), only near people who play on this machine. It stops nobody: put `unseen` boxes behind it.

const SEEN := 11.0 ## From how near, as in the shader.

var ends: Array = [] ## Stretches of it, each two Vector2 (x, z).


## ground: what gives the height at a Vector2, for a wall that follows the ground. Without it, it stands at `foot`.
func _init(ends_: Array = [], foot := 0.0, top := 30.0, ground := Callable()) -> void:
	ends = ends_
	var points := PackedVector3Array()
	var along := PackedVector2Array()
	for p: Array in ends:
		var n := maxi(int((p[0] as Vector2).distance_to(p[1]) / 2.0), 1) if ground.is_valid() else 1
		for i in n:
			var a := (p[0] as Vector2).lerp(p[1], float(i) / n)
			var b := (p[0] as Vector2).lerp(p[1], float(i + 1) / n)
			var ha: float = ground.call(a) if ground.is_valid() else foot
			var hb: float = ground.call(b) if ground.is_valid() else foot
			for q: Array in [[a, ha, ha], [b, hb, hb], [b, top, hb], [a, ha, ha], [b, top, hb], [a, top, ha]]:
				points.append(Vector3(q[0].x, q[1], q[0].y))
				along.append(Vector2((p[0] as Vector2).distance_to(q[0]), q[2]))
	if points.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = along
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = m
	var look := ShaderMaterial.new()
	look.shader = load("res://src/maps/shaders/fence.gdshader")
	material_override = look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Every tick. Lights it up round people, not round bots.
func show_round(arena: Arena) -> void:
	var near := PackedVector4Array()
	for f in arena.fighters:
		if f.is_local and f.bot == null and f.alive():
			var c := f.center()
			for p: Array in ends:
				if Geometry2D.get_closest_point_to_segment(Vector2(c.x, c.z), p[0], p[1]).distance_to(Vector2(c.x, c.z)) < SEEN:
					near.append(Vector4(c.x, c.y, c.z, 1.0))
					break
	visible = not near.is_empty()
	if visible:
		near.resize(8)
		(material_override as ShaderMaterial).set_shader_parameter("people", near)
