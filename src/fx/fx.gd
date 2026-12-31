class_name Fx
extends Node3D
## Every shared effect: sparks, dust, shockwaves, light flashes, explosions, words. Fighters combine these for their own.

static var _dot: Texture2D
static var _puff: Texture2D
static var _made := {} ## What bursts and trails share: a new picture or material for each one costs more than everything else about it.
const MADE_MOST := 600


var only := 0 ## Above 0: whatever is made meanwhile only shows on these render layers (see Body.eyes).


func _init() -> void:
	child_entered_tree.connect(func(n: Node) -> void: keep_for(n, only))


static func keep_for(n: Node, mask: int) -> void:
	if mask <= 0:
		return
	for x: Node in [n] + n.find_children("*", "VisualInstance3D", true, false):
		if x is VisualInstance3D:
			x.layers = mask


static func _soft(inner: float) -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_offset(0, inner)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	return t


## One of a kind, made the first time somebody asks. Whatever comes out is shared: duplicate() it before changing it.
static func _shared(key: Array, make: Callable) -> Resource:
	var r: Resource = _made.get(key)
	if r == null:
		if _made.size() >= MADE_MOST: # Sizes that are different every time. Whoever still uses one of these keeps it.
			_made.clear()
		r = make.call()
		_made[key] = r
	return r


## White that goes from this much to nothing.
static func _ramp(from: float) -> Texture2D:
	return _shared(["ramp", from], func() -> Resource:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, from))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture1D.new()
		t.gradient = g
		return t)


static func _curve(from: float, to: float, most: float) -> Texture2D:
	return _shared(["curve", from, to, most], func() -> Resource:
		var cv := Curve.new()
		cv.max_value = most
		cv.add_point(Vector2(0, from))
		cv.add_point(Vector2(1, to))
		var t := CurveTexture.new()
		t.curve = cv
		return t)


## Its own, to do with as one likes.
static func _sprite(size: Vector2, color: Color, add: bool, tex: Texture2D) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = color
	m.albedo_texture = tex
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	return q


static func dot() -> Texture2D:
	if _dot == null:
		_dot = _soft(0.04)
	return _dot


static func puff() -> Texture2D:
	if _puff == null:
		_puff = _soft(0.0)
	return _puff


