extends Node3D
## The lights of Concrete Disco: lasers, moving heads, strips of lights up the walls, and the machines whose smoke makes them visible.
## Everything follows the song (150 beats a minute, a drop every 16 s), and goes dark for the beat before the drop.
## On purpose nothing here flashes the whole room faster than the beat, 2.5 times a second.

const BEATS := 2.5
const RAYS := 9
const COLORS: Array[Color] = [Color(0.05, 1.0, 0.12), Color(0.08, 0.3, 1.0), Color(1.0, 0.04, 0.08), Color(0.0, 0.9, 1.0), Color(1.0, 0.05, 0.85)] ## What lasers come in.
const LAMPS: Array[Color] = [Color("2fe6ff"), Color("ff2f7a"), Color("a8ff3a"), Color("9a4dff")]
## Where the lasers hang, and where each looks when at rest.
const PROJECTORS: Array = [[Vector3(-9.6, 7.4, -13.2), Vector3(3, 2, 12)], [Vector3(9.6, 7.4, -13.2), Vector3(-3, 2, 12)], [Vector3(-15.0, 9.2, 5.5), Vector3(6, 1.5, -4)],
	[Vector3(15.0, 9.2, 5.5), Vector3(-6, 1.5, -4)], [Vector3(0.0, 8.4, -15.6), Vector3(0, 5, 14)], [Vector3(0.0, 9.6, 16.0), Vector3(0, 2, -10)]]
const MACHINES: Array = [[Vector3(-17.4, 0, 2.5), Vector3(1, 0.22, -0.1)], [Vector3(17.4, 0, 2.5), Vector3(-1, 0.22, -0.1)], [Vector3(-3.9, 1.0, -11.9), Vector3(0.1, 0.3, 1)], [Vector3(3.9, 1.0, -11.9), Vector3(-0.1, 0.3, 1)]]

static var _smoke: NoiseTexture3D
var _beams: MultiMesh
var _dots: MultiMesh
var _beam_look: ShaderMaterial
var _sheets: Array[MeshInstance3D] = []
var _leds: ShaderMaterial
var _heads: Array[SpotLight3D] = []
var _shafts: Array[Node3D] = []
var _jets: Array[GPUParticles3D] = []
var _flash: OmniLight3D


static func smoke() -> NoiseTexture3D:
	if _smoke == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.045
		n.fractal_octaves = 4
		_smoke = NoiseTexture3D.new()
		_smoke.width = 64
		_smoke.height = 64
		_smoke.depth = 64
		_smoke.seamless = true
		_smoke.noise = n
	return _smoke


## kit: the map, for its helpers.
func setup(kit: MapKit) -> void:
	_leds = MapKit.shader("led")
	_show(_strips(), _leds)
	_beam_look = MapKit.shader("laser", {"smoke": smoke()})
	var q := QuadMesh.new()
	_beams = _crowd(q, _beam_look, PROJECTORS.size() * RAYS)
	var dot := StandardMaterial3D.new()
	dot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dot.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dot.vertex_color_use_as_albedo = true
	dot.albedo_texture = Fx.puff()
	var d := QuadMesh.new()
	d.size = Vector2(0.2, 0.2)
	_dots = _crowd(d, dot, PROJECTORS.size() * RAYS)
	for i in 2:
		_sheets.append(_show(_fan(), MapKit.shader("laser_sheet", {"smoke": smoke()})))
	var iron := MapKit.paint(Color("15151c"), 0.4, 0.6)
	for p: Array in PROJECTORS:
		kit.box(p[0] - Vector3(0, 0.02, 0) - _toward(p) * 0.3, Vector3(0.5, 0.26, 0.5), iron, rad_to_deg(atan2(_toward(p).x, _toward(p).z)), Vector3.ZERO, false)
	for i in 6: # Moving heads, between the four the map has.
		var a := i * TAU / 6.0
		var at := Vector3(cos(a) * 14.2, 11.6, sin(a) * 14.2)
		var l := kit.spot(at, Vector3.ZERO, LAMPS[i % 4], 7.0, 11.0, 28.0, false, 2.0)
		_heads.append(l)
		_shafts.append(kit.shaft(at, Vector3.ZERO, 2.0, LAMPS[i % 4], 0.1))
		hazy(_shafts[-1], LAMPS[i % 4])
		kit.box(at + Vector3.UP * 0.1, Vector3(0.42, 0.55, 0.42), iron, rad_to_deg(-a), Vector3.ZERO, false)
	_flash = kit.lamp(Vector3(0, 9, -6), Color("e8e0ff"), 0.0, 34.0)
	for m: Array in MACHINES:
		_machine(kit, m[0], (m[1] as Vector3).normalized(), iron)
	_mist()


