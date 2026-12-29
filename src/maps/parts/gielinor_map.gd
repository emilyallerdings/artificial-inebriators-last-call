class_name GielinorMap extends MapKit
## A piece of the world of Old School RuneScape (Wilderness, Lumbridge): what tools/import/osrs_bake.gd packed, and where its ground lies.
## An invisible fence keeps people in the part that is played on. Where a player comes near, a see-through wall shows where it runs.

var _high := PackedFloat32Array()
var _hot := PackedByteArray()
var _closed := PackedByteArray() ## By tile: nobody gets there.
var _world: Node3D
var _corner := Vector2.ZERO ## The south-western one. North is -z.
var _tile := 1.2
var _tiles := 448 ## Along a side.
var _wall: MeshInstance3D
var _wall_look: ShaderMaterial

const WALL_HIGH := 62.0 ## Over the lids of all these maps.
const WALL_SEEN := 11.0 ## From how near. As in fence.gdshader.


## Puts up world.scn and solid.scn from a folder, with water beyond the edges.
func gielinor(folder: String) -> void:
	var world: Node3D = (Keep.file(folder + "world.scn") as PackedScene).instantiate()
	add_child(world)
	_high = world.get_meta("high")
	_hot = world.get_meta("hot")
	_world = world
	_closed = world.get_meta("closed", PackedByteArray())
	_corner = world.get_meta("corner")
	_tile = world.get_meta("tile")
	_tiles = world.get_meta("tiles", 448)
	add_child((Keep.file(folder + "solid.scn") as PackedScene).instantiate())
	_sea(world.get_meta("sea"), world.get_meta("pictures"))
	_build_wall(world.get_meta("fence", PackedFloat32Array()))


func tick(_dt: float) -> void:
	_keep_up()
	_keep_in()
	_show_wall()


## Whether a place lies behind the fence.
func _shut(x: float, z: float) -> bool:
	var i := int(floorf((x - _corner.x) / _tile))
	var k := int(floorf((_corner.y - z) / _tile))
	return i < 0 or k < 0 or i >= _tiles or k >= _tiles or _closed[k * _tiles + i] == 1


## The ground is only a skin: whoever a fast move pushes through it is put back on top. Nothing on these maps lies under it.
func _keep_up() -> void:
	for f in arena.fighters:
		var p := f.global_position
		if f.is_local and f.alive() and p.y < _h(p.x, p.z) - 0.9:
			f.global_position = _on(p.x, p.z)
			f.velocity = Vector3(f.velocity.x * 0.3, 0.0, f.velocity.z * 0.3)
			f.reset_physics_interpolation()


## Somebody thrown hard enough can break through the fence. Their own machine puts them back where they were last.
func _keep_in() -> void:
	for f in arena.fighters:
		if not f.is_local or not f.alive():
			continue
		var p := f.global_position
		if not _shut(p.x, p.z):
			f.mem.inside = p
		elif f.mem.has("inside") and _shut(p.x + 1.3, p.z) and _shut(p.x - 1.3, p.z) and _shut(p.x, p.z + 1.3) and _shut(p.x, p.z - 1.3):
			f.global_position = f.mem.inside
			f.velocity = Vector3(0, minf(f.velocity.y, 0.0), 0)
			f.reset_physics_interpolation()


## The wall along the fence, from pieces of five numbers: x and z of both ends, and how far along the first one is.
func _build_wall(fence: PackedFloat32Array) -> void:
	var points := PackedVector3Array()
	var along := PackedVector2Array() ## How far along, and the height of the ground there.
	for i in range(0, fence.size(), 5):
		var a := Vector2(fence[i], fence[i + 1])
		var b := Vector2(fence[i + 2], fence[i + 3])
		var n := maxi(1, ceili(a.distance_to(b) / _tile)) # Short ones, to follow the ground.
		for k in n:
			var c := []
			for u: float in [float(k) / n, float(k + 1) / n]:
				var p := a.lerp(b, u)
				c.append([p, Vector2(fence[i + 4] + a.distance_to(b) * u, _h(p.x, p.y))])
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var e: Array = c[q[0]]
				points.append(Vector3(e[0].x, WALL_HIGH if q[1] == 1 else e[1].y - 2.0, e[0].y))
				along.append(e[1])
	if points.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = along
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_wall_look = ShaderMaterial.new()
	_wall_look.shader = load("res://src/maps/shaders/fence.gdshader")
	_wall = MeshInstance3D.new()
	_wall.mesh = m
	_wall.material_override = _wall_look
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_wall.visible = false
	add_child(_wall)


## Lights it up round the people who play on this machine, not round bots.
func _show_wall() -> void:
	if _wall == null:
		return
	var near := PackedVector4Array()
	for f in arena.fighters:
		if f.is_local and f.bot == null and f.alive() and _near_fence(f.global_position):
			var c := f.center()
			near.append(Vector4(c.x, c.y, c.z, 1.0))
	_wall.visible = not near.is_empty()
	if _wall.visible:
		near.resize(8)
		_wall_look.set_shader_parameter("people", near)


func _near_fence(p: Vector3) -> bool:
	for r: float in [1.5, 4.0, 7.0, WALL_SEEN]:
		for k in 12:
			var d := Vector2.from_angle(TAU * k / 12.0) * r
			if _shut(p.x + d.x, p.z + d.y):
				return true
	return false


## Water beyond the edges, in the same texture as the game's.
func _sea(level: float, pictures: Texture2DArray) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/maps/shaders/gielinor.gdshader")
	m.set_shader_parameter("textured", true)
	m.set_shader_parameter("pictures", pictures)
	var a := _corner.x
	var b := a + _tiles * _tile
	var south := _corner.y
	var north := south - _tiles * _tile
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0.66, 1.0 / 255.0, 0.0))
	for r: Array in [[a - 700, north - 700, a, south + 700], [b, north - 700, b + 700, south + 700], [a, north - 700, b, north], [a, south, b, south + 700]]:
		for p: Vector2 in [Vector2(r[0], r[1]), Vector2(r[2], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[3])]:
			st.set_uv((p - _corner) / _tile)
			st.add_vertex(Vector3(p.x, level, p.y))
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


## The height of the ground.
func _h(x: float, z: float) -> float:
	var p := (Vector2(x - _corner.x, _corner.y - z) / _tile).clamp(Vector2.ZERO, Vector2.ONE * (_tiles - 0.01))
	var n := int(p.y) * (_tiles + 1) + int(p.x)
	var u := p.x - int(p.x)
	return lerpf(lerpf(_high[n], _high[n + 1], u), lerpf(_high[n + _tiles + 1], _high[n + _tiles + 2], u), p.y - int(p.y))


func _on(x: float, z: float, up := 0.15) -> Vector3:
	return Vector3(x, _h(x, z) + up, z)
