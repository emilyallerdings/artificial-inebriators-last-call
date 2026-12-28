extends Node3D
## The cyborg's plasma beam: a dead straight, needle-thin line of white heat in a tight skin of plasma, with splinters of light racing
## along it and a cutting glare where it lands. shine() every tick, go() when the power is cut: it flares once, collapses to a thread,
## the thread tears into pieces and cools from white to dark, and the splinters drift off. Only for show.

const Self := preload("res://src/roster/parts/plasma_beam.gd")
const FAT := 0.23 ## Metres from the middle to the edge of the glow.
const SPEED := 320.0 ## Metres a second, when it starts.
const DIES := 1.0 ## Seconds from go() until nothing is left.
const SHARDS := 44
const RAYS := 13

const NOISE := "float hash(vec3 p) { // Whole numbers: the usual sine leaves blocks on some cards.
	uvec3 q = uvec3(ivec3(p) + 100000); uint h = q.x * 374761393u + q.y * 668265263u + q.z * 2246822519u;
	h = (h ^ (h >> 13u)) * 1274126177u; return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
"

const STREAM := "shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never, BLEND;
uniform vec3 tint;
uniform vec3 hot;
uniform float strength = 1.0;
uniform float fat;
uniform float reach;
uniform float t;
uniform float falls = 2.0; // How soft its edge is.
uniform float streaks = 0.0;
uniform float rough = 0.0;
uniform float torn = 0.0; // 0 whole, 1 nothing left.
varying float along;
varying vec2 side;
varying vec3 axis;
NOISE
void vertex() {
	float d = (VERTEX.y + 0.5) * reach;
	side = normalize(VERTEX.xz);
	along = d;
	float open = mix(0.3, 1.0, smoothstep(0.0, 0.7, d));
	float beat = 1.0 + 0.1 * sin(d * 1.9 - t * 95.0) + 0.07 * sin(d * 4.3 - t * 140.0);
	float n = noise(vec3(side * 2.0, d * 2.4 - t * 70.0)) - 0.5;
	float r = fat * open * beat * (1.0 + rough * n);
	VERTEX = vec3(side.x * r, d, side.y * r);
	NORMAL = vec3(side.x, 0.0, side.y);
	axis = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void fragment() {
	vec3 v = VIEW - axis * dot(VIEW, axis); // As if seen from the side, or it would fade for whoever looks along it.
	float f = clamp(dot(normalize(NORMAL), normalize(v)), 0.0, 1.0);
	float n = noise(vec3(side * 3.0, along * 0.7 - t * 60.0)) * 0.6 + noise(vec3(side * 7.0, along * 1.6 - t * 95.0)) * 0.4;
	float lick = mix(1.0, smoothstep(0.3, 0.75, n) * 1.5, streaks);
	ALBEDO = mix(tint, hot, clamp(pow(f, falls * 1.5) * mix(1.0, n * 1.5, streaks), 0.0, 1.0));
	float left = 1.0;
	if (torn > 0.0) {
		float g = noise(vec3(along * 2.1, 7.0, floor(t * 14.0) * 0.13)) * 0.7 + noise(vec3(along * 6.5, 3.0, 1.0)) * 0.3;
		left = smoothstep(torn - 0.06, torn + 0.08, g + 0.1);
	}
	ALPHA = clamp(strength * pow(f, falls) * lick * left, 0.0, 1.0);
}"

static var _shaders := {}
static var _hum: AudioStream

var _tubes: Array[MeshInstance3D] = []
var _glows: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _shards := MultiMesh.new()
var _rays := MultiMesh.new()
var _paints: Array[StandardMaterial3D] = [] ## Of the splinters and the rays.
var _sound := AudioStreamPlayer3D.new()
var _line := Transform3D.IDENTITY
var _out := Vector3.UP
var _lands := false
var _reach := 1.0
var _t := 0.0
var _cold := -1.0 ## Seconds since go().
var _eye: Node3D
var who: Fighter ## Whose beam. When they leave the match it goes out.
var _deep := Vector3.ONE


static func make(where: Node3D, blue: bool) -> Node3D:
	var b: Node3D = Self.new()
	b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var deep := Vector3(0.05, 0.3, 2.6) if blue else Vector3(2.6, 0.1, 0.03)
	var warm := Vector3(0.3, 1.5, 4.0) if blue else Vector3(4.2, 0.85, 0.16)
	var core := Vector3(3.2, 4.6, 6.0) if blue else Vector3(6.0, 4.4, 3.2)
	b._deep = deep
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 1.0
	tube.radial_segments = 20
	tube.rings = 120
	tube.cap_top = false
	tube.cap_bottom = false
	# [size, colour, middle, strength, falls, streaks, rough, adds]
	for l: Array in [[1.0, deep, deep, 0.32, 2.2, 0.35, 0.5, true], [0.46, deep, warm, 0.95, 1.3, 0.75, 0.45, true], [0.17, warm, core, 1.0, 0.35, 0.0, 0.12, false]]:
		var m := ShaderMaterial.new()
		m.shader = _shader(l[7])
		m.render_priority = b._tubes.size() + 1
		for p: Array in [["tint", l[1]], ["hot", l[2]], ["strength", l[3]], ["falls", l[4]], ["streaks", l[5]], ["rough", l[6]]]:
			m.set_shader_parameter(p[0], p[1])
		var i := b._part(tube, m) as MeshInstance3D
		i.set_meta("fat", l[0])
		i.set_meta("strength", l[3])
		i.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 34, 4)) # The shader makes it bigger than the engine knows.
		b._tubes.append(i)
	for l: Array in [[0.26, core, 0, 1.0], [0.6, warm, 0, 0.3], [0.7, core, 1, 1.0], [2.3, warm, 1, 0.4], [4.6, deep, 1, 0.16]]:
		var m := _paint(l[1], l[3])
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_texture = Fx.dot()
		var i := b._part(QuadMesh.new(), m) as MeshInstance3D
		i.set_meta("size", l[0])
		i.set_meta("end", l[2])
		b._glows.append(i)
	var splinter := PrismMesh.new() # Longer than wide, pointed.
	splinter.size = Vector3(0.028, 0.5, 0.028)
	b._many(b._shards, splinter, SHARDS, _paint(core.lerp(warm, 0.5), 1.0))
	var ray := PrismMesh.new()
	ray.size = Vector3(0.05, 1.0, 0.05)
	b._many(b._rays, ray, RAYS, _paint(core.lerp(warm, 0.35), 0.9))
	for i in 2:
		var o := OmniLight3D.new()
		o.light_color = Color("3f95ff") if blue else Color("ff5626")
		o.omni_range = 6.0 if i == 0 else 10.0
		o.light_energy = 0.0
		b.add_child(o)
		b._lights.append(o)
	if _hum == null:
		var clip := Sfx.clip("sfx/cyborg/beam_loop")
		if clip:
			_hum = clip.duplicate()
			_hum.loop = true
	b._sound.stream = _hum
	b._sound.bus = &"Sfx"
	b._sound.unit_size = 13.0
	b._sound.max_distance = 80.0
	b._sound.pitch_scale = 1.12 if blue else 1.0
	b.add_child(b._sound)
	where.add_child(b)
	b._sound.play()
	return b


