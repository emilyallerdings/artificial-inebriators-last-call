extends ColorRect
## Everything in harsh green light, for as long as Smonk lasts; in all colours, one after the other, if he drew the cat. One for each View, under the interface and his hands.

const Montage := preload("res://src/roster/parts/montage.gd")
const RISE := 4.0 ## A second.
const GREEN := Color(0.24, 0.72, 0.08)
const ROUNDS := 0.8 ## Times through the rainbow in a second. Not much faster: flashing quickly is bad for some eyes.

var view: View
var buff := ""
var _strong := 0.0
var _t := 0.0
var _rainbow := false


static func keep(f: Fighter, v: View, buff_: String) -> void:
	if not f.has_buff(buff_) or v.has_node("SmonkLight"):
		return
	var g := new()
	g.name = "SmonkLight"
	g.view = v
	g.buff = buff_
	v.add_child(g)
	v.move_child(g, (v.get_node("Hands") if v.has_node("Hands") else v.hud).get_index())


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://src/fx/shaders/smonk_light.gdshader")
	material = m


func _process(dt: float) -> void:
	var f := view.f
	var on := is_instance_valid(f) and f.alive() and f.has_buff(buff)
	_t += dt
	if on:
		_rainbow = f.mem.get("logo", 0) == Montage.CAT_LOGO
	_strong = move_toward(_strong, 1.0 if on else 0.0, dt * RISE)
	if _strong <= 0.0 and not on:
		queue_free()
		return
	(material as ShaderMaterial).set_shader_parameter("strong", _strong)
	(material as ShaderMaterial).set_shader_parameter("lamp", Color.from_hsv(fposmod(_t * ROUNDS, 1.0), 0.89, 0.8) if _rainbow else GREEN)
