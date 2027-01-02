class_name MapKit
extends ArenaMap
## More building parts for maps: skies, wet ground, water, far-off scenery, plants, rails, windows, strings of lights, and
## the small things gimmicks need (warnings on the floor, pushing people, a repeating timetable).

const SHADERS := "res://src/maps/shaders/"

static var _grounds := {}

var env: Environment


# --- Sky and weather -------------------------------------------------------------------------------------------------

## A painted sky with stars, moon and clouds. s: anything in heavens.gdshader. e: anything on Environment.
func heavens(top: Color, mid: Color, low: Color, s := {}, e := {}) -> Environment:
	env = sky(top, low, low.darkened(0.6), e)
	var m := shader("heavens", {"top": top, "mid": mid, "low": low, "under": low.darkened(0.65)})
	for k: String in s:
		m.set_shader_parameter(k, s[k])
	env.sky.sky_material = m
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	return env


func ambient(color: Color, energy: float) -> void:
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = color
	env.ambient_light_energy = energy


static func shader(name: String, fields := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADERS + name + ".gdshader")
	for k: String in fields:
		m.set_shader_parameter(k, fields[k])
	return m


## A floor that doesn't repeat, with stains and puddles. fields: tint, stain, wet, damp, dirt, ripples.
static func ground(name: String, tint := Color.WHITE, metres := 3.0, fields := {}) -> ShaderMaterial:
	var key := "%s|%s|%s|%s" % [name, tint.to_html(), metres, fields]
	if _grounds.has(key):
		return _grounds[key]
	var m := shader("ground", {"tint": tint, "metres": metres, "color_tex": load(DIR + name + "_color.jpg"),
		"normal_tex": load(DIR + name + "_normal.jpg"), "rough_tex": load(DIR + name + "_rough.jpg")})
	for k: String in fields:
		m.set_shader_parameter(k, fields[k])
	_grounds[key] = m
	return m


## Falling or drifting bits. kind: rain, snow, petals, embers, sand, steam.
func weather(kind: String, center: Vector3, extents: Vector3, count: int, color: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = extents * 0.5
	m.spread = 12.0
	var q := QuadMesh.new()
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.albedo_color = color
	s.albedo_texture = Fx.dot()
	p.lifetime = 8.0
	match kind:
		"rain":
			q.size = Vector2(0.016, 0.75)
			s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
			m.emission_box_extents = Vector3(extents.x * 0.5, 0.5, extents.z * 0.5)
			m.direction = Vector3(0.06, -1, 0)
			m.spread = 1.0
			m.gravity = Vector3.ZERO
			m.initial_velocity_min = 22.0
			m.initial_velocity_max = 27.0
			p.lifetime = extents.y / 24.0
		"petals":
			q.size = Vector2(0.09, 0.06)
			s.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			s.albedo_texture = null
			m.gravity = Vector3(0.35, -0.5, 0.1)
			m.initial_velocity_max = 0.8
			m.angle_max = 360.0
			m.angular_velocity_max = 160.0
			m.turbulence_enabled = true
			m.turbulence_noise_strength = 1.2
			m.particle_flag_rotate_y = true
		"snow":
			q.size = Vector2(0.05, 0.05)
			m.gravity = Vector3(0.1, -0.5, 0)
			m.initial_velocity_max = 0.6
			m.turbulence_enabled = true
		"embers":
			q.size = Vector2(0.045, 0.045)
			m.direction = Vector3.UP
			m.gravity = Vector3(0.15, 0.5, 0)
			m.initial_velocity_max = 1.2
			m.turbulence_enabled = true
			m.turbulence_noise_strength = 1.5
			s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		"sand":
			q.size = Vector2(0.4, 0.02)
			m.direction = Vector3(1, 0, 0.2)
			m.gravity = Vector3.ZERO
			m.initial_velocity_min = 4.0
			m.initial_velocity_max = 8.0
			p.lifetime = 5.0
		"steam":
			q.size = Vector2(2.4, 2.4)
			s.albedo_texture = Fx.puff()
			m.direction = Vector3.UP
			m.gravity = Vector3.ZERO
			m.initial_velocity_min = 0.3
			m.initial_velocity_max = 0.9
			s.proximity_fade_enabled = true
			var g := Gradient.new()
			g.set_color(0, Color(1, 1, 1, 0))
			g.add_point(0.3, Color.WHITE)
			g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
			var gt := GradientTexture1D.new()
			gt.gradient = g
			m.color_ramp = gt
			s.vertex_color_use_as_albedo = true
			p.lifetime = 5.0
	p.process_material = m
	p.amount = count
	p.preprocess = p.lifetime
	p.visibility_aabb = AABB(-extents, extents * 2.0)
	q.material = s
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.position = center
	return p


# --- Meshes ----------------------------------------------------------------------------------------------------------

## The same mesh many times over, in one draw. No collision.
func many(mesh: Mesh, m: Material, list: Array, colors: Array = [], shadows := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i % colors.size()])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


