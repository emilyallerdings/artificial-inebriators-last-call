extends Node3D
## Harambe, who can be torn in two across the belly: his own model twice, each time only one half of it drawn (torn.gdshader), with what is inside.
## Both halves hang on a point in his waist, so that whoever holds or throws them only has to place that.

const MODEL := "res://assets/fighters/harambe.glb"
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const Demon := preload("res://src/maps/parts/wrath_demon.gd")
const CUT := 1.0
const STAND := {"hips": Vector3(14, 0, 0), "spine": Vector3(8, 0, 0), "head": Vector3(-18, 0, 0), "arm_l": Vector3(30, 26, 0), "arm_r": Vector3(30, 26, 0), "fore_l": Vector3(26, 0, 0), "fore_r": Vector3(26, 0, 0),
	"leg_l": Vector3(26, 16, 14), "leg_r": Vector3(20, 16, 14), "shin_l": Vector3(38, 0, 0), "shin_r": Vector3(34, 0, 0), "fist_l": Vector3(0.6, 0, 0), "fist_r": Vector3(0.6, 0, 0)}

var halves: Array[Node3D] = [] ## Upper, lower.
var _posers: Array[Poser] = []
var _looks: Array[ShaderMaterial] = []
var _stumps: Array[Node3D] = []
var _spouts: Array[GPUParticles3D] = []
var _now := STAND.duplicate()

static var _mesh: ArrayMesh
static var _skin: Skin


func _ready() -> void:
	for i in 2:
		var pivot := Node3D.new()
		add_child(pivot)
		var m := (load(MODEL) as PackedScene).instantiate() as Node3D
		m.position.y = -CUT
		pivot.add_child(m)
		halves.append(pivot)
		var p := Poser.new(Body._skeleton(m))
		p.scale = 1.05
		_posers.append(p)
		var mi: MeshInstance3D = Body._meshes(m)[0]
		var old := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var look := ShaderMaterial.new()
		look.shader = load("res://src/maps/shaders/torn.gdshader")
		look.set_shader_parameter("skin", old.albedo_texture)
		look.set_shader_parameter("bumps", old.normal_texture)
		look.set_shader_parameter("cut", CUT)
		_looks.append(look)
		mi.mesh = _marked(mi.mesh)
		mi.material_override = look
		mi.layers = 2 | Demon.LIT
		mi.extra_cull_margin = 6.0
		_stumps.append(_stump(i))
		pivot.add_child(_stumps[i])
		_spouts.append(_spout())
		pivot.add_child(_spouts[i])
	whole()


## The same mesh, with every point's place in the T-pose written into UV2.
static func _marked(m: Mesh) -> ArrayMesh:
	if _mesh:
		return _mesh
	var arr := m.surface_get_arrays(0)
	var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv2 := PackedVector2Array()
	uv2.resize(points.size())
	for i in points.size():
		uv2[i] = Vector2(points[i].x, points[i].y)
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _mesh


func _stump(i: int) -> Node3D:
	var up := 1.0 if i == 0 else -1.0
	var meat := ShaderMaterial.new()
	meat.shader = load("res://src/fx/shaders/meat.gdshader")
	var out := Node3D.new()
	var b := SphereMesh.new()
	b.radius = 1.0
	b.height = 2.0
	b.radial_segments = 64
	b.rings = 32
	var lump := MeshInstance3D.new()
	lump.mesh = b
	lump.material_override = meat
	lump.scale = Vector3(0.23, 0.10, 0.17)
	lump.position = Vector3(0, up * 0.05, 0.03)
	out.add_child(lump)
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.66, 0.52, 0.40)
	bone.roughness = 0.35
	for k in 4: # His spine sticks out.
		var v := SphereMesh.new()
		v.radius = 0.042 - 0.006 * k
		v.height = v.radius * 1.5
		var mi := MeshInstance3D.new()
		mi.mesh = v
		mi.material_override = bone
		mi.position = Vector3(0.012 * sin(k * 2.0), -up * (0.02 + 0.055 * k), -0.07 + 0.012 * k)
		out.add_child(mi)
	for mi: MeshInstance3D in out.get_children():
		mi.layers = 2 | Demon.LIT
	return out


