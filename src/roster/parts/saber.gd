extends Node3D
## Yoda's lightsaber: the hilt his model came with, and a blade as thick as Lego makes them, white in the middle and green around it. +Z is where it points.

const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const GREEN := Color("3dff57")
const MOUTH := 0.205 ## Where the blade comes out of the hilt.
const LENGTH := 0.78

var out := 1.0 ## How much of the blade is out, 0-1.
var _blade := Node3D.new()
var _light := OmniLight3D.new()
var _t := 0.0


static func on(body: Body) -> Node3D:
	var s: Node3D = new()
	body.attach(s, "DEF-hand.R", "blade", Vector3(0, 0, -0.01))
	return s


func _init() -> void:
	add_child((load("res://assets/weapons/yoda_saber.glb") as PackedScene).instantiate())


func _ready() -> void: # Not in _init: what is there by then is dressed like a thing of metal.
	add_child(_blade)
	_blade.position.z = MOUTH
	var core := StandardMaterial3D.new()
	core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.albedo_color = Color(0.82, 1.25, 0.8)
	for one: Array in [[0.013, core], [0.025, Kit2.light_mat(Color("1fe03a"), 1.0, 0.75)], [0.046, Kit2.light_mat(Color("1fe03a"), 0.7, 0.2)]]:
		var c := CapsuleMesh.new()
		c.radius = one[0]
		c.height = LENGTH + one[0]
		c.radial_segments = 12
		c.rings = 4
		_blade.add_child(Kit2.part(c, one[1], Vector3(0, 0, LENGTH * 0.5), Vector3(90, 0, 0), false))
	_light.light_color = GREEN
	_light.omni_range = 2.6
	_light.shadow_enabled = false
	_light.position.z = MOUTH + LENGTH * 0.5
	add_child(_light)


func _process(dt: float) -> void:
	_t += dt
	_blade.visible = out > 0.02
	_blade.scale = Vector3(1, 1, maxf(out, 0.02))
	_light.light_energy = out * (0.4 + 0.08 * sin(_t * 47.0))