static func at(pos: Vector3, yaw := 0.0, s := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled_local(s), pos)


## A flat outline (x across, y up) pushed out along z by `deep`, centred. For gables, arches, car bodies, signs.
static func extrusion(outline: PackedVector2Array, deep: float) -> ArrayMesh:
	if Geometry2D.is_polygon_clockwise(outline):
		outline = outline.duplicate()
		outline.reverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := deep * 0.5
	var tri := Geometry2D.triangulate_polygon(outline)
	for sg: float in [1.0, -1.0]:
		for i in range(0, tri.size(), 3):
			var t: Array[Vector2] = [outline[tri[i]], outline[tri[i + 1]], outline[tri[i + 2]]]
			if ((t[1] - t[0]).cross(t[2] - t[0]) > 0.0) == (sg > 0.0):
				t.reverse()
			for v in t:
				st.set_normal(Vector3(0, 0, sg))
				st.set_uv(v)
				st.add_vertex(Vector3(v.x, v.y, h * sg))
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var d := (b - a).normalized()
		var n := Vector3(d.y, -d.x, 0)
		for v: Vector3 in [Vector3(a.x, a.y, h), Vector3(b.x, b.y, -h), Vector3(b.x, b.y, h), Vector3(a.x, a.y, h), Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h)]:
			st.set_normal(n)
			st.set_uv(Vector2(v.z, v.x + v.y))
			st.add_vertex(v)
	return st.commit()


func extrude(outline: Array, deep: float, at_: Vector3, m: Material, yaw := 0.0, solid := true) -> Node3D:
	var mesh := extrusion(PackedVector2Array(outline), deep)
	return _place(mesh, at_, Vector3(0, yaw, 0), m, mesh.create_trimesh_shape() if solid else null)


