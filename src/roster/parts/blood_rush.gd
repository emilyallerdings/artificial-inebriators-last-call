extends Node3D
## The red blaze round Tyler1 while the pre-workout works: two shells of flame, sparks going up, a light, and the skin glows.

const Self := preload("res://src/roster/parts/blood_rush.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const RED := Color("ff2a1e")

const FLAME := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float strength = 0.0;
uniform float seed = 0.0;
uniform float speed = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fire(vec2 uv) { // The same at both ends of the seam.
	vec2 p = vec2(cos(uv.x * 6.28318), sin(uv.x * 6.28318)) * 2.6 + seed;
	float up = uv.y * 3.0 + TIME * 3.4 * speed;
	return n(vec2(p.x + p.y * 0.7, up)) * 0.6 + n(vec2(p.y - p.x * 0.6, up * 1.9) * 1.7) * 0.4;
}
void vertex() {
	float high = 1.0 - UV.y;
	VERTEX.xz *= mix(1.0, 0.3, high * high) * (0.9 + 0.35 * fire(UV)) * (0.75 + 0.55 * sin(min(high * 2.2, 1.57)));
}
void fragment() {
	float high = 1.0 - UV.y;
	float x = fire(UV);
	float lick = smoothstep(high * 0.9 - 0.05, high * 0.9 + 0.14, x) * smoothstep(0.0, 0.05, high);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.4);
	float edge = lick * (1.0 - smoothstep(high * 0.9 + 0.14, high * 0.9 + 0.32, x)); // Bright where a tongue ends.
	ALBEDO = mix(vec3(1.3, 0.02, 0.02), vec3(2.4, 0.2, 0.08), edge);
	ALPHA = clamp(lick * (0.13 + rim * 0.5) + edge * 0.4, 0.0, 0.85) * strength;
}"

static var _shader: Shader

var f: Fighter
var _mats: Array[ShaderMaterial] = []
var _sparks: GPUParticles3D
var _light := OmniLight3D.new()
var _k := 0.0


## Made when the fighter gets their body, so that nothing has to be prepared in the middle of a fight.
static func on(who: Fighter) -> Node3D:
	var n: Node3D = Self.new()
	n.f = who
	who.add_child(n)
	return n


func _ready() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FLAME
	for i in 2:
		var c := CylinderMesh.new()
		c.top_radius = 0.62 + 0.2 * i
		c.bottom_radius = c.top_radius
		c.height = 2.5 + 0.5 * i
		c.radial_segments = 36
		c.rings = 14
		c.cap_top = false
		c.cap_bottom = false
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("strength", 0.0)
		m.set_shader_parameter("seed", i * 7.3)
		m.set_shader_parameter("speed", 1.0 + 0.4 * i)
		var shell := Kit.shape(c, m)
		shell.position.y = c.height * 0.5 - 0.05
		add_child(shell)
		_mats.append(m)
	_sparks = GPUParticles3D.new()
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.75
	p.emission_ring_inner_radius = 0.35
	p.emission_ring_height = 0.6
	p.direction = Vector3.UP
	p.spread = 8.0
	p.gravity = Vector3(0, 3, 0)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.5
	p.scale_min = 0.5
	_sparks.process_material = p
	_sparks.draw_pass_1 = Fx._sprite(Vector2.ONE * 0.075, Color(3.0, 0.45, 0.25), true, Fx.dot())
	_sparks.amount = 34
	_sparks.lifetime = 0.7
	_sparks.local_coords = false
	_sparks.emitting = false
	_sparks.position.y = 0.4
	add_child(_sparks)
	_light.light_color = RED
	_light.light_energy = 0.0
	_light.omni_range = 5.0
	_light.position.y = 1.1
	_light.shadow_enabled = false
	add_child(_light)
	for m in f.body.materials:
		if not m.emission_enabled:
			m.emission_enabled = true
			m.emission = RED
			m.emission_energy_multiplier = 0.0
			m.set_meta("rush", true)
	visible = false


func _process(dt: float) -> void:
	var on_ := f.has_buff("rush") and f.alive()
	_k = move_toward(_k, 1.0 if on_ else 0.0, dt * (6.0 if on_ else 2.5))
	visible = _k > 0.0
	_sparks.emitting = on_
	var left: float = f.buffs.rush.left if on_ else 1.0
	var beat := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.02)
	if left < 1.2: # Flickers when it is nearly over.
		beat *= 0.55 + 0.45 * signf(sin(left * 26.0))
	for m in _mats:
		m.set_shader_parameter("strength", _k * beat)
	_light.light_energy = 3.0 * _k * beat
	for m in f.body.materials:
		if m.has_meta("rush"):
			m.emission_energy_multiplier = 0.32 * _k * beat