## The general one-off burst. Its mesh and textures belong to all bursts that look like it. fields: count, life, speed, spread, gravity, size, color, add, drag, grow, box, dir, stretch
func burst(at: Vector3, o: Dictionary) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	var life: float = o.get("life", 0.5)
	var speed: float = o.get("speed", 6.0)
	m.direction = o.get("dir", Vector3.UP)
	m.spread = o.get("spread", 180.0)
	m.initial_velocity_min = speed * 0.3
	m.initial_velocity_max = speed
	m.gravity = Vector3(0, -o.get("gravity", 9.0), 0)
	m.damping_min = o.get("drag", 2.0)
	m.damping_max = o.get("drag", 2.0) * 1.5
	if o.has("box"):
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = o.box
	m.scale_min = 0.5
	m.scale_max = 1.2
	m.scale_curve = _curve(1.0, o.get("grow", 0.0), 4.0)
	m.color_ramp = _ramp(1.0)
	var size: float = o.get("size", 0.12)
	var add: bool = o.get("add", true)
	var stretch: float = o.get("stretch", 1.0)
	var color: Color = o.get("color", Color.WHITE)
	m.particle_flag_align_y = stretch > 1.0
	p.draw_pass_1 = _shared(["burst", size, stretch, color, add], func() -> Resource:
		var mesh := _sprite(Vector2(size, size * stretch), color, add, dot() if add else puff())
		if stretch > 1.0:
			(mesh.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
			(mesh.material as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		return mesh)
	p.process_material = m
	p.amount = maxi(int(o.get("count", 12)), 1)
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = o.get("burst", 1.0)
	p.visibility_aabb = AABB(Vector3.ONE * -8.0, Vector3.ONE * 16.0)
	add_child(p)
	p.global_position = at
	p.emitting = true
	_later(life + 0.4, p)
	return p


func _later(secs: float, n: Node) -> void:
	var id := n.get_instance_id() # Not the node itself: it may be gone with the arena by then.
	get_tree().create_timer(secs).timeout.connect(func() -> void:
		var left := instance_from_id(id) as Node
		if left:
			left.queue_free())


func light(at: Vector3, color: Color, energy: float, reach: float, secs: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	add_child(l)
	l.global_position = at
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, secs)
	t.tween_callback(l.queue_free)


func sparks(at: Vector3, dir: Vector3, color: Color, count := 12, speed := 11.0) -> void:
	burst(at, {"count": count, "dir": dir, "spread": 48.0, "speed": speed, "color": _hot(color, 4.0), "size": 0.045, "stretch": 6.0, "life": 0.38, "gravity": 16.0})


func dust(at: Vector3, count := 8, dir := Vector3.UP) -> void:
	burst(at + Vector3.UP * 0.12, {"count": count, "dir": dir + Vector3.UP * 0.4, "spread": 75.0, "speed": 2.6, "color": Color(0.75, 0.7, 0.66, 0.34), "add": false,
		"size": 0.55, "life": 0.7, "gravity": -0.5, "grow": 2.0, "drag": 3.0})


func smoke(at: Vector3, radius: float, color := Color(0.2, 0.18, 0.2, 0.5), count := 14, life := 1.2) -> void:
	burst(at, {"count": count, "speed": radius * 1.6, "color": color, "add": false, "size": radius * 0.7, "life": life, "gravity": -1.2, "grow": 1.8, "drag": 4.0, "box": radius * 0.3})


## A flat shockwave on the floor (or facing `normal`).
func ring(at: Vector3, radius: float, color: Color, secs := 0.35, normal := Vector3.UP) -> void:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.86
	t.outer_radius = 1.0
	t.rings = 48
	t.ring_segments = 6
	m.mesh = t
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = _hot(color, 1.1)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = at
	if absf(normal.y) < 0.95:
		m.quaternion = Quaternion(Vector3.UP, normal.normalized())
	m.scale = Vector3(0.2, 0.3, 0.2)
	var tw := create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3(radius, 0.15, radius), secs).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, secs).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)


## The bright sweep behind a swing: an arc in front of a fighter. from/to in degrees (0 ahead, + left). thick: below 1 it is more of a line.
func slash(f: Fighter, color: Color, reach := 2.4, from := -70.0, to := 70.0, tilt := 12.0, secs := 0.2, high := 0.6, thick := 1.0) -> void:
	var steps := 18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in steps + 1:
		var x := float(i) / steps
		var a := deg_to_rad(lerpf(from, to, x))
		var d := Vector3(-sin(a), 0, -cos(a))
		var wide := (sin(x * PI) * 0.3 + 0.02) * thick
		st.set_color(Color(1, 1, 1, x))
		st.add_vertex(d * reach)
		st.set_color(Color(1, 1, 1, 0))
		st.add_vertex(d * reach * (1.0 - wide))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = _hot(color, 1.7)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(m)
	m.position.y = f.def.height * high * f.size()
	m.rotation = Vector3(0, f.intent.yaw, deg_to_rad(tilt))
	m.scale = Vector3.ONE * 0.85 * f.size()
	var tw := create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3.ONE * 1.08 * f.size(), secs).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, secs).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)


## A glowing beam between two points.
func beam(from: Vector3, to: Vector3, color: Color, width := 0.12, secs := 0.15) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 1.0
	c.radial_segments = 12
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = _hot(color, 1.3)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var d := to - from
	m.global_position = (from + to) * 0.5
	if d.length() > 0.01:
		m.quaternion = Quaternion(Vector3.UP, d.normalized()) if absf(d.normalized().y) < 0.999 else Quaternion.IDENTITY
	m.scale = Vector3(width, d.length(), width)
	var tw := create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3(0.01, d.length(), 0.01), secs).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(m.queue_free)
	return m


