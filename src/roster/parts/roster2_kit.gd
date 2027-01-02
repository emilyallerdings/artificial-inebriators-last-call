extends RefCounted
## Small tools shared by the gorilla, the bar staff, the stevedore, the bowler, the golem, the axe thrower and the programmer:
## simple shapes with real materials, holding people, and fast-changing looks.


static func part(mesh: Mesh, mat: Material, at := Vector3.ZERO, turn := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.rotation_degrees = turn
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func group(parts: Array) -> Node3D:
	var n := Node3D.new()
	for p: Node3D in parts:
		n.add_child(p)
	return n


static func tube(bottom: float, top: float, tall: float, sides := 24) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = bottom
	c.top_radius = top
	c.height = tall
	c.radial_segments = sides
	return c


static func ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


static func hoop(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 40
	t.ring_segments = 10
	return t


## A slice of a wheel that turns round the x axis: flat on both sides, from one angle to another (radians, 0 is up).
static func slice(r: float, from: float, to: float, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [0.5, -0.5]:
		st.set_normal(Vector3(signf(side), 0, 0))
		for i in 4:
			var x := side * thick
			var a := lerpf(from, to, i / 4.0)
			var b := lerpf(from, to, (i + 1) / 4.0)
			var edge := [Vector3(x, cos(b) * r, sin(b) * r), Vector3(x, cos(a) * r, sin(a) * r)]
			if side < 0.0:
				edge.reverse()
			for p: Vector3 in [Vector3(x, 0, 0), edge[0], edge[1]]:
				st.add_vertex(p)
	return st.commit()


## See-through light, for glows, markers and magic. Its own copy, so it may be faded.
static func light_mat(color: Color, energy := 1.5, alpha := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, alpha)
	return m


## A photographed material for things that move: the picture sticks to them. Not shiny.
static func stuff(name: String, tint := Color.WHITE, metres := 1.0) -> StandardMaterial3D:
	return ArenaMap.mat(name, tint, metres, {"uv1_world_triplanar": false, "roughness_texture": null, "roughness": 0.92, "metallic_specular": 0.25})


## A bubble: bright at its rim, clear in the middle. Fade it with the "strength" parameter; core fills the middle.
static func bubble(color: Color, strength := 1.0, core := 0.0) -> ShaderMaterial:
	if _bubble == null:
		_bubble = Shader.new()
		_bubble.code = BUBBLE_CODE
	var m := ShaderMaterial.new()
	m.shader = _bubble
	m.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("core", core)
	return m

const BUBBLE_CODE := "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;\nuniform vec3 tint; uniform float strength = 1.0; uniform float core = 0.0;\nvoid fragment() { float e = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.6); ALBEDO = tint * (e * 1.6 + 0.04 + core); ALPHA = clamp(strength, 0.0, 1.0) * (e + 0.05 + core * 0.6); }"
static var _bubble: Shader


## Stretches something that is one metre tall (y) between two points.
static func span(n: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	if d.length() < 0.02:
		return
	n.global_position = (a + b) * 0.5
	var u := d.normalized()
	n.global_basis = Basis(Quaternion(Vector3.UP, u) if u.y > -0.999 else Quaternion(Vector3.RIGHT, PI)).scaled_local(Vector3(1, d.length(), 1))


## The floor under a point, or the point itself if there is none near.
static func floor_at(a: Arena, at: Vector3, deep := 12.0) -> Vector3:
	var hit := a.ray(at + Vector3.UP * 0.8, at + Vector3.DOWN * deep)
	return hit.position if not hit.is_empty() else at


## Everybody this fighter is holding right now. The same on every machine.
static func held(c: Cast) -> Array[Fighter]:
	return c.arena.fighters.filter(func(v: Fighter) -> bool: return v.state == Fighter.S.HELD and v.held_by == c.f)


## Shows a held person somewhere else than in front of the chest: only looks, their place in the game stays the hold point.
## offset in metres from the hold point (world axes), tilt in degrees round their own middle.
static func carry(c: Cast, v: Fighter, offset: Vector3, tilt := Vector3.ZERO) -> void:
	if v.body.has_meta("glide"):
		(v.body.get_meta("glide") as Tween).kill()
		v.body.remove_meta("glide")
	var b := Basis.from_euler(tilt * (PI / 180.0))
	var mid := Vector3.UP * v.def.height * 0.5
	v.body.position = offset
	v.body.model.basis = b * Basis(Vector3.UP, PI) * Basis.from_scale(v.body.model.scale)
	v.body.model.position = mid - b * mid
	var all: Array = c.data.get_or_add("carried", [])
	if v not in all:
		all.append(v)


## Lets everybody carried slide back into their own body, a moment later, so that nobody jumps. Belongs in Move.after().
static func let_go(c: Cast) -> void:
	for v: Variant in c.data.get("carried", []):
		if not is_instance_valid(v):
			continue
		var body: Body = v.body
		var from := body.position
		var at := body.model.position
		var size := body.model.scale
		var turn := body.model.basis.orthonormalized().get_rotation_quaternion()
		var home := Quaternion(Vector3.UP, PI)
		var tw := body.create_tween()
		tw.tween_interval(0.1) # The hit holds them still for this long.
		tw.tween_method(func(x: float) -> void:
			body.position = from.lerp(Vector3.ZERO, x)
			body.model.position = at.lerp(Vector3.ZERO, x)
			body.model.basis = Basis(turn.slerp(home, x)) * Basis.from_scale(size), 0.0, 1.0, 0.16)
		body.set_meta("glide", tw)
	c.data.erase("carried")


## Turns the whole body round its own axis, on top of where it faces. Degrees.
static func twirl(f: Fighter, degrees: float) -> void:
	f.body.model.rotation.y = PI + deg_to_rad(degrees)


## A tongue of fire from a point.
static func flame(fx: Fx, at: Vector3, dir: Vector3, reach := 4.0, spread := 13.0) -> void:
	fx.burst(at, {"count": 9, "dir": dir, "spread": spread, "speed": reach * 3.2, "color": Color(2.4, 0.95, 0.22, 0.75), "size": 0.42, "life": 0.42, "gravity": -3.0, "drag": 5.0, "grow": 2.0})
	fx.burst(at, {"count": 4, "dir": dir, "spread": spread * 0.6, "speed": reach * 3.0, "color": Color(3.0, 2.3, 1.0, 0.8), "size": 0.26, "life": 0.26, "gravity": -2.0, "drag": 5.0, "grow": 0.6})


## A struck bell, made of shared sounds.
static func toll(c: Cast, pitch := 1.0, db := 2.0) -> void:
	c.sound("common/metal_hit", db, 0.55 * pitch)
	c.sound("common/star", db - 6.0, 0.6 * pitch)


## Music that goes with an ultimate and stops with it. loud: well above the others, and the match music steps back for it.
static func jam(c: Cast, event: String, secs: float, loud := false) -> AudioStreamPlayer3D:
	var s := Sfx.clip(event)
	if s == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = &"Music"
	p.unit_size = 30.0
	p.max_distance = 160.0
	p.volume_db = 4.0
	if loud:
		p.bus = &"MusicLoud"
		p.volume_db = 7.0
		p.max_db = 5.0
	c.f.add_child(p)
	p.play()
	if loud:
		Sfx.step_back(true)
		p.tree_exiting.connect(Sfx.step_back.bind(false)) # However it ends, the end of the match included.
	var t := p.create_tween()
	t.tween_interval(secs)
	t.tween_property(p, "volume_db", -40.0, 0.7)
	t.tween_callback(p.queue_free)
	return p


## Gives something that is on already for a little longer, without starting it anew each tick.
static func keep_buff(v: Fighter, id: String, secs: float, fields: Dictionary) -> void:
	if v.has_buff(id):
		v.buffs[id].left = maxf(v.buffs[id].left, secs)
	else:
		v.buff(id, secs, fields)
