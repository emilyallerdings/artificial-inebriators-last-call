class_name Choking
extends ColorRect
## What somebody sees who breathes Yani's smoke (the buffs "cough" and "choke"): it gets dark, and only a small pool in the middle is left that
## comes and goes with every cough. One for each View, under the interface, only there while it is needed.

const STRONG := {"cough": 0.45, "choke": 0.7}

var view: View
var _strong := 0.0
var _t := 0.0


static func _much(f: Fighter) -> float:
	var most := 0.0
	for id: String in STRONG:
		if f.alive() and f.has_buff(id) and f.buffs[id].fields.get("coughing", false):
			most = maxf(most, STRONG[id])
	return most


static func keep(v: View) -> void:
	if _much(v.f) > 0.0 and not v.has_node("Choking"):
		var g := Choking.new()
		g.name = "Choking"
		g.view = v
		v.add_child(g)
		v.move_child(g, v.hud.get_index())


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://src/fx/shaders/choking.gdshader")
	material = m


func _process(dt: float) -> void:
	_t += dt
	var much := _much(view.f) if is_instance_valid(view.f) else 0.0
	_strong = move_toward(_strong, much, dt * (4.0 if much > _strong else 1.6))
	if much <= 0.0 and _strong <= 0.0:
		queue_free()
		return
	material.set_shader_parameter("strong", _strong)
	material.set_shader_parameter("t", _t)
