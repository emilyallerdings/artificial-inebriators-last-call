extends RefCounted
## The ground takes a blow. The floor breaks into pieces of itself that jump as the shock runs outward, splits open up, stones and
## dirt fly, and a wall of dust rolls away. Nothing glows. Works on walls too. Looks only; the hits are the caller's business.
## Every moving part is worked out in the shaders (src/fx/shaders/quake*) from one number, the age, so a blow costs six draws and a few rays.

const SHADERS := "res://src/fx/shaders/quake_%s.gdshader"
const PICS := "res://assets/fx/quake/%s.png"
const GRID := 13 ## Rays each way to find out what the ground looks like.
const WIDE := 1.3 ## How far out they go, in radii.

static var _small: ArrayMesh
static var _large: ArrayMesh
static var _sheet: ArrayMesh
static var _stone: ArrayMesh
static var _tex := {}
static var _shaders := {}
static var _seen := 0 ## The arena it was rehearsed in.


## Builds what all blows share.
static func prepare() -> void:
	if _small:
		return
	_small = _pieces(64, 11)
	_large = _pieces(190, 12)
	_sheet = _flat(44)
	_stone = _rock()
	for n: String in ["plates", "ground", "stones", "dust", "spray", "air"]:
		_shaders[n] = load(SHADERS % n)
	for n: String in ["cracks", "dust_a", "dust_b", "spray"]:
		_tex[n] = load(PICS % n)
	for n: String in ["Rock063", "Gravel043", "Concrete047A"]:
		for k: String in ["color", "normal", "rough"]:
			_tex[n + k] = load("res://assets/materials/%s_%s.jpg" % [n, k])


## n: which way the surface faces. power: 0 a thud, 1 the end of the world.
static func hit(arena: Arena, at: Vector3, n: Vector3, radius: float, power: float) -> void:
	prepare()
	_lay(arena, at, n, radius, power)
	for w: Variant in arena.views:
		w.shake_at(at, 0.4 + 0.6 * power)
	if power > 0.45: # It goes on rumbling for a moment.
		for i in 3:
			var t := arena.fx.create_tween()
			t.tween_interval(0.22 + 0.16 * i)
			t.tween_callback(func() -> void:
				for w: Variant in arena.views:
					w.shake_at(at, 0.22 * power))
	Sfx.at("slam", at, 1.0 + 3.0 * power, 0.85 - 0.3 * power)
	Sfx.at("wall_splat", at, 0.0, 0.75 - 0.2 * power)
	if power > 0.2:
		Sfx.at("explosion", at, -5.0 + 7.0 * power, 0.75 - 0.25 * power)


## Once per arena: one blow far below everything, so the graphics card has seen it all before the first real one.
static func rehearse(arena: Arena) -> void:
	if _seen == arena.get_instance_id() or DisplayServer.get_name() == "headless":
		return
	_seen = arena.get_instance_id()
	prepare()
	_lay(arena, Vector3(0, -900, 0), Vector3.UP, 5.0, 1.0)