## A shape turned on a lathe: profile points are (radius, height), listed so the outside is on the left going up.
static func turned(profile: PackedVector2Array, sides := 40, wobble := 0.0, seed_ := 0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = 0.16
	for i in profile.size():
		for k in sides + 1:
			var a := TAU * k / sides
			var dir := Vector3(cos(a), 0, sin(a))
			var p := dir * profile[i].x + Vector3.UP * profile[i].y
			if wobble > 0.0:
				p += dir * noise.get_noise_3dv(p * 1.0) * wobble * minf(profile[i].x, 3.0)
			st.set_uv(Vector2(float(k) / sides, float(i) / (profile.size() - 1)))
			st.set_smooth_group(0 if wobble <= 0.0 else -1)
			st.add_vertex(p)
	var row := sides + 1
	for i in profile.size() - 1:
		for k in sides:
			var a := i * row + k
			for v: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				st.add_index(v)
	if wobble > 0.0:
		st.deindex()
	st.generate_normals()
	return st.commit()


func lathe(profile: Array, at_: Vector3, m: Material, solid := false, sides := 40, wobble := 0.0) -> Node3D:
	var mesh := turned(PackedVector2Array(profile), sides, wobble, rng.randi())
	return _place(mesh, at_, Vector3.ZERO, m, mesh.create_trimesh_shape() if solid else null)


## The jagged underside of a floating island: flat on top, tapering to a point `deep` below.
func crag(at_: Vector3, radius: float, deep: float, m: Material, sides := 22) -> Node3D:
	var p: Array[Vector2] = [Vector2(0.02, -deep)]
	for i in 7:
		var t := (i + 1) / 8.0
		p.append(Vector2(radius * pow(t, 0.62) * rng.randf_range(0.82, 1.08), -deep * (1.0 - t)))
	p.append(Vector2(radius, -0.05))
	p.append(Vector2(0.02, -0.05))
	return lathe(p, at_, m, false, sides, 0.32)


static var _rock_meshes := []

static func rock_mesh(i: int) -> ArrayMesh:
	if _rock_meshes.is_empty():
		for k in 5:
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 14
			s.rings = 8
			var arr := s.get_mesh_arrays()
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n := FastNoiseLite.new()
			n.seed = k * 31 + 5
			n.frequency = 0.9
			for j in v.size():
				var d := v[j].normalized()
				var cut := 0.5 + n.get_noise_3dv(d * 1.4) * 0.34
				v[j] = d * minf(cut, 0.56)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for idx: int in arr[Mesh.ARRAY_INDEX]:
				st.set_smooth_group(-1)
				st.add_vertex(v[idx])
			st.generate_normals()
			_rock_meshes.append(st.commit())
	return _rock_meshes[i % 5]


func rock(at_: Vector3, s: Vector3, m: Material, yaw := 0.0, solid := true) -> Node3D:
	var mesh := rock_mesh(rng.randi() % 5)
	var n := Node3D.new() if not solid else StaticBody3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = s
	mi.material_override = m
	n.add_child(mi)
	if solid:
		var c := CollisionShape3D.new()
		var pts := PackedVector3Array()
		for v in mesh.get_faces():
			pts.append(v * s)
		var hull := ConvexPolygonShape3D.new()
		hull.points = pts
		c.shape = hull
		n.add_child(c)
	add_child(n)
	n.position = at_
	n.rotation_degrees.y = yaw
	return n


# --- Far away --------------------------------------------------------------------------------------------------------

## A ring of lit buildings beyond the edge of the map.
func skyline(near: float, far: float, count: int, low: float, tall: float, base: float, fields := {}, from := 0.0, to := 360.0) -> void:
	var list := []
	var tints := []
	for i in count:
		var a := deg_to_rad(lerpf(from, to, (i + rng.randf()) / count))
		var r := rng.randf_range(near, far)
		var h := lerpf(low, tall, pow(rng.randf(), 2.0))
		var s := Vector3(rng.randf_range(8, 17), h, rng.randf_range(8, 17))
		list.append(at(Vector3(cos(a) * r, base + h * 0.5, sin(a) * r), rad_to_deg(-a) + 90.0, s))
		tints.append(Color(rng.randf(), rng.randf_range(0.12, 0.45), rng.randf_range(0.5, 1.0)))
	var b := BoxMesh.new()
	many(b, shader("city", fields), list, tints, false)


## A ring of hazy mountains in one colour. The farther, the paler.
func mountains(radius: float, tall: float, base: float, color: Color, seed_ := 1, mist := -1.0) -> void:
	cliffs(radius, tall * 1.25, base, [color.darkened(0.55), color.lightened(0.12), color], mist if mist >= 0.0 else clampf(radius / 260.0, 0.3, 0.75), seed_)


## A sea of cloud far below. colors: low, high, horizon.
func cloud_sea(y: float, colors: Array, light := Vector2(0.7, -0.7)) -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(700, 700)
	_place(p, Vector3(0, y, 0), Vector3.ZERO, shader("cloudsea", {"low": colors[0], "high": colors[1], "horizon": colors[2], "light": light}), null)


## Rock faces some way off: ledges, gullies, a broken skyline, bands of stone, haze at the foot. Several at growing distance
## and mist make depth. colors: dark, pale, haze. Angles in degrees, 0 is +x, 90 is +z.
func cliffs(radius: float, tall: float, base: float, colors: Array, mist: float, seed_ := 1, from := 0.0, to := 360.0) -> void:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = 1.0
	n.fractal_octaves = 5
	var m := FastNoiseLite.new()
	m.seed = seed_ + 9
	m.frequency = 1.0
	m.fractal_octaves = 2
	var steps := int(absf(to - from) * 1.2)
	const ROWS := 22
	var pts: Array[PackedVector3Array] = []
	for i in steps + 1:
		var a := deg_to_rad(lerpf(from, to, float(i) / steps))
		var d := Vector3(cos(a), 0, sin(a))
		var q := d * radius
		# Buttresses stand forward, gullies cut back; the skyline has blocks as well as slopes.
		var ridge := 1.0 - absf(n.get_noise_2d(q.x * 0.03, q.z * 0.03)) * 2.6
		var chunk := roundf(n.get_noise_2d(q.x * 0.022 + 40, q.z * 0.022) * 5.0) / 5.0
		var h := tall * clampf(0.72 + 0.9 * m.get_noise_2d(q.x * 0.02, q.z * 0.02) + 0.3 * chunk + 0.1 * n.get_noise_2d(q.x * 0.12, q.z * 0.12), 0.3, 1.5)
		var col := PackedVector3Array()
		for k in ROWS + 1:
			var t := float(k) / ROWS
			# Going up in steps: steep faces, then ledges.
			var s := t * 5.0 + n.get_noise_2d(q.x * 0.04, t * 3.0) * 0.8
			var ledge := (floorf(s) + smoothstep(0.55, 1.0, fposmod(s, 1.0))) / 5.0
			var y := base + h * t
			var back := ledge * tall * 0.55 - ridge * tall * 0.3 * (1.0 - t * 0.5) + n.get_noise_3d(q.x * 0.12, y * 0.14, q.z * 0.12) * tall * 0.16
			col.append(d * (radius + back) + Vector3.UP * y)
		pts.append(col)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		for k in ROWS:
			var a := pts[i][k]
			var b := pts[i + 1][k]
			var c := pts[i + 1][k + 1]
			var e := pts[i][k + 1]
			for v: Vector3 in [a, b, c, a, c, e]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	var node := _place(st.commit(), Vector3.ZERO, Vector3.ZERO, shader("cliff", {"stone": load(DIR + "Rock063_color.jpg"), "dark": colors[0], "pale": colors[1], "haze": colors[2],
		"mist": mist, "foot": base + tall * 0.12, "tall": tall}), null)
	(node.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Plants ----------------------------------------------------------------------------------------------------------

static var _canopy: ArrayMesh

## (Leaves thin out close to the camera, so a crown never fills the picture.)
## Leaf quads on a ball, lit as if the ball were solid, which is what makes a crown look full.
static func canopy_mesh() -> ArrayMesh:
	if _canopy:
		return _canopy
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 420:
		var d := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized()
		var p := d * lerpf(0.55, 1.0, sqrt(r.randf()))
		var b := Basis(Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(), r.randf() * TAU) * r.randf_range(0.11, 0.2)
		var shade := lerpf(0.45, 1.0, clampf(p.length() * 0.6 + d.y * 0.4, 0.0, 1.0))
		var q := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal((d + Vector3.UP * 0.25).normalized())
			st.set_uv(q[k] * 0.5 + Vector2(0.5, 0.5))
			st.set_color(Color(shade, shade, shade))
			st.add_vertex(p + b * Vector3(q[k].x, q[k].y, 0))
	_canopy = st.commit()
	return _canopy


## kind: round, pine, palm. The trunk is solid.
func tree(at_: Vector3, tall: float, leaf_a: Color, leaf_b: Color, kind := "round", bark := Color("5a4234")) -> void:
	var m := shader("leaves", {"tint": leaf_a, "tint2": leaf_b, "sway": 0.05})
	var wood := mat("Wood095", bark, 1.0)
	var list := []
	match kind:
		"pine":
			cyl(at_, tall * 0.03, tall * 0.9, wood, tall * 0.01, true, 10)
			for i in 9:
				var t := i / 8.0
				list.append(at(at_ + Vector3.UP * tall * lerpf(0.22, 0.95, t), i * 61.0, Vector3(1, lerpf(0.55, 1.5, t), 1) * tall * lerpf(0.27, 0.05, t)))
		"palm":
			var lean := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)) * tall
			for i in 14:
				var a := at_ + lean * pow(i / 14.0, 1.8) + Vector3.UP * tall * i / 14.0
				var b := at_ + lean * pow((i + 1) / 14.0, 1.8) + Vector3.UP * tall * (i + 1.15) / 14.0
				var c := bar(a, b, 0.2, wood, i < 5)
				var ring := c.get_child(0) as MeshInstance3D
				(ring.mesh as CylinderMesh).top_radius = 0.225 - i * 0.006
				(ring.mesh as CylinderMesh).bottom_radius = 0.19 - i * 0.006
			var top := at_ + lean + Vector3.UP * tall
			var frond := _frond()
			for i in 11:
				var b := Basis(Vector3.UP, i * TAU / 11.0 + rng.randf() * 0.3) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.25))
				list.append(Transform3D(b.scaled_local(Vector3.ONE * tall * rng.randf_range(0.34, 0.42)), top))
			var green := StandardMaterial3D.new()
			green.albedo_color = leaf_a.lerp(leaf_b, 0.4)
			green.cull_mode = BaseMaterial3D.CULL_DISABLED
			green.roughness = 0.6
			green.backlight_enabled = true
			green.backlight = leaf_b * 0.4
			# Gone before it fills the camera
			green.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
			green.distance_fade_min_distance = 4.0
			green.distance_fade_max_distance = 10.0
			many(frond, green, list)
			return
		_:
			cyl(at_, tall * 0.045, tall * 0.55, wood, tall * 0.028, true, 12)
			for i in 4:
				var a := i * TAU / 4.0 + 0.4
				var d := Vector3(cos(a), 0, sin(a))
				var limb := cyl(at_ + Vector3.UP * tall * 0.42, tall * 0.02, tall * 0.34, wood, tall * 0.008, false, 8)
				limb.transform = Transform3D(Basis(d.cross(Vector3.UP).normalized(), -0.75), at_ + Vector3.UP * tall * 0.52 + d * tall * 0.1)
				list.append(at(at_ + Vector3.UP * tall * rng.randf_range(0.62, 0.74) + d * tall * 0.2, i * 80.0, Vector3(1, 0.75, 1) * tall * rng.randf_range(0.2, 0.26)))
			list.append(at(at_ + Vector3.UP * tall * 0.82, 30, Vector3(1, 0.75, 1) * tall * 0.26))
	many(canopy_mesh(), m, list)


