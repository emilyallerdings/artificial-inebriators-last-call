extends Node3D
## Yoda's 2001 Honda Civic, put together out of its shell, its windows and four times the same wheel (src_art/fighters_a/yoda_props.py).
## It stands on y = 0 with its middle over the origin, and +Z is ahead. The driver sits on its left (+X).

const NOSE := 2.22 ## Metres from the middle to the front bumper.
const WIDE := 0.86 ## Half of its width.
const SEAT := Vector3(0.36, 0.24, -0.2) ## Where the feet of a driver of one metre are, had they stood up in it.
const AXLES := [1.33, -1.29]
const RADIUS := 0.3
const PLATE := "KET 2001"

var speed := 0.0 ## m/s, for the wheels.
var _wheels: Array[Node3D] = []


func _init() -> void:
	add_child(_model("civic"))
	var glass := _model("civic_glass")
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.32, 0.42, 0.42, 0.2)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.roughness = 0.08
	pane.metallic_specular = 0.7
	for m: MeshInstance3D in glass.find_children("*", "MeshInstance3D", true, false):
		m.material_override = pane
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	for f: float in AXLES:
		for s: float in [1.0, -1.0]:
			var w := _model("civic_wheel")
			var hub := Node3D.new()
			hub.position = Vector3(s * 0.74, RADIUS, f)
			hub.rotation.y = 0.0 if s > 0.0 else PI # The hubcap is on the outside.
			hub.add_child(w)
			w.set_meta("way", s)
			add_child(hub)
			_wheels.append(w)
	for at: Array in [[Vector3(0, 0.475, NOSE + 0.008), 0.0], [Vector3(0, 0.6, -2.245), PI]]:
		var l := Label3D.new()
		l.text = PLATE
		l.font_size = 64
		l.pixel_size = 0.0011
		l.outline_size = 0
		l.modulate = Color("1c2a6b")
		l.shaded = true
		l.position = at[0]
		l.rotation.y = at[1]
		add_child(l)
	var beam := SpotLight3D.new()
	beam.position = Vector3(0, 0.62, NOSE)
	beam.rotation.y = PI
	beam.light_color = Color("fff0c8")
	beam.light_energy = 3.0
	beam.spot_range = 11.0
	beam.spot_angle = 32.0
	add_child(beam)


func _process(dt: float) -> void:
	for w in _wheels:
		w.rotate_object_local(Vector3.RIGHT, speed / RADIUS * dt * float(w.get_meta("way")))


static func _model(id: String) -> Node3D:
	return (load("res://assets/weapons/%s.glb" % id) as PackedScene).instantiate()
