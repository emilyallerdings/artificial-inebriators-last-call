extends Node3D
## The Miku Miku Beam: white in the middle, teal and pink round it, wobbling, with bands that run along it, lightning crawling over
## it, sparkles coming off it and a glare at both ends. shine() every tick, go() at the end. Only for show, so its chance is its own.

const TEAL := Color("39d5cf")
const PINK := Color("ff4fa0")
const FAT := 0.95 ## Metres from the middle to the edge of the glow.
const OPENS := 1.7 ## Metres from her hands until it is full size: she stays in sight behind it.
const WOBBLE := 0.11 ## Metres it sways to each side.
const BOLTS := 7

## The same sway as _sway() below. The tube is a metre long and wide; here it gets its size.
const SHAPE := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color;
uniform float fat;
uniform float reach;
uniform float opens;
uniform float sway;
uniform float t;
varying float along;
varying float round_it;
void vertex() {
	float d = (VERTEX.y + 0.5) * reach;
	float swell = 1.0 + 0.07 * sin(d * 2.3 - t * 31.0) + 0.05 * sin(d * 5.1 - t * 47.0);
	float r = fat * mix(0.12, 1.0, min(d / opens, 1.0)) * swell;
	float e = sway * smoothstep(0.3, 5.0, d);
	vec2 off = e * vec2(sin(d * 0.9 - t * 14.0) + 0.45 * sin(d * 2.1 - t * 23.0), cos(d * 1.1 - t * 12.0) + 0.45 * sin(d * 1.7 - t * 19.0));
	along = d;
	round_it = atan(VERTEX.z, VERTEX.x);
	VERTEX = vec3(VERTEX.x * r + off.x, d, VERTEX.z * r + off.y);
}
void fragment() {
	float streak = 0.5 + 0.5 * sin(round_it * 3.0 + along * 1.6 - t * 38.0);
	ALBEDO = tint.rgb * (1.0 + 0.45 * streak * streak);
	ALPHA = tint.a * (0.8 + 0.2 * streak);
}"

static var _shader: Shader
static var _star: Texture2D
static var _streak: Texture2D

var _tubes: Array[MeshInstance3D] = []
var _bands: Array[MeshInstance3D] = []
var _flares: Array[MeshInstance3D] = []
var _glares: Array[MeshInstance3D] = []
var _sparkles: Array[GPUParticles3D] = []
var _bolts: MeshInstance3D
var _wires: Array = [] ## Each bolt: {at, long, turn, twist, far, left, pink}
var _next := 0.0


static func make(where: Node3D) -> Node3D:
	var b: Node3D = new()
	b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHAPE
		_star = _picture(func(x: float, y: float) -> float: # Four thin points and a bright middle.
			var r := sqrt(x * x + y * y)
			return clampf(0.022 / (absf(x) + 0.012) * maxf(1.0 - absf(y), 0.0) ** 3 * 0.5 + 0.022 / (absf(y) + 0.012) * maxf(1.0 - absf(x), 0.0) ** 3 * 0.5 + exp(-r * r * 22.0), 0.0, 1.0) * smoothstep(1.0, 0.7, r))
		_streak = _picture(func(x: float, y: float) -> float: # A soft glow with one long flat line through it.
			var r := sqrt(x * x + y * y)
			return clampf(exp(-y * y * 900.0) * maxf(1.0 - absf(x), 0.0) ** 2 + 0.4 * exp(-r * r * 9.0), 0.0, 1.0) * smoothstep(1.0, 0.75, r))
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 1.0
	tube.radial_segments = 24
	tube.rings = 110
	tube.cap_top = false
	tube.cap_bottom = false
	for l: Array in [[1.0, Color(TEAL, 0.28)], [0.8, Color(TEAL, 0.55)], [0.6, Color(0.6, 1.0, 0.97, 0.85)], [0.38, Color.WHITE]]:
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.render_priority = b._tubes.size()
		m.set_shader_parameter("tint", l[1])
		m.set_shader_parameter("opens", OPENS)
		m.set_shader_parameter("sway", WOBBLE)
		b._tubes.append(b._part(tube, m))
		b._tubes[-1].set_meta("fat", l[0])
		b._tubes[-1].custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 90, 6)) # The shader makes it bigger than the engine knows.
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.94
	hoop.outer_radius = 1.1
	hoop.rings = 28
	hoop.ring_segments = 6
	for i in 12:
		b._bands.append(b._part(hoop, _paint(Color(PINK if i % 2 else Color(0.75, 1.0, 0.98), 0.9), 5)))
	var ball := SphereMesh.new()
	for l: Array in [[1.25, Color(TEAL, 0.4)], [0.8, Color.WHITE]]:
		for i in 2: # At her hands and where it lands.
			b._flares.append(b._part(ball, _paint(l[1], 6)))
			b._flares[-1].set_meta("fat", l[0] * (0.2 if i == 0 else 1.5))
	for l: Array in [[_star, 1.7, Color(0.8, 1.0, 1.0), 0], [_streak, 3.0, TEAL, 0], [_star, 5.0, Color(0.85, 1.0, 1.0), 1], [_streak, 9.0, PINK, 1]]:
		var q := QuadMesh.new()
		var m := _paint(l[2], 8)
		m.albedo_texture = l[0]
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		b._glares.append(b._part(q, m))
		b._glares[-1].set_meta("size", l[1])
		b._glares[-1].set_meta("end", l[3])
	var live := _paint(Color.WHITE, 7)
	live.vertex_color_use_as_albedo = true
	live.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	b._bolts = b._part(ImmediateMesh.new(), live)
	for i in BOLTS:
		b._wires.append({"left": 0.0})
	b._sparkles.assign([b._glitter(110, 0.16, Color(0.75, 1.0, 1.0)), b._glitter(60, 0.24, Color(1.0, 0.55, 0.8))])
	where.add_child(b)
	return b


