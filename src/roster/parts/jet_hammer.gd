extends Node3D
## The jet engine inside Dedede's hammer: while his Jet Hammer goes, the barrel cracks open into staves, a nozzle slides out, and a flame
## burns out of it that grows with `heat()`. Only for show; what the move does is in dedede.gd. The model: tools/import/make_jet_hammer.py.
## It is part of the weapon: head along +Z, star that hits along +Y, so the fire goes out along -Y.

const Self := preload("res://src/roster/parts/jet_hammer.gd")
const READY := 1.0 ## Seconds of holding, once the barrel is open, until it can't get any hotter.
const LET_GO := 0.2 ## The moment on the move's timeline where it waits for the button.
const OUT := 0.62 ## The flame dies here...
const SHUT := 0.78 ## ...and the barrel is shut again here.
const SLIDE: Array[float] = [0.27, 0.52, 0.78] ## How far each piece of the nozzle comes out at most.
const CYAN := Color(0.12, 0.72, 1.0)

const FLAME := "shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 tint = vec3(1.0);
uniform vec3 rim = vec3(1.0);
uniform float t;
uniform float len = 1.0;
uniform float wide = 0.4;
uniform float solid = 0.6; // How much of it holds together before it tears into tongues.
uniform vec3 bend; // Where the end of it hangs behind.
varying float down;
varying vec2 round_;
float hash(vec3 p) { // Whole numbers: the usual sine leaves blocks on some cards.
	uvec3 q = uvec3(ivec3(p) + 100000); uint h = q.x * 374761393u + q.y * 668265263u + q.z * 2246822519u;
	h = (h ^ (h >> 13u)) * 1274126177u; return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	down = VERTEX.y + 0.5;
	round_ = normalize(VERTEX.xz);
	float shape = mix(0.86, 1.0, smoothstep(0.0, 0.18, down)) * pow(max(1.0 - down, 0.0), 0.62) + 0.02;
	float licks = 1.0 + (noise(vec3(round_ * 1.7, down * 3.0 - t * 11.0)) - 0.5) * 1.7 * smoothstep(0.05, 0.6, down);
	VERTEX.xz = round_ * wide * shape * licks;
	VERTEX.x += (noise(vec3(down * 2.5 - t * 9.0, 3.0, 0.0)) - 0.5) * down * len * 0.28;
	VERTEX.z += (noise(vec3(down * 2.5 - t * 9.0, 9.0, 0.0)) - 0.5) * down * len * 0.28;
	VERTEX.y = down * len;
	VERTEX += bend * down * down;
}
void fragment() {
	float n = noise(vec3(round_ * 2.3, down * 4.5 - t * 13.0)) * 0.65 + noise(vec3(round_ * 5.0, down * 10.0 - t * 21.0)) * 0.35;
	float left = n + solid - down * (solid + 0.62);
	if (left < 0.0) discard;
	float edge = smoothstep(0.0, 0.22, left);
	ALBEDO = mix(rim, tint, edge);
	ALPHA = smoothstep(0.0, 0.07, left) * mix(1.0, 0.8, down);
}"

static var _shader: Shader

var f: Fighter
var full := 0.0 ## 1 once it can't get any hotter: then the flame is half as big again, so that everybody sees it.
var level := 0.0 ## How strong the flame is right now: 0 out, 1 all it has, more for the moment of the swing.
var _shutness := 1.0
var _whole: Node3D
var _jet: Node3D
var _staves: Array[Node3D] = []
var _nozzle: Array[Node3D] = []
var _fan: Node3D
var _mouth := Node3D.new() ## Where the fire comes out, along its +Y.
var _flames: Array[MeshInstance3D] = []
var _glow := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _bits: GPUParticles3D
var _hot: Array[BaseMaterial3D] = []
var _heats: Array[float] = [] ## How hot each of those gets.
var _insides: Array[BaseMaterial3D] = []
var _roar := AudioStreamPlayer3D.new()
var _lag := Vector3.DOWN
var _t := 0.0
var _trail := MeshInstance3D.new()
var _track: Array = [] ## [when, near the hand, far from the hand]


