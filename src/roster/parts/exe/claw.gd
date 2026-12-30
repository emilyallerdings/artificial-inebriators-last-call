extends Node3D
## What comes out of his chest: a long limb of plated joints that whips about like a tentacle, with three hooked talons at its end. Of our own design,
## made of simple shapes. It hangs on the body and works in the body's space (ahead is -Z).

const JOINTS := 15
const FLESH := Color("5b1220")
const PLATE := Color("2a0c16")
const HORN := Color("e9dfc6")

## From and to where the tip goes, in degrees: round him (left is above 0), and up.
const WAYS := [[-85.0, 80.0, 6.0, 2.0], [85.0, -80.0, 2.0, 10.0], [-14.0, 10.0, 95.0, -14.0], [0.0, 0.0, -20.0, -88.0]]

var reach := 4.4
var _bits: Array[Node3D] = []
var _hand := Node3D.new()
var _talons: Array[Node3D] = []


static func _frustum(low: float, high: float, tall: float, color: Color, sides := 6) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = low
	c.top_radius = high
	c.height = tall
	c.radial_segments = sides
	c.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	c.material = m
	var n := MeshInstance3D.new()
	n.mesh = c
	return n


func _init() -> void:
	for i in JOINTS:
		var x := float(i) / (JOINTS - 1)
		var wide := lerpf(0.13, 0.062, x)
		var bit := Node3D.new()
		var flesh := _frustum(wide, wide * 0.8, 1.0, FLESH)
		bit.add_child(flesh)
		var plate := _frustum(wide * 1.45, wide * 0.9, 0.5, PLATE, 5)
		plate.position = Vector3(0, -0.12, 0)
		bit.add_child(plate)
		add_child(bit)
		_bits.append(bit)
	add_child(_hand)
	var palm := _frustum(0.08, 0.15, 0.2, PLATE, 5)
	_hand.add_child(palm)
	for i in 3:
		var t := Node3D.new()
		t.rotation.y = i * TAU / 3.0
		var a := _frustum(0.055, 0.042, 0.36, FLESH, 5)
		a.position = Vector3(0, 0.2, 0.17)
		a.rotation.x = 0.75
		var b := _frustum(0.05, 0.0, 0.52, HORN, 4)
		b.position = Vector3(0, 0.52, 0.2)
		b.rotation.x = -0.45
		t.add_child(a)
		t.add_child(b)
		_hand.add_child(t)
		_talons.append(t)
	visible = false


## way: which of WAYS. x: how far into the blow, 0-1. root: where it leaves the chest, tilt: the aim up or down, both in the body's space.
func whip(way: int, x: float, root: Vector3, tilt := 0.0) -> void:
	var out := smoothstep(0.0, 0.3, x) * (1.0 - smoothstep(0.72, 1.0, x))
	visible = out > 0.03
	if not visible:
		return
	var tip := root + _dir(way, smoothstep(0.24, 0.62, x), tilt) * reach * out
	var slow := root + _dir(way, smoothstep(0.32, 0.8, x), tilt) * reach * out * 0.62 # The middle comes late.
	slow += Vector3(0, sin(x * 9.0) * 0.35 * out, 0)
	var first := root + Vector3(0, 0.06, -0.55) * out
	var last := root
	for i in JOINTS:
		var p := _curve(root, first, slow, tip, float(i + 1) / JOINTS)
		var ripple := sin(i * 0.9 - x * 26.0) * 0.07 * out * sin(PI * float(i + 1) / JOINTS)
		p += Vector3(ripple, ripple * 0.6, 0)
		_lay(_bits[i], last, p)
		last = p
	var ahead := (tip - _curve(root, first, slow, tip, 0.9)).normalized()
	_hand.position = tip
	_hand.basis = _up_to(ahead)
	for t in _talons: # Closes as it tears through.
		t.rotation.x = lerpf(0.35, -0.25, smoothstep(0.3, 0.6, x))


func _dir(way: int, k: float, tilt: float) -> Vector3:
	var w: Array = WAYS[way]
	var a := deg_to_rad(lerpf(w[0], w[1], k))
	var up := deg_to_rad(lerpf(w[2], w[3], k)) + (tilt if way < 3 else 0.0)
	return Vector3(-sin(a) * cos(up), sin(up), -cos(a) * cos(up))


static func _curve(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	return a.bezier_interpolate(b, c, d, t)


static func _up_to(d: Vector3) -> Basis:
	if d.length() < 0.001:
		return Basis.IDENTITY
	return Basis(Quaternion(Vector3.UP, d.normalized())) if d.normalized().y > -0.999 else Basis(Vector3.RIGHT, PI)


static func _lay(n: Node3D, a: Vector3, b: Vector3) -> void:
	n.position = (a + b) * 0.5
	n.basis = _up_to(b - a) * Basis.from_scale(Vector3(1, maxf(a.distance_to(b) * 1.12, 0.001), 1))