## Gives one of the map's cones of light smoke to shine through.
static func hazy(n: Node3D, color: Color) -> void:
	(n as MeshInstance3D).material_override = MapKit.shader("haze_beam", {"color": color, "smoke": smoke()})
	(n as MeshInstance3D).layers = 2


static func _toward(p: Array) -> Vector3:
	return ((p[1] as Vector3) - (p[0] as Vector3)).normalized()


func _show(mesh: Mesh, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.layers = 2 # Not in the room's reflections.
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 40.0
	add_child(n)
	return n


func _crowd(mesh: Mesh, m: Material, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.layers = 2
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-24, -2, -24), Vector3(48, 40, 48))
	add_child(n)
	return mm


## 28 strips between the ribs of the tower, bent the way its wall is.
static func _strips() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		var a := (i + 0.5) * TAU / 28.0
		var side := Vector3(-sin(a), 0, cos(a)) * 0.11
		for k in 14:
			for v: Array in [[0, -1], [0, 1], [1, 1], [0, -1], [1, 1], [1, -1]]:
				var h: float = (k + v[0]) / 14.0
				var y := lerpf(5.4, 24.0, h)
				var r := 20.4 - 5.4 * sin(clampf(y / 31.0, 0.0, 1.0) * PI * 0.62) - 0.16
				st.set_uv(Vector2((i + 0.5) / 28.0, minf(h, 0.9999)))
				st.set_normal(Vector3(-cos(a), 0, -sin(a)))
				st.add_vertex(Vector3(cos(a) * r, y, sin(a) * r) + side * v[1])
	return st.commit()


static func _fan() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		for v: Vector2 in [Vector2(i, 0), Vector2(i, 1), Vector2(i + 1, 1), Vector2(i, 0), Vector2(i + 1, 1), Vector2(i + 1, 0)]:
			st.set_uv(Vector2(v.x / 32.0, v.y))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3((v.x / 16.0 - 1.0) * 30.0, 0, v.y * 36.0))
	return st.commit()


# --- Smoke -----------------------------------------------------------------------------------------------------------

func _machine(kit: MapKit, at: Vector3, to: Vector3, iron: Material) -> void:
	var yaw := rad_to_deg(atan2(to.x, to.z))
	var flat := (to * Vector3(1, 0, 1)).normalized()
	kit.box(at, Vector3(0.6, 0.42, 0.9), iron, yaw, Vector3.ZERO, false)
	kit.box(at + Vector3.UP * 0.42, Vector3(0.08, 0.16, 0.5), MapKit.paint(Color("8a8c98"), 0.3, 0.9), yaw, Vector3.ZERO, false, 0.02)
	kit.bar(at + Vector3.UP * 0.24 + flat * 0.42, at + Vector3.UP * 0.27 + flat * 0.6, 0.08, MapKit.paint(Color("8a8c98"), 0.3, 0.9))
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.direction = to
	m.spread = 9.0
	m.initial_velocity_min = 5.0
	m.initial_velocity_max = 8.5
	m.damping_min = 1.6
	m.damping_max = 2.4
	m.gravity = Vector3(0, 0.05, 0)
	m.scale_min = 0.8
	m.scale_max = 1.3
	var grow := Curve.new()
	grow.max_value = 5.0
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(0.25, 1.9))
	grow.add_point(Vector2(1, 4.6))
	var ct := CurveTexture.new()
	ct.curve = grow
	m.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.add_point(0.05, Color(1, 1, 1, 1.0))
	g.add_point(0.4, Color(1, 1, 1, 0.42))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	var s := MapKit.shader("smoke_puff", {"smoke": smoke()})
	var q := QuadMesh.new()
	q.material = s
	p.process_material = m
	p.draw_pass_1 = q
	p.amount = 60
	p.lifetime = 5.5
	p.preprocess = 4.0
	p.layers = 2
	p.visibility_aabb = AABB(Vector3(-14, -3, -14), Vector3(28, 12, 28))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.position = at + Vector3.UP * 0.28 + flat * 0.62
	_jets.append(p)


