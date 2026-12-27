class_name Ghosting
extends ColorRect
## What somebody sees who was hit by the 5,000-polygon toothbrush (the buff "ghosting"): their screen keeps showing where things were.
## One for each View, under the interface, only there while it is needed.

const SECS := [0.05, 0.1, 0.16, 0.24, 0.34] ## How old each of the ghosts is.

var view: View
var _past: Array[Vector3] = [] ## yaw, pitch, when
var _t := 0.0
var _strong := 0.0


static func keep(v: View) -> void:
	if v.f.has_buff("ghosting") and not v.has_node("Ghosting"):
		var g := Ghosting.new()
		g.name = "Ghosting"
		g.view = v
		v.add_child(g)
		v.move_child(g, v.hud.get_index())


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://src/fx/shaders/ghosting.gdshader")
	m.set_shader_parameter("view", view.port.get_texture())
	material = m


func _process(dt: float) -> void:
	_t += dt
	var left: float = view.f.buffs.ghosting.left if view.f.has_buff("ghosting") else 0.0
	_strong = move_toward(_strong, clampf(left / 1.6, 0.0, 1.0), dt * 5.0)
	if left <= 0.0 and _strong <= 0.0:
		queue_free()
		return
	var turn := view.cam.global_rotation
	_past.push_front(Vector3(turn.y, turn.x, _t))
	while _past.size() > 2 and _t - _past[-1].z > 0.5:
		_past.pop_back()
	var tall := deg_to_rad(view.cam.fov)
	var wide := tall * size.x / maxf(size.y, 1.0)
	var was := PackedVector2Array()
	for s: float in SECS:
		var old := _past[-1]
		for p in _past:
			if _t - p.z >= s:
				old = p
				break
		was.append(Vector2(angle_difference(old.x, turn.y) / wide, -(turn.x - old.y) / tall).limit_length(0.17))
	material.set_shader_parameter("was", was)
	material.set_shader_parameter("strong", _strong)