static func _frond() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spine := func(t: float) -> Vector3: return Vector3(0, 0.42 * t - 0.95 * t * t, -t)
	for i in 34:
		var t := (i + 1) / 35.0
		var a: Vector3 = spine.call(t)
		var w := 0.34 * sin(PI * minf(t * 1.05 + 0.08, 1.0)) + 0.02
		for sg: float in [-1.0, 1.0]:
			st.add_vertex(a)
			st.add_vertex(a + Vector3(0, -0.005, -0.024))
			st.add_vertex(a + Vector3(sg * w, -w * 0.5, -0.1))
	st.generate_normals()
	return st.commit()


## Grass blades scattered where `ok` (a point -> bool) says so.
func grass(center: Vector3, extents: Vector2, count: int, a: Color, b: Color, tall := 0.35, ok := Callable()) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 1.0)
	q.center_offset = Vector3(0, 0.5, 0)
	var list := []
	for i in count:
		var p := center + Vector3(rng.randf_range(-0.5, 0.5) * extents.x, 0, rng.randf_range(-0.5, 0.5) * extents.y)
		if ok.is_valid() and not ok.call(p):
			continue
		list.append(at(p, rng.randf() * 360.0, Vector3(1.3, tall * rng.randf_range(0.6, 1.5), 1)))
	many(q, shader("leaves", {"tint": a, "tint2": b, "blade": 1.0, "sway": 0.07}), list, [], false)


