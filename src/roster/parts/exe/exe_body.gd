extends Body
## Sonic.exe: the owner's model, with legs that whirl round their knees, a ball he turns into, a limb and a mouth of ours, and the horned thing
## of his ultimate in place of all of it. Everything on him wears exe_skin.gdshader, and a box round him turns that into big pixels (exe_pixels.gdshader).

const Claw := preload("res://src/roster/parts/exe/claw.gd")
const Maw := preload("res://src/roster/parts/exe/maw.gd")
const Stalker := preload("res://src/roster/parts/exe/stalker.gd")
const SKIN := preload("res://src/fx/shaders/exe_skin.gdshader")
const PIXELS := preload("res://src/fx/shaders/exe_pixels.gdshader")
const FACE := "res://assets/fighters/rewrite_sonic_ball.png"
const BALL := 0.46

## One hand on the hip, one finger up. Wagging it is how he wins.
const POINTS := {"hips": [0, 0, -3], "spine": [-3, 0, 2], "chest": [-3, 0, 0], "head": [2, 0, 0], "arm_r": [-14, 52, 0], "fore_r": [122, 70, 0], "hand_r": [24, 0, 0], "fist_r": 0.6,
	"arm_l": [36, 72, 0], "fore_l": [90, -72, 0], "fist_l": 1.0, "two_l": 1.0, "leg_l": [0, 9, 14], "leg_r": [0, 9, 14], "shin_l": 0, "shin_r": 0, "foot_l": 0, "foot_r": 0, "hips_at": [0, 0, 0]}

static var STANDS := Clip.make(2.4, [[0.0, POINTS], [1.2, _with({"chest": [-1, 0, 0], "head": [4, 0, 3]})], [2.4, POINTS]], {"aims": false, "loop": true, "flow": true})
static var WAGS := _wag()

var claw: Claw
var maw: Maw
var stalker: Stalker
var ball: MeshInstance3D
var box: MeshInstance3D
var skins: Array = [] ## [the material it was, the one it wears]
var rolling := 0.0 ## Above 0: a ball, turning this many times a second.
var sprung := false ## Thrown up by his spring: upright, turning on the spot.
var beast := false
var grab := 0.0 ## For the beast: how far it reaches out.
var eats := false
var dark := 0.0 ## His eyes.
var still := 0.0 ## Seconds he has stood about.
var ran := 0.0 ## Seconds he has been running without a stop.
var _curled := false
var _turned := 0.0
var _whirl := 0.0
var _by_source := {}


static func _with(more: Dictionary) -> Dictionary:
	var p := POINTS.duplicate()
	p.merge(more, true)
	return p


static func _wag() -> Clip:
	var keys := [[0.0, POINTS], [0.4, POINTS]]
	for i in 6:
		var s := 1.0 if i % 2 == 0 else -1.0
		keys.append([0.62 + 0.24 * i, _with({"hand_l": [0, 0, 34 * s], "fore_l": [90 + 7 * s, -72, 0], "head": [2, -5 * s, 5 * s]})])
	keys.append([2.15, POINTS])
	keys.append([2.7, POINTS])
	return Clip.make(2.7, keys, {"aims": false, "flow": true})


func setup(def: FighterDef, path := "") -> void:
	super(def, path)
	ball = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = BALL
	s.height = BALL * 2.0
	s.radial_segments = 40
	s.rings = 20
	ball.mesh = s
	turner.add_child(ball)
	ball.position.y = BALL
	ball.visible = false
	var fur: Array = skins.filter(func(k: Array) -> bool: return k[0].resource_name == "Fur")
	var m := _skin(fur[0][0] if not fur.is_empty() else StandardMaterial3D.new())
	m.set_shader_parameter("ball", true)
	m.set_shader_parameter("tex", load(FACE))
	skins.append([fur[0][0] if not fur.is_empty() else StandardMaterial3D.new(), m])
	ball.material_override = m
	ball.layers = 2
	maw = Maw.new()
	socket("DEF-head", "maw").add_child(maw)
	maw.position = Vector3(0, 0.12, 0.2)
	dress(maw)
	claw = Claw.new()
	add_child(claw)
	dress(claw)
	stalker = Stalker.new()
	stalker.visible = false
	turner.add_child(stalker)
	dress(stalker)
	box = MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	var p := ShaderMaterial.new()
	p.shader = PIXELS
	p.render_priority = -100 # Before smoke, sparks and everything else one can see through.
	box.material_override = p
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(box)
	_fit_box()


## His own kind of material on everything. The ones they were stay in `materials`, so that other colours (AltColors) find them as usual.
func dress(part: Node3D) -> void:
	for m: MeshInstance3D in _meshes(part):
		m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		m.extra_cull_margin = 1.0
		m.layers = 2
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i) as BaseMaterial3D
			if src == null:
				continue
			if not _by_source.has(src):
				var was: BaseMaterial3D = src.duplicate()
				_by_source[src] = _skin(was)
				materials.append(was)
				skins.append([was, _by_source[src]])
			m.set_surface_override_material(i, _by_source[src])