## whole: the hammer as it is the rest of the time. Goes into `held` next to it, before the body gets dressed in it.
static func inside(who: Fighter, held: Node3D, whole: Node3D) -> Node3D:
	var n: Node3D = Self.new()
	n.f = who
	n._whole = whole
	held.add_child(n)
	n._build()
	return n


## 0-1 while he holds it, from how long he has been.
static func heat(c: Cast) -> float:
	return clampf(c.charge * c.move.hold_max / READY, 0.0, 1.0)


## 0, 1, 2: which of its three stages it has got to.
static func stage(c: Cast) -> int:
	var h := heat(c)
	return 2 if h >= 0.999 else 1 if h >= 0.5 else 0


func _build() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_jet = (Keep.file("res://assets/weapons/dedede_jet_hammer.glb") as PackedScene).instantiate()
	_jet.transform = _whole.transform * Transform3D(Basis(Vector3.BACK, PI), Vector3.ZERO)
	_jet.visible = false
	add_child(_jet)
	for i in 8:
		_staves.append(_jet.find_child("Stave%d" % i, true, false))
	for i in 3:
		_nozzle.append(_jet.find_child("Nozzle%d" % (i + 1), true, false))
	_fan = _jet.find_child("Fan", true, false)
	for n: Node3D in _staves + _nozzle + [_fan]:
		n.set_meta("home", n.transform)


