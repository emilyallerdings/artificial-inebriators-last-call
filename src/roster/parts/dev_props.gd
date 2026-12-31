extends RefCounted
## What Yandere Dev throws and leaves behind: lines of code, a toothbrush with far too many polygons, an error message, and the aura of
## somebody who has drunk too much milk.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const WORD := Color("d58cf0") ## Colours of an editor with the lights off.
const NAME := Color("8fdcff")
const SIGN := Color("ffd84a")
const NUMBER := Color("b8f0a0")
const PLAIN := Color("e8ecf4")
const PINK := Color("ff86b8")
const GOLD := Color("ffcf3a")

## The chain, one line for each throw.
const LINES: Array = [
	[["if", WORD], [" (", SIGN], ["damage", NAME], [") {", SIGN]],
	[["else if", WORD], [" (", SIGN], ["hit", NAME], [") {", SIGN]],
	[["else if", WORD], [" (", SIGN], ["hp", NAME], [" <= ", PLAIN], ["0", NUMBER], [") {", SIGN]],
	[["else if", WORD], [" (", SIGN], ["alive", NAME], [") {", SIGN]],
	[["} ", SIGN], ["else", WORD], [" {", SIGN]],
]

static var _mono: Font
static var _bristles: MultiMesh


static func mono() -> Font:
	if _mono == null:
		var s := SystemFont.new()
		s.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "Lucida Console", "monospace"])
		s.font_weight = 700
		_mono = s
	return _mono


## A line of code that always faces whoever looks at it. Each colour is a label of its own, set in the same line by its offset.
static func code(i: int, size := 1.0, loud := false) -> Node3D:
	const PX := 64
	var n := Node3D.new()
	var line: Array = LINES[posmod(i, LINES.size())]
	var font := mono()
	var wide := 0.0
	for part: Array in line:
		wide += font.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x
	var x := -wide * 0.5
	for part: Array in line:
		var l := Label3D.new()
		l.text = part[0]
		l.font = font
		l.font_size = PX
		l.outline_size = 18
		l.outline_modulate = Color(0.32, 0.13, 0.0, 0.95) if loud else Color(0.03, 0.04, 0.09, 0.95)
		l.modulate = (part[1] as Color).lerp(GOLD, 0.35) if loud else part[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.pixel_size = 0.0052 * size
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.offset = Vector2(x, 0)
		x += font.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x
		n.add_child(l)
	return n


# --- The toothbrush --------------------------------------------------------------------------------------------------

## Every bristle is really there. About 5,000 triangles for something nobody looks at twice, as in the original.
static func toothbrush() -> Node3D:
	var n := Node3D.new()
	var white := Kit.matte(Color("f4f6fb"), 0.35)
	var blue := Kit.matte(Color("2f86e8"), 0.4)
	n.add_child(Kit.shape(_handle(1.0), white))
	n.add_child(Kit.shape(_handle(1.12), blue))
	(n.get_child(1) as Node3D).scale = Vector3(1, 1, 0.42)
	(n.get_child(1) as Node3D).position.z = -0.3
	if _bristles == null:
		var hair := CylinderMesh.new()
		hair.top_radius = 0.0052
		hair.bottom_radius = 0.0062
		hair.height = 0.13
		hair.radial_segments = 4
		hair.rings = 0
		hair.cap_bottom = false
		_bristles = MultiMesh.new()
		_bristles.transform_format = MultiMesh.TRANSFORM_3D
		_bristles.use_colors = true
		_bristles.mesh = hair
		var rng := RandomNumberGenerator.new()
		rng.seed = 5000
		var at: Array = []
		for row in 11:
			for col in 4:
				for k in 9:
					var a := k * 2.4
					at.append([Vector3((col - 1.5) * 0.036 + cos(a) * 0.0045 * sqrt(k), 0.098, 0.4 + row * 0.03 + sin(a) * 0.0045 * sqrt(k)), Color("3f9bff") if col in [1, 2] and row % 4 != 3 else Color("fbfdff")])
		_bristles.instance_count = at.size()
		for i in at.size():
			var lean := Basis.from_euler(Vector3(rng.randf_range(-0.09, 0.09), 0, rng.randf_range(-0.09, 0.09)))
			_bristles.set_instance_transform(i, Transform3D(lean, at[i][0]))
			_bristles.set_instance_color(i, at[i][1])
	var all := MultiMeshInstance3D.new()
	all.multimesh = _bristles
	var m := Kit.matte(Color.WHITE, 0.6)
	m.emission_energy_multiplier = 0.0
	m.vertex_color_use_as_albedo = true
	all.material_override = m
	n.add_child(all)
	return n


## Along z: a fat grip, a thin neck and a flat head.
static func _handle(fat: float) -> ArrayMesh:
	const ROWS := 26
	const SIDES := 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, k: int) -> Vector3:
		var x := i / float(ROWS)
		var z := lerpf(-0.75, 0.75, x)
		var end := pow(clampf(1.0 - pow(absf(z) / 0.752, 14.0), 0.0, 1.0), 0.5)
		var w := lerpf(0.055, 0.03, smoothstep(-0.3, 0.2, z))
		var h := lerpf(0.042, 0.026, smoothstep(-0.3, 0.2, z))
		w = lerpf(w, 0.085, smoothstep(0.27, 0.4, z)) * fat * end
		h = h * fat * end
		var a := TAU * k / SIDES
		return Vector3(cos(a) * w, sin(a) * h + 0.035 * sin(clampf((z + 0.45) / 0.8, 0.0, 1.0) * PI) * -1.0, z)
	for i in ROWS:
		for k in SIDES:
			var q := [at.call(i, k), at.call(i, k + 1), at.call(i + 1, k + 1), at.call(i + 1, k)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[j])
	st.index()
	st.generate_normals()
	return st.commit()


