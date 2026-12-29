extends RefCounted
## Ogreman's mud: puddles with a ragged edge that well up out of the floor, bubble and sink away, and clods that fly. Looks only.

const BROWN := Color("4a3d1e")
const GREEN := Color("6f7a2c")

static var _wet: StandardMaterial3D
static var _pools := {}


static func _material() -> StandardMaterial3D:
	if _wet:
		return _wet
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var bumps := NoiseTexture2D.new()
	bumps.noise = noise
	bumps.seamless = true
	bumps.as_normal_map = true
	bumps.bump_strength = 10.0
	var tones := NoiseTexture2D.new()
	tones.noise = noise
	tones.seamless = true
	var ramp := Gradient.new()
	ramp.set_color(0, Color("120e06"))
	ramp.set_color(1, Color("353714"))
	tones.color_ramp = ramp
	_wet = StandardMaterial3D.new()
	_wet.albedo_texture = tones
	_wet.normal_enabled = true
	_wet.normal_texture = bumps
	_wet.roughness = 0.28
	_wet.metallic_specular = 0.45
	return _wet


## A flat blob, a little higher in the middle, one metre in radius. Three kinds, so that no two lie side by side alike.
static func _pool(kind: int) -> ArrayMesh:
	if _pools.has(kind):
		return _pools[kind]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 48
	const RINGS := [[0.0, 0.07], [0.6, 0.065], [0.92, 0.045], [1.0, 0.0]]
	for ring: Array in RINGS:
		for i in SIDES:
			var a := TAU * i / SIDES
			var ragged := 0.94 + 0.04 * sin(a * 3.0 + kind) + 0.03 * sin(a * 7.0 + kind * 2.1) + 0.015 * sin(a * 13.0)
			var p := Vector3(cos(a), 0, sin(a)) * float(ring[0]) * ragged
			st.set_uv(Vector2(p.x, p.z) * 1.4)
			st.add_vertex(p + Vector3.UP * float(ring[1]))
	for r in RINGS.size() - 1:
		for i in SIDES:
			var j := (i + 1) % SIDES
			for k: int in [r * SIDES + i, (r + 1) * SIDES + i, (r + 1) * SIDES + j, r * SIDES + i, (r + 1) * SIDES + j, r * SIDES + j]:
				st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	_pools[kind] = st.commit()
	return _pools[kind]


## The look of a puddle for a Thing. Call breathe() from its tick.
static func puddle(radius: float, kind := 0) -> Node3D:
	var holder := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = _pool(kind)
	m.material_override = _material()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.scale = Vector3(0.05, 1.0, 0.05)
	m.set_meta("radius", radius)
	holder.add_child(m)
	return holder


## Wells up, lies there, sinks away in its last half second.
static func breathe(th: Thing) -> void:
	var m := th.look.get_child(0) as MeshInstance3D
	var x := clampf(th.age / 0.35, 0.0, 1.0)
	var gone := clampf(th.life / 0.5, 0.0, 1.0)
	var r: float = m.get_meta("radius") * (1.0 - pow(1.0 - x, 3.0)) * lerpf(0.6, 1.0, gone)
	m.scale = Vector3(maxf(r, 0.05), maxf(gone, 0.02), maxf(r, 0.05))


## Lumps of mud thrown up.
static func splash(fx: Fx, at: Vector3, count := 14, speed := 6.0, dir := Vector3.UP, spread := 55.0) -> void:
	for tone: Color in [BROWN, GREEN]:
		fx.burst(at, {"count": maxi(count / 2, 1), "dir": dir, "spread": spread, "speed": speed, "color": Color(tone, 0.95), "add": false, "size": 0.26, "life": 0.75, "gravity": 17.0, "drag": 0.4, "grow": 0.5})


## One bubble comes up somewhere in it.
static func bubble(fx: Fx, at: Vector3, radius: float) -> void:
	var a := randf() * TAU
	var p := at + Vector3(cos(a), 0, sin(a)) * radius * sqrt(randf()) * 0.85
	fx.burst(p + Vector3.UP * 0.1, {"count": 3, "dir": Vector3.UP, "spread": 30.0, "speed": 2.4, "color": Color(GREEN, 0.9), "add": false, "size": 0.2, "life": 0.45, "gravity": 7.0, "grow": 0.4})
