extends Node3D
## A wall of Star Platinum's punches, as it is drawn in the anime: more fists than anybody has arms, streaks rushing in, and a white
## star wherever one of them lands. The fists are his own, cut from his model. Only looks. Also single blows: see blow().

const Self := preload("res://src/roster/parts/star_fists.gd")
const FISTS := 44
const STARS := 22
const LINES := 46
const LIFE := 0.17 ## Seconds from the shoulder to gone.

static var _fist: ArrayMesh
static var _open: ArrayMesh ## The same, about to take hold of something.
static var _others := {}
static var _shaders := {}

var f: Fighter
var stand: Body
var reach := 3.0
var rate := 95.0 ## Fists each second.
var on := true
var _t := 0.0
var _due := 0.0
var _next := 0
var _n_star := 0
var _punches: Array[Dictionary] = []
var _bangs: Array[Dictionary] = []
var _mm := {}
var _look := Basis.IDENTITY


static func start(f_: Fighter, stand_: Body, reach_: float) -> Node3D:
	if DisplayServer.get_name() == "headless":
		return null
	var n: Node3D = Self.new()
	n.f = f_
	n.stand = stand_
	n.reach = reach_
	f_.arena.fx.add_child(n)
	return n


func _ready() -> void:
	prepare()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mm.fist = _many(_fist_of(stand), _paint("fist", stand), FISTS)
	_mm.star = _many(_quad(1.0), _paint("star", stand), STARS)
	_mm.line = _many(_quad(0.5), _paint("line"), LINES)
	_look = Basis.looking_at(f.aim(), Vector3.UP)
	for i in LINES:
		_mm.line.set_instance_custom_data(i, Color(randf(), 0, 0, 0))


