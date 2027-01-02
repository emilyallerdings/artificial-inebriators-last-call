extends Node3D
## The Giant Rat's way across the room: straight through a point, from one side of the map to the other. An instance of this is
## the picture of it on the floor, which only the player whose rat it is ever sees. Everybody else gets the hole in the wall, once it is coming.

const Self := preload("res://src/roster/parts/rat_lane.gd")
const HALF := 1.95 ## Half as wide as the rat.
const STEP := 0.75

const ARROWS := "shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, shadows_disabled, depth_draw_never;
uniform float strength = 1.0;
void fragment() { // UV.x across, UV.y in metres along the way.
	float side = abs(UV.x * 2.0 - 1.0);
	float v = fract((UV.y + side * 1.2) / 2.4 - TIME * 2.2);
	float arrow = smoothstep(0.0, 0.05, v) * (1.0 - smoothstep(0.42, 0.47, v)) * (1.0 - smoothstep(0.78, 0.82, side));
	float edge = smoothstep(0.88, 0.91, side);
	ALBEDO = mix(vec3(1.0, 0.16, 0.08), vec3(1.0, 0.72, 0.2), arrow) * 1.5;
	ALPHA = (0.2 + 0.5 * arrow + 0.75 * edge) * strength;
}"

static var _shader: Shader

var _mesh := ImmediateMesh.new()
var _mat := ShaderMaterial.new()
var _hole: Node3D


## The corners round everywhere people can stand, seen from above. Worked out once for each match.
static func border(arena: Arena) -> PackedVector2Array:
	if arena.has_meta("border"):
		return arena.get_meta("border")
	var nav := arena._nav.navigation_mesh
	var points := nav.get_vertices()
	var of := {} ## corner -> the polygons that touch it
	var spots: Array[Vector3] = []
	spots.append_array(arena.map.spawns.slice(0, 30)) # The Wilderness has more than a thousand, and one can walk from each to each.
	spots.append_array(arena.map.drink_spots.slice(0, 30))
	spots.append_array(arena.map.king_spots)
	var first := {}
	for s in spots:
		first[s] = [INF, -1]
	for i in nav.get_polygon_count():
		var poly := nav.get_polygon(i)
		var mid := Vector3.ZERO
		for k in poly:
			mid += points[k] / poly.size()
			(of.get_or_add(points[k].snapped(Vector3.ONE * 0.05), []) as Array).append(i)
		for s in spots:
			var d := s.distance_to(mid)
			if d < first[s][0]:
				first[s] = [d, i]
	var todo := []
	var seen := {}
	for s in spots:
		if first[s][1] >= 0 and not seen.has(first[s][1]):
			seen[first[s][1]] = true
			todo.append(first[s][1])
	var flat := PackedVector2Array()
	while not todo.is_empty(): # Everywhere that can be walked to from there: not the roofs behind the walls.
		for k in nav.get_polygon(todo.pop_back()):
			flat.append(Vector2(points[k].x, points[k].z))
			for j: int in of[points[k].snapped(Vector3.ONE * 0.05)]:
				if not seen.has(j):
					seen[j] = true
					todo.append(j)
	var hull := Geometry2D.convex_hull(flat)
	if hull.size() < 4: # Nothing to go by.
		var r := arena.map.size
		hull = PackedVector2Array([Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r), Vector2(-r, -r)])
	arena.set_meta("border", hull)
	return hull


## How far it is from a point to the border, back and ahead along a direction. A point outside is first moved in.
static func reach(arena: Arena, at: Vector3, way: Vector3) -> Array:
	var hull := border(arena)
	var p := Vector2(at.x, at.z)
	var d := Vector2(way.x, way.z).normalized()
	if not Geometry2D.is_point_in_polygon(p, hull):
		var mid := Vector2.ZERO
		for i in hull.size() - 1:
			mid += hull[i] / (hull.size() - 1)
		var near := p
		var far := INF
		for i in hull.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, hull[i], hull[i + 1])
			if q.distance_to(p) < far:
				far = q.distance_to(p)
				near = q
		p = near.lerp(mid, 0.06)
	var back := 0.0
	var ahead := 0.0
	for i in hull.size() - 1:
		for s: float in [-1.0, 1.0]:
			var hit: Variant = Geometry2D.segment_intersects_segment(p, p + d * s * 300.0, hull[i], hull[i + 1])
			if hit != null:
				if s < 0.0:
					back = maxf(back, p.distance_to(hit))
				else:
					ahead = maxf(ahead, p.distance_to(hit))
	return [Vector3(p.x, at.y, p.y), back, ahead]


