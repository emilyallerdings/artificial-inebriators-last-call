extends Node3D
## The storm over the whole arena while Vergil sits in his chair. The looks go along with each camera; the push is done by whoever moves the pushed.

var way := Vector3.BACK
var left := 10.0
var noise: AudioStreamPlayer
var _bolt := 1.5
var _arena: Arena
var _rounds: Array[Node3D] = []


static func begin(c: Cast, to: Vector3, secs: float) -> Node3D:
	var s: Node3D = load("res://src/roster/parts/vergil_storm.gd").new()
	s.way = to
	s.left = secs
	s._arena = c.arena
	c.arena.fx.add_child(s)
	return s


static func end(s: Variant) -> void:
	if is_instance_valid(s):
		s._stop()


## Every machine, every tick: everybody else goes along with the wind, each on the machine that moves them. Walking against it is possible.
static func push(c: Cast, wind: Vector3, dt: float) -> void:
	for v in c.arena.enemies(c.f):
		if not v.is_local or v.noclip or v.safe > 0.0 or v.state == Fighter.S.HELD or v.flag("anchored") or v.flag("braced") or v.flag("stopped") or not v.ladder.is_empty():
			continue
		var hit := v.move_and_collide(wind * dt)
		if hit:
			v.move_and_collide(hit.get_remainder().slide(hit.get_normal()))


func _ready() -> void:
	noise = AudioStreamPlayer.new()
	noise.bus = &"Sfx"
	noise.stream = Sfx.clip("sfx/vergil/storm")
	noise.volume_db = -40.0
	add_child(noise)
	if noise.stream:
		noise.play()
		noise.finished.connect(noise.play)
	create_tween().tween_property(noise, "volume_db", -5.0, 0.8)
	for i in maxi(_arena.views.size(), 1): # Everybody at this screen gets their own round them.
		var round_ := Node3D.new()
		add_child(round_)
		round_.add_child(_rain())
		round_.add_child(_gusts())
		_rounds.append(round_)


## Slanting streaks that come down all round the camera.
func _rain() -> GPUParticles3D:
	var fall := (way * 0.75 + Vector3.DOWN).normalized()
	return _sheet(700, 0.7, fall, 26.0, Vector2(0.02, 0.9), Color(0.72, 0.8, 0.95, 0.38), Vector3(16, 6, 16), 6.0)


## What the wind carries over the floor: dust and dead leaves.
func _gusts() -> GPUParticles3D:
	return _sheet(160, 1.1, way, 17.0, Vector2(0.05, 1.6), Color(0.95, 0.78, 0.5, 0.3), Vector3(16, 3, 16), 0.5)


func _sheet(count: int, life: float, dir: Vector3, speed: float, size: Vector2, color: Color, box: Vector3, high: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.direction = dir
	m.spread = 3.0
	m.initial_velocity_min = speed * 0.8
	m.initial_velocity_max = speed * 1.2
	m.gravity = Vector3.ZERO
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = box
	m.particle_flag_align_y = true
	p.process_material = m
	var q := QuadMesh.new()
	q.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	q.material = mat
	p.draw_pass_1 = q
	p.amount = count
	p.lifetime = life
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	p.position = Vector3.UP * high - dir * speed * life * 0.4
	return p


func _process(dt: float) -> void:
	for i in _rounds.size():
		var cam: Camera3D = _arena.views[i].cam if i < _arena.views.size() else get_viewport().get_camera_3d()
		if cam:
			_rounds[i].global_position = cam.global_position - cam.global_basis.z * 7.0 * Vector3(1, 0, 1)
	left -= dt
	_bolt -= dt
	if _bolt <= 0.0 and left > 0.5:
		_bolt = randf_range(1.6, 3.2)
		_lightning()


func _lightning() -> void:
	var at := _rounds[randi() % _rounds.size()].global_position + Vector3(randf_range(-22, 22), 0, randf_range(-22, 22))
	var fx := _arena.fx
	var from := at + Vector3.UP * 24.0
	for i in 7:
		var to := at + Vector3.UP * (24.0 - 4.0 * (i + 1)) + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6))
		fx.beam(from, to, Color(0.9, 0.93, 1.0), 0.07, 0.22)
		from = to
	fx.light(at + Vector3.UP * 9.0, Color(0.85, 0.9, 1.0), 9.0, 45.0, 0.22)
	Sfx.at("sfx/vergil/thunder", at + Vector3.UP * 6.0, -4.0, randf_range(0.9, 1.1))


func _stop() -> void:
	left = 0.0
	set_process(false)
	for p: GPUParticles3D in find_children("*", "GPUParticles3D", true, false):
		p.emitting = false
	var t := create_tween()
	t.tween_property(noise, "volume_db", -50.0, 1.0)
	t.tween_callback(queue_free)