## Once the body has given it its materials.
func light_up() -> void:
	for k in 3:
		var n := _nozzle[k]
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
			for i in m.mesh.get_surface_count():
				var mat := m.get_active_material(i) as BaseMaterial3D
				if mat == null:
					continue
				mat.emission_enabled = true
				mat.emission = Color.BLACK
				if m.mesh.surface_get_material(i).resource_name == "inner":
					_insides.append(mat)
				else:
					_hot.append(mat)
					_heats.append([0.0, 0.12, 0.5][k])
	_jet.add_child(_mouth)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = FLAME
	for l: Array in [[Vector3(0.0, 0.62, 1.7), Vector3(0.0, 0.2, 1.3), 0.34], [Vector3(1.7, 2.2, 2.5), Vector3(0.1, 1.1, 2.2), 0.6]]:
		var c := CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 1.0
		c.height = 1.0
		c.radial_segments = 28
		c.rings = 22
		c.cap_top = false
		c.cap_bottom = false
		var p := ShaderMaterial.new()
		p.shader = _shader
		p.set_shader_parameter("tint", l[0])
		p.set_shader_parameter("rim", l[1])
		p.set_shader_parameter("solid", l[2])
		p.render_priority = _flames.size() + 1
		var m := MeshInstance3D.new()
		m.mesh = c
		m.material_override = p
		m.custom_aabb = AABB(Vector3.ONE * -8.0, Vector3.ONE * 16.0)
		_show(m, _mouth)
		_flames.append(m)
	_glow.mesh = Fx._sprite(Vector2.ONE, Color(0.2, 1.0, 2.0, 0.3), true, Fx.dot())
	_show(_glow, _mouth)
	_light.light_color = Color("4fc8ff")
	_light.omni_range = 7.0
	_light.position.y = 0.5
	_mouth.add_child(_light)
	_bits = GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.16
	pm.direction = Vector3.UP
	pm.spread = 13.0
	pm.initial_velocity_min = 5.0
	pm.initial_velocity_max = 11.0
	pm.damping_min = 9.0
	pm.damping_max = 14.0
	pm.gravity = Vector3(0, 2.0, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.3
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.5))
	cv.add_point(Vector2(0.3, 1.0))
	cv.add_point(Vector2(1, 0.0))
	var ct := CurveTexture.new()
	ct.curve = cv
	pm.scale_curve = ct
	_bits.process_material = pm
	pm.particle_flag_align_y = true
	var lick := Fx._sprite(Vector2(0.1, 0.5), Color(0.05, 0.9, 2.2, 1.0), true, Fx.dot())
	(lick.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	(lick.material as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	_bits.draw_pass_1 = lick
	_bits.amount = 40
	_bits.lifetime = 0.42
	_bits.local_coords = false # They stay behind when he swings it.
	_bits.emitting = false
	_bits.visibility_aabb = AABB(Vector3.ONE * -6.0, Vector3.ONE * 12.0)
	_show(_bits, _mouth)
	_trail.mesh = ImmediateMesh.new()
	_trail.top_level = true
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	tm.vertex_color_use_as_albedo = true
	tm.albedo_color = Color(0.7, 1.4, 1.9)
	_trail.material_override = tm
	_trail.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	_show(_trail, self)
	var burn := Sfx.clip("sfx/dedede/jet_burn")
	if burn:
		burn = burn.duplicate()
		burn.set("loop", true)
	_roar.stream = burn
	_roar.bus = &"Sfx"
	_roar.unit_size = 9.0
	_roar.max_distance = 60.0
	_mouth.add_child(_roar)
	_fire(0.0, 0.0)


func _show(m: GeometryInstance3D, where: Node3D) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	where.add_child(m)


## Its mouth, and which way the fire goes, in the world.
func mouth() -> Transform3D:
	return _mouth.global_transform


## Physics or picture, whoever asks: is it going?
func _mine() -> Cast:
	return f.cast if is_instance_valid(f) and f.cast and f.cast.move.icon == "JET" and f.alive() else null


func _process(dt: float) -> void:
	_t += dt
	var c := _mine()
	var hold := 0.0
	var open := 0.0
	var burn := 0.0
	if c:
		hold = heat(c)
		open = smoothstep(0.03, 0.15, c.t) * (1.0 - smoothstep(OUT, SHUT, c.t))
		if c.t > 0.13 and c.t < OUT:
			burn = 0.28 + 0.72 * hold
			if c.released:
				burn *= 1.35 * (1.0 - smoothstep(0.46, OUT, c.t))
	full = move_toward(full, 1.0 if c and hold >= 0.999 and burn > 0.0 else 0.0, dt * 9.0)
	_shutness = move_toward(_shutness, 1.0 - open, dt * 14.0)
	level = move_toward(level, burn, dt * (9.0 if burn > level else 6.0))
	var shown := _shutness < 0.98
	_jet.visible = shown
	_whole.visible = not shown
	if shown:
		_open(1.0 - _shutness, hold, dt)
	_fire(level, dt)
	_ribbon(c != null and c.released and c.t > LET_GO and c.t < 0.5)


func _open(k: float, hold: float, dt: float) -> void:
	var over := k + 0.35 * sin(k * PI) # They fly open a little too far and come back.
	for i in 8:
		var wide := 24.0 + float(i * 7 % 12) + 12.0 * hold + sin(_t * 70.0 + i * 1.9) * (0.4 + 2.2 * level)
		_staves[i].transform = (_staves[i].get_meta("home") as Transform3D).rotated_local(Vector3.BACK, -deg_to_rad(wide * over))
	for i in 3:
		var home: Transform3D = _nozzle[i].get_meta("home")
		var far := SLIDE[i] * k * (0.62 + 0.38 * hold)
		_nozzle[i].transform = Transform3D(home.basis * lerpf(0.8, 1.0, k), home.origin + Vector3.UP * far)
	_fan.rotate_object_local(Vector3.UP, dt * (6.0 + 50.0 * level))
	_mouth.transform = _nozzle[2].transform.translated_local(Vector3.UP * 0.2)
	for i in _hot.size(): # The metal itself gets hot, most of all at the mouth.
		_hot[i].emission = Color(1.0, 0.22, 0.03) * maxf(hold - 0.4, 0.0) * _heats[i]
	for m in _insides:
		m.emission = CYAN * level * 2.5


func _fire(power: float, _dt: float) -> void:
	var lit := power > 0.01 and _jet.visible
	for m in _flames:
		m.visible = lit
	_glow.visible = lit
	_light.visible = lit
	_bits.emitting = lit and power > 0.2
	if lit and not _roar.playing and _roar.stream:
		_roar.play(randf() * 1.5)
	elif not lit and _roar.playing:
		_roar.stop()
	if not lit:
		return
	_bits.amount_ratio = clampf(power, 0.1, 1.0)
	_bits.speed_scale = 0.8 + 0.5 * power
	var way := _mouth.global_basis.y.normalized()
	_lag = _lag.lerp(way, 1.0 - exp(-_dt * 16.0))
	var flick := 1.0 + 0.1 * sin(_t * 53.0) + 0.07 * sin(_t * 91.0 + 1.0)
	var more := full + 0.5 * sin(full * PI) # It shoots out too far first.
	var long := (0.45 + 2.1 * power) * flick * (1.0 + 0.6 * more)
	var hang := _mouth.global_basis.inverse() * ((_lag - way) * long * 0.8)
	hang += _mouth.global_basis.inverse() * (Vector3.UP * long * 0.12)
	for i in 2:
		var p: ShaderMaterial = _flames[i].material_override
		p.set_shader_parameter("t", _t + i * 3.7)
		p.set_shader_parameter("len", long * (1.0 if i == 0 else 0.66))
		p.set_shader_parameter("wide", (0.3 + 0.14 * power) * (1.0 + 0.85 * more) * (1.0 if i == 0 else 0.72))
		p.set_shader_parameter("bend", hang * (1.0 if i == 0 else 0.6))
	_glow.scale = Vector3.ONE * (0.9 + 1.3 * power) * flick * (1.0 + 0.8 * more)
	_glow.position.y = 0.12
	_light.light_energy = (0.8 + 3.6 * power) * flick * (1.0 + 0.6 * more)
	_roar.volume_db = -11.0 + 10.0 * minf(power, 1.2)
	_roar.pitch_scale = 0.7 + 0.75 * minf(power, 1.3)


## The arc it burns into the air on its way round.
func _ribbon(on: bool) -> void:
	const STAY := 0.2
	var mesh: ImmediateMesh = _trail.mesh
	if on and _jet.visible:
		var at := _mouth.global_position
		var side := global_basis.z.normalized() * 0.42 * global_basis.get_scale().z
		if _track.size() > 1 and (at + side).distance_to(_track[-2][2]) < 0.25:
			_track.pop_back()
		_track.append([_t, at - side, at + side])
	while not _track.is_empty() and _t - _track[0][0] > STAY:
		_track.pop_front()
	mesh.clear_surfaces()
	_trail.visible = _track.size() > 2
	if not _trail.visible:
		return
	_trail.global_transform = Transform3D.IDENTITY
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _track.size()
	const FINE := 6
	for i in (n - 1) * FINE + 1:
		var a := mini(i / FINE, n - 2)
		var k := float(i) / FINE - a
		var p := maxi(a - 1, 0)
		var q := mini(a + 2, n - 1)
		var whole := float(i) / ((n - 1) * FINE) # 1 is at the hammer.
		var low := (_track[a][1] as Vector3).cubic_interpolate(_track[a + 1][1], _track[p][1], _track[q][1], k)
		var high := (_track[a][2] as Vector3).cubic_interpolate(_track[a + 1][2], _track[p][2], _track[q][2], k)
		var old := 1.0 - (_t - lerpf(_track[a][0], _track[a + 1][0], k)) / STAY
		var there := clampf(old * 1.7, 0.0, 1.0)
		mesh.surface_set_color(Color(0.0, 0.45, 1.0, 0.25 * there))
		mesh.surface_add_vertex(high.lerp(low, 0.35 + 0.65 * whole))
		mesh.surface_set_color(Color(0.1, 0.85, 1.0, 0.95 * there).lerp(Color(0.8, 1.0, 1.0, 0.95 * there), whole * whole))
		mesh.surface_add_vertex(high)
	mesh.surface_end()
