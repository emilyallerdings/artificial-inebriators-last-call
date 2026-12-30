extends RefCounted
## A game controller, made here: two grips, two sticks, a cross, four coloured buttons, shoulder buttons and a light. 0.17 m wide; its top side is +Y,
## the shoulder buttons are at +Z. And what is left of one that met a wall.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const BLACK := Color("17181d")
const BUTTONS := [Color("4fd46a"), Color("ef4a4a"), Color("4a8cf0"), Color("f3c43c")]


static func make() -> Node3D:
	var shell := StandardMaterial3D.new()
	shell.albedo_color = BLACK
	shell.roughness = 0.42
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("2c2e36")
	dark.roughness = 0.7
	var n := Node3D.new()
	var middle := MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.034
	body.height = 0.15
	middle.mesh = body
	middle.material_override = shell
	middle.rotation.z = PI * 0.5
	middle.scale = Vector3(0.62, 1.0, 1.05) # x is up once it lies down.
	n.add_child(middle)
	for s: float in [-1.0, 1.0]:
		var grip := MeshInstance3D.new()
		var g := CapsuleMesh.new()
		g.radius = 0.022
		g.height = 0.092
		grip.mesh = g
		grip.material_override = shell
		grip.position = Vector3(s * 0.066, -0.006, -0.036)
		grip.rotation = Vector3(PI * 0.5 - 0.22, 0, s * 0.38)
		n.add_child(grip)
		n.add_child(Kit2.part(Kit2.tube(0.0125, 0.0125, 0.006, 20), dark, Vector3(s * 0.03, 0.021, -0.014)))
		n.add_child(Kit2.part(Kit2.tube(0.006, 0.006, 0.014, 12), dark, Vector3(s * 0.03, 0.027, -0.014)))
		n.add_child(Kit2.part(Kit2.tube(0.0095, 0.0105, 0.005, 20), dark, Vector3(s * 0.03, 0.035, -0.014)))
		var shoulder := Kit.bar(Vector3(0.042, 0.014, 0.016), dark)
		shoulder.position = Vector3(s * 0.054, 0.008, 0.032)
		shoulder.rotation.y = s * 0.2
		n.add_child(shoulder)
	for i in 4:
		var way := Vector3(sin(i * PI * 0.5), 0, -cos(i * PI * 0.5))
		var knob := Kit.orb(0.0058, Kit.glow(BUTTONS[i], 0.5))
		knob.position = Vector3(0.058, 0.02, 0.008) + way * 0.0125
		n.add_child(knob)
	for size: Vector3 in [Vector3(0.028, 0.006, 0.009), Vector3(0.009, 0.006, 0.028)]:
		var bar := Kit.bar(size, dark)
		bar.position = Vector3(-0.058, 0.021, 0.008)
		n.add_child(bar)
	var light := Kit.orb(0.006, Kit.glow(Color("9fb4ff"), 3.0))
	light.position = Vector3(0, 0.021, 0.012)
	n.add_child(light)
	return n


## It comes apart: black plastic, and the buttons.
static func shatter(arena: Arena, at: Vector3) -> void:
	for i in 5:
		arena.fx.burst(at, {"count": 16 if i == 0 else 4, "speed": 9.0, "color": BLACK if i == 0 else BUTTONS[i - 1], "add": false, "size": 0.17 if i == 0 else 0.1, "life": 0.9, "gravity": 18.0, "grow": 0.8, "box": 0.2})
	arena.fx.sparks(at, Vector3.UP, Color("ffd9a0"), 14, 9.0)
