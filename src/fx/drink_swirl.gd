class_name DrinkSwirl
extends Node3D
## Somebody who has had one of the drinks on the map. Every other power-up burns, shines or glows; this one is wet: two streams of the drink run
## round them, throwing off drops, bubbles rise and burst, and a little glass circles with them that empties as the time runs out.
## Hangs on the fighter and not on a body, so it goes on when they turn into somebody else.
##   DrinkSwirl.of(f)     shows by itself for as long as they have the buff "drink"

const BUFF := "drink"
const STREAM := preload("res://src/fx/shaders/drink_stream.gdshader")
const DROP := preload("res://src/fx/shaders/drink_drop.gdshader")
const BUBBLE := preload("res://src/fx/shaders/drink_bubble.gdshader")
## How each of them looks in the air: [cloud (0 clear, 1 nothing gets through), fizz (bubbles inside), bubbles that rise from it (0-1), its colour there].
const KINDS := {
	"double": [0.72, 0.15, 0.45, Color("ff8a14")],
	"energy": [0.28, 0.75, 0.9, Color("dcec1e")],
	"protein": [0.3, 0.8, 0.8, Color("ffc21c")],
	"fizzy": [0.16, 0.6, 1.0, Color("1fb0ff")],
	"coffee": [0.93, 0.0, 0.4, Color("70381a")],
	"milk": [1.0, 0.0, 0.2, Color("fffdf6")],
}
## [how thick, height of its middle, how far out besides the ring, coil, turns, seed]. The thin ones wind round the big ones.
const STREAMS := [
	[0.088, 0.62, 0.0, 0.0, 1.12, 0.0],
	[0.078, 1.12, 0.06, 0.0, 1.0, 5.3],
	[0.024, 0.62, 0.0, 0.135, 1.05, 2.1],
	[0.021, 1.12, 0.06, 0.12, 0.92, 8.7],
]
const RISE := 0.62
const POUR := 0.45 ## Seconds until the streams are all there.

var f: Fighter
var level := 0.0
var _age := 0.0
var _turn := 0.0
var _time := 0.0
var _mats: Array[ShaderMaterial] = []
var _streams: Array[MeshInstance3D] = []
var _drop := ShaderMaterial.new()
var _bubble := ShaderMaterial.new()
var _spray: Array[GPUParticles3D] = [] ## Off the head of each big stream.
var _splash := GPUParticles3D.new() ## When they drink it.
var _bubbles := GPUParticles3D.new()
var _was_on := false
var _glass: DrinkGlass ## Theirs, the one this drink is served in.
var _mask := -1 ## The render layers they are on; -1: not looked yet.
var _drawn: Array[GeometryInstance3D] = []

static var _grid: ArrayMesh


static func of(who: Fighter) -> DrinkSwirl:
	if who.has_meta("drink_swirl"):
		return who.get_meta("drink_swirl")
	var n := DrinkSwirl.new()
	n.f = who
	n._make()
	who.add_child(n)
	who.set_meta("drink_swirl", n)
	return n