# --- Built things ----------------------------------------------------------------------------------------------------

## Like slab, with sharp edges, so pieces laid side by side join without a groove.
func floor_at(at_: Vector3, s: Vector3, m: Material, yaw := 0.0) -> Node3D:
	return box(at_ - Vector3.UP * s.y, s, m, yaw, Vector3.ZERO, true, 0.001)


## A floor with rectangular holes in it. Its top is at y; x and z in the Rect2s.
func holed_floor(area: Rect2, y: float, thick: float, holes: Array[Rect2], m: Material) -> void:
	var xs := [area.position.x, area.end.x]
	var zs := [area.position.y, area.end.y]
	for h in holes:
		xs.append_array([h.position.x, h.end.x])
		zs.append_array([h.position.y, h.end.y])
	xs.sort()
	zs.sort()
	for k in zs.size() - 1:
		if zs[k + 1] - zs[k] < 0.01:
			continue
		var from := INF
		for i in xs.size():
			var mid := Vector2((xs[i] + xs[mini(i + 1, xs.size() - 1)]) * 0.5, (zs[k] + zs[k + 1]) * 0.5)
			var there := i < xs.size() - 1 and not holes.any(func(h: Rect2) -> bool: return h.has_point(mid))
			if i < xs.size() - 1 and xs[i + 1] - xs[i] < 0.01:
				continue
			if there and from == INF:
				from = xs[i]
			elif not there and from != INF:
				floor_at(Vector3((from + xs[i]) * 0.5, y, mid.y), Vector3(xs[i] - from, thick, zs[k + 1] - zs[k]), m)
				from = INF