func explosion(at: Vector3, radius := 3.0, color := Color("ff9a3c")) -> void:
	light(at + Vector3.UP * 0.4, color, 14.0, radius * 3.5, 0.35)
	burst(at, {"count": 26, "speed": radius * 5.0, "color": _hot(color, 1.6), "size": radius * 0.34, "life": 0.32, "gravity": 0.0, "drag": 14.0, "grow": 0.2})
	burst(at, {"count": 26, "speed": radius * 6.5, "color": _hot(color, 2.4), "size": 0.06, "stretch": 6.0, "life": 0.6, "gravity": 18.0})
	smoke(at, radius)
	ring(at, radius * 1.15, color, 0.4)
	for w: Variant in _views():
		w.shake_at(at, 0.35 + radius * 0.08)


func debris(at: Vector3, look := "crate") -> void:
	var c := Color("b98b5e") if look != "keg" else Color("cfd3da")
	burst(at, {"count": 22, "speed": 9.0, "color": c, "add": false, "size": 0.14, "life": 0.8, "gravity": 20.0, "grow": 0.6})
	if look == "keg":
		burst(at, {"count": 40, "speed": 7.0, "color": Color(1.0, 0.85, 0.45, 0.7), "add": false, "size": 0.16, "life": 0.7, "gravity": 15.0})
	dust(at, 8)


## Floating words in the world.
func word(text: String, at: Vector3, color: Color, size := 1.0, secs := 0.7) -> void:
	if text == "":
		return
	var l := Label3D.new()
	l.text = text
	l.font = Type.bold()
	l.font_size = 96
	l.outline_size = 22
	l.outline_modulate = Color(0.04, 0.02, 0.07, 0.85)
	l.modulate = color.lerp(Color.WHITE, 0.25)
	l.pixel_size = 0.0055 * size
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	# Two people hit at once: the second word goes above the first instead of through it.
	for other: Node in get_tree().get_nodes_in_group("fx_word"):
		if other is Label3D and other.global_position.distance_to(at) < 0.75 * size:
			at.y = maxf(at.y, other.global_position.y + 0.65 * size)
	l.add_to_group("fx_word")
	add_child(l)
	l.global_position = at
	l.scale = Vector3.ONE * 0.3
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "global_position:y", at.y + 0.9, secs).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.18)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.18)
	tw.tween_callback(l.queue_free)