static func _skin(was: BaseMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SKIN
	m.set_shader_parameter("gloss", 0.25 if was.resource_name in ["Buckle", "Eyes"] else 0.8)
	m.set_shader_parameter("glow", was.emission_energy_multiplier if was.emission_enabled else 0.0)
	_colour(was, m)
	return m


static func _colour(was: BaseMaterial3D, m: ShaderMaterial) -> void:
	m.set_shader_parameter("albedo", was.albedo_color)
	if was.albedo_texture and not m.get_shader_parameter("ball"):
		m.set_shader_parameter("tex", was.albedo_texture)


func wear(number: int) -> void:
	super(number)
	for k: Array in skins:
		_colour(k[0], k[1])


func _process(dt: float) -> void:
	super(dt)
	var c := _overlay.albedo_color
	for k: Array in skins:
		k[1].set_shader_parameter("flash", c)
		if k[0].resource_name in ["Eyes", "EyeWhite"]:
			k[1].set_shader_parameter("dark", dark)


## Everything of the last life is gone.
func reset() -> void:
	rolling = 0.0
	sprung = false
	grab = 0.0
	eats = false
	dark = 0.0
	still = 0.0
	ran = 0.0
	_curled = false
	beast = false
	claw.visible = false
	maw.visible = false
	model.rotation.y = PI
	hang = {}
	_shape()


func curled() -> bool:
	return ball.visible


## Which of his bodies shows.
func _shape() -> void:
	var round_ := (rolling > 0.0 or _curled) and not beast
	ball.visible = round_
	model.visible = not round_ and not beast
	stalker.visible = beast
	_fit_box()


func _fit_box() -> void:
	var b := box.mesh as BoxMesh
	var wide := 12.0 if claw.visible else 5.5 if beast else 4.0 if maw.visible else 2.6
	if b.size.x != wide:
		b.size = Vector3(wide, wide if claw.visible else 4.4, wide)
		box.position.y = 1.0


func animate(dt: float, vel: Vector3, state: String, aim_pitch: float) -> void:
	if state == "air" and not sprung:
		_curled = (_curled or vel.y > 3.0) and clip == null and not maw.visible
	elif state != "held":
		_curled = false
	if state in ["launched", "dead", "dying", "limp", "hurt"]:
		rolling = 0.0
	hang = {"arm_l": Vector3(-6, 34, 0), "arm_r": Vector3(-6, 34, 0), "fore_l": Vector3(16, 0, 0), "fore_r": Vector3(16, 0, 0), "leg_l": Vector3(4, 5, 0), "leg_r": Vector3(-6, 5, 0), "shin_l": Vector3(6, 0, 0), "shin_r": Vector3(22, 0, 0),
		"foot_l": Vector3(38, 0, 0), "foot_r": Vector3(38, 0, 0), "head": Vector3(-10, 0, 0), "spine": Vector3(-4, 0, 0), "chest": Vector3(-4, 0, 0), "fist_l": Vector3(0.1, 0, 0), "fist_r": Vector3(0.1, 0, 0)} if sprung else {}
	super(dt, vel, state, aim_pitch)
	var speed := Vector2(vel.x, vel.z).length()
	_shape()
	if beast:
		stalker.step(dt, speed, state != "air", grab, eats)
		return
	if ball.visible:
		_turned = fmod(_turned + dt * TAU * (rolling if rolling > 0.0 else 2.6), TAU)
		ball.rotation = Vector3(-_turned, PI, 0) # His face goes forward over the top.
		ball.position.y = BALL if rolling > 0.0 and state != "air" else height * 0.5
		return
	if sprung and state == "air":
		model.rotation.y = PI + fmod(_time * 7.5, TAU)
	elif model.rotation.y != PI and not (clip and state == "ground"):
		model.rotation.y = PI
	if poser == null:
		return
	ran = ran + dt if speed > 0.6 and state == "ground" else 0.0
	if ran > 0.0 and not (clip and clip.legs):
		_whirl = fmod(_whirl + dt * TAU * lerpf(1.1, 5.5, clampf(ran / 5.0, 0.0, 1.0)), TAU)
		_bend("shin_l", _whirl)
		_bend("shin_r", _whirl + PI)
		_bend("foot_l", 0.0)
		_bend("foot_r", 0.0)
	if now.get("two_l", Vector3.ZERO).x > 0.5: # One finger, not two.
		for f: Array in poser._fingers.fist_l:
			var n := poser.sk.get_bone_name(f[0])
			if n.contains("middle"):
				poser.sk.set_bone_pose_rotation(f[0], (f[1] * Basis(Vector3.BACK, -deg_to_rad(82.0)) * f[2] * f[3]).get_rotation_quaternion())
			elif n.contains("index"):
				poser.sk.set_bone_pose_rotation(f[0], (f[3] as Basis).get_rotation_quaternion())


## Turns a joint round its own axis as far as it likes, all the way round.
func _bend(joint: String, angle: float) -> void:
	for e: Array in poser._bones[joint]:
		poser.sk.set_bone_pose_rotation(e[0], (e[1] * Basis(Vector3.RIGHT, angle) * e[2] * e[3]).get_rotation_quaternion())


## Where the limb leaves his chest, in the space of the body.
func chest() -> Vector3:
	var s := socket("DEF-spine.003", "claw")
	return global_transform.affine_inverse() * (s.global_transform * Vector3(0, 0.02, 0.12))


func whip(way: int, x: float, tilt := 0.0) -> void:
	claw.whip(way, x, chest(), tilt)
	_fit_box()


func ghost(fx: Node3D, color: Color, secs := 0.24) -> void:
	if model.visible:
		super(fx, color, secs)