func unseen(at_: Vector3, s: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = _box_shape(s)
	b.add_child(c)
	add_child(b)
	b.set_meta("unseen", true)
	b.position = at_ + Vector3.UP * s.y * 0.5
	b.rotation_degrees.y = yaw
	return b


func rail(a: Vector3, b: Vector3, m: Material, tall := 1.0, gap := 1.2, bars := 2) -> void:
	var d := b - a
	for i in bars:
		var y := tall * (1.0 - i * 0.45)
		var r := bar(a + Vector3.UP * y, b + Vector3.UP * y, 0.045 if i == 0 else 0.022, m)
		r.name = "Rail"
	var n := maxi(int(d.length() / gap), 1)
	var post := CylinderMesh.new()
	post.top_radius = 0.035
	post.bottom_radius = 0.045
	post.height = tall
	post.radial_segments = 8
	var list := []
	for i in n + 1:
		list.append(at(a + d * i / n + Vector3.UP * tall * 0.5))
	many(post, m, list)


## A round bar or cable from a to b.
func bar(a: Vector3, b: Vector3, thick: float, m: Material, solid := false) -> Node3D:
	var n := cyl(Vector3.ZERO, thick, a.distance_to(b), m, -1, solid, 10)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	n.transform = Transform3D(Basis(side, up, side.cross(up)), (a + b) * 0.5)
	return n


## A cable that sags, with bulbs on it. Every `every`-th bulb is a real light (0 for none).
func lights_on_string(a: Vector3, b: Vector3, sag: float, colors: Array, every := 6, energy := 1.4, reach := 6.0) -> void:
	var n := maxi(int(a.distance_to(b) / 0.8), 4)
	var prev := a
	var cable := paint(Color("15131a"), 0.7)
	var by := {}
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		if i % 2 == 0 or i == n:
			bar(prev, p, 0.014, cable)
			prev = p
		if i == n:
			break
		var c: Color = colors[i % colors.size()]
		if not by.has(c):
			by[c] = []
		by[c].append(at(p - Vector3.UP * 0.11))
		if every > 0 and i % every == every / 2:
			lamp(p - Vector3.UP * 0.4, c, energy, reach)
	var s := SphereMesh.new()
	s.radius = 0.075
	s.height = 0.18
	s.radial_segments = 10
	s.rings = 6
	for c: Color in by:
		many(s, glow(c.lerp(c * c, 0.6), 1.9), by[c], [], false)


## A window in a frame, with a cross in it. at is the middle of the bottom edge; it looks along +z turned by yaw.
func window(at_: Vector3, s: Vector2, yaw: float, frame: Material, pane: Material, panes := Vector2i(2, 2)) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var put := func(off: Vector3, size_: Vector3, m: Material) -> void:
		box(at_ + b * off, size_, m, yaw, Vector3.ZERO, false, 0.015)
	put.call(Vector3(0, 0, -0.03), Vector3(s.x, s.y, 0.05), pane)
	for sg: float in [-1.0, 1.0]:
		put.call(Vector3(sg * s.x * 0.5, -0.06, 0.03), Vector3(0.12, s.y + 0.12, 0.16), frame)
	put.call(Vector3(0, s.y, 0.04), Vector3(s.x + 0.24, 0.14, 0.2), frame)
	put.call(Vector3(0, -0.12, 0.08), Vector3(s.x + 0.34, 0.12, 0.3), frame)
	for i in range(1, panes.x):
		put.call(Vector3((float(i) / panes.x - 0.5) * s.x, 0, 0.02), Vector3(0.05, s.y, 0.06), frame)
	for i in range(1, panes.y):
		put.call(Vector3(0, s.y * i / panes.y, 0.02), Vector3(s.x, 0.05, 0.06), frame)


## A wall with a plinth at its foot and a cap on top. s: length, height, thickness.
func wall(at_: Vector3, s: Vector3, yaw: float, m: Material, trim: Material, plinth := 0.5) -> Node3D:
	var n := box(at_, s, m, yaw)
	box(at_, Vector3(s.x + 0.14, plinth, s.z + 0.2), trim, yaw, Vector3.ZERO, false, 0.04)
	box(at_ + Vector3.UP * (s.y - 0.02), Vector3(s.x + 0.22, 0.2, s.z + 0.28), trim, yaw, Vector3.ZERO, true, 0.05)
	return n


func pillar(at_: Vector3, wide: float, tall: float, m: Material, trim: Material) -> void:
	box(at_, Vector3(wide, tall, wide), m)
	box(at_, Vector3(wide * 1.35, wide * 0.6, wide * 1.35), trim, 0, Vector3.ZERO, false)
	box(at_ + Vector3.UP * (tall - wide * 0.5), Vector3(wide * 1.35, wide * 0.5, wide * 1.35), trim, 0, Vector3.ZERO, false)


## A cone of light you can see. Cheap: no fog needed.
func shaft(from: Vector3, to: Vector3, wide: float, color: Color, power := 0.12) -> Node3D:
	var c := CylinderMesh.new()
	c.top_radius = 0.08
	c.bottom_radius = wide
	c.height = from.distance_to(to)
	c.cap_bottom = false
	c.cap_top = false
	c.radial_segments = 32
	var n := MeshInstance3D.new()
	n.mesh = c
	n.material_override = shader("shaft", {"color": color, "power": power})
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	aim_shaft(n, from, to)
	return n


static func aim_shaft(n: Node3D, from: Vector3, to: Vector3) -> void:
	var up := (from - to).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	n.transform = Transform3D(Basis(side, up, side.cross(up)), (from + to) * 0.5)


## A street or wall lamp head with its light under it.
func street_lamp(at_: Vector3, yaw: float, tall: float, color: Color, energy := 5.0, reach := 12.0) -> void:
	var iron := paint(Color("22242a"), 0.45, 0.7)
	var d := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, 1)
	cyl(at_, 0.09, tall, iron, 0.055, true, 12)
	cyl(at_, 0.2, 0.35, iron, 0.12, false, 12)
	bar(at_ + Vector3.UP * tall, at_ + Vector3.UP * (tall + 0.35) + d * 1.3, 0.045, iron)
	box(at_ + Vector3.UP * (tall + 0.24) + d * 1.45, Vector3(0.36, 0.14, 0.7), iron, yaw, Vector3.ZERO, false)
	box(at_ + Vector3.UP * (tall + 0.2) + d * 1.45, Vector3(0.26, 0.05, 0.55), glow(color, 6.0), yaw, Vector3.ZERO, false, 0.01)
	lamp(at_ + Vector3.UP * (tall - 0.2) + d * 1.5, color, energy, reach)