## What has gathered: thick at the ankles, thin higher up. (Only seen with volumetric fog, so not in split screen for three.)
func _mist() -> void:
	for q: Array in [[Vector3(0, 1.1, 0), Vector3(42, 3.4, 42), 0.10, 1.3], [Vector3(0, 9.0, 0), Vector3(40, 14, 40), 0.022, 0.0]]:
		var v := FogVolume.new()
		var m := FogMaterial.new()
		m.density = q[2]
		m.albedo = Color("d8d4f0")
		m.height_falloff = q[3]
		m.edge_fade = 0.25
		m.density_texture = smoke()
		v.shape = RenderingServer.FOG_VOLUME_SHAPE_CYLINDER
		v.size = q[1]
		v.material = m
		add_child(v)
		v.position = q[0]


# --- The show --------------------------------------------------------------------------------------------------------

## How bright everything is: with the beat, up through the build-up, dark for the beat before the drop, and then all of it.
static func level(song: float) -> float:
	var p := fposmod(song, 16.0)
	var hit := pow(1.0 - fposmod(song * BEATS, 1.0), 2.0)
	if p >= 15.6:
		return 0.05
	if p >= 12.8:
		return 0.55 + 0.35 * (p - 12.8) / 2.8 + 0.25 * hit
	return 0.5 + 0.6 * hit + 1.3 * maxf(1.0 - p / 0.9, 0.0)


func run(song: float) -> void:
	var p := fposmod(song, 16.0)
	var round_ := int(floorf(song / 16.0))
	var bar := int(floorf(p / 1.6))
	var beat := song * BEATS
	var on := level(song)
	_leds.set_shader_parameter("song", fposmod(song, 320.0))
	_flash.light_energy = 9.0 * maxf(1.0 - p / 0.7, 0.0) if song > 1.0 else 0.0
	_beam_look.set_shader_parameter("power", 1.45 * minf(on, 1.3))
	_rays(song, p, round_, bar, beat)
	for i in 2: # The sheets: in the second half of a round, and they rise with the build-up.
		var s := _sheets[i]
		s.visible = p < 1.6 or bar >= 4 and p < 15.6
		if s.visible:
			var m := s.material_override as ShaderMaterial
			var k := clampf((p - 12.8) / 2.8, 0.0, 1.0)
			m.set_shader_parameter("color", COLORS[(round_ + i * 2) % 5])
			m.set_shader_parameter("power", 0.75 * minf(on, 1.4))
			m.set_shader_parameter("spread", 0.62 + 0.12 * sin(song * 0.7) - 0.3 * k)
			var from: Vector3 = PROJECTORS[i][0]
			var to := Vector3((3.0 if i == 0 else -3.0), 3.6 + 1.7 * sin(song * 0.55 + i * 2.0) + 5.0 * k, 12.0)
			s.transform = Transform3D(Basis.looking_at(from - to, Vector3.UP.rotated((to - from).normalized(), 0.35 * sin(song * 0.4 + i * 3.0))), from)
	for i in _heads.size():
		var l := _heads[i]
		var a := i * TAU / 6.0
		var to: Vector3
		match (bar / 2 + round_) % 4: # Every two bars another move.
			0: to = Vector3(cos(a + song * 1.3) * 8.0, 0, sin(a + song * 1.3) * 8.0)
			1: to = Vector3(cos(a), 0, sin(a)) * (3.0 + 7.0 * absf(sin(beat * PI * 0.25)))
			2: to = Vector3(sin(song * 1.6 + (i % 2) * PI) * 9.0, 0, cos(a) * 7.0)
			_: to = Vector3(cos(a + PI) * 9.0, 0, sin(a + PI) * 9.0) * cos(floorf(beat) * 1.7 + i)
		if p > 12.8:
			to = to.lerp(Vector3(0, 0, 0), (p - 12.8) / 2.8)
		var was := -l.global_basis.z * l.global_position.y / maxf(l.global_basis.z.y, 0.2) + l.global_position
		to = was.lerp(to, 0.2) # They have motors.
		to.y = 0.0
		l.look_at(to, Vector3.UP)
		MapKit.aim_shaft(_shafts[i], l.position, to)
		var c := LAMPS[(i + bar / 2 + round_) % 4]
		l.light_color = c
		l.light_energy = 7.0 * on
		var m := (_shafts[i] as MeshInstance3D).material_override as ShaderMaterial
		m.set_shader_parameter("color", c)
		m.set_shader_parameter("power", 0.2 * on)
	for i in _jets.size(): # They puff by turns, and all together on the drop.
		(_jets[i].draw_pass_1.surface_get_material(0) as ShaderMaterial).set_shader_parameter("tint", Color(0.5, 0.46, 0.62).lerp(LAMPS[(i + bar / 2 + round_) % 4], 0.45) * (0.45 + 0.55 * minf(on, 1.3))) # What shines on it.
		_jets[i].amount_ratio = 1.0 if p < 2.5 or (bar + i * 2) % 8 < 3 else 0.3