func _spout() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.gravity = Vector3(0, -24.0, 0)
	m.direction = Vector3.DOWN
	m.spread = 38.0
	m.initial_velocity_min = 1.5
	m.initial_velocity_max = 9.0
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.22
	m.particle_flag_align_y = true
	m.scale_min = 0.35
	m.scale_max = 1.3
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.7))
	cv.add_point(Vector2(0.7, 1.0))
	cv.add_point(Vector2(1, 0.0))
	var ct := CurveTexture.new()
	ct.curve = cv
	m.scale_curve = ct
	p.process_material = m
	var q := Fx._sprite(Vector2(0.16, 0.62), Color(0.26, 0.004, 0.008, 0.95), false, Fx.dot())
	(q.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	(q.material as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	p.draw_pass_1 = q
	p.amount = 260
	p.lifetime = 1.15
	p.local_coords = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3.ONE * -20.0, Vector3.ONE * 40.0)
	return p


func whole() -> void:
	for i in 2:
		_looks[i].set_shader_parameter("side", 0.0)
		_looks[i].set_shader_parameter("blood", 0.0)
		_stumps[i].visible = false
		_spouts[i].emitting = false
		halves[i].visible = i == 0
	_now = STAND.duplicate()


## 0-1, while he is being pulled: the fur over his belly goes red.
func strain(x: float) -> void:
	_looks[0].set_shader_parameter("blood", x)


func tear() -> void:
	for i in 2:
		_looks[i].set_shader_parameter("side", 1.0 if i == 0 else -1.0)
		_looks[i].set_shader_parameter("blood", 1.0)
		_stumps[i].visible = true
		_spouts[i].emitting = true
		halves[i].visible = true


func bleed(i: int, on: bool) -> void:
	_spouts[i].emitting = on


## x turns the waist of one half, or of all of him, to that place.
func place(i: int, x: Transform3D) -> void:
	halves[i].global_transform = x


## kind: "stand", "leap" (arms out, mouth first), "fight" (struggles in a fist), "limp"
func act(kind: String, t: float, dt: float) -> void:
	var want := STAND.duplicate()
	match kind:
		"leap":
			want.merge({"hips": Vector3(0, 0, 0), "spine": Vector3(-14, 0, 0), "chest": Vector3(-10, 0, 0), "head": Vector3(-52, 0, 0), "arm_l": Vector3(138, 34, 0), "arm_r": Vector3(150 + 10 * sin(t * 9.0), 30, 0), "fore_l": Vector3(26, 0, 0), "fore_r": Vector3(40, 0, 0),
				"leg_l": Vector3(-22, 14, 0), "leg_r": Vector3(38, 14, 0), "shin_l": Vector3(34, 0, 0), "shin_r": Vector3(70, 0, 0), "fist_l": Vector3.ZERO, "fist_r": Vector3.ZERO}, true)
		"fight":
			for s: Array in [["l", 0.0], ["r", 2.4]]:
				var a := t * 17.0 + float(s[1])
				want["arm_" + s[0]] = Vector3(70 + 60 * sin(a), 60 + 30 * sin(a * 0.7), 0)
				want["fore_" + s[0]] = Vector3(50 + 40 * sin(a * 1.3), 0, 0)
				want["leg_" + s[0]] = Vector3(40 + 46 * sin(a * 0.9 + 1.0), 20, 0)
				want["shin_" + s[0]] = Vector3(55 + 45 * sin(a * 1.1), 0, 0)
			want.head = Vector3(-30 + 14 * sin(t * 13.0), 26 * sin(t * 9.0), 0)
			want.spine = Vector3(-6 + 10 * sin(t * 11.0), 10 * sin(t * 7.0), 0)
		"stretch": # Pulled at both ends.
			for s: String in ["l", "r"]:
				want["arm_" + s] = Vector3(150 + 14 * sin(t * 40.0), 40, 0)
				want["fore_" + s] = Vector3(20 + 14 * sin(t * 33.0), 0, 0)
				want["leg_" + s] = Vector3(4 + 7 * sin(t * 37.0), 10, 0)
				want["shin_" + s] = Vector3(8, 0, 0)
				want["fist_" + s] = Vector3.ZERO
			want.merge({"hips": Vector3(-6, 0, 0), "spine": Vector3(-10, 0, 0), "head": Vector3(-46, 6 * sin(t * 41.0), 0)}, true)
		"limp":
			for s: Array in [["l", 0.0], ["r", 1.9]]:
				var a := t * 8.0 + float(s[1])
				want["arm_" + s[0]] = Vector3(110 + 46 * sin(a), 46 + 24 * sin(a * 0.8), 0)
				want["fore_" + s[0]] = Vector3(34 + 30 * sin(a * 1.2), 0, 0)
				want["leg_" + s[0]] = Vector3(16 + 34 * sin(a * 0.8 + 1.0), 14, 0)
				want["shin_" + s[0]] = Vector3(40 + 30 * sin(a), 0, 0)
				want["fist_" + s[0]] = Vector3(0.2, 0, 0)
			want.merge({"spine": Vector3(-8, 0, 0), "head": Vector3(-30 + 22 * sin(t * 7.0), 20 * sin(t * 5.0), 20 * sin(t * 6.0))}, true)
	var near := 1.0 if dt <= 0.0 else 1.0 - exp(-dt * 18.0)
	for j: String in want:
		_now[j] = (_now.get(j, Vector3.ZERO) as Vector3).lerp(want[j], near)
	for p in _posers:
		p.apply(_now)
