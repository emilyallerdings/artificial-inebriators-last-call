extends ColorRect
## White-hot: what the camera of the missile and the helicopter shows (see trickshot_streaks.gd). One for each View, under the interface, only
## there while it is needed. People glow in it, whatever they wear and however dark it is.

const Streaks := preload("res://src/roster/parts/trickshot_streaks.gd")
const HOT := 1 << 20 ## A render layer that nothing is on: it tells hot.gdshader which cameras see heat.

static var _heat: ShaderMaterial

var view: View
var _t := 0.0


static func keep(f: Fighter, v: View) -> void:
	if Streaks.eye(f) in ["missile", "chopper"] and not v.has_node("StreakLens"):
		var g := new()
		g.name = "StreakLens"
		g.view = v
		v.add_child(g)
		v.move_child(g, v.hud.get_index())


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://src/fx/shaders/thermal.gdshader")
	m.set_shader_parameter("view", view.port.get_texture())
	material = m
	if _heat == null:
		_heat = ShaderMaterial.new()
		_heat.shader = load("res://src/fx/shaders/hot.gdshader")
		_heat.render_priority = 5
	_process(0.0)


func _process(dt: float) -> void:
	_t += dt
	var what := Streaks.eye(view.f) if is_instance_valid(view.f) and view.f.def.has_method("_intervention") else ""
	if what not in ["missile", "chopper"]:
		_cool()
		queue_free()
		return
	view.cam.cull_mask |= HOT
	for f in view.arena.fighters:
		if f.body and f.body._overlay:
			f.body._overlay.next_pass = _heat
	material.set_shader_parameter("t", _t)
	material.set_shader_parameter("px", size)
	material.set_shader_parameter("tube", 1.0 if what == "chopper" else 0.35)


func _cool() -> void:
	if is_instance_valid(view) and is_instance_valid(view.arena):
		for f in view.arena.fighters:
			if is_instance_valid(f) and f.body and f.body._overlay:
				f.body._overlay.next_pass = null


func _exit_tree() -> void:
	_cool()
