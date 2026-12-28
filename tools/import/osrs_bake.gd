extends Node3D
## Packs the pieces from fit_osrs.py into scenes the game loads in one go: world.scn (what is seen) and solid.scn (what is bumped into).
##   godot --headless --path . res://tools/import/osrs_bake.tscn -- --nosteam --from=<folder with pieces> [--area=lumbridge] --pictures=<folder with textures>

## How far away things are drawn, by size: pebbles and grass, stones and stumps, trees, and the ground with all that is large.
const FAR := [55.0, 110.0, 210.0, 0.0]

var bytes: PackedByteArray
var folder := "res://assets/maps/wilderness/"


func part(r: Array) -> PackedByteArray:
	return bytes.slice(int(r[0]), int(r[1]))


func mesh_of(list: Array, looks: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	for d: Dictionary in list:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = part(d.v).to_vector3_array()
		a[Mesh.ARRAY_COLOR] = part(d.c).to_color_array()
		a[Mesh.ARRAY_INDEX] = part(d.i).to_int32_array()
		if d.has("uv"):
			a[Mesh.ARRAY_TEX_UV] = part(d.uv).to_vector2_array()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(m.get_surface_count() - 1, looks[d.kind])
	return m


## See gielinor_moving.gdshaderinc.
func moving(d: Dictionary, pictures: Texture2DArray) -> GeometryInstance3D:
	var places := Image.create_from_data(int(d.corners), int(d.frames), false, Image.FORMAT_RGBAF, part(d.m))
	places.convert(Image.FORMAT_RGBAH)
	var moves := ImageTexture.create_from_image(places)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	a[Mesh.ARRAY_VERTEX].resize(int(d.corners))
	a[Mesh.ARRAY_COLOR] = part(d.c).to_color_array()
	if d.has("uv"):
		a[Mesh.ARRAY_TEX_UV] = part(d.uv).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2] = part(d.has).to_vector2_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var lo := Vector3(d.lo[0], d.lo[1], d.lo[2])
	var box := AABB(lo, Vector3(d.hi[0], d.hi[1], d.hi[2]) - lo)
	m.custom_aabb = box
	var looks: Array[ShaderMaterial] = []
	for file: String in ["gielinor_moving", "gielinor_moving_clear"]:
		var s := ShaderMaterial.new()
		s.shader = load("res://src/maps/shaders/%s.gdshader" % file)
		s.set_shader_parameter("moves", moves)
		s.set_shader_parameter("frame_time", float(d.time))
		s.set_shader_parameter("together", d.together)
		if d.has("uv") and looks.is_empty():
			s.set_shader_parameter("pictures", pictures)
		looks.append(s)
	looks[0].next_pass = looks[1]
	m.surface_set_material(0, looks[0])
	var n: GeometryInstance3D
	if d.at.is_empty(): # The map puts it where it belongs.
		n = MeshInstance3D.new()
		n.mesh = m
		n.visible = false
	else:
		n = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = d.at.size()
		var all := AABB()
		for k in d.at.size():
			var p := Vector3(d.at[k][0], d.at[k][1], d.at[k][2])
			mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, p))
			var b := AABB(box.position + p, box.size)
			all = b if k == 0 else all.merge(b)
		mm.custom_aabb = all
		n.multimesh = mm
		if not d.together: # Sails and wheels are seen from anywhere.
			n.visibility_range_end = 210.0 + Vector2(all.size.x, all.size.z).length() * 0.5
	n.name = "Moving_" + str(d.name)
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d.together else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func far(n: GeometryInstance3D, box: AABB, cls: int) -> void:
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if FAR[cls] > 0.0: # Measured from the middle of the piece.
		n.visibility_range_end = FAR[cls] + Vector2(box.size.x, box.size.z).length() * 0.5
	if cls == 0:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ready() -> void:
	folder = "res://assets/maps/%s/" % Game.args.get("area", "wilderness")
	DirAccess.make_dir_recursive_absolute(folder)
	var from := str(Game.args.from) + "/"
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "pieces.json"))
	bytes = FileAccess.get_file_as_bytes(from + "pieces.bin")
	var root := Node3D.new()
	root.name = "World"
	var corner := Vector2(j.corner[0], j.corner[1])
	var high := part(j.high).to_float32_array()
	var pictures: Array[Image] = []
	for i in 120:
		var file := "%s/%d.png" % [Game.args.pictures, i]
		var p := Image.load_from_file(file) if FileAccess.file_exists(file) and (j.textures as Array).has(float(i)) else Image.create(128, 128, false, Image.FORMAT_RGBA8)
		p.convert(Image.FORMAT_RGBA8)
		if p.get_width() != 128:
			p.resize(128, 128)
		p.generate_mipmaps()
		pictures.append(p)
	var book := Texture2DArray.new()
	book.create_from_images(pictures)
	var ground := ImageTexture.create_from_image(Image.create_from_data(int(j.n) + 1, int(j.n) + 1, false, Image.FORMAT_RF, part(j.high)))
	var looks := {}
	for bend: bool in [false, true]:
		var set_ := {}
		for kind: String in ["plain", "clear", "tex"]:
			var m := ShaderMaterial.new()
			m.shader = load("res://src/maps/shaders/gielinor%s.gdshader" % ("_clear" if kind == "clear" else ""))
			m.set_shader_parameter("corner", corner)
			m.set_shader_parameter("tile", j.tile)
			m.set_shader_parameter("last", float(j.n) - 0.001)
			if bend:
				m.set_shader_parameter("bend", true)
				m.set_shader_parameter("high", ground)
			if kind == "tex":
				m.set_shader_parameter("textured", true)
				m.set_shader_parameter("pictures", book)
			set_[kind] = m
		looks[bend] = set_
	for b: Dictionary in j.baked:
		var n := MeshInstance3D.new()
		(b.mesh as Dictionary).kind = b.kind
		n.mesh = mesh_of([b.mesh], looks[false])
		far(n, n.mesh.get_aabb(), int(b.cls))
		root.add_child(n)
	var meshes := []
	for s: Dictionary in j.shapes:
		meshes.append(mesh_of(s.parts, looks[s.bend]))
	for g: Dictionary in j.many:
		var s: Dictionary = j.shapes[int(g.shape)]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[int(g.shape)]
		mm.instance_count = int(g.n)
		mm.buffer = part(g.buffer).to_float32_array()
		var a := Vector3(g.from[0] + s.lo[0], g.low + s.lo[1] - 2.0, g.from[2] + s.lo[2])
		var box := AABB(a, Vector3(g.to[0] + s.hi[0], g.high + s.hi[1] + 2.0, g.to[2] + s.hi[2]) - a)
		mm.custom_aabb = box
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		far(n, box, int(g.cls))
		root.add_child(n)
	for d: Dictionary in j.moving:
		root.add_child(moving(d, book), true)
	for n in root.get_children():
		n.owner = root
	root.set_meta("high", high)
	root.set_meta("hot", part(j.hot))
	root.set_meta("closed", part(j.closed))
	root.set_meta("fence", part(j.fence).to_float32_array())
	root.set_meta("corner", corner)
	root.set_meta("tile", float(j.tile))
	root.set_meta("tiles", int(j.n))
	root.set_meta("sea", float(j.sea))
	root.set_meta("pictures", book)
	save(root, "world.scn")
	var solid := Node3D.new()
	solid.name = "Solid"
	for d: Dictionary in j.solid:
		var body := StaticBody3D.new()
		body.name = d.name
		solid.add_child(body)
		body.owner = solid
		var c := CollisionShape3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(part(d.v).to_vector3_array())
		c.shape = shape
		body.add_child(c)
		c.owner = solid
	save(solid, "solid.scn")
	get_tree().quit()


func save(root: Node3D, file: String) -> void:
	var p := PackedScene.new()
	p.pack(root)
	print(file, " ", error_string(ResourceSaver.save(p, folder + file, ResourceSaver.FLAG_COMPRESS)), " %.1f MB, %d nodes" % [FileAccess.get_file_as_bytes(folder + file).size() / 1e6, root.get_child_count()])
	root.free()