static func _lay(arena: Arena, at: Vector3, n: Vector3, radius: float, power: float) -> void:
	power = clampf(power, 0.0, 1.0)
	n = n.normalized() if n.length() > 0.1 else Vector3.UP
	var side := n.cross(Vector3.RIGHT if absf(n.x) < 0.8 else Vector3.FORWARD).normalized()
	var turned := Basis(side, n, side.cross(n)) * Basis(Vector3.UP, randf() * TAU)
	var all := Node3D.new()
	all.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	arena.fx.add_child(all)
	all.global_transform = Transform3D(turned, at)
	var life := 3.3 + 1.2 * power
	var quality := int(Game.settings.quality)
	var many := [0.45, 0.75, 1.0][quality] / (1.0 if arena.views.size() < 3 else 1.6) as float
	var common := {"radius": radius, "power": power, "life": life, "seed": randf() * 50.0, "down": turned.inverse() * Vector3.DOWN, "ground": _survey(arena, at, turned, radius), "age": 0.0}
	common.merge(_looks(arena, at, n))
	var mats: Array[ShaderMaterial] = []
	var room := AABB(Vector3(-radius * 1.8, -3.0, -radius * 1.8), Vector3(radius * 3.6, 10.0 + 8.0 * power, radius * 3.6))
	var put := func(kind: String, mesh: Mesh, count: int, shadow: bool, extra: Dictionary, order := 0) -> void:
		var g: GeometryInstance3D
		if count > 0:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = count
			var b := PackedFloat32Array() # The shader puts them where they belong.
			b.resize(count * 12)
			for i in range(0, count * 12, 12):
				b[i] = 1.0
				b[i + 5] = 1.0
				b[i + 10] = 1.0
			mm.buffer = b
			g = MultiMeshInstance3D.new()
			g.multimesh = mm
		else:
			g = MeshInstance3D.new()
			g.mesh = mesh
		var m := ShaderMaterial.new()
		m.shader = _shaders[kind]
		m.render_priority = order
		for k: String in common:
			m.set_shader_parameter(k, common[k])
		for k: String in extra:
			m.set_shader_parameter(k, extra[k])
		g.material_override = m
		g.custom_aabb = room
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		all.add_child(g)
		mats.append(m)
	var rock := {"rock_color": _tex.Rock063color, "rock_normal": _tex.Rock063normal}
	put.call("ground", _sheet, 0, false, {"cracks": _tex.cracks, "gravel_color": _tex.Gravel043color, "gravel_normal": _tex.Gravel043normal}.merged(rock))
	put.call("plates", _large if radius > 5.6 else _small, 0, true, rock)
	put.call("stones", _stone, int((40 + 130 * power) * many), quality > 0, rock)
	var quad := QuadMesh.new()
	put.call("spray", quad, int((10 + 20 * power) * many), false, {"spray": _tex.spray}, 1)
	var skirt := int((16 + 18 * power) * many)
	put.call("dust", quad, skirt + int((9 + 20 * power) * many), false, {"dust_a": _tex.dust_a, "dust_b": _tex.dust_b, "skirt": float(skirt)}, 2)
	var t := all.create_tween()
	t.tween_method(func(age: float) -> void:
		for m in mats:
			m.set_shader_parameter("age", age), 0.0, life, life)
	t.tween_callback(all.queue_free)
	_air(all, radius, power)


