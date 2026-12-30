extends Node3D
## A low, eight-sided orange plate on a coil. Made of simple shapes.

var _plate: MeshInstance3D
var _coil: Array[MeshInstance3D] = []
var _up := 0.0
var _speed := 0.0


func _init() -> void:
	var base := _disc(0.46, 0.54, 0.08, Color("2f2b33"))
	add_child(base)
	base.position.y = 0.04
	for i in 4:
		var t := TorusMesh.new()
		t.inner_radius = 0.27
		t.outer_radius = 0.37
		t.rings = 10
		t.ring_segments = 5
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("c9ccd6")
		m.metallic = 0.3
		m.roughness = 0.35
		t.material = m
		var n := MeshInstance3D.new()
		n.mesh = t
		n.rotation_degrees = Vector3(9 if i % 2 else -9, 0, 0)
		add_child(n)
		_coil.append(n)
	_plate = _disc(0.66, 0.8, 0.11, Color("ff7a14"))
	var top := _disc(0.42, 0.42, 0.03, Color("ffb45c"))
	_plate.add_child(top)
	top.position.y = 0.06
	add_child(_plate)
	step(0.0)


static func _disc(high: float, low: float, tall: float, c: Color) -> MeshInstance3D:
	var s := CylinderMesh.new()
	s.top_radius = high
	s.bottom_radius = low
	s.height = tall
	s.radial_segments = 8
	s.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	s.material = m
	var n := MeshInstance3D.new()
	n.mesh = s
	return n


func kick() -> void:
	_speed = 16.0


func step(dt: float) -> void:
	_speed += (-_up * 420.0 - _speed * 9.0) * dt
	_up = clampf(_up + _speed * dt, -0.3, 0.75)
	var high := 0.6 + _up
	_plate.position.y = high
	for i in _coil.size():
		_coil[i].position.y = 0.1 + (high - 0.14) * (i + 0.5) / _coil.size()