# --- Gimmicks --------------------------------------------------------------------------------------------------------

## A warning on the floor. Set its fill with `warn(node, 0..1)`; 0 hides it.
func danger(at_: Vector3, s: Vector2, color: Color, round_ := false, yaw := 0.0) -> MeshInstance3D:
	var p := PlaneMesh.new()
	p.size = s
	var n := MeshInstance3D.new()
	n.mesh = p
	n.material_override = shader("danger", {"color": color, "round": round_, "size": s})
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	add_child(n)
	n.position = at_ + Vector3.UP * 0.04
	n.rotation_degrees.y = yaw
	return n


static func warn(n: MeshInstance3D, fill: float) -> void:
	n.visible = fill > 0.0
	if n.visible:
		(n.material_override as ShaderMaterial).set_shader_parameter("fill", fill)


var _said := {}

## True once each time the timetable passes `when` (seconds into a cycle of `every`), after `first` seconds.
func now_is(id: String, every: float, when: float) -> bool:
	var n := int(floorf((time - when) / every))
	if n < 0 or _said.get(id, -1) >= n:
		return false
	var fresh := fposmod(time - when, every) < 0.5
	_said[id] = n
	return fresh


## Carries somebody along (wind, belt, whirlpool) without taking their controls away. Only acts on their own machine.
func carry(f: Fighter, v: Vector3, dt: float) -> void:
	if f.is_local and f.alive() and f.state != Fighter.S.HELD and f.dodge_t <= 0.0:
		f.move_and_collide(v * dt)


