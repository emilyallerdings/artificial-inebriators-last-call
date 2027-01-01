extends Node3D
## The storm over the whole arena while Vergil sits in his chair. The looks go along with each camera; the push is done by whoever moves the pushed.
## Black clouds close in all round, a whirlwind stands over the chair with him in its eye, and lightning strikes all over the place.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Jagged := preload("res://src/roster/parts/jagged.gd")
const BLUE := Color("6fb4ff")
const WIDE := 55.0 ## Metres to the clouds.
const TALL := 20.0 ## The whirlwind.

const NOISE := "
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p, float w) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); float a = mod(i.x, w), b = mod(i.x + 1.0, w);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y); }
float cloud(vec2 p, float w) { return noise(p, w) * 0.55 + noise(p * 2.0 + 7.0, w * 2.0) * 0.3 + noise(p * 4.0 + 3.0, w * 4.0) * 0.15; }"

const CLOUDS := "shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
uniform float level = 0.0;
uniform float flash = 0.0;" + NOISE + "
void fragment() {
	float up = 1.0 - UV.y * 2.0;
	float c = cloud(vec2(UV.x * 14.0 + TIME * 0.9 + up * 2.0, up * 11.0), 14.0);
	float d = cloud(vec2(UV.x * 34.0 + TIME * 2.2 + up * 4.0, up * 24.0 + 20.0), 34.0);
	float thick = smoothstep(0.34, 0.72, c * 0.65 + d * 0.42);
	ALBEDO = mix(vec3(0.008, 0.012, 0.03), vec3(0.03, 0.045, 0.095), thick * thick) + vec3(0.16, 0.24, 0.5) * flash * pow(thick, 4.0);
	ALPHA = level * smoothstep(-0.25, 0.15, up) * mix(0.86, 0.98, thick);
}"

const WHIRL := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float level = 0.0;
uniform float speed = 1.0;
uniform vec3 tint : source_color;" + NOISE + "
void fragment() {
	float h = 1.0 - UV.y;
	float s = cloud(vec2(UV.x * 5.0 + TIME * 5.0 * speed, h * 34.0 - TIME * 3.0), 5.0); // Long thin bands that go round and climb.
	float big = cloud(vec2(UV.x * 6.0 + TIME * 3.0 * speed, h * 6.0 - TIME), 6.0);
	s = s * 0.7 + big * 0.3;
	float line = smoothstep(0.5, 0.72, s);
	float edge = smoothstep(0.0, 0.12, h) * (1.0 - smoothstep(0.6, 1.0, h));
	edge *= mix(0.22, 1.0, smoothstep(0.1, 0.32, h)); // Thin where people stand: they have to see each other.
	edge *= smoothstep(0.05, 0.5, abs(dot(NORMAL, VIEW)));
	ALBEDO = tint * (0.15 + line * 2.0) * edge * level * smoothstep(0.36, 0.64, s);
}"

static var _shaders := {}

var way := Vector3.BACK
var left := 10.0
var noise: AudioStreamPlayer
var _bolt := 0.5
var _slash := 0.2
var _level := 0.0
var _flash := 0.0
var _sky: ShaderMaterial
var _whirls: Array[ShaderMaterial] = []
var _eye: OmniLight3D
var _him: Fighter
var _arena: Arena
var _rounds: Array[Node3D] = []


static func begin(c: Cast, to: Vector3, secs: float) -> Node3D:
	var s: Node3D = load("res://src/roster/parts/vergil_storm.gd").new()
	s.way = to
	s.left = secs
	s._arena = c.arena
	s._him = c.f
	c.arena.fx.add_child(s)
	s.global_position = Kit.floor_at(c.arena, c.f.global_position)
	s._break_loose()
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
	create_tween().tween_property(noise, "volume_db", -2.0, 0.6)
	_sky = _look("clouds", CLOUDS)
	var dome := SphereMesh.new()
	dome.radius = WIDE
	dome.height = WIDE * 2.0
	_show(dome, _sky)
	for w: Array in [[2.3, 7.0, 1.0, BLUE], [3.1, 9.5, 0.6, Color(0.5, 0.62, 0.9)]]:
		var m := _look("whirl", WHIRL)
		m.set_shader_parameter("tint", w[3])
		m.set_shader_parameter("speed", w[2])
		var c := CylinderMesh.new()
		c.bottom_radius = w[0]
		c.top_radius = w[1]
		c.height = TALL
		c.radial_segments = 40
		c.cap_top = false
		c.cap_bottom = false
		_show(c, m).position.y = TALL * 0.5
		_whirls.append(m)
	_eye = OmniLight3D.new()
	_eye.light_color = BLUE
	_eye.omni_range = 14.0
	_eye.light_energy = 0.0
	_eye.position.y = 3.5
	add_child(_eye)
	add_child(_leaves())
	for i in maxi(_arena.views.size(), 1): # Everybody at this screen gets their own round them.
		var round_ := Node3D.new()
		add_child(round_)
		round_.add_child(_rain())
		round_.add_child(_gusts())
		round_.add_child(_mist())
		_rounds.append(round_)


static func _look(id: String, code: String) -> ShaderMaterial:
	if not _shaders.has(id):
		_shaders[id] = Shader.new()
		_shaders[id].code = code
	var m := ShaderMaterial.new()
	m.shader = _shaders[id]
	return m