## It falls apart into what it is made of.
static func polygons(fx: Fx, at: Vector3) -> void:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.spread = 180.0
	m.initial_velocity_min = 3.0
	m.initial_velocity_max = 10.0
	m.gravity = Vector3(0, -13, 0)
	m.damping_min = 1.0
	m.damping_max = 3.0
	m.scale_min = 0.5
	m.scale_max = 1.5
	m.particle_flag_rotate_y = true
	m.angle_max = 360.0
	m.angular_velocity_min = -500.0
	m.angular_velocity_max = 500.0
	m.color_initial_ramp = GradientTexture1D.new()
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.5])
	g.colors = PackedColorArray([Color("f6f9ff"), Color("3f9bff")])
	(m.color_initial_ramp as GradientTexture1D).gradient = g
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1))
	cv.add_point(Vector2(0.7, 1))
	cv.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = cv
	m.scale_curve = ct
	p.process_material = m
	var tri := PrismMesh.new()
	tri.size = Vector3(0.12, 0.1, 0.006)
	var mat := Kit.matte(Color.WHITE, 0.5)
	mat.emission_energy_multiplier = 0.0
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tri.material = mat
	p.draw_pass_1 = tri
	p.amount = 90
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 1.0
	p.visibility_aabb = AABB(Vector3.ONE * -8.0, Vector3.ONE * 16.0)
	fx.add_child(p)
	p.global_position = at
	p.emitting = true
	fx._later(1.4, p)


# --- The old build ---------------------------------------------------------------------------------------------------

## "yandere.exe has stopped working", where he was.
static func error(fx: Fx, at: Vector3) -> void:
	const W := 224
	const H := 104
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color("1b50c8"))
	img.fill_rect(Rect2i(3, 22, W - 6, H - 25), Color("ece9d8"))
	img.fill_rect(Rect2i(3, 3, W - 6, 6), Color("4a86f0"))
	img.fill_rect(Rect2i(W - 21, 4, 16, 15), Color("e0452a"))
	img.fill_rect(Rect2i(W / 2 - 26, H - 23, 52, 15), Color("7d8ba5"))
	img.fill_rect(Rect2i(W / 2 - 25, H - 22, 50, 13), Color("fbfbf6"))
	for y in 25: # The red disc.
		for x in 25:
			if Vector2(x - 12, y - 12).length() < 12.0:
				img.set_pixel(12 + x, 34 + y, Color("d8261c") if absi(absi(x - 12) - absi(y - 12)) > 2 or Vector2(x - 12, y - 12).length() > 8.5 else Color.WHITE)
	var n := Node3D.new()
	fx.add_child(n)
	n.global_position = at
	var s := Sprite3D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.pixel_size = 0.0095
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	n.add_child(s)
	var fade: Array = [s]
	# [words, size, colour, from the middle in pixels of the picture]
	for w: Array in [["yandere.exe", 13, Color.WHITE, Vector2(-107, 41)], ["This build has stopped", 13, Color("14141a"), Vector2(-68, 11)], ["working. Reverting...", 13, Color("14141a"), Vector2(-68, -4)], ["OK", 12, Color("14141a"), Vector2(-7, -37)], ["x", 14, Color.WHITE, Vector2(95, 42)]]:
		var l := Label3D.new()
		l.text = w[0]
		l.font = mono()
		l.font_size = w[1] * 4
		l.outline_size = 0
		l.pixel_size = 0.0095 / 4.0
		l.offset = (w[3] as Vector2) * 4.0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.modulate = w[2]
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.render_priority = 3
		n.add_child(l)
		fade.append(l)
	n.scale = Vector3.ONE * 0.2
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.0)
	t.tween_property(fade[0], "modulate:a", 0.0, 0.15)
	for l: Node in fade.slice(1):
		t.parallel().tween_property(l, "modulate:a", 0.0, 0.15)
	t.tween_callback(n.queue_free)