static func _air(all: Node3D, radius: float, power: float) -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 48
	s.rings = 24
	var g := MeshInstance3D.new()
	g.mesh = s
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = _shaders.air
	m.render_priority = -4
	m.set_shader_parameter("strong", 0.45 + 0.55 * power)
	g.material_override = m
	all.add_child(g)
	g.scale = Vector3.ONE * 0.3
	var secs := 0.28 + 0.2 * power
	var t := g.create_tween().set_parallel()
	t.tween_property(g, "scale", Vector3(1.0, 0.75, 1.0) * radius * 1.5, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_method(func(x: float) -> void: m.set_shader_parameter("x", x), 0.0, 1.0, secs)
	t.chain().tween_callback(g.queue_free)


# --- What is there ---------------------------------------------------------------------------------------------------

## Height of the surface round the blow, and where there is none.
static func _survey(arena: Arena, at: Vector3, turned: Basis, radius: float) -> ImageTexture:
	var img := Image.create_empty(GRID, GRID, false, Image.FORMAT_RGF)
	var n := turned.y
	for y in GRID:
		for x in GRID:
			# Texel middles are where the picture is read.
			var u := Vector2((x + 0.5) / GRID, (y + 0.5) / GRID) * 2.0 - Vector2.ONE
			var p := at + turned * Vector3(u.x * WIDE * radius, 0, u.y * WIDE * radius)
			var s := arena.ray(p + n * 0.9, p - n * 1.3)
			var there: bool = not s.is_empty() and (s.normal as Vector3).dot(n) > 0.6
			img.set_pixel(x, y, Color((s.position as Vector3 - at).dot(n) if there else 0.0, 1.0 if there else 0.0, 0))
	return ImageTexture.create_from_image(img)


## The material of what was hit (ArenaMap leaves it with the collision shape), or concrete.
static func _looks(arena: Arena, at: Vector3, n: Vector3) -> Dictionary:
	var out := {"floor_color": _tex.Concrete047Acolor, "floor_normal": _tex.Concrete047Anormal, "floor_rough": _tex.Concrete047Arough, "floor_tint": Color(0.7, 0.67, 0.64), "floor_metres": 2.0}
	var s := arena.ray(at + n * 0.9, at - n * 1.3)
	var m: Material = null
	if not s.is_empty() and s.collider is Node:
		for c: Node in (s.collider as Node).get_children():
			if c.has_meta("looks"):
				m = c.get_meta("looks")
	if m is StandardMaterial3D and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		if m.albedo_texture == null: # Only painted: broken, it is concrete with some of that colour.
			out.floor_tint = Color(0.62, 0.6, 0.57).lerp(m.albedo_color, 0.35)
			return out
		out.floor_tint = m.albedo_color
		out.floor_color = m.albedo_texture
		out.floor_normal = m.normal_texture if m.normal_enabled else null
		out.floor_rough = m.roughness_texture
		out.floor_metres = 1.0 / maxf(m.uv1_scale.x, 0.01)
	elif m is ShaderMaterial and m.get_shader_parameter("color_tex"):
		out.floor_color = m.get_shader_parameter("color_tex")
		out.floor_normal = m.get_shader_parameter("normal_tex")
		out.floor_rough = m.get_shader_parameter("rough_tex")
		var tint: Variant = m.get_shader_parameter("tint")
		out.floor_tint = tint if tint != null else Color.WHITE
		var metres: Variant = m.get_shader_parameter("metres")
		out.floor_metres = metres if metres != null else 2.0
	return out


# --- Shapes, one radius wide -----------------------------------------------------------------------------------------

## A disc broken into `count` pieces, small ones in the middle. Each corner knows the middle of its piece (CUSTOM0), how worn it is
## (red) and whether it belongs to the inside of the floor (green).
static func _pieces(count: int, seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var seeds: Array[Vector2] = []
	for i in count: # A sunflower, shaken.
		var r := 0.05 + 0.95 * pow((i + 0.5) / count, 0.62)
		seeds.append(Vector2.from_angle(i * 2.39996 + rng.randf_range(-0.35, 0.35)) * r * rng.randf_range(0.93, 1.07))
	var around := seeds.duplicate()
	for i in 40:
		around.append(Vector2.from_angle(TAU * i / 40.0) * rng.randf_range(1.12, 1.2))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for i in count:
		var cell := PackedVector2Array([Vector2(-1.3, -1.3), Vector2(1.3, -1.3), Vector2(1.3, 1.3), Vector2(-1.3, 1.3)])
		for j in around.size():
			if j != i and not cell.is_empty() and around[j].distance_to(seeds[i]) < 0.55:
				cell = _cut(cell, (seeds[i] + around[j]) * 0.5, (around[j] - seeds[i]).normalized())
		if cell.size() < 3:
			continue
		# Broken, not sawn: every long edge gets a few kinks.
		var rim := PackedVector2Array()
		for k in cell.size():
			var a := cell[k]
			var b := cell[(k + 1) % cell.size()]
			rim.append(a)
			var long := a.distance_to(b)
			var kinks := clampi(int(long / 0.07), 0, 3)
			for q in kinks:
				rim.append(a.lerp(b, (q + 1.0 + rng.randf_range(-0.25, 0.25)) / (kinks + 1.0)) + (b - a).orthogonal().normalized() * rng.randf_range(-0.012, 0.012))
		_piece(st, rim, rng)
	return st.commit()


## Keeps the part of a shape that lies behind a line.
static func _cut(cell: PackedVector2Array, at: Vector2, n: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in cell.size():
		var a := cell[k]
		var b := cell[(k + 1) % cell.size()]
		var da := (a - at).dot(n)
		var db := (b - at).dot(n)
		if da <= 0.0:
			out.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


static func _piece(st: SurfaceTool, rim: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var mid := Vector2.ZERO
	for p in rim:
		mid += p / rim.size()
	var id := Color(mid.x, mid.y, rng.randf(), 0)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, n: Vector3, wa: float, wb: float, wc: float, inner: float) -> void:
		if (c - a).cross(b - a).dot(n) < 0.0:
			var s := b
			b = c
			c = s
			var w := wb
			wb = wc
			wc = w
		for e: Array in [[a, wa], [b, wb], [c, wc]]:
			st.set_normal(n)
			st.set_color(Color(e[1], inner, 0))
			st.set_custom(0, id)
			st.add_vertex(e[0])
	var top: Array[Vector3] = []
	var lip: Array[Vector3] = []
	var foot: Array[Vector3] = []
	for p in rim:
		var out := p - mid
		var gap := 0.004 / maxf(out.length(), 0.01)
		var t := mid + out * (1.0 - gap - rng.randf_range(0.002, 0.007) / maxf(out.length(), 0.03))
		var l := mid + out * (1.0 - gap)
		var f := mid + out * rng.randf_range(0.72, 0.95)
		top.append(Vector3(t.x, 0, t.y))
		lip.append(Vector3(l.x, -rng.randf_range(0.05, 0.16), l.y))
		foot.append(Vector3(f.x, -rng.randf_range(0.7, 1.0), f.y))
	var low := Vector3(mid.x, -1.05, mid.y)
	for k in rim.size():
		var j := (k + 1) % rim.size()
		var out := Vector3((rim[k] + rim[j]).x * 0.5 - mid.x, 0, (rim[k] + rim[j]).y * 0.5 - mid.y).normalized()
		tri.call(Vector3(mid.x, 0, mid.y), top[k], top[j], Vector3.UP, 0.0, 0.25, 0.25, 0.0)
		var slope := (out + Vector3.UP).normalized()
		tri.call(top[k], lip[k], lip[j], slope, 1.0, 1.0, 1.0, 0.35)
		tri.call(top[k], lip[j], top[j], slope, 1.0, 1.0, 1.0, 0.35)
		tri.call(lip[k], foot[k], foot[j], (out - Vector3.UP * 0.1 + Vector3(rng.randf(), 0, rng.randf()) * 0.2).normalized(), 0.5, 0.0, 0.0, 1.0)
		tri.call(lip[k], foot[j], lip[j], (out - Vector3.UP * 0.1).normalized(), 0.5, 0.0, 0.5, 1.0)
		tri.call(low, foot[k], foot[j], Vector3.DOWN, 0.0, 0.0, 0.0, 1.0)


## A fine sheet that is laid over whatever the ground looks like.
static func _flat(n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in n + 1:
		for x in n + 1:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x * 2.0 / n - 1.0, 0, y * 2.0 / n - 1.0) * 1.15)
	for y in n:
		for x in n:
			var i := y * (n + 1) + x
			for k: int in [i, i + 1, i + n + 1, i + 1, i + n + 2, i + n + 1]:
				st.add_index(k)
	return st.commit()


static func _rock() -> ArrayMesh:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 9
	s.rings = 5
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 1.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, idx.size(), 3):
		var c: Array[Vector3] = []
		for k in 3:
			var p := v[idx[i + k]]
			c.append(p * (1.0 + 0.75 * noise.get_noise_3dv(p * 1.0)))
		var n := (c[2] - c[0]).cross(c[1] - c[0])
		if n.length() < 0.00001:
			continue
		for p in c:
			st.set_normal(n.normalized())
			st.add_vertex(p)
	return st.commit()