static func trail(color: Color, width: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.gravity = Vector3.ZERO
	m.initial_velocity_max = 0.2
	m.spread = 180.0
	m.color_ramp = _ramp(0.8)
	m.scale_curve = _curve(1.0, 0.1, 1.0)
	p.process_material = m
	p.draw_pass_1 = _sprite(Vector2.ONE * width * 1.8, _hot(color, 2.0), true, dot())
	p.amount = 24
	p.lifetime = 0.22
	p.local_coords = false
	p.interpolate = true
	p.fract_delta = true
	return p


## Behind the curtain: one of everything a fight always has, so that the first dash or hit is not the moment its shader gets built.
## Keep holds on to them afterwards.
func warm(f: Fighter) -> void:
	var at := f.center()
	for o: Dictionary in [{}, {"box": 0.5}, {"add": false}, {"add": false, "box": 0.5}, {"stretch": 6.0}, {"stretch": 6.0, "box": 0.5}]:
		o.merge({"count": 1, "life": 0.1})
		burst(at, o)
	ring(at, 0.5, Color.WHITE, 0.1)
	slash(f, Color.WHITE, 0.5, -70.0, 70.0, 12.0, 0.1)
	beam(at, at + Vector3.UP * 0.3, Color.WHITE, 0.05, 0.1)
	light(at, Color.WHITE, 0.1, 1.0, 0.1)
	word(".", at, Color.WHITE, 0.1, 0.1)
	var t := trail(Color.WHITE, 0.05)
	add_child(t)
	t.global_position = at
	_later(0.3, t)


static func _hot(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)


func _views() -> Array:
	return Arena.current.views if Arena.current else []


# --- Moments every fight has -----------------------------------------------------------------------------------------

func hit(v: Fighter, a: Fighter, h: Dictionary) -> void:
	if h.get("q", false) and not h.l:
		return
	var color: Color = h.get("tn", a.def.color if a else Color("ffd27a")) # "tint": a hit that isn't in its owner's colour.
	var dir: Vector3 = (h.k as Vector3).normalized() if (h.k as Vector3).length() > 0.1 else Vector3.UP
	var at := v.center() - dir * v.radius() * 0.8
	var big: bool = h.l or h.get("g", false)
	if h.d > 0.5:
		sparks(at, dir, color, 22 if big else 9, 17.0 if big else 10.0)
		burst(at, {"count": 1, "speed": 0.0, "color": _hot(color.lerp(Color.WHITE, 0.3), 1.1), "size": 2.4 if big else 1.1, "life": 0.09, "gravity": 0.0})
		light(at, color, 7.0 if big else 2.5, 7.0 if big else 4.0, 0.16)
	if big:
		if h.get("t", "") != "quake": # The ground did it, not a flash of light.
			ring(at, 2.4, color, 0.28, dir)
		dust(v.global_position, 12)
	var blow := "punch_heavy" if big else "punch"
	Sfx.at(h.snd if h.has("snd") else (a.def.noise(blow) if a else blow), at, 0.0 if big else -4.0)
	if big:
		Sfx.at(a.def.noise("launch") if a else "launch", at, -5.0)
	if h.has("w") and h.w != "":
		word(h.w, v.top() + Vector3.UP * 0.4, color, 1.25)


func splat(at: Vector3, n: Vector3, speed: float) -> void:
	ring(at + n * 0.05, clampf(speed * 0.13, 1.6, 4.0), Color("fff0d0"), 0.35, n)
	burst(at, {"count": 24, "dir": n, "spread": 65.0, "speed": 9.0, "color": Color(0.6, 0.55, 0.52, 0.8), "add": false, "size": 0.22, "life": 0.8, "gravity": 14.0, "grow": 0.7})
	smoke(at + n * 0.3, 1.0, Color(0.7, 0.66, 0.62, 0.4), 8, 0.8)
	Sfx.at("wall_splat", at, 2.0)


func knockout(v: Fighter, how: String) -> void:
	var c := v.color()
	var at := v.center()
	for w: Variant in _views():
		w.shake_at(at, 0.8)
	Sfx.at("ko", at, 2.0)
	if how == "fall":
		at = v.global_position
		at.y = maxf(at.y, -6.0)
		beam(at - Vector3.UP * 6.0, at + Vector3.UP * 26.0, c, 0.7, 0.6)
		light(at + Vector3.UP * 3.0, c, 16.0, 22.0, 0.7)
		v.visible = false
		return
	if how == "heart": # Nothing is left of them.
		v.visible = false
		return
	light(at, c, 12.0, 14.0, 0.4)
	if v.velocity.length() > ORBIT:
		_into_orbit(v, c, how == "nuke")
		return
	var dies := v._death # In their own way: that takes longer, and has its own end.
	get_tree().create_timer(0.85 if dies == null else dies.SECS).timeout.connect(func() -> void:
		if is_instance_valid(v) and v.state == Fighter.S.DEAD and v._death == dies:
			if dies:
				dies.leave()
			else:
				explosion(v.center(), 2.2, c)
			v.visible = false)


const ORBIT := 80.0 ## m/s. Nothing else throws anybody this hard.


## Off over the horizon: a trail of smoke, and mostly fire, while they get smaller and smaller, then only a twinkle in the sky.
## nuked: they burn like something falling out of orbit.
func _into_orbit(v: Fighter, c: Color, nuked := false) -> void:
	Sfx.at("launch", v.center(), 4.0, 0.6)
	word("SENT", v.center() + Vector3.UP * 1.5, c, 2.2, 1.2)
	var by := v.arena.by_seat(v.last_hit_by)
	var fire := nuked or by == null or by.def.orbit_fire
	if nuked:
		load("res://src/roster/parts/reentry.gd").fly(v, v.velocity.normalized(), false).thrown = true
	if fire:
		explosion(v.center(), 5.0, Color("ffb03a"))
	for i in mini(36, int(235.0 / v.velocity.length() / 0.05)): # No farther than the cameras can see.
		await get_tree().create_timer(0.05).timeout
		if not is_instance_valid(v) or v.state != Fighter.S.DEAD:
			return
		if nuked: # They have their own flames.
			continue
		var big := 1.0 + i * 0.3 # Still to be seen from far away.
		var back := -v.velocity.normalized()
		if fire:
			burst(v.center() + back * (1.5 + 0.5 * big), {"count": 6, "dir": back, "spread": 14.0, "speed": 9.0, "color": Color(2.4, 1.2, 0.35), "size": 0.5 * big, "life": 0.9, "gravity": 0.0})
			smoke(v.center() + back * (2.0 + 0.6 * big), 0.5 * big, Color(0.9, 0.86, 0.82, 0.6), 5, 2.0)
		else: # Only a thin wisp.
			smoke(v.center() + back * (1.0 + 0.3 * big), 0.2 * big, Color(0.9, 0.88, 0.86, 0.26), 3, 1.0)
	var at := v.center()
	v.visible = false
	Sfx.at("star", at, 6.0)
	for w: Variant in _views(): # Heard by everybody, however far off it is.
		if w is Node and w.get("cam") is Camera3D:
			Sfx.at("star", (w.cam as Camera3D).global_position + Vector3.UP * 2.0, -4.0)
	for turned: float in [0.0, PI * 0.25]:
		for i in 2:
			var way := Vector3.UP.rotated(Vector3.FORWARD, turned + i * PI * 0.5) * (9.0 if turned == 0.0 else 4.5)
			var mat: StandardMaterial3D = beam(at - way, at + way, Color.WHITE, 0.45, 0.45).material_override
			mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA # Whoever flew along with them (View.RIDES) is right next to it:
			mat.distance_fade_min_distance = 15.0
			mat.distance_fade_max_distance = 50.0
			beam(at - way * 0.12, at + way * 0.12, Color.WHITE, 0.05, 0.45) # a small one for them.


func arrive(at: Vector3, color: Color) -> void:
	beam(at, at + Vector3.UP * 9.0, color, 0.35, 0.4)
	ring(at + Vector3.UP * 0.1, 3.0, color, 0.5)


func ult_burst(f: Fighter) -> void:
	var c := f.def.color
	light(f.center(), c, 14.0, 14.0, 0.6)
	if f.def.ult_ring:
		ring(f.global_position + Vector3.UP * 0.15, 5.0, c, 0.5)
	burst(f.global_position, {"count": 50, "dir": Vector3.UP, "spread": 24.0, "speed": 11.0, "color": _hot(c, 3.0), "size": 0.1, "life": 0.8, "gravity": 2.0, "box": 0.9})
	for w: Variant in _views():
		w.shake_at(f.center(), 0.4)
	if f.def.ult_voice:
		Sfx.voice(f, f.def.id, "ult")
	Sfx.at(f.def.noise("ult_start"), f.center())


func drink(at: Vector3, color: Color) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = at
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.9, 0.96, 1.0, 0.22)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.03
	glass.metallic_specular = 0.9
	glass.rim_enabled = true
	var spin := Node3D.new()
	n.add_child(spin)
	spin.position.y = 1.0
	for part: Array in [[0.26, 0.21, 0.62, glass, 0.0], [0.22, 0.18, 0.46, ArenaMap.glow(color, 1.6), -0.05], [0.23, 0.22, 0.07, ArenaMap.paint(Color("fff6e4"), 0.9), 0.2]]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = part[0]
		c.bottom_radius = part[1]
		c.height = part[2]
		m.mesh = c
		m.material_override = part[3]
		spin.add_child(m)
		m.position.y = part[4]
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 3.0
	l.omni_range = 7.0
	n.add_child(l)
	l.position.y = 1.2
	var tw := n.create_tween().set_loops()
	tw.tween_property(spin, "rotation:y", TAU, 3.0).from(0.0)
	var t2 := n.create_tween().set_loops()
	t2.tween_property(spin, "position:y", 1.25, 0.9).set_trans(Tween.TRANS_SINE)
	t2.tween_property(spin, "position:y", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	beam(at, at + Vector3.UP * 12.0, color, 0.5, 0.8)
	Sfx.at("drink_appears", at)
	return n


func drunk(f: Fighter, text: String, color: Color) -> void:
	word(text, f.top() + Vector3.UP * 0.4, color, 1.1, 1.2)
	ring(f.global_position + Vector3.UP * 0.1, 3.0, color)
	Sfx.at("pickup", f.center())
