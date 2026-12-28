class_name Darkness
extends MeshInstance3D
## The whole map goes dark: a wave of it runs out from a point and swallows everything it passes; end() sucks it back in, and all is as it
## was, because nothing on the map was ever changed. Looks only. Round every fighter a little light is left, so that people can go on
## fighting. One for the arena, however many ask for it.

const WIDE := 190.0
const OUT := 0.95
const BACK := 0.75

static var _now: Darkness

var arena: Arena
var _users := 0
var _reach := 0.0
var _mat := ShaderMaterial.new()
var _tw: Tween


static func begin(a: Arena, at: Vector3) -> void:
	if not is_instance_valid(_now) or _now.is_queued_for_deletion() or _now.arena != a:
		_now = Darkness.new()
		_now.arena = a
		a.add_child(_now)
	_now._users += 1
	if _now._users > 1:
		return
	_now._mat.set_shader_parameter("mid", at)
	Sfx.step_back(true)
	_now._go(WIDE, OUT, Tween.EASE_IN)


static func end(a: Arena, at: Vector3) -> void:
	if not is_instance_valid(_now) or _now.arena != a or _now._users <= 0:
		return
	_now._users -= 1
	if _now._users > 0:
		return
	_now._mat.set_shader_parameter("mid", at)
	Sfx.step_back(false)
	_now._go(0.0, BACK, Tween.EASE_OUT)
	_now._tw.tween_callback(_now.queue_free)


func _init() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mesh = q
	_mat.shader = load("res://src/fx/shaders/darkness.gdshader")
	_mat.render_priority = -120 # Before everything else that is see-through.
	material_override = _mat
	custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	gi_mode = GI_MODE_DISABLED


func _exit_tree() -> void:
	if _users > 0: # The match is over before it was.
		_users = 0
		Sfx.step_back(false)


func _go(to: float, secs: float, how: Tween.EaseType) -> void:
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_method(func(r: float) -> void:
		_reach = r
		_mat.set_shader_parameter("reach", r), _reach, to, secs).set_trans(Tween.TRANS_CUBIC).set_ease(how)


func _process(_dt: float) -> void:
	var who := PackedVector4Array()
	for f in arena.fighters:
		if f.alive() and f.visible and not f.flag("unseen") and who.size() < 8:
			var p := f.get_global_transform_interpolated().origin
			who.append(Vector4(p.x, p.y, p.z, f.def.height * f.size()))
	for n: Node3D in get_tree().get_nodes_in_group("in_the_dark"):
		if who.size() < 10:
			var p := n.get_global_transform_interpolated().origin
			who.append(Vector4(p.x, p.y, p.z, 1.75))
	var n := who.size()
	who.resize(10)
	_mat.set_shader_parameter("who", who)
	_mat.set_shader_parameter("people", n)
