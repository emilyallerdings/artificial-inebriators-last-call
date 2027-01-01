extends MeshInstance3D
## Somebody on fire, as Minecraft shows it: its own flames (fire_0 and fire_1) in layers up the whole body, always turned to the camera, 20 pictures
## a second. Only the lowest layer is in front of them, or nobody could see who it is. There as long as they have the buff "ablaze". Only for show; each machine has its own.

const Self := preload("res://src/roster/parts/burning.gd")
const FRAMES := 32

static var _mats: Array[StandardMaterial3D] = []

var v: Fighter


static func on(v_: Fighter) -> void:
	if v_ is Phantom or is_instance_valid(v_.get_meta("burning") if v_.has_meta("burning") else null):
		return
	var n: MeshInstance3D = Self.new()
	n.v = v_
	n.mesh = _layers(v_.def.radius * 2.0, v_.def.height)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	v_.set_meta("burning", n)
	v_.add_child(n)


func _process(_dt: float) -> void:
	if not v.has_buff("ablaze") or not v.alive():
		v.remove_meta("burning")
		queue_free()
		return
	visible = v.visible and v.seen_by == 0 and not v.flag("unseen") # Fire doesn't give away who is hiding.
	scale = Vector3.ONE * v.size()
	for m in _mats:
		m.uv1_offset.y = (Time.get_ticks_msec() / 50 % FRAMES) / float(FRAMES)


## As the original stacks them: each layer a bit higher and narrower than the one below, the two pictures in turn.
static func _layers(wide: float, high: float) -> ArrayMesh:
	if _mats.is_empty():
		_ready_mats()
	var tools: Array[SurfaceTool] = []
	for m in _mats:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		s.set_material(m)
		tools.append(s)
	for i in 4:
		var s := tools[i % 2]
		var half := wide * 0.72 * pow(0.9, i)
		var low := 0.0 if i == 0 else high * (0.22 * i - 0.14)
		var z := wide * (0.5 if i == 0 else -0.35 - 0.05 * i)
		var u := Vector2(0, 1) if i / 2 % 2 == 0 else Vector2(1, 0)
		for k: Array in [[-1, 0], [-1, 1], [1, 1], [-1, 0], [1, 1], [1, 0]]:
			s.set_normal(Vector3.BACK)
			s.set_uv(Vector2(u.x if k[0] < 0 else u.y, 1.0 - k[1]))
			s.add_vertex(Vector3(k[0] * half, low + k[1] * high * (0.42 if i == 0 else 0.5), z))
	var out := ArrayMesh.new()
	for s in tools:
		s.commit(out)
	return out


static func _ready_mats() -> void:
	var from := (Keep.file("res://assets/weapons/steve_fire.glb") as PackedScene).instantiate()
	var found := {}
	for m: MeshInstance3D in from.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var was: BaseMaterial3D = m.mesh.surface_get_material(i)
			found[was.resource_name] = was.albedo_texture
	from.free()
	for id: String in ["fire_0", "fire_1"]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.billboard_keep_scale = true
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.albedo_texture = found[id]
		m.uv1_scale = Vector3(1, 1.0 / FRAMES, 1)
		_mats.append(m)