func _many(mesh: Mesh, mat: Material, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.custom_aabb = AABB(Vector3.ONE * -9.0, Vector3.ONE * 18.0)
	add_child(n)
	return mm


## No more of them; what is in the air finishes.
func stop() -> void:
	on = false


func _process(dt: float) -> void:
	_t += dt
	if not is_instance_valid(f) or not f.alive():
		on = false
	if is_instance_valid(f):
		_look = _look.slerp(Basis.looking_at(f.aim(), Vector3.UP if absf(f.aim().y) < 0.98 else Vector3.RIGHT), 1.0 - exp(-dt * 26.0)).orthonormalized()
		global_transform = Transform3D(_look, stand.get_global_transform_interpolated().origin + Vector3.UP * stand.height * 0.72)
	if on:
		_due += dt * rate * minf(_t / 0.12, 1.0)
	while _due >= 1.0:
		_due -= 1.0
		_throw()
	if not on and _punches.is_empty() and _bangs.is_empty():
		queue_free()
		return
	for i in range(_punches.size() - 1, -1, -1):
		var p := _punches[i]
		p.t += dt
		var x: float = p.t / LIFE
		if x >= 1.0:
			_mm.fist.set_instance_transform(p.i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
			_punches.remove_at(i)
			continue
		var go := 1.0 - pow(1.0 - minf(x / 0.45, 1.0), 2.2)
		if go >= 1.0 and not p.hit:
			p.hit = true
			if randf() < 0.5:
				_bang(p.b + Vector3(0, 0, -0.1), randf_range(0.3, 0.65))
		var at: Vector3 = (p.a as Vector3).lerp(p.b, go)
		var way: Vector3 = (p.b - p.a).normalized()
		var b := Basis.looking_at(way, Vector3.UP).rotated(way, p.r)
		var long: float = 1.0 + 1.5 * (1.0 - go) # Drawn out while it is fast.
		_mm.fist.set_instance_transform(p.i, Transform3D(b.scaled_local(Vector3(p.s * p.side, p.s, p.s * long)), at))
		_mm.fist.set_instance_custom_data(p.i, Color(smoothstep(0.0, 0.12, x) * (1.0 - smoothstep(0.6, 1.0, x)) * p.solid, 1.0 - go, 0, 0))
	for i in range(_bangs.size() - 1, -1, -1):
		var s := _bangs[i]
		s.t += dt
		var x: float = s.t / 0.085
		if x >= 1.0:
			_mm.star.set_instance_transform(s.i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
			_bangs.remove_at(i)
			continue
		_mm.star.set_instance_transform(s.i, Transform3D(Basis.from_scale(Vector3.ONE * s.s * (0.55 + 0.6 * sqrt(x))), s.p))
		_mm.star.set_instance_custom_data(s.i, Color(s.seed, 1.0 - x * x, 0, 0))
	var there := clampf(_t / 0.2, 0.0, 1.0) if on else 0.0
	for i in LINES: # Streaks round the outside, rushing at whoever is in front.
		var h := fposmod(sin(i * 127.1) * 43758.5, 1.0)
		var x := fposmod(_t * (3.4 + h * 2.2) + h * 7.0, 1.0)
		var a := i * 2.39996 + floorf(_t * (3.4 + h * 2.2) + h * 7.0) * 1.7
		var wide := lerpf(1.75 + h * 0.6, 1.0 + h * 0.35, x)
		var p := Vector3(cos(a) * wide, sin(a) * wide * 0.85, lerpf(0.5, -reach - 1.1, x))
		var fine := (0.013 + 0.016 * h) * there * sin(x * PI)
		_mm.line.set_instance_transform(i, Transform3D(Basis(Vector3(-sin(a), cos(a), 0) * fine, Vector3(0, 0, -(0.8 + h)), Vector3(cos(a), sin(a), 0)), p) if fine > 0.0001 else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))


func _throw() -> void:
	if _punches.size() >= FISTS - 1:
		return
	var side := 1.0 if _next % 2 == 0 else -1.0
	var a := randf() * TAU
	var r := sqrt(randf())
	var from := Vector3(side * randf_range(0.2, 0.75), randf_range(-0.4, 0.55), 0.15)
	var to := Vector3(cos(a) * r * 1.3, sin(a) * r * 1.0 + 0.05, -reach * randf_range(0.62, 1.0))
	_punches.append({"i": _next % FISTS, "t": 0.0, "a": from, "b": to, "r": randf_range(-0.7, 0.7), "s": randf_range(1.0, 1.45), "side": side, "solid": randf_range(0.8, 1.0), "hit": false})
	_next += 1


func _bang(at: Vector3, size: float) -> void:
	if _bangs.size() >= STARS - 1:
		return
	_bangs.append({"i": _n_star % STARS, "t": 0.0, "p": at, "s": size, "seed": randf()})
	_n_star += 1


# --- One blow --------------------------------------------------------------------------------------------------------

## What one big punch does to the air: a white star, streaks flying out behind it and a cone of pressure. power 1: the end of a rush.
## Below 0: only the air, for a fist that may have met nobody; -1 is a small one.
static func blow(arena: Arena, at: Vector3, way: Vector3, power: float, color: Color) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var fx := arena.fx
	var hit := power >= 0.0
	power = power if hit else 1.0 + power
	var size := 1.0 + 0.9 * power
	if hit:
		_flash(fx, at, size, 0.12 + 0.06 * power)
	else:
		for i in 2 + int(power * 2.0): # Rings of air, one behind the other, wider the further they get.
			fx.ring(at + way * (0.2 + i * 0.7), (0.5 + i * 0.28) * (1.0 + power * 0.7), Color(color.lerp(Color.WHITE, 0.3), 0.45), 0.18 + i * 0.05, way)
		return
	fx.burst(at, {"count": 14 + int(22 * power), "dir": way, "spread": 24.0, "speed": 20.0 + 14.0 * power, "color": Color(2.6, 2.1, 3.4), "size": 0.05, "stretch": 14.0, "life": 0.24 + 0.1 * power, "gravity": 0.0, "drag": 3.0})
	fx.burst(at, {"count": 8 + int(12 * power), "dir": -way, "spread": 80.0, "speed": 7.0, "color": Color(0.8, 0.78, 0.85, 0.3), "add": false, "size": 0.45 + 0.3 * power, "life": 0.5, "gravity": -0.4, "grow": 2.0, "drag": 6.0})
	fx.light(at, color, 5.0 + 5.0 * power, 5.0 + 3.0 * power, 0.18)


## The white star of a fist that landed.
static func _flash(fx: Fx, at: Vector3, size: float, secs: float) -> void:
	var star := MeshInstance3D.new()
	star.mesh = _quad(1.0)
	var seed := randf()
	star.material_override = _paint("star")
	star.material_override.set_shader_parameter("lone", Vector2(seed, 1.0))
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(star)
	star.global_position = at
	star.scale = Vector3.ONE * size * 0.5
	var tw := star.create_tween().set_parallel()
	tw.tween_property(star, "scale", Vector3.ONE * size, 0.07).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(x: float) -> void: star.material_override.set_shader_parameter("lone", Vector2(seed, x)), 1.0, 0.0, secs).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(star.queue_free)


## A fist far bigger than his own that carries on where his stops, and is gone.
static func giant(arena: Arena, stand: Body, from: Vector3, way: Vector3, far: float, size: float, side := 1.0, secs := 0.3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	prepare()
	var n := MeshInstance3D.new()
	n.mesh = _fist_of(stand)
	var mat := _paint("fist", stand)
	n.material_override = mat
	mat.set_shader_parameter("lone", Vector2(0.75, 0.8))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena.fx.add_child(n)
	var b := Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT)
	var tw := n.create_tween()
	var move := func(x: float) -> void:
		var go := 1.0 - pow(1.0 - minf(x * 2.2, 1.0), 3.0)
		n.global_transform = Transform3D(b.scaled_local(Vector3(size * side, size, size * (1.0 + 0.9 * (1.0 - go)))), from + way * far * go)
		mat.set_shader_parameter("lone", Vector2(0.75 * (1.0 - smoothstep(0.35, 1.0, x)), 1.0 - go * 0.6))
	move.call(0.0)
	tw.tween_method(move, 0.0, 1.0, secs)
	tw.tween_callback(n.queue_free)


# --- Making them -----------------------------------------------------------------------------------------------------

## Cuts his right forearm with a closed fist out of his model: knuckles ahead (-Z), the wrist at zero.
static func prepare() -> void:
	if _fist == null:
		_fist = _cut(1.0)
		_open = _cut(0.3)


## Those of another Stand, if its body has the meta "fists" (its model; the same bones as Star Platinum's) and "aura" (the colour they glow in).
static func _fist_of(whose: Body) -> ArrayMesh:
	var path: String = whose.get_meta("fists", "")
	if path == "":
		return _fist
	if not _others.has(path):
		_others[path] = _cut(1.0, path)
	return _others[path]


static func _cut(curl: float, path := "res://assets/fighters/jotaro_star_platinum.glb") -> ArrayMesh:
	var model := (Keep.file(path) as PackedScene).instantiate()
	var sk := Body._skeleton(model)
	var poser := Poser.new(sk)
	for joint: String in Poser.BONES:
		for e: Array in poser._bones[joint]:
			sk.set_bone_pose_rotation(e[0], sk.get_bone_rest(e[0]).basis.get_rotation_quaternion())
	for e: Array in poser._fingers.fist_r: # As in Poser.apply, for a tight fist.
		var t := Basis(Vector3.BACK, deg_to_rad(84.0 * curl))
		if e[4]:
			t = Basis(Vector3.UP, deg_to_rad(-34.0 * curl)) * Basis(Vector3.BACK, deg_to_rad(22.0 * curl))
		sk.set_bone_pose_rotation(e[0], (e[1] * t * e[2] * e[3]).get_rotation_quaternion())
	var mi: MeshInstance3D = Body._meshes(model)[0]
	var a := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / v.size()
	var move: Array[Transform3D] = []
	for i in mi.skin.get_bind_count():
		var b := mi.skin.get_bind_bone(i)
		if b < 0:
			b = sk.find_bone(mi.skin.get_bind_name(i))
		var pose := Transform3D.IDENTITY # Outside the scene nobody works this out for us.
		while b >= 0:
			pose = sk.get_bone_pose(b) * pose
			b = sk.get_bone_parent(b)
		move.append(pose * mi.skin.get_bind_pose(i))
	var wrist := sk.get_bone_global_rest(poser._find("DEF-hand.R")).origin
	var turn := Basis(Vector3.UP, -PI * 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for k in range(0, index.size(), 3):
		if v[index[k]].x > -0.5 or v[index[k + 1]].x > -0.5 or v[index[k + 2]].x > -0.5:
			continue
		for j in 3:
			var i := index[k + j]
			var p := Vector3.ZERO
			var q := Vector3.ZERO
			for w in each:
				var much := weights[i * each + w]
				if much > 0.0:
					p += (move[bones[i * each + w]] * v[i]) * much
					q += (move[bones[i * each + w]].basis * n[i]) * much
			st.set_normal((turn * q).normalized())
			st.set_uv(uv[i])
			st.add_vertex(turn * (p - wrist))
	model.free()
	return st.commit()


static func _quad(half: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_uv(c)
		st.set_normal(Vector3.BACK)
		st.add_vertex(Vector3((c.x * 2.0 - 1.0) * half, (c.y * 2.0 - 1.0) * half, 0))
	return st.commit()


## "lone" stands in for the custom data of a MultiMesh when there is only one: x and y of it. Below 0: use the custom data.
const CODE := {
	"fist": "shader_type spatial; render_mode cull_disabled, depth_draw_opaque, shadows_disabled;
uniform sampler2D skin : source_color, filter_linear_mipmap; uniform vec3 aura = vec3(0.62, 0.32, 1.0); uniform vec2 lone = vec2(-1.0); varying vec2 c; varying float back;
void vertex() { c = lone.x < 0.0 ? INSTANCE_CUSTOM.xy : lone; back = VERTEX.z; }
void fragment() { vec3 t = texture(skin, UV).rgb; vec3 n = FRONT_FACING ? NORMAL : -NORMAL; NORMAL = n; float rim = pow(1.0 - abs(dot(n, VIEW)), 2.0);
	ALBEDO = t; ROUGHNESS = 0.7; SPECULAR = 0.3; EMISSION = t * 0.25 + aura * (0.14 + rim * 0.9 + c.y * 0.35);
	ALPHA = clamp(c.x * (1.0 - smoothstep(-0.02, 0.24, back)), 0.0, 1.0); }",
	"star": "shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 aura = vec3(0.42, 0.12, 1.0); uniform vec2 lone = vec2(-1.0); varying vec2 c;
float h(float x) { return fract(sin(x * 91.7) * 4375.85); }
void vertex() { c = lone.x < 0.0 ? INSTANCE_CUSTOM.xy : lone; float s = length(MODEL_MATRIX[0].xyz); float a = c.x * 6.28; vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * s;
	vec3 mid = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz; MODELVIEW_MATRIX = mat4(1.0); VERTEX = mid + vec3(p, 0.35); }
void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = (atan(p.y, p.x) / 6.28318 + 0.5) * 13.0; float i = floor(a); float x = abs(fract(a) - 0.5) * 2.0;
	float far = 0.42 + 0.56 * h(i + floor(c.x * 40.0)); float edge = mix(far, 0.2, pow(x, 0.55)); float inside = 1.0 - smoothstep(edge - 0.03, edge, r); float core = 1.0 - smoothstep(edge * 0.66 - 0.05, edge * 0.66, r);
	ALBEDO = mix(aura * 1.5, vec3(1.9, 1.8, 2.1), core); ALPHA = inside * smoothstep(0.0, 0.35, c.y); }",
	"line": "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() { float e = sin(UV.y * 3.14159); ALBEDO = vec3(1.0, 0.82, 1.5) * 1.3; ALPHA = e * e * 0.75; }",
}


## whose: Star Platinum, who may be wearing other colours.
static func _paint(what: String, whose: Body = null) -> ShaderMaterial:
	if not _shaders.has(what):
		var s := Shader.new()
		s.code = CODE[what]
		_shaders[what] = s
	var m := ShaderMaterial.new()
	m.shader = _shaders[what]
	if whose:
		if what == "fist":
			m.set_shader_parameter("skin", whose.materials[0].albedo_texture)
		if whose.has_meta("aura"):
			var a: Color = whose.get_meta("aura")
			m.set_shader_parameter("aura", Vector3(a.r, a.g, a.b))
	return m
