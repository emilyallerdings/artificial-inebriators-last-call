extends Node
## Keeps what the graphics card has already been taught. Godot throws a shader away with the last material that uses it, and effects
## make their materials new every time: without this every dash had its shaders built again, a stutter each time (worst where the
## driver's own cache does not help: on Direct3D 12 Godot has none). So one small material of every kind stays here for good.
## Models and sounds stay for the match, instead of coming from the disk for every shot.

static var _kinds := {} ## Kind of material: one of them.
static var _files := {} ## Path: resource.
static var _blank: Texture2D
static var _fields := {} ## Class: the properties that decide which shader it gets.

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


## Before a new match.
static func forget_files() -> void:
	_files.clear()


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