## The points along the floor, from border to border, through `at`.
static func path(arena: Arena, at: Vector3, way: Vector3) -> PackedVector3Array:
	var r := reach(arena, at, way)
	way = (way * Vector3(1, 0, 1)).normalized()
	var mid: Vector3 = r[0]
	var out := PackedVector3Array()
	for s: float in [-1.0, 1.0]:
		var y := mid.y
		var far: float = (r[1] if s < 0.0 else r[2]) + 0.8
		var n := int(ceil(far / STEP))
		for i in range(0 if s < 0.0 else 1, n + 1):
			var p := mid + way * s * far * i / n
			var h := arena.ray(Vector3(p.x, y + 1.7, p.z), Vector3(p.x, y - 3.5, p.z))
			if not h.is_empty() and h.normal.y > 0.5: # Over a gap it keeps its height: it is going too fast to fall.
				y = h.position.y
			out.append(Vector3(p.x, y, p.z))
		if s < 0.0:
			out.reverse()
	return out


## open: everybody sees the hole.
static func draw(arena: Arena, seat: int, open: bool) -> Node3D:
	var n: Node3D = Self.new()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = ARROWS
	n._mat.shader = _shader
	n._mat.set_shader_parameter("strength", 1.0)
	arena.fx.add_child(n)
	n.global_position = Vector3.ZERO
	var m := MeshInstance3D.new()
	m.mesh = n._mesh
	m.material_override = n._mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = 1 << (Body.PRIVATE + mini(seat, 7))
	n.add_child(m)
	n._hole = _mouse_hole()
	if not open:
		for part: VisualInstance3D in n._hole.get_children():
			part.layers = m.layers
	n.add_child(n._hole)
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return n


func lay(p: PackedVector3Array) -> void:
	_mesh.clear_surfaces()
	if p.size() < 2:
		return
	var way := ((p[-1] - p[0]) * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP) * HALF
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in p.size():
		var along := p[0].distance_to(p[i])
		for s: float in [-1.0, 1.0]:
			_mesh.surface_set_uv(Vector2(s * 0.5 + 0.5, along))
			_mesh.surface_add_vertex(p[i] + side * s + Vector3.UP * 0.1)
	_mesh.surface_end()
	_hole.global_transform = Transform3D(Basis.looking_at(way), p[0])


## Flashes and goes.
func fade(secs: float) -> void:
	var t := create_tween()
	t.tween_property(_mat, "shader_parameter/strength", 0.0, secs).from(1.3).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_hole, "scale", Vector3.ONE * 0.01, 0.2).set_delay(maxf(secs - 0.2, 0.0))
	t.tween_callback(queue_free)


## A hole at the foot of the wall, as mice have in cartoons, but for this one. It opens toward -Z.
static func _mouse_hole() -> Node3D:
	var n := Node3D.new()
	for k: Array in [[1.0, Color(0.005, 0.004, 0.01), 0.0], [1.13, Color("e8a13a"), 0.06]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rim := []
		var w: float = HALF * 1.05 * k[0]
		rim.append(Vector3(-w, 0, k[2]))
		for i in 17:
			var a := PI - PI * i / 16.0
			rim.append(Vector3(cos(a) * w, 1.0 + sin(a) * w, k[2]))
		rim.append(Vector3(w, 0, k[2]))
		for i in rim.size() - 1:
			for q: Vector3 in [Vector3(0, 0.6, k[2]), rim[i], rim[i + 1]]:
				st.add_vertex(q)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = k[1]
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	return n