static func _shader(adds: bool) -> Shader:
	if not _shaders.has(adds):
		var s := Shader.new()
		s.code = STREAM.replace("BLEND", "blend_add" if adds else "blend_mix").replace("NOISE", NOISE)
		_shaders[adds] = s
	return _shaders[adds]


static func _paint(color: Vector3, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(color.x, color.y, color.z, alpha)
	m.render_priority = 8
	return m


func _part(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = paint
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i


func _many(mm: MultiMesh, mesh: Mesh, count: int, paint: StandardMaterial3D) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = paint
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	add_child(i)
	_paints.append(paint)


## far: how far it gets. out: the way out of the surface it lands on, zero if it lands on nothing. t: seconds since it started.
func shine(from: Vector3, way: Vector3, far: float, out: Vector3, t: float) -> void:
	_t = t
	_aim(from, way)
	_reach = maxf(far, 0.1)
	_lands = out != Vector3.ZERO
	_out = out if _lands else -way
	var lit := smoothstep(0.0, 0.05, t) * (1.0 + 1.1 * exp(-t * 14.0)) # Bursts out too thick and settles.
	_draw(lit, lit, 1.0, 0.0, 1.0)


func _aim(from: Vector3, way: Vector3) -> void:
	_line = Transform3D(Basis(Quaternion(Vector3.UP, way)) if way.y > -0.999 else Basis(Vector3.RIGHT, PI), from)


## skin: how thick the plasma is, core: the white middle. power: all the light. torn: how much of the thread is gone. heat: of the place it hit.
func _draw(skin: float, core: float, power: float, torn: float, heat: float) -> void:
	var cools := maxf(_cold, 0.0)
	for k in _tubes.size():
		var m := _tubes[k]
		var much := core if k == 2 else skin
		m.visible = much > 0.004 and torn < 1.0
		m.global_transform = _line
		var p: ShaderMaterial = m.material_override
		p.set_shader_parameter("fat", maxf(FAT * much * float(m.get_meta("fat")), 0.001))
		p.set_shader_parameter("reach", _reach)
		p.set_shader_parameter("t", _t)
		p.set_shader_parameter("torn", torn)
		p.set_shader_parameter("strength", float(m.get_meta("strength")) * minf(power, 1.6))
		if k == 2 and _cold > 0.16: # The thread goes from white to dark.
			p.set_shader_parameter("hot", (p.get_shader_parameter("hot") as Vector3).lerp(_deep, 0.09))
			p.set_shader_parameter("tint", (p.get_shader_parameter("tint") as Vector3).lerp(_deep * 0.6, 0.09))
	var tip := _line * (Vector3.UP * _reach)
	var way := _line.basis.y
	for g in _glows:
		var end: bool = g.get_meta("end") == 1
		var size: float = float(g.get_meta("size")) * (heat if end else power) * (0.92 + 0.1 * sin(_t * 77.0) + 0.08 * sin(_t * 131.0))
		g.visible = size > 0.02
		if g.visible:
			g.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * size), tip + _out * 0.06 - way * 0.1 if end else _line.origin)
	# Splinters: each has its own place round the line and its own speed. Once it is dark they coast, spread out and go out.
	var coast := (1.0 - exp(-cools * 5.0)) / 5.0
	var small := 1.0 - smoothstep(0.1, 0.85, cools)
	for i in SHARDS:
		var own := fposmod(i * 0.618034, 1.0)
		var d := fposmod(own * 97.0 + (_t - cools) * (38.0 + 46.0 * fposmod(i * 0.37, 1.0)), 27.0) + coast * (16.0 + 14.0 * own)
		var a := i * 2.39996 + (_t - cools) * (9.0 if i % 2 else -7.0) + coast * 6.0
		var r := (0.07 + 0.16 * fposmod(i * 0.291, 1.0)) * minf(skin + cools * 4.0, 1.4) * (1.0 + cools * (1.0 + 3.0 * own))
		var size := small * (0.5 + 0.8 * own) if d < _reach and _t > 0.03 else 0.0
		var turn := Basis(Vector3.RIGHT.rotated(Vector3.UP, a), 0.25 * sin(i * 1.7) + cools * (i % 5 - 2) * 2.2)
		_shards.set_instance_transform(i, _line * Transform3D(turn.scaled(Vector3.ONE * maxf(size, 0.0001)), Vector3(cos(a) * r, d + 0.3, sin(a) * r)))
	# Where it lands it spits needles of light, never twice in the same place.
	var up := _out
	var flat := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.FORWARD).normalized()
	for i in RAYS:
		var long := randf_range(0.35, 1.5) * heat if _lands and heat > 0.05 else 0.0
		var dir := (up * randf_range(0.12, 1.0) + flat.rotated(up, randf() * TAU) * randf_range(0.4, 1.0)).normalized()
		var turn := Basis(Quaternion(Vector3.UP, dir)) if dir.y > -0.999 else Basis(Vector3.RIGHT, PI)
		_rays.set_instance_transform(i, Transform3D(turn * Basis.from_scale(Vector3(1, maxf(long, 0.0001), 1) * (1.0 if long > 0.0 else 0.0001)), tip + dir * long * 0.5))
	_lights[0].global_position = _line * (Vector3.UP * minf(_reach * 0.3, 4.0)) + Vector3.UP * 0.3
	_lights[1].global_position = tip + _out * 0.5
	_lights[0].light_energy = 4.0 * power
	_lights[1].light_energy = (6.0 + 1.6 * sin(_t * 83.0)) * heat
	_sound.global_position = _line.origin