## The picture tears along the way back.
static func glitch(fx: Fx, at: Vector3, count := 14) -> void:
	for col: Color in [Color(1.6, 0.25, 0.8, 0.8), Color(0.2, 1.3, 1.5, 0.7)]:
		var p := fx.burst(at, {"count": count, "speed": 2.4, "color": col, "size": 0.26, "stretch": 0.16, "life": 0.32, "gravity": 0.0, "box": 0.8, "grow": 0.6})
		var q := p.draw_pass_1.duplicate() as QuadMesh # Bursts share theirs.
		q.material = q.material.duplicate()
		p.draw_pass_1 = q
		(q.material as StandardMaterial3D).albedo_texture = null


# --- Milk power ------------------------------------------------------------------------------------------------------

## His hair has to be able to glow from the start: switched on in the middle of a fight, the graphics card would have to learn it first.
static func get_ready(body: Body) -> void:
	for m in body.materials:
		if "air" in m.resource_name:
			m.emission_enabled = true
			m.emission = Color(1.0, 0.68, 0.1)
			m.emission_energy_multiplier = 0.0


## Golden flames up his whole body, golden hair, and sparks from the fourth cup on. strong: 0-1. Call it every tick.
static func aura(f: Fighter, strong: float) -> void:
	var a: Node3D = f.get_meta("aura") if f.has_meta("aura") else null
	if a == null:
		if strong <= 0.0:
			return
		a = flames()
		f.body.add_child(a)
		f.set_meta("aura", a)
	var now: float = a.get_meta("now", 0.0)
	if is_equal_approx(now, strong) and strong <= 0.0:
		return
	now = move_toward(now, strong, 0.05)
	a.set_meta("now", now)
	for i in 2:
		(a.get_child(i) as GPUParticles3D).emitting = strong > 0.0
		(a.get_child(i) as GPUParticles3D).amount_ratio = clampf(0.35 + 0.65 * strong, 0.0, 1.0)
	(a.get_child(2) as OmniLight3D).light_energy = now * (2.2 + 0.5 * sin(Time.get_ticks_msec() * 0.025))
	for m in f.body.materials:
		if "air" in m.resource_name: # Hair, from its name in the model.
			m.emission_energy_multiplier = now * 0.9
	if strong >= 0.8 and Engine.get_physics_frames() % 9 == 0:
		var from := f.center() + Vector3(randf_range(-0.6, 0.6), randf_range(-0.8, 0.9), randf_range(-0.6, 0.6))
		var mid := from + Vector3(randf_range(-0.35, 0.35), randf_range(-0.35, 0.35), randf_range(-0.35, 0.35))
		f.arena.fx.beam(from, mid, Color("fff0a0"), 0.02, 0.1)
		f.arena.fx.beam(mid, mid + Vector3(randf_range(-0.35, 0.35), randf_range(-0.35, 0.35), randf_range(-0.35, 0.35)), Color("fff0a0"), 0.015, 0.1)


static func flames(outer := Color(1.3, 0.72, 0.1, 0.085), inner := Color(1.9, 1.4, 0.5, 0.1), light := GOLD) -> Node3D:
	var a := Node3D.new()
	for k: Array in [[outer, 0.34, 0.5, 150], [inner, 0.13, 0.42, 90]]:
		var p := GPUParticles3D.new()
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(0.3, 0.8, 0.26)
		m.direction = Vector3.UP
		m.spread = 8.0
		m.initial_velocity_min = 1.8
		m.initial_velocity_max = 4.2
		m.gravity = Vector3(0, 5, 0)
		m.scale_min = 0.6
		m.scale_max = 1.3
		var cv := Curve.new()
		cv.add_point(Vector2(0, 0.3))
		cv.add_point(Vector2(0.25, 1.0))
		cv.add_point(Vector2(1, 0.0))
		var ct := CurveTexture.new()
		ct.curve = cv
		m.scale_curve = ct
		p.process_material = m
		p.draw_pass_1 = Fx._sprite(Vector2(k[1], k[1] * 3.0), k[0], true, Fx.dot())
		p.amount = k[3]
		p.lifetime = k[2]
		p.position.y = 0.95
		p.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 6, 4))
		a.add_child(p)
	var l := OmniLight3D.new()
	l.light_color = light
	l.omni_range = 5.0
	l.position.y = 1.2
	a.add_child(l)
	return a
