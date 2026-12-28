class_name Drowsy
extends ColorRect
## What somebody sees who listened to the recorder for too long (the buff "drowsy"): the picture sways and swims, and their eyes keep falling
## shut. One for each View, under the interface, only there while it is needed. The reticle stays where it is, so aiming takes some care.

var view: View
var _strong := 0.0
var _t := 0.0


static func keep(v: View) -> void:
	if v.f.has_buff("drowsy") and not v.has_node("Drowsy"):
		var g := Drowsy.new()
		g.name = "Drowsy"
		g.view = v
		v.add_child(g)
		v.move_child(g, v.hud.get_index())


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://src/fx/shaders/drowsy.gdshader")
	m.set_shader_parameter("view", view.port.get_texture())
	material = m


func _process(dt: float) -> void:
	_t += dt
	var left: float = view.f.buffs.drowsy.left if view.f.has_buff("drowsy") else 0.0
	_strong = move_toward(_strong, clampf(left / 1.2, 0.0, 1.0), dt * 1.6)
	if left <= 0.0 and _strong <= 0.0:
		queue_free()
		return
	# The lids hang a little, sink further every two seconds and a bit, and jerk open again.
	var x := fposmod(_t, 2.3) / 2.3
	var nod := smoothstep(0.35, 0.8, x) * (1.0 - smoothstep(0.86, 0.93, x))
	material.set_shader_parameter("lids", (0.015 + 0.12 * nod) * _strong)
	material.set_shader_parameter("strong", _strong)
	material.set_shader_parameter("t", _t)
	material.set_shader_parameter("wide", size.x / maxf(size.y, 1.0))