func _make() -> void:
	for o: Array in STREAMS:
		var mat := ShaderMaterial.new()
		mat.shader = STREAM
		mat.set_shader_parameter("wide", o[0])
		mat.set_shader_parameter("coil", o[3])
		mat.set_shader_parameter("turns", o[4])
		mat.set_shader_parameter("seed", o[5])
		mat.set_shader_parameter("rise", RISE)
		var m := MeshInstance3D.new()
		m.mesh = _tube()
		m.material_override = mat
		m.custom_aabb = AABB(Vector3(-2.5, -1, -2.5), Vector3(5, 2, 5)) # The shader puts it in its place.
		add_child(m)
		_mats.append(mat)
		_streams.append(m)
	_drop.shader = DROP
	_bubble.shader = BUBBLE
	for i in 2:
		var p := _drops(26, 0.75)
		var how: ParticleProcessMaterial = p.process_material
		how.direction = Vector3(1, 0.25, 0.25) # The way the head goes: see _process.
		how.spread = 26.0
		how.initial_velocity_min = 0.7
		how.initial_velocity_max = 2.4
		how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		how.emission_sphere_radius = 0.05
		_spray.append(p)
	_splash = _drops(44, 0.8)
	_splash.one_shot = true
	_splash.explosiveness = 0.94
	_splash.position.y = 0.75
	var out: ParticleProcessMaterial = _splash.process_material
	out.direction = Vector3.UP
	out.spread = 62.0
	out.initial_velocity_min = 2.0
	out.initial_velocity_max = 4.6
	out.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	out.emission_ring_axis = Vector3.UP
	out.emission_ring_radius = 0.5
	out.emission_ring_inner_radius = 0.35
	out.emission_ring_height = 0.1
	out.scale_max = 1.5
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.15 * 1.35
	quad.material = _bubble
	var b := ParticleProcessMaterial.new()
	b.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	b.emission_ring_axis = Vector3.UP
	b.emission_ring_radius = 0.95
	b.emission_ring_inner_radius = 0.6
	b.emission_ring_height = 0.9
	b.direction = Vector3.UP
	b.spread = 20.0
	b.initial_velocity_min = 0.2
	b.initial_velocity_max = 0.7
	b.gravity = Vector3(0, 0.35, 0)
	b.scale_min = 0.25
	b.scale_max = 1.35
	b.scale_curve = null
	b.lifetime_randomness = 0.45
	_bubbles.process_material = b
	_bubbles.draw_pass_1 = quad
	_bubbles.amount = 48
	_bubbles.lifetime = 1.7
	_bubbles.emitting = false
	_bubbles.position.y = 0.85
	_bubbles.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 7, 6))
	add_child(_bubbles)
	for g: GeometryInstance3D in _streams + _spray + [_splash, _bubbles]:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_drawn.append(g)
	_serve("coffee") # Any will do, for the first second.


## A grid the shader rolls up into a stream: UV.x along it, UV.y round it.
static func _tube() -> ArrayMesh:
	if _grid:
		return _grid
	const LONG := 170
	const ROUND := 16
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var way := PackedVector3Array()
	var index := PackedInt32Array()
	for i in LONG + 1:
		for j in ROUND + 1:
			at.append(Vector3(i, j, 0) * 0.001)
			way.append(Vector3.UP)
			uv.append(Vector2(float(i) / LONG, float(j) / ROUND))
			if i < LONG and j < ROUND:
				var a := i * (ROUND + 1) + j
				index.append_array([a, a + ROUND + 1, a + 1, a + 1, a + ROUND + 1, a + ROUND + 2])
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = at
	all[Mesh.ARRAY_NORMAL] = way
	all[Mesh.ARRAY_TEX_UV] = uv
	all[Mesh.ARRAY_INDEX] = index
	_grid = ArrayMesh.new()
	_grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return _grid


