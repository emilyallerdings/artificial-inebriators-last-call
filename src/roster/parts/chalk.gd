extends RefCounted
## What the strongman's strength looks like: gym chalk. It comes off his hands with every blow, hangs in the air where a swing went,
## and is whirled up when he spins. Nothing glows. Looks and sounds only; hits belong to the moves.

const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const WIND := preload("res://src/fx/shaders/chalk_wind.gdshader")
const PUFF := preload("res://src/fx/shaders/chalk_puff.gdshader")

static var _shapes := {}


## The look of a cloud of chalk.
static func _cloud(size: float, cover: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := ShaderMaterial.new()
	m.shader = PUFF
	m.set_shader_parameter("dust_a", preload("res://assets/fx/quake/dust_a.png"))
	m.set_shader_parameter("dust_b", preload("res://assets/fx/quake/dust_b.png"))
	m.set_shader_parameter("cover", cover)
	q.material = m
	return q


## A puff of chalk. dir: where it is thrown.
static func puff(fx: Fx, at: Vector3, dir := Vector3.UP, count := 10, size := 0.4, speed := 4.0, spread := 60.0) -> void:
	var p := fx.burst(at, {"count": count, "dir": dir, "spread": spread, "speed": speed, "add": false, "life": 0.8, "gravity": 0.6, "drag": 5.0, "grow": 2.2, "box": size * 0.4})
	p.draw_pass_1 = _cloud(size * 1.5, 0.7)
	fx.burst(at, {"count": count, "dir": dir, "spread": spread * 0.8, "speed": speed * 1.9, "color": Color(0.96, 0.94, 0.9, 0.9), "add": false, "size": 0.05, "life": 0.6, "gravity": 9.0, "drag": 2.0, "grow": 0.4})


## A blow that lands: chalk thrown on through the target and a spray of sweat.
static func smack(fx: Fx, at: Vector3, dir: Vector3, big := false) -> void:
	puff(fx, at, dir, 9 if big else 5, 0.45 if big else 0.28, 9.0 if big else 5.0, 42.0)
	fx.burst(at, {"count": 16 if big else 7, "dir": dir + Vector3.UP * 0.5, "spread": 38.0, "speed": 9.0 if big else 6.0, "color": Color(0.8, 0.88, 0.95, 0.75), "add": false,
		"size": 0.05, "stretch": 3.0, "life": 0.45, "gravity": 17.0, "grow": 0.5})


## Chalk that keeps coming off his hands while this is on.
static func hands(f: Fighter, on: bool) -> void:
	if not is_instance_valid(f) or not f.has_meta("chalk"):
		return
	for p: Variant in f.get_meta("chalk"):
		if is_instance_valid(p):
			p.emitting = on


static func dress(f: Fighter, body: Body) -> void:
	var both := []
	for side: String in ["L", "R"]:
		var p := GPUParticles3D.new()
		var m := ParticleProcessMaterial.new()
		m.gravity = Vector3(0, 0.4, 0)
		m.initial_velocity_max = 0.5
		m.spread = 180.0
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = 0.1
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.75))
		g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture1D.new()
		gt.gradient = g
		m.color_ramp = gt
		var cv := Curve.new()
		cv.max_value = 3.0
		cv.add_point(Vector2(0, 0.7))
		cv.add_point(Vector2(1, 2.2))
		var ct := CurveTexture.new()
		ct.curve = cv
		m.scale_curve = ct
		p.process_material = m
		p.draw_pass_1 = _cloud(0.24, 0.3)
		p.amount = 80
		p.lifetime = 0.42
		p.local_coords = false
		p.interpolate = true
		p.fract_delta = true
		p.emitting = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_aabb = AABB(Vector3.ONE * -5.0, Vector3.ONE * 10.0)
		body.socket("DEF-hand." + side).add_child(p)
		both.append(p)
	f.set_meta("chalk", both)


static func _wind(mesh: Mesh, o: Dictionary) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = WIND
	for k: String in o:
		mat.set_shader_parameter(k, o[k])
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func _alpha(m: MeshInstance3D, x: float) -> void:
	(m.material_override as ShaderMaterial).set_shader_parameter("alpha", x)


## The air behind a swing. from/to in degrees (0 ahead, + left), tilt rolls the whole swing over (90: straight down).
static func swing(f: Fighter, reach: float, from: float, to: float, tilt: float, high := 0.62, secs := 0.28) -> void:
	var m := _wind(_sickle(from, to), {"arc": 1.0, "run": 0.5, "thick": 0.72, "alpha": 1.0})
	f.add_child(m)
	m.position.y = f.def.height * high * f.size()
	m.rotation = Vector3(0, f.intent.yaw, deg_to_rad(tilt))
	m.scale = Vector3.ONE * reach * 0.8 * f.size()
	var tw := m.create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3.ONE * reach * 1.05 * f.size(), secs).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(x: float) -> void: _alpha(m, x), 1.0, 0.0, secs).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)


