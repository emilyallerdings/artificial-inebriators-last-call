extends Node3D
## Somebody who has been made sad: a small dark cloud over their head that rains on nobody but them. Hangs on the fighter and goes by itself.
##   SadCloud.on(f, "Sadness")

const Self := preload("res://src/roster/parts/sad_cloud.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const PUFFS := [Vector3(0, 0.05, 0), Vector3(0.24, 0, 0.03), Vector3(-0.25, 0.01, -0.02), Vector3(0.1, 0.12, -0.08), Vector3(-0.1, 0.13, 0.06), Vector3(0.05, -0.01, 0.16), Vector3(-0.06, 0, -0.17)]
const SIZES := [0.23, 0.17, 0.18, 0.18, 0.17, 0.16, 0.15]

var f: Fighter
var buff := ""
var _age := 0.0
var _rain := GPUParticles3D.new()


static func on(who: Fighter, buff_: String) -> void:
	if who.has_node("SadCloud"):
		return
	var n := Self.new()
	n.name = "SadCloud"
	n.f = who
	n.buff = buff_
	who.add_child(n)


func _ready() -> void:
	var grey := Kit.matte(Color("5d6675"), 1.0)
	for i in PUFFS.size():
		var p := Kit.orb(SIZES[i], grey)
		p.position = PUFFS[i]
		p.scale.y = 0.8
		add_child(p)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.3, 0.02, 0.2)
	m.direction = Vector3.DOWN
	m.spread = 0.0
	m.initial_velocity_min = 2.6
	m.initial_velocity_max = 3.2
	m.gravity = Vector3(0, -6, 0)
	var drop := QuadMesh.new()
	drop.size = Vector2(0.014, 0.16)
	var blue := StandardMaterial3D.new()
	blue.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blue.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blue.albedo_color = Color(0.45, 0.7, 1.0, 0.75)
	blue.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	drop.material = blue
	_rain.draw_pass_1 = drop
	_rain.process_material = m
	_rain.amount = 30
	_rain.lifetime = 0.45
	_rain.position.y = -0.1
	_rain.visibility_aabb = AABB(Vector3(-1, -3, -1), Vector3(2, 4, 2))
	add_child(_rain)
	_place()


func _physics_process(dt: float) -> void:
	if not f.alive() or not f.has_buff(buff):
		queue_free()
		return
	_age += dt
	_place()


func _place() -> void:
	visible = not f.flag("vanish")
	position = Vector3(sin(_age * 1.3) * 0.05, f.def.height * f.size() + 0.55 + sin(_age * 2.1) * 0.03, 0)
	scale = Vector3.ONE * minf(_age / 0.15 + 0.05, 1.0)
