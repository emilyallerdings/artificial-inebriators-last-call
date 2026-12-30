extends Node3D
## A mouth that isn't there until he bites: two rubbery jaws that swell out of his face, with cartoon spikes for teeth that grow along, and snap shut.

const LIP := Color("7a1428")
const TOOTH := Color("f6f4ee")

var _top := Node3D.new()
var _low := Node3D.new()
var _teeth: Array[Node3D] = []


func _init() -> void:
	for half: Array in [[_top, 1.0], [_low, -1.0]]:
		var jaw: Node3D = half[0]
		add_child(jaw)
		jaw.position.z = -0.16 # They turn round their corners.
		var s := SphereMesh.new()
		s.is_hemisphere = true
		s.radius = 0.3
		s.height = 0.3
		s.radial_segments = 12
		s.rings = 4
		var m := StandardMaterial3D.new()
		m.albedo_color = LIP
		s.material = m
		var shell := MeshInstance3D.new()
		shell.mesh = s
		shell.position.z = 0.22
		shell.scale = Vector3(1.0, 0.62 * half[1], 1.2)
		jaw.add_child(shell)
		for i in 9:
			var a := deg_to_rad(lerpf(-100.0, 100.0, i / 8.0))
			var long := 0.2 if i % 2 == 0 else 0.13
			var c := CylinderMesh.new()
			c.bottom_radius = 0.042
			c.top_radius = 0.0
			c.height = long
			c.radial_segments = 5
			var white := StandardMaterial3D.new()
			white.albedo_color = TOOTH
			c.material = white
			var t := MeshInstance3D.new()
			t.mesh = c
			t.position.y = long * 0.45
			var root := Node3D.new()
			root.position = Vector3(sin(a) * 0.27, 0, 0.22 + cos(a) * 0.32)
			root.rotation = Vector3(PI if half[1] > 0.0 else 0.0, 0, sin(a) * 0.2)
			root.add_child(t)
			jaw.add_child(root)
			_teeth.append(root)
	visible = false


## x: how far into the bite, 0-1. Shut at 0.5.
func bite(x: float) -> void:
	visible = x > 0.02 and x < 0.98
	if not visible:
		return
	var grown := smoothstep(0.0, 0.42, x) * (1.0 - smoothstep(0.74, 1.0, x))
	var open := smoothstep(0.02, 0.4, x) if x < 0.44 else 1.0 - smoothstep(0.44, 0.5, x)
	var rubber := sin(x * 34.0) * 0.09 * (1.0 - absf(x - 0.5))
	scale = Vector3(1.0 + rubber, 1.0 - rubber + 0.35 * open, 1.0 + 0.5 * open) * (0.08 + 1.55 * grown)
	_top.rotation.x = -deg_to_rad(8.0 + 38.0 * open)
	_low.rotation.x = deg_to_rad(4.0 + 46.0 * open)
	for i in _teeth.size():
		_teeth[i].scale = Vector3.ONE * (0.25 + 1.0 * smoothstep(0.05 + 0.02 * (i % 9), 0.4, x))