static func _picture(of: Callable) -> Texture2D:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			img.set_pixel(x, y, Color(1, 1, 1, of.call((x - 63.5) / 63.5, (y - 63.5) / 63.5)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _paint(color: Color, order: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	m.render_priority = order
	return m


func _part(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = paint
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i


## Little stars that leave the whole length of the beam, twinkle and go out.
func _glitter(count: int, size: float, color: Color) -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = FAT * 1.25
	m.emission_ring_inner_radius = FAT * 0.8
	m.emission_ring_height = 1.0
	m.direction = Vector3.UP
	m.spread = 70.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 3.4
	m.gravity = Vector3(0, 0.7, 0)
	m.damping_min = 1.0
	m.damping_max = 2.5
	m.scale_min = 0.4
	m.scale_max = 1.4
	var twinkle := Curve.new()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.12, 1), Vector2(0.32, 0.35), Vector2(0.5, 0.95), Vector2(0.72, 0.25), Vector2(0.84, 0.6), Vector2(1, 0)]:
		twinkle.add_point(p)
	var tex := CurveTexture.new()
	tex.curve = twinkle
	m.scale_curve = tex
	var look := _paint(Color(color.r * 2.0, color.g * 2.0, color.b * 2.0), 8)
	look.albedo_texture = _star
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.billboard_keep_scale = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size * 1.6
	q.material = look
	var p := GPUParticles3D.new()
	p.process_material = m
	p.draw_pass_1 = q
	p.amount = count
	p.lifetime = 0.75
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3.ONE * -45.0, Vector3.ONE * 90.0)
	add_child(p)
	return p


## How far the middle of the beam is off its line, `d` metres from her hands.
static func _sway(d: float, t: float) -> Vector3:
	var e := WOBBLE * smoothstep(0.3, 5.0, d)
	return Vector3(sin(d * 0.9 - t * 14.0) + 0.45 * sin(d * 2.1 - t * 23.0), 0.0, cos(d * 1.1 - t * 12.0) + 0.45 * sin(d * 1.7 - t * 19.0)) * e


## t: seconds since it left her hands, of `all`.
func shine(from: Vector3, to: Vector3, t: float, all: float) -> void:
	var d := to - from
	var full := maxf(d.length(), 0.1)
	var way := d.normalized()
	var long := minf(full, 0.5 + t * 160.0) # Out across the room in a blink.
	var beat := exp(-fmod(t, 0.3125) * 8.0)
	var fat := FAT * smoothstep(0.0, 0.1, t) * (1.0 - 0.85 * smoothstep(all - 0.12, all, t)) * (1.0 + 0.12 * beat + 0.035 * sin(t * 75.0))
	fat = maxf(fat, 0.01)
	var turn := Basis(Quaternion(Vector3.UP, way)) if absf(way.y) < 0.999 else Basis.IDENTITY
	var line := Transform3D(turn, from)
	for m in _tubes:
		m.global_transform = line
		var paint: ShaderMaterial = m.material_override
		paint.set_shader_parameter("fat", fat * float(m.get_meta("fat")))
		paint.set_shader_parameter("reach", long)
		paint.set_shader_parameter("t", t)
	for i in _bands.size():
		var at := fposmod(t * 26.0 + i * 3.4, 3.4 * _bands.size())
		_bands[i].visible = at < long
		var r := maxf(fat * 1.02 * clampf(at / OPENS, 0.05, 1.0), 0.01)
		_bands[i].global_transform = Transform3D(turn * Basis.from_scale(Vector3(r, r * 1.6, r)), line * (Vector3.UP * at + _sway(at, t)))
	var tip := line * (Vector3.UP * long + _sway(long, t))
	for i in _flares.size():
		var r: float = fat * float(_flares[i].get_meta("fat")) * (1.0 + 0.1 * sin(t * 60.0 + i))
		_flares[i].global_transform = Transform3D(Basis.from_scale(Vector3.ONE * r), from if i % 2 == 0 else tip)
	for i in _glares.size():
		var g := _glares[i]
		var size: float = float(g.get_meta("size")) * fat / FAT * (0.85 + 0.35 * beat + 0.1 * sin(t * 43.0 + i * 2.0))
		if t < 0.25: # It opens with a flash.
			size *= 1.0 + 1.2 * (1.0 - t / 0.25)
		g.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.01)), from + way * 0.15 if g.get_meta("end") == 0 else tip - way * 0.5)
	for p in _sparkles:
		p.global_transform = Transform3D(turn, from + way * (long * 0.5 + 0.5))
		(p.process_material as ParticleProcessMaterial).emission_ring_height = maxf(long - 1.0, 0.2)
	_bolts.global_transform = line
	if t >= _next:
		_next = t + 0.035 # Lightning jumps, it doesn't slide.
		_strike(long, fat, t)