## The power is cut. eye: what the last of it hangs from.
func go(eye: Node3D = null) -> void:
	if _cold >= 0.0:
		return
	_cold = 0.0
	_eye = eye
	_paints[1].albedo_color = Color(_paints[1].albedo_color, 0.7)
	var tw := create_tween().set_parallel()
	tw.tween_property(_sound, "pitch_scale", 0.3, 0.3).set_ease(Tween.EASE_IN)
	tw.tween_property(_sound, "volume_db", -40.0, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _physics_process(dt: float) -> void:
	if _cold < 0.0:
		if is_instance_valid(who):
			return
		go()
	_cold += dt
	_t += dt
	if _cold >= DIES:
		queue_free()
		return
	if is_instance_valid(_eye) and _cold < 0.3:
		var from := _eye.global_position
		var tip := _line * (Vector3.UP * _reach)
		if from.distance_to(tip) > 0.2: # It stays on the place it burnt last.
			_aim(from, (tip - from).normalized())
			_reach = from.distance_to(tip)
	var surge := 1.0 + 0.75 * sin(PI * clampf(_cold / 0.09, 0.0, 1.0)) # One last flare...
	var skin := surge * (1.0 - smoothstep(0.07, 0.24, _cold)) # ...then the plasma falls in on itself...
	var core := lerpf(surge, 0.5, smoothstep(0.07, 0.22, _cold)) * (1.0 - 0.45 * smoothstep(0.35, 0.8, _cold)) # ...down to a thread...
	var torn := smoothstep(0.22, 0.85, _cold) # ...which tears.
	_draw(skin, core, surge * (1.0 - smoothstep(0.08, 0.4, _cold)), torn, surge * pow(1.0 - _cold / DIES, 2.2))
