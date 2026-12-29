extends Node
## Puts together what export.py took out of Yandere Simulator (README.md):
##   godot --path . --windowed res://tools/import/yandere_high/build.tscn -- --nosteam --from=<folder> [--pictures]
## Needs a window: without one Godot forgets where repeated pieces stand. --pictures also packs the pictures again (slow).

const TO := "res://assets/maps/yandere_high/"
const RANGE := {"S": 22.0, "M": 45.0}
const SPLIT := 400 ## As in yandere_high.gd.
const LOOK := {"o": "school", "c": "school_cut", "t": "school_clear"}

var data: PackedByteArray
var looks := {}


func _ready() -> void:
	var from: String = Game.args.get("from", "")
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/school.json"))
	data = FileAccess.get_file_as_bytes(from + "/data.bin")
	for n: String in j.piles:
		if Game.args.has("pictures"):
			_pack_pictures(from, n, int(j.piles[n]))
		var m := ShaderMaterial.new()
		m.shader = load("res://src/maps/shaders/%s.gdshader" % LOOK[n[0]])
		m.set_shader_parameter("pile", load(TO + n + ".res"))
		looks[n] = m
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.16, 0.5, 0.62, 0.62)
	water.roughness = 0.08
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	looks["w256"] = water
	var world := Node3D.new()
	world.name = "World"
	var cells := {}
	for c: Dictionary in j.cells:
		var id: String = c.cell + c.size
		if not cells.has(id):
			cells[id] = {"list": [], "size": c.size}
		cells[id].list.append(c)
	for id: String in cells:
		var im := ImporterMesh.new()
		for c: Dictionary in cells[id].list:
			_surface(im, c)
		if cells[id].size != "L":
			im.generate_lods(60.0, 60.0, [])
		var n := MeshInstance3D.new()
		n.mesh = im.get_mesh()
		_add(world, n, cells[id].size, id)
	var shapes := []
	for s: Dictionary in j.shapes:
		var im := ImporterMesh.new()
		for f: Dictionary in s.surf:
			_surface(im, f)
		im.generate_lods(60.0, 60.0, [])
		shapes.append(im.get_mesh())
	for m: Dictionary in j.many:
		var x := data.slice(int(m.at), int(m.at) + int(m.n) * 48).to_float32_array()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = shapes[m.shape]
		mm.instance_count = int(m.n)
		for i in int(m.n):
			var o := i * 12
			mm.set_instance_transform(i, Transform3D(Vector3(x[o], x[o + 1], x[o + 2]), Vector3(x[o + 3], x[o + 4], x[o + 5]), Vector3(x[o + 6], x[o + 7], x[o + 8]), Vector3(x[o + 9], x[o + 10], x[o + 11])))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		_add(world, n, m.size, "many")
	_save(world, "world.scn")
	var solid := Node3D.new()
	solid.name = "Solid"
	var tri := ConcavePolygonShape3D.new()
	tri.backface_collision = true
	tri.set_faces(data.slice(int(j.solid.at), int(j.solid.at) + int(j.solid.n) * 36).to_vector3_array())
	_shape(_body(solid), tri, Transform3D.IDENTITY)
	var bodies := {} # By where they are: one body with thousands of boxes is too much for the physics.
	for b: Array in j.boxes:
		var v: Array = b[2]
		var s := BoxShape3D.new()
		s.size = Vector3(v[12], v[13], v[14])
		var at := Vector3i(floori(v[9] / 24.0), floori(v[10] / 4.0), floori(v[11] / 24.0))
		if not bodies.has(at):
			bodies[at] = _body(solid)
		_shape(bodies[at], s, Transform3D(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), Vector3(v[6], v[7], v[8]), Vector3(v[9], v[10], v[11])))
	_save(solid, "solid.scn")
	print("BUILT")
	get_tree().quit()


func _pack_pictures(from: String, n: String, count: int) -> void:
	var list: Array[Image] = []
	for i in count:
		var im := Image.load_from_file("%s/tex/%s_%04d.png" % [from, n, i])
		im.generate_mipmaps()
		im.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RGB if n[0] == "o" else Image.USED_CHANNELS_RGBA)
		if not list.is_empty() and im.get_format() != list[0].get_format():
			print("ODD ", n, " ", i, " ", im.get_format())
		list.append(im)
	if count > SPLIT: # Only school.gdshader knows about a second file.
		_save_pile(list.slice(SPLIT), n + "_more")
		list = list.slice(0, SPLIT)
	_save_pile(list, n)


static func _save_pile(list: Array[Image], n: String) -> void:
	var a := Texture2DArray.new()
	a.create_from_images(list)
	print(n, " ", list.size(), " ", error_string(ResourceSaver.save(a, TO + n + ".res", ResourceSaver.FLAG_COMPRESS)))


func _surface(im: ImporterMesh, c: Dictionary) -> void:
	var n := int(c.n)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = data.slice(int(c.at[0]), int(c.at[0]) + n * 12).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = data.slice(int(c.at[1]), int(c.at[1]) + n * 12).to_vector3_array()
	a[Mesh.ARRAY_TEX_UV] = data.slice(int(c.at[2]), int(c.at[2]) + n * 8).to_vector2_array()
	a[Mesh.ARRAY_TEX_UV2] = data.slice(int(c.at[3]), int(c.at[3]) + n * 8).to_vector2_array()
	var raw := data.slice(int(c.at[4]), int(c.at[4]) + n * 4)
	var col := PackedColorArray()
	col.resize(n)
	for i in n:
		col[i] = Color8(raw[i * 4], raw[i * 4 + 1], raw[i * 4 + 2], raw[i * 4 + 3]).srgb_to_linear()
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_INDEX] = data.slice(int(c.at[5]), int(c.at[5]) + int(c.i) * 4).to_int32_array()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, looks[c.pile], c.pile)


func _add(world: Node3D, n: GeometryInstance3D, size: String, id: String) -> void:
	if RANGE.has(size):
		n.visibility_range_end = RANGE[size]
	var at := n.get_aabb().get_center()
	if size == "S" or size == "M" and absf(at.x) < 31.0 and absf(at.z) < 38.5: # Small, or furniture under the school's roof.
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.name = id
	world.add_child(n, true)
	n.owner = world


func _shape(body: StaticBody3D, s: Shape3D, x: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = s
	c.transform = x
	body.add_child(c)
	c.owner = body.owner


func _body(solid: Node3D) -> StaticBody3D:
	var b := StaticBody3D.new()
	solid.add_child(b, true)
	b.owner = solid
	return b


func _save(n: Node, file: String) -> void:
	var p := PackedScene.new()
	p.pack(n)
	print(file, " ", error_string(ResourceSaver.save(p, TO + file, ResourceSaver.FLAG_COMPRESS)))