## Draws all the lightning anew: bolts that crawl round the beam, and some that leap off it where it starts and where it lands.
func _strike(long: float, fat: float, t: float) -> void:
	var mesh: ImmediateMesh = _bolts.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for w: Dictionary in _wires:
		w.left -= 0.035
		if w.left <= 0.0:
			w.long = randf_range(2.0, 5.5)
			w.at = randf_range(0.6, maxf(minf(long, 26.0) - w.long, 0.7))
			w.turn = randf() * TAU
			w.twist = randf_range(-1.1, 1.1)
			w.far = randf_range(1.08, 1.4)
			w.left = randf_range(0.08, 0.24)
			w.pink = randf() < 0.35
		w.at += 0.3
		var pts := PackedVector3Array()
		var n := int(w.long / 0.28)
		for i in n + 1:
			var at: float = w.at + w.long * i / n
			if at > long:
				break
			var a: float = w.turn + w.twist * i / n * 2.0 + randf_range(-0.22, 0.22)
			var r: float = fat * clampf(at / OPENS, 0.12, 1.0) * (w.far + randf_range(-0.1, 0.16))
			pts.append(Vector3(cos(a) * r, at, sin(a) * r) + _sway(at, t))
		_wire(mesh, pts, 0.028, PINK if w.pink else Color(0.55, 1.0, 1.0))
		if pts.size() > 6 and randf() < 0.6: # A branch.
			var k := randi_range(2, pts.size() - 3)
			var out := (pts[k] - Vector3.UP * pts[k].y).normalized()
			_wire(mesh, _zigzag(pts[k], pts[k] + out * randf_range(0.4, 1.0) + Vector3.UP * randf_range(0.2, 0.9)), 0.016, Color(0.6, 1.0, 1.0))
	for i in 5:
		var landing := i > 1
		var foot := Vector3.UP * (long - 0.3) if landing else Vector3.ZERO
		var a := randf() * TAU
		var far := randf_range(1.2, 2.6) if landing else randf_range(0.35, 0.8)
		_wire(mesh, _zigzag(foot, foot + Vector3(cos(a), randf_range(-0.7, 0.1) if landing else randf_range(0.1, 0.8), sin(a)) * far), 0.03 if landing else 0.013, PINK if i % 2 else Color(0.6, 1.0, 1.0))
	mesh.surface_end()


static func _zigzag(from: Vector3, to: Vector3) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var jump := from.distance_to(to) * 0.13
	for i in 7:
		var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * jump if i > 0 and i < 6 else Vector3.ZERO
		pts.append(from.lerp(to, i / 6.0) + off)
	return pts


## A line of light, thinner at its ends: two crossed strips, so it can be seen from everywhere. A wide faint one lies round the bright one.
static func _wire(mesh: ImmediateMesh, pts: PackedVector3Array, thick: float, color: Color) -> void:
	for layer: Array in [[4.0, Color(color, 0.22)], [1.0, Color(color.lerp(Color.WHITE, 0.6) * 2.2, 1.0)]]:
		mesh.surface_set_color(layer[1])
		for i in pts.size() - 1:
			var d := (pts[i + 1] - pts[i]).normalized()
			var s := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
			var n := pts.size() - 1.0
			var a: float = thick * layer[0] * (1.0 - 0.8 * absf(2.0 * i / n - 1.0))
			var b: float = thick * layer[0] * (1.0 - 0.8 * absf(2.0 * (i + 1) / n - 1.0))
			for side: Vector3 in [s, d.cross(s)]:
				for v: Vector3 in [pts[i] - side * a, pts[i] + side * a, pts[i + 1] + side * b, pts[i] - side * a, pts[i + 1] + side * b, pts[i + 1] - side * b]:
					mesh.surface_add_vertex(v)


func go() -> void:
	var tw := create_tween().set_parallel()
	for m: GeometryInstance3D in get_children():
		if m is GPUParticles3D:
			m.emitting = false # The last sparkles stay in the air for a moment.
		else:
			tw.tween_property(m, "transparency", 1.0, 0.14)
	tw.tween_interval(0.85)
	tw.chain().tween_callback(queue_free)