static func _sickle(from: float, to: float) -> ArrayMesh:
	var key := "%d/%d" % [from, to]
	if _shapes.has(key):
		return _shapes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 29:
		var x := i / 28.0
		var a := deg_to_rad(lerpf(from, to, x))
		var d := Vector3(-sin(a), 0, -cos(a))
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(x, 0))
		st.add_vertex(d)
		st.set_uv(Vector2(x, 1))
		st.add_vertex(d * (1.0 - 0.42 * sin(x * PI * 0.85)))
	_shapes[key] = st.commit()
	return _shapes[key]


## Whirling air round somebody, standing on their feet: narrow below, wide above. Goes when blow_out() is called.
static func whirl(f: Fighter, wide: float, tall: float, climb := 1.0) -> Node3D:
	var all := Node3D.new()
	f.add_child(all)
	for i in 2: # One inside the other, at different speeds.
		var k := 1.0 - 0.28 * i
		var m := _wind(_funnel(), {"run": 2.6 + 1.1 * i, "climb": climb * (1.0 + i), "thick": 0.46, "side": 1.0, "alpha": 0.0})
		all.add_child(m)
		m.scale = Vector3(wide * k, tall * (1.0 - 0.12 * i), wide * k)
		var tw := m.create_tween()
		tw.tween_method(func(x: float) -> void: _alpha(m, x), 0.0, 0.62, 0.16)
	all.scale = Vector3(0.5, 0.7, 0.5)
	all.create_tween().tween_property(all, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return all


static func blow_out(all: Variant, secs := 0.3) -> void:
	if not is_instance_valid(all) or all.has_meta("going"):
		return
	all.set_meta("going", true)
	var tw: Tween = all.create_tween().set_parallel()
	tw.tween_property(all, "scale", Vector3(1.7, 0.7, 1.7), secs).set_ease(Tween.EASE_OUT)
	for m: MeshInstance3D in all.get_children():
		tw.tween_method(func(x: float) -> void: _alpha(m, x), 0.62, 0.0, secs)
	tw.chain().tween_callback(all.queue_free)


static func _funnel() -> ArrayMesh:
	if _shapes.has("funnel"):
		return _shapes.funnel
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(i: int, j: int) -> void:
		var a := i / 40.0 * TAU
		var y := j / 6.0
		var r := lerpf(0.62, 1.0, y * y) # A waist at the feet, wide at the arms.
		st.set_uv(Vector2(i / 40.0, y))
		st.set_normal(Vector3(cos(a), 0, -sin(a)))
		st.add_vertex(Vector3(cos(a) * r, y, -sin(a) * r))
	for i in 40:
		for j in 6:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				point.call(i + c.x, j + c.y)
	_shapes.funnel = st.commit()
	return _shapes.funnel


## Dust drawn off the floor round somebody, running the way they spin.
static func sweep(c: Cast, radius: float) -> void:
	if not c.f.grounded():
		return
	var a := c.t * 21.0
	for i in 3:
		var out := Vector3(cos(a + i * TAU / 3.0), 0, -sin(a + i * TAU / 3.0))
		c.fx().burst(c.f.global_position + out * radius + Vector3.UP * 0.1, {"count": 3, "dir": Vector3.UP.cross(out) + Vector3.UP * 0.35, "spread": 14.0, "speed": 7.0,
			"color": Color(0.74, 0.69, 0.63, 0.36), "add": false, "size": 0.45, "life": 0.55, "gravity": -0.8, "drag": 4.0, "grow": 2.2})


## Shows somebody he holds at a place seen from him. ahead and high (their middle) in metres, turned: degrees round him,
## pitch: 0 upright, 90 on their back, 180 upside down. facing_him: they look at him.
static func place(c: Cast, v: Fighter, ahead: float, high: float, turned: float, pitch: float, facing_him := false) -> void:
	var yaw := c.f.facing + deg_to_rad(turned)
	var want := Basis(Vector3.UP, yaw) * Vector3(0, 0, -ahead) + Vector3.UP * (high - v.def.height * 0.5)
	var hold := c.f.hold_point() - c.f.global_position
	Kit2.carry(c, v, want - hold, Vector3(-pitch, rad_to_deg(yaw) + 180.0, 0) if facing_him else Vector3(pitch, rad_to_deg(yaw), 0))
