class_name JumpPad
extends Node3D
## A sprung steel plate that throws you along an arc to a set point.

var to := Vector3.ZERO
var high := 3.0
var color := Color("ffb03a")
var _plate: MeshInstance3D


func _ready() -> void:
	var rim := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.95
	c.bottom_radius = 1.1
	c.height = 0.12
	rim.mesh = c
	rim.material_override = ArenaMap.mat("Metal063", Color("6d6f78"), 1.0)
	add_child(rim)
	rim.position.y = 0.06
	_plate = MeshInstance3D.new()
	var p := CylinderMesh.new()
	p.top_radius = 0.7
	p.bottom_radius = 0.7
	p.height = 0.08
	_plate.mesh = p
	_plate.material_override = ArenaMap.glow(color, 2.2)
	add_child(_plate)
	_plate.position.y = 0.13
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 1.5
	l.omni_range = 4.0
	add_child(l)
	l.position.y = 0.8


func _physics_process(_dt: float) -> void:
	var a := Arena.current
	if a == null:
		return
	for f in a.fighters:
		if not f.alive() or f.state == Fighter.S.HELD or f.mem.get("pad_t", -9.0) > a.clock - 0.6:
			continue
		var d := f.global_position - global_position
		if absf(d.y) < 0.8 and Vector2(d.x, d.z).length() < 1.15:
			f.mem.pad_t = a.clock
			_go(f)


func _go(f: Fighter) -> void:
	_plate.position.y = 0.45
	create_tween().tween_property(_plate, "position:y", 0.13, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Sfx.at("jump_pad", global_position)
	Arena.current.fx.ring(global_position + Vector3.UP * 0.2, 2.2, color)
	f.body.squash(0.35)
	if not f.is_local:
		return
	var g := Fighter.GRAVITY
	var goal := to if to.is_finite() else f.global_position
	var top := maxf(goal.y, f.global_position.y) + high
	var up := sqrt(2.0 * g * (top - f.global_position.y))
	var secs := up / g + sqrt(2.0 * (top - goal.y) / (g * 1.25))
	var flat := (goal - f.global_position) / secs
	f.dash(Vector3(flat.x, 0, flat.z), secs * 0.96, false)
	f.velocity.y = up
