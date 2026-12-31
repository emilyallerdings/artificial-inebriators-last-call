extends Node
## Keeps what the graphics card has already been taught. Godot throws a shader away with the last material that uses it, and effects
## make their materials new every time: without this every dash had its shaders built again, a stutter each time (worst where the
## driver's own cache does not help: on Direct3D 12 Godot has none). So one small material of every kind stays here for good.
## Models and sounds stay for the match, instead of coming from the disk for every shot.

static var _kinds := {} ## Kind of material: one of them.
static var _files := {} ## Path: resource.
static var _looked := {} ## Materials that have been here already, by their number.
static var _blank: Texture2D
static var _fields := {} ## Class: the properties that decide which shader it gets.

const PlasmaBeam := preload("res://src/roster/parts/plasma_beam.gd")
const SHADERS := "res://src/fx/shaders/"
## Ordinary materials that many moves make for themselves.
const PLAIN: Array[Dictionary] = [
	{"transparency": 1}, {"transparency": 1, "rim_enabled": true}, {"cull_mode": 2, "shading_mode": 0},
	{"transparency": 1, "cull_mode": 2, "shading_mode": 0},
	{"transparency": 1, "cull_mode": 2, "shading_mode": 0, "billboard_mode": 1, "billboard_keep_scale": true},
	{"transparency": 1, "blend_mode": 1, "shading_mode": 0},
	{"transparency": 1, "blend_mode": 1, "shading_mode": 0, "cull_mode": 2},
]
static var _rehearsed := {} ## Shaders that have been built since the game began.

var _new: Array[Node] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is GeometryInstance3D or n is FogVolume or n is CanvasItem:
			_new.append(n))


func _exit_tree() -> void:
	_kinds.clear()
	_looked.clear()
	_rehearsed.clear()
	_files.clear()
	_blank = null


## A frame later: many get their material just after they are added.
func _process(_dt: float) -> void:
	if _new.is_empty():
		return
	var all := _new
	_new = []
	for n: Variant in all:
		if is_instance_valid(n):
			look(n)


## load() for things that come and go during a match.
static func file(path: String) -> Resource:
	var r: Resource = _files.get(path)
	if r == null:
		r = load(path)
		_files[path] = r
	return r


## Something that has been loaded elsewhere already.
static func keep(path: String, r: Resource) -> void:
	_files[path] = r


## Behind the curtain of the loading screen: builds every shader these fighters' scripts carry, or the first one to use a move stops the
## game for it, up to some seconds on a new PC. Found by themselves: constants that hold a shader or its text, also in the scripts a script
## preloads. A shader's text put together inside a function isn't found.
static func rehearse(arena: Arena) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var found := {}
	var seen := {}
	for f in arena.fighters:
		_search(f.def.get_script(), found, seen)
	for s: Script in [BlackRoom, RedSlash]:
		_search(s, found, seen)
	for file_ in ResourceLoader.list_directory(SHADERS):
		if file_.ends_with(".gdshader"):
			found[SHADERS + file_] = load(SHADERS + file_)
	var all := Node3D.new()
	arena.add_child(all)
	all.position = Vector3(0, -900, 0)
	for key: Variant in found:
		if _rehearsed.has(key):
			continue
		_rehearsed[key] = true
		var m := ShaderMaterial.new()
		m.shader = found[key]
		if m.shader.get_mode() == Shader.MODE_SPATIAL:
			var i := MeshInstance3D.new()
			i.mesh = QuadMesh.new()
			i.material_override = m
			all.add_child(i)
		m.get_rid()
		stay(m)
	for look_: Dictionary in PLAIN:
		var m := StandardMaterial3D.new()
		for p: String in look_:
			m.set(p, look_[p])
		var i := MeshInstance3D.new()
		i.mesh = QuadMesh.new()
		i.material_override = m
		all.add_child(i)
		stay(m)
	arena.get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if is_instance_valid(all):
			all.queue_free())


static func _search(s: Script, found: Dictionary, seen: Dictionary) -> void:
	if s == null or seen.has(s):
		return
	seen[s] = true
	_search(s.get_base_script(), found, seen)
	var all := s.get_script_constant_map()
	for name_: String in all:
		var v: Variant = all[name_]
		for x: Variant in (v.values() if v is Dictionary else [v]):
			if x is Script:
				_search(x, found, seen)
			elif x is Shader:
				found[x.resource_path] = x
			elif x is String and x.contains("shader_type"):
				for text in _finished(x):
					if not found.has(text) and not _rehearsed.has(text):
						var made := Shader.new()
						made.code = text
						found[text] = made


## The beams' shaders have words in them that are swapped before use.
static func _finished(text: String) -> Array[String]:
	text = text.replace("NOISE", PlasmaBeam.NOISE)
	if text.contains("BLEND"):
		return [text.replace("BLEND", "blend_add"), text.replace("BLEND", "blend_mix")]
	return [text]


## Before a new match.
static func forget_files() -> void:
	_files.clear()
	Sfx.forget()
	_looked.clear()


static func look(n: Node) -> void:
	if n is CanvasItem or n is FogVolume:
		stay(n.material)
		return
	stay(n.material_override)
	stay(n.material_overlay)
	if n is MeshInstance3D:
		_mesh(n.mesh)
		for i in n.get_surface_override_material_count():
			stay(n.get_surface_override_material(i))
	elif n is MultiMeshInstance3D and n.multimesh:
		_mesh(n.multimesh.mesh)
	elif n is CPUParticles3D:
		_mesh(n.mesh)
	elif n is GPUParticles3D:
		stay(n.process_material)
		for i in n.draw_passes:
			_mesh(n.get_draw_pass_mesh(i))


static func _mesh(m: Mesh) -> void:
	if m:
		for i in m.get_surface_count():
			stay(m.surface_get_material(i))


static func stay(m: Material) -> void:
	while m:
		if _looked.has(m.get_instance_id()): # Shared ones come back with every spark.
			return
		_looked[m.get_instance_id()] = true
		if m is ShaderMaterial:
			if m.shader and not _kinds.has(m.shader):
				_kinds[m.shader] = true
		elif m is BaseMaterial3D or m is ParticleProcessMaterial:
			var kind := _kind(m)
			if not _kinds.has(kind):
				_kinds[kind] = _twin(m)
		m = m.next_pass


static func _kind(m: Material) -> int:
	var c := m.get_class()
	if not _fields.has(c):
		var names: Array[StringName] = []
		for p in m.get_property_list():
			if p.type in [TYPE_BOOL, TYPE_INT, TYPE_OBJECT] and p.usage & PROPERTY_USAGE_STORAGE \
					and not p.name in ["resource_local_to_scene", "render_priority", "next_pass", "script"]:
				names.append(p.name)
		_fields[c] = names
	var is_so: Array = [c]
	for p: StringName in _fields[c]:
		var v: Variant = m.get(p)
		is_so.append(v != null if v == null or v is Object else v)
	return is_so.hash()


## The same shader without the big pictures.
static func _twin(m: Material) -> Material:
	if not m is BaseMaterial3D:
		return m
	if _blank == null:
		_blank = ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8))
	var t: Material = m.duplicate()
	t.next_pass = null
	for p: StringName in _fields[m.get_class()]:
		if t.get(p) is Texture2D:
			t.set(p, _blank)
	t.get_rid() # Godot only gives a material its shader once somebody asks for it.
	return t
