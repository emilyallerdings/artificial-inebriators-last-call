extends Node3D
## What becomes of Gorilla World's child when somebody hits him: as tall as a house, with horns. Made by tools/import/make_demon_child.py, bones named
## like everybody's, so his poses are written like any Clip. Faces +Z. ChildWrath tells him what time it is; he does the rest.

const MODEL := "res://assets/maps/gorilla_world/demon.glb"
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const SIZE := 19.0 ## Times 1.8 m.
const LIT := 1 << 3 ## Render layer of what his own lights shine on.
const HUNCH := {"hips": Vector3(8, 0, 0), "spine": Vector3(12, 0, 0), "chest": Vector3(10, 0, 0), "neck": Vector3(-6, 0, 0), "head": Vector3(-14, 0, 0), "arm_l": Vector3(16, 20, 0), "arm_r": Vector3(16, 20, 0),
	"fore_l": Vector3(34, 0, 0), "fore_r": Vector3(34, 0, 0), "leg_l": Vector3(14, 12, 10), "leg_r": Vector3(-4, 12, 10), "shin_l": Vector3(20, 0, 0), "shin_r": Vector3(20, 0, 0),
	"fist_l": Vector3(0.35, 0, 0), "fist_r": Vector3(0.35, 0, 0), "jaw": Vector3(4, 0, 0)}

var sk: Skeleton3D
var poser: Poser
var fists: Array[Node3D] = [] ## Right, left.
var _clip: Clip
var _now := {}
var _skin := ShaderMaterial.new()
var _grip: Array[Vector3] = []
var _hand: Array[int] = []
var _prop := -1
var _head := -1
var _face: OmniLight3D
var _halo: Array[MeshInstance3D] = []
var _fires: Array[GPUParticles3D] = []


func _ready() -> void:
	var m := (load(MODEL) as PackedScene).instantiate() as Node3D
	m.scale = Vector3.ONE * SIZE
	add_child(m)
	sk = Body._skeleton(m)
	poser = Poser.new(sk)
	_skin.shader = load("res://src/maps/shaders/demon.gdshader")
	var bone := _matte(Color(0.30, 0.225, 0.15), 0.45)
	var looks := {"demon_skin": _skin, "demon_bone": bone, "demon_eyes": Kit2.light_mat(Color(1.0, 0.13, 0.03), 4.0, 1.0), "demon_hair": _matte(Color(0.022, 0.012, 0.01), 0.5), "demon_wood": _matte(Color(0.10, 0.07, 0.03), 0.8)}
	for mi: MeshInstance3D in Body._meshes(m):
		for i in mi.mesh.get_surface_count():
			var name_ := (mi.mesh.surface_get_material(i) as Material).resource_name
			mi.set_surface_override_material(i, looks.get(name_, _skin))
		mi.layers = 2 | LIT
		mi.extra_cull_margin = 30.0
		mi.lod_bias = 8.0
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for s: String in ["R", "L"]:
		var b := poser._find("DEF-hand." + s)
		var rest := sk.get_bone_global_rest(b)
		_hand.append(b)
		_grip.append(rest.affine_inverse() * (rest.origin + Vector3((-1.0 if s == "R" else 1.0) * 0.1, -0.055, 0.0)))
	_prop = poser._find("DEF-propeller")
	_head = poser._find("DEF-head")
	_now = HUNCH.duplicate()
	poser.apply(_now)
	_lights()