## They stay behind in the room while the streams go on.
func _drops(many: int, secs: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.03
	ball.height = 0.06
	ball.radial_segments = 12
	ball.rings = 7
	ball.material = _drop
	var how := ParticleProcessMaterial.new()
	how.particle_flag_align_y = true
	how.gravity = Vector3(0, -6.5, 0)
	how.scale_min = 0.3
	how.scale_max = 1.1
	how.lifetime_randomness = 0.4
	p.process_material = how
	p.draw_pass_1 = ball
	p.amount = many
	p.lifetime = secs
	p.local_coords = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	add_child(p)
	return p


func _process(dt: float) -> void:
	_age += dt
	var on_: bool = f.alive() and f.has_buff(BUFF) and f.buffs[BUFF].fields.has("kind")
	level = move_toward(level, 1.0 if on_ else 0.0, dt / POUR)
	# In the first second it is there without a size, so that the graphics card has seen it before it is needed.
	visible = (level > 0.0 or _age < 1.0) and not f.flag("unseen") and f.shut_in() < 0
	if on_:
		_serve(f.buffs[BUFF].fields.kind)
	if on_ and not _was_on and visible:
		_splash.restart()
	_was_on = on_
	_bubbles.emitting = on_ and visible
	for p in _spray:
		p.emitting = on_ and visible
	if not visible:
		return
	var part := 0.0
	var dry := 0.0 if on_ else 1.0 - level
	if on_:
		var left: float = f.buffs[BUFF].left
		part = clampf(left / maxf(float(f.buffs[BUFF].full), 0.01), 0.0, 1.0)
		dry = 0.6 * (1.0 - clampf(left / 1.2, 0.0, 1.0)) # Falls apart into drops before it is over.
	else:
		dry = maxf(dry, 0.6)
	var pour := 1.0 - pow(1.0 - level, 3.0)
	_turn += dt * lerpf(9.0, 3.6, pour) # Shoots out of the glass, then runs evenly.
	_time += dt
	var big := maxf(f.size() * f.def.height / 1.8, 0.4)
	var ring := maxf(f.radius() / big + 0.3, 0.68)
	scale = Vector3.ONE * big
	for i in STREAMS.size():
		var o: Array = STREAMS[i]
		var r: float = (ring + o[2]) * lerpf(0.55, 1.0, pour)
		_mats[i].set_shader_parameter("ring", r)
		_mats[i].set_shader_parameter("grown", pour if on_ else 1.0)
		_mats[i].set_shader_parameter("dry", dry)
		_mats[i].set_shader_parameter("now", _time)
		_streams[i].position.y = float(o[1]) * lerpf(0.75, 1.0, pour) - (0.0 if on_ else (1.0 - level) * 0.35)
		var second := i % 2
		_streams[i].rotation = Vector3(0.16 if second else -0.16, _turn + PI * second, 0)
		if i < 2:
			_spray[i].transform = _streams[i].transform.translated_local(Vector3(0, RISE * 0.5, r))
	_glass.position = Vector3(sin(_turn * 0.55) * (ring + 0.22), 1.35 + 0.06 * sin(_turn * 1.3), cos(_turn * 0.55) * (ring + 0.22))
	_glass.rotation = Vector3(0.22 * sin(_turn), 0, 0.22 * cos(_turn * 0.8))
	_glass.scale = Vector3.ONE * maxf(level, 0.001) * 0.33
	_glass.fill(part)
	_same_eyes()


func _serve(kind: String) -> void:
	if _glass and _glass.kind == kind:
		return
	if _glass:
		_glass.queue_free()
	_glass = DrinkGlass.make(kind)
	add_child(_glass)
	var look: Array = KINDS[kind]
	var c: Color = look[3]
	_bubble.set_shader_parameter("tint", c.lerp(Color.WHITE, 0.3))
	_bubbles.amount_ratio = look[2]
	for m: ShaderMaterial in _mats + [_drop]:
		m.set_shader_parameter("tint", c)
		m.set_shader_parameter("foam", DrinkGlass.LOOKS[kind][2])
		m.set_shader_parameter("froth", 1.0 if DrinkGlass.LOOKS[kind][1] > 0.0 else 0.0)
		m.set_shader_parameter("cloud", look[0])
		m.set_shader_parameter("fizz", look[1])
	_mask = -1


## Whoever looks out of this body's own eyes doesn't see it, just as they don't see the body.
func _same_eyes() -> void:
	var mask := 2
	if f.body.hidden_from >= 0:
		mask = 1 << (Body.OTHERS + f.body.hidden_from)
	if _mask == mask:
		return
	_mask = mask
	for g in _drawn:
		g.layers = mask
	for g: GeometryInstance3D in _glass.find_children("*", "GeometryInstance3D", true, false):
		g.layers = mask
