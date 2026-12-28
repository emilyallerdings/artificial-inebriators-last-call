extends Node3D
## What leaks out of the cyborg's reactor while it burns: a low cloud that creeps round him, as wide as it hurts (RADIUS).

const Self := preload("res://src/roster/parts/reactor_cloud.gd")
const RADIUS := 5.5

const FOG := "shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
uniform float t;
uniform float level = 0.0;
uniform float layer = 0.0;
varying vec2 at;
float hash(vec2 p) { // Whole numbers: the usual sine leaves blocks on some cards.
	uvec2 q = uvec2(ivec2(p) + 100000); uint h = q.x * 374761393u + q.y * 668265263u;
	h = (h ^ (h >> 13u)) * 1274126177u; return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fog(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 3.0) * 0.15; }
void vertex() { at = VERTEX.xz; }
void fragment() {
	float r = length(at);
	float a = t * (0.5 + layer * 0.35) + (1.0 - r) * 2.4; // Swirls, quicker in the middle.
	vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * at;
	float n = fog(p * (3.4 + layer * 1.7) + vec2(layer * 11.0, -t * 0.25));
	float wisp = smoothstep(0.42, 0.8, n);
	float rim = smoothstep(0.9, 0.98, r) * smoothstep(1.0, 0.985, r) * (0.6 + 0.4 * n) * step(layer, 0.5);
	ALBEDO = mix(vec3(0.0, 0.2, 0.42), vec3(0.06, 0.62, 0.72), wisp * wisp) + rim * vec3(0.05, 0.6, 1.2);
	ALPHA = level * clamp(wisp * 0.34 * smoothstep(1.0, 0.7, r) + rim * 0.55, 0.0, 1.0);
}"

static var _shader: Shader
static var _ticks: AudioStream

var on := false
var _level := 0.0
var _t := 0.0
var _paint: Array[ShaderMaterial] = []
var _puffs := GPUParticles3D.new()
var _geiger := AudioStreamPlayer3D.new() ## Ticks for as long as it leaks.


static func round(f: Fighter) -> Node3D:
	var n: Node3D = Self.new()
	f.add_child(n)
	n._build()
	return n


func _build() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FOG
	for i in 3:
		var plane := PlaneMesh.new()
		plane.size = Vector2(2, 2)
		var m := MeshInstance3D.new()
		m.mesh = plane
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position.y = 0.07 + i * 0.16
		m.scale = Vector3.ONE * RADIUS * (1.0 - i * 0.1)
		var p := ShaderMaterial.new()
		p.shader = _shader
		p.render_priority = i
		p.set_shader_parameter("layer", float(i))
		m.material_override = p
		_paint.append(p)
		add_child(m)
	var q := ParticleProcessMaterial.new()
	q.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	q.emission_ring_axis = Vector3.UP
	q.emission_ring_radius = RADIUS * 0.92
	q.emission_ring_inner_radius = 0.6
	q.emission_ring_height = 0.2
	q.direction = Vector3.UP
	q.spread = 50.0
	q.gravity = Vector3(0, 0.5, 0)
	q.initial_velocity_min = 0.2
	q.initial_velocity_max = 0.9
	q.scale_min = 0.5
	q.scale_max = 1.3
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	q.color_ramp = ramp
	_puffs.process_material = q
	_puffs.draw_pass_1 = Fx._sprite(Vector2.ONE * 1.5, Color(0.1, 0.55, 0.62, 0.17), false, Fx.puff())
	_puffs.amount = 60
	_puffs.lifetime = 1.6
	_puffs.local_coords = false
	_puffs.emitting = false
	_puffs.position.y = 0.3
	_puffs.visibility_aabb = AABB(Vector3.ONE * -8.0, Vector3.ONE * 16.0)
	add_child(_puffs)
	if _ticks == null:
		var clip := Sfx.clip("sfx/cyborg/geiger_loop")
		if clip:
			_ticks = clip.duplicate()
			_ticks.loop = true
	_geiger.stream = _ticks
	_geiger.bus = &"Sfx"
	_geiger.unit_size = 7.0
	_geiger.max_distance = 30.0
	_geiger.volume_db = -60.0
	add_child(_geiger)
	visible = false


func _process(dt: float) -> void:
	_t += dt
	if not (get_parent() as Fighter).alive(): # Knocked out, nobody else says so: cyborg.gd's tick() has stopped.
		on = false
	_level = move_toward(_level, 1.0 if on else 0.0, dt * 2.2)
	visible = _level > 0.0 or on
	_puffs.emitting = on
	if visible and not _geiger.playing:
		_geiger.play(randf() * 4.0)
	elif not visible and _geiger.playing:
		_geiger.stop()
	_geiger.volume_db = linear_to_db(maxf(_level, 0.01)) - 4.0
	for p in _paint:
		p.set_shader_parameter("t", _t)
		p.set_shader_parameter("level", _level)