static func _matte(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.4
	return m


func _lights() -> void:
	_face = OmniLight3D.new() # From the eyes and the throat: on his hands and on what he holds.
	_face.light_color = Color(1.0, 0.28, 0.08)
	_face.omni_range = 26.0
	_face.light_energy = 5.0
	_face.light_cull_mask = LIT
	add_child(_face)
	for x: Array in [[Vector3(-16, 30, 14), Color(1.0, 0.70, 0.52), 13.0], [Vector3(18, 38, -14), Color(1.0, 0.20, 0.08), 16.0]]: # One to see him by, one that draws his outline.
		var l := OmniLight3D.new()
		l.position = x[0]
		l.light_color = x[1]
		l.light_energy = x[2]
		l.omni_range = 48.0
		l.omni_attenuation = 0.7
		l.light_cull_mask = LIT
		add_child(l)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.albedo_texture = Fx.puff()
	glow.albedo_color = Color(1.2, 0.16, 0.04, 0.35)
	glow.disable_fog = true
	for i in 2:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 2.0
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = glow
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_halo.append(mi)
		_fires.append(_fire(0.42))
	_fires.append(_fire(1.3)) # On the cap.


func _fire(wide: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.gravity = Vector3(0, 9.0, 0)
	m.spread = 25.0
	m.direction = Vector3.UP
	m.initial_velocity_min = 0.5
	m.initial_velocity_max = 2.5
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.35 * wide
	var g := Gradient.new()
	g.set_color(0, Color(3.2, 1.3, 0.3, 0.8))
	g.add_point(0.45, Color(1.7, 0.2, 0.02, 0.5))
	g.set_color(g.get_point_count() - 1, Color(0.25, 0.0, 0.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.use_hdr = true
	gt.gradient = g
	m.color_ramp = gt
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1))
	cv.add_point(Vector2(1, 0.1))
	var ct := CurveTexture.new()
	ct.curve = cv
	m.scale_curve = ct
	p.process_material = m
	p.draw_pass_1 = Fx._sprite(Vector2.ONE * 1.5 * wide, Color.WHITE, true, Fx.puff())
	p.amount = 40
	p.lifetime = 0.9
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3.ONE * -30.0, Vector3.ONE * 60.0)
	add_child(p)
	return p


## keys as in Clip. secs: the whole performance.
func learn(secs: float, keys: Array) -> void:
	_clip = Clip.make(secs, keys)


## Takes the pose for that moment. dt 0: at once.
func act(t: float, dt: float, fury: float) -> void:
	var want := HUNCH.duplicate()
	_clip.sample(t, HUNCH, want)
	# He is never still: he breathes, and he shakes the angrier he is.
	want.spine += Vector3(2.0 * sin(t * 1.9), 0, 0)
	want.chest += Vector3(1.6 * sin(t * 1.9 + 0.6), 1.5 * sin(t * 1.1), 0) + Vector3(sin(t * 47.0), sin(t * 41.0), sin(t * 53.0)) * 1.5 * fury
	want.head += Vector3(sin(t * 39.0 + 1.0), 1.4 * sin(t * 43.0), 1.4 * sin(t * 37.0)) * 2.4 * fury
	want.jaw += Vector3(sin(t * 31.0) * 2.0 * fury, 0, 0)
	for a: String in ["arm_l", "arm_r"]:
		want[a] += Vector3(sin(t * 44.0 + (1.0 if a == "arm_l" else 0.0)), 0, 0) * 1.6 * fury
	var near := 1.0 if dt <= 0.0 else 1.0 - exp(-dt * 26.0)
	for j: String in want:
		_now[j] = (_now.get(j, Vector3.ZERO) as Vector3).lerp(want[j], near)
	poser.apply(_now)
	if _prop >= 0:
		sk.set_bone_pose_rotation(_prop, Quaternion(Vector3.UP, t * 9.0) * sk.get_bone_rest(_prop).basis.get_rotation_quaternion())
	_skin.set_shader_parameter("age", t)
	_skin.set_shader_parameter("heat", 0.9 + 0.8 * fury)
	_skin.set_shader_parameter("throat", 0.35 + 1.1 * fury)
	var g := _frame(_head)
	_face.global_position = g * Vector3(0, 0.06, 0.42)
	_face.light_energy = 4.0 + 7.0 * fury
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_halo[i].global_position = g * Vector3(0.083 * s, 0.192, 0.21)
		_halo[i].scale = Vector3.ONE * (0.8 + 0.6 * fury + 0.08 * sin(t * 23.0 + i))
		_fires[i].global_position = g * Vector3(0.083 * s, 0.2, 0.19)
	_fires[2].global_position = g * Vector3(0, 0.48, 0)


func fires(on: bool) -> void:
	for p in _fires:
		p.emitting = on


## A bone, turned as in the T-pose would be no turn at all.
func _frame(b: int) -> Transform3D:
	var x := sk.global_transform * sk.get_bone_global_pose(b)
	return Transform3D(x.basis * sk.get_bone_global_rest(b).basis.inverse(), x.origin)


func head_point() -> Vector3:
	return _frame(_head) * Vector3(0, 0.17, 0.1)


## Inside the fist. 0: right, 1: left.
func palm(i: int) -> Vector3:
	return sk.global_transform * (sk.get_bone_global_pose(_hand[i]) * _grip[i])