func _show(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _shake(at: Vector3, much: float) -> void:
	for w: Variant in _arena.views:
		w.shake_at(at, much)


## The first moment of it: everything at once.
func _break_loose() -> void:
	var fx := _arena.fx
	var at := global_position + Vector3.UP * 0.1
	for i in 3:
		fx.ring(at + Vector3.UP * 0.25 * i, 7.0 + 6.0 * i, BLUE, 0.45 + 0.15 * i)
	fx.burst(at + Vector3.UP, {"count": 70, "speed": 20.0, "color": BLUE, "size": 0.09, "stretch": 6.0, "life": 0.7, "gravity": 3.0, "box": 1.0})
	fx.smoke(at, 4.0, Color(0.1, 0.12, 0.2, 0.5), 30, 1.0)
	fx.light(at + Vector3.UP * 3.0, BLUE, 12.0, 40.0, 0.5)
	for i in 4: # Round him, never on him.
		var a := TAU * (i + 0.5) / 4.0
		_strike(at + Vector3(sin(a), 0, cos(a)) * 4.5)
	_shake(at, 0.9)


## Slanting streaks that come down all round the camera.
func _rain() -> GPUParticles3D:
	var fall := (way * 0.75 + Vector3.DOWN).normalized()
	return _sheet(2400, 0.6, fall, 34.0, Vector2(0.022, 1.3), Color(0.74, 0.84, 1.0, 0.42), Vector3(16, 6, 16), 6.0)


## What the wind carries over the floor: dust and dead leaves.
func _gusts() -> GPUParticles3D:
	return _sheet(420, 0.8, way, 30.0, Vector2(0.035, 3.2), Color(0.75, 0.87, 1.0, 0.3), Vector3(16, 3.5, 16), 1.5)


## Torn clouds that race along low over the floor.
func _mist() -> GPUParticles3D:
	var p := _sheet(46, 1.3, way, 20.0, Vector2(5.0, 2.6), Color(0.3, 0.38, 0.55, 0.16), Vector3(18, 0.8, 18), 0.6)
	var mat := (p.draw_pass_1 as QuadMesh).material as StandardMaterial3D
	mat.albedo_texture = Fx.puff()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	(p.process_material as ParticleProcessMaterial).particle_flag_align_y = false
	return p


## Whatever lay about goes round and round him, higher and higher.
func _leaves() -> GPUParticles3D:
	var p := _sheet(150, 2.2, Vector3.UP, 4.5, Vector2(0.07, 0.12), Color(0.55, 0.7, 1.0, 0.9), Vector3.ONE, 0.3)
	var m := p.process_material as ParticleProcessMaterial
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = 3.4
	m.emission_ring_inner_radius = 2.4
	m.emission_ring_height = 0.4
	m.orbit_velocity_min = 0.0
	m.velocity_pivot = Vector3.ZERO
	m.tangential_accel_min = 26.0
	m.tangential_accel_max = 40.0
	m.radial_accel_min = -16.0
	m.radial_accel_max = -9.0
	p.position = Vector3.UP * 0.3
	p.local_coords = true
	return p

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
	_slash -= dt
	_level = move_toward(_level, 1.0, dt * 2.5)
	_flash = move_toward(_flash, 0.0, dt * 3.0)
	_light_up()
	if _slash <= 0.0 and left > 0.3 and is_instance_valid(_him): # His cuts fly round with the wind.
		_slash = randf_range(0.12, 0.24)
		var a := randf() * TAU
		var far := randf_range(2.6, 5.0)
		var at := global_position + Vector3(sin(a) * far, randf_range(0.4, 5.0), cos(a) * far)
		var along := Vector3(cos(a), randf_range(-0.35, 0.35), -sin(a)) * randf_range(1.2, 2.6)
		_arena.fx.beam(at - along, at + along, BLUE if randf() < 0.6 else Color(0.9, 0.95, 1.0), 0.035, 0.2)
	if _bolt <= 0.0 and left > 0.5:
		_bolt = randf_range(0.5, 1.0) # Never more than two flashes a second: some people can't stand it.
		_lightning()


func _lightning() -> void:
	var at := _rounds[randi() % _rounds.size()].global_position + Vector3(randf_range(-22, 22), 0, randf_range(-22, 22))
	at = Kit.floor_at(_arena, at)
	_strike(at)
	_flash = 1.0
	_arena.fx.light(at + Vector3.UP * 9.0, Color(0.75, 0.85, 1.0), 11.0, 45.0, 0.3)
	_shake(at, 0.35)
	Sfx.at("sfx/vergil/thunder", at + Vector3.UP * 6.0, -4.0, randf_range(0.85, 1.1))


## One stroke down to the floor. Only for show: it hurts nobody.
func _strike(at: Vector3) -> void:
	var fx := _arena.fx
	var top := at + Vector3(randf_range(-5, 5), 26.0, randf_range(-5, 5))
	Jagged.strike(_arena, top, at, {"color": BLUE, "width": 0.9, "secs": 0.32, "arms": 9})
	fx.ring(at + Vector3.UP * 0.06, 2.6, BLUE, 0.3)
	fx.sparks(at + Vector3.UP * 0.1, Vector3.UP, Color(0.8, 0.9, 1.0), 16, 12.0)
	fx.smoke(at, 0.9, Color(0.12, 0.14, 0.2, 0.5), 8, 0.9)


func _light_up() -> void:
	_sky.set_shader_parameter("level", _level)
	_sky.set_shader_parameter("flash", _flash)
	for m in _whirls:
		m.set_shader_parameter("level", _level * 0.42)
	_eye.light_energy = _level * (2.2 + 0.5 * sin(Time.get_ticks_msec() * 0.02))


func _stop() -> void:
	left = 0.0
	set_process(false)
	for p: GPUParticles3D in find_children("*", "GPUParticles3D", true, false):
		p.emitting = false
	var t := create_tween()
	t.tween_property(noise, "volume_db", -50.0, 1.0)
	t.parallel().tween_method(func(x: float) -> void:
		_level = x
		_flash = 0.0
		_light_up(), _level, 0.0, 0.8)
	t.tween_callback(queue_free)