## Each projector throws a fan of beams. What the fan does changes every two bars.
func _rays(song: float, p: float, round_: int, bar: int, beat: float) -> void:
	var space := get_world_3d().direct_space_state
	var build := clampf((p - 12.8) / 2.8, 0.0, 1.0)
	var step := floorf(beat)
	for i in PROJECTORS.size():
		var from: Vector3 = PROJECTORS[i][0]
		var fwd := _toward(PROJECTORS[i])
		var side := fwd.cross(Vector3.UP).normalized()
		var up := side.cross(fwd)
		var mirror := -1.0 if i % 2 else 1.0
		var c := COLORS[(i / 2 + round_ + bar / 4) % 5]
		var lit := p < 1.6 or build > 0.0 or (i / 2 + bar / 2 + round_) % 3 != 0 # Two pairs of three at a time.
		for k in RAYS:
			var n := i * RAYS + k
			var x := (k / float(RAYS - 1) - 0.5) * 2.0
			var h: float
			var v: float
			match (bar / 2 + round_ + i / 2) % 4:
				0: # A fan that opens, closes and tips.
					h = x * (0.25 + 0.55 * absf(sin(song * 0.98)))
					v = 0.22 * sin(song * 1.4 + i)
				1: # A wave runs through it.
					h = x * 0.75
					v = 0.2 * sin(song * 3.9 + x * 3.0)
				2: # A cone that turns.
					h = 0.42 * cos(k * TAU / RAYS + song * 1.9 * mirror)
					v = 0.3 * sin(k * TAU / RAYS + song * 1.9 * mirror)
				_: # Somewhere else on every beat.
					h = 0.8 * sin(n * 12.9 + step * 4.1)
					v = 0.3 * sin(n * 7.7 + step * 2.3)
			h = lerpf(h, x * 0.12, build) # The build-up draws them together and up.
			v = lerpf(v, 0.42, build)
			var dir := (fwd + side * h * mirror + up * v).normalized()
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * 40.0, 3)) if lit else {}
			var long: float = from.distance_to(hit.position) if hit else 40.0
			var b := Basis(side, dir * long, up)
			_beams.set_instance_transform(n, Transform3D(b, from) if lit else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), from))
			_beams.set_instance_color(n, c.lerp(Color.WHITE, build * 0.25))
			_dots.set_instance_transform(n, Transform3D(Basis.IDENTITY, from + dir * (long - 0.06)) if hit else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), from))
			_dots.set_instance_color(n, c * (2.2 * level(song)))