## A solid thing that moves on a timetable. Move the returned body.
func mover(at_: Vector3, s: Vector3, m: Material, bevel := 0.05) -> AnimatableBody3D:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	var mi := MeshInstance3D.new()
	mi.mesh = bevel_box(s, bevel)
	mi.material_override = m
	b.add_child(mi)
	var c := CollisionShape3D.new()
	c.shape = _box_shape(s)
	b.add_child(c)
	add_child(b)
	b.position = at_
	return b


# --- Fewer things to draw --------------------------------------------------------------------------------------------

## Joins still pieces that share a material into one mesh per patch of ground: split screen draws everything four times
## and the processor pays per piece. Last line of build(). Pieces the map keeps in a variable or gave a name stay
## separate, because they move or change. Collision isn't touched.
func pack(root: Node3D = self, sun_splits := true) -> void:
	if DisplayServer.get_name() == "headless" or Game.args.has("nopack"):
		return
	var held := {}
	for p in get_script().get_script_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			_hold(get(p.name), held)
	var groups := {}
	for body in root.get_children():
		if not (body.get_class() in ["Node3D", "StaticBody3D"]) or held.has(body) or not body.visible or body.scene_file_path != "" or body.get_script() or not body.get_meta_list().is_empty() or not str(body.name).begins_with("@"):
			continue
		for mi in body.get_children():
			if mi.get_class() != "MeshInstance3D" or held.has(mi) or not mi.visible or not _still(mi.material_override) or mi.mesh.get_surface_count() != 1:
				continue
			var x: Transform3D = body.transform * mi.transform
			var b: AABB = x * mi.mesh.get_aabb()
			var mid := b.get_center()
			var cell := 16.0 if Vector2(mid.x, mid.z).length() < size * 1.4 else 60.0
			var shade: int = mi.cast_shadow
			if b.get_longest_axis_size() < 0.5:
				shade = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var key := [mi.material_override, floori(mid.x / cell), floori(mid.z / cell), cell, shade, mi.layers, mi.mesh is PrimitiveMesh or (mi.mesh as ArrayMesh).surface_get_array_index_len(0) > 0, mi.mesh is PrimitiveMesh] # Mixed, those without an index get lost.
			if not groups.has(key):
				groups[key] = []
			groups[key].append([mi, x])
	for key: Array in groups:
		var list: Array = groups[key]
		if list.size() < 2:
			(list[0][0] as MeshInstance3D).cast_shadow = key[4]
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for e: Array in list:
			st.append_from((e[0] as MeshInstance3D).mesh, 0, e[1])
		var one := MeshInstance3D.new()
		one.mesh = st.commit()
		one.material_override = key[0]
		one.cast_shadow = key[4]
		one.layers = key[5]
		one.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		root.add_child(one)
		for e: Array in list:
			var body: Node = e[0].get_parent()
			e[0].free()
			if body.get_child_count() == 0:
				body.free()
	if root == self and sun_splits:
		for l in get_children():
			if l is DirectionalLight3D:
				l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				l.directional_shadow_max_distance = 64.0


static func _hold(v: Variant, held: Dictionary) -> void:
	if v is Array:
		for e: Variant in v:
			_hold(e, held)
	elif v is Dictionary:
		for e: Variant in v.values():
			_hold(e, held)
	elif typeof(v) == TYPE_OBJECT and is_instance_valid(v) and v is Node:
		held[v] = true


## Only opaque materials that draw the same wherever the mesh's own middle is.
static func _still(m: Material) -> bool:
	if m is StandardMaterial3D:
		return m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and m.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and (m.uv1_world_triplanar or m.albedo_texture == null)
	return m is ShaderMaterial and m.shader.resource_path.ends_with("/ground.gdshader")
