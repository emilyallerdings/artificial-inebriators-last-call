class_name Body
extends Node3D
## What a fighter looks like: the model, its materials, how it runs, stands, attacks and gets knocked about.
## The node faces -Z like everything in the game; the model inside faces +Z and is turned round.

## How this fighter moves when nothing else is going on. Fighters change what they like.
const GAIT := {
	"kind": "run", ## run, float, waddle, knuckle, stiff
	"stride": 2.3, ## Metres per step pair.
	"leg": 44.0, "knee": 78.0, "lift": 0.05, "lean": 11.0, "twist": 9.0, "sway": 3.0,
	"arm": 46.0, "elbow": 78.0, "spread": 12.0, "head": 0.0,
}
const STANCE := {
	"hips": Vector3(0, 0, 0), "spine": Vector3(8, 0, 0), "chest": Vector3(4, 0, 0), "head": Vector3(-8, 0, 0),
	"arm_l": Vector3(34, 16, 0), "arm_r": Vector3(18, 18, 0), "fore_l": Vector3(88, 0, 0), "fore_r": Vector3(98, 0, 0),
	"leg_l": Vector3(20, 9, 8), "leg_r": Vector3(-8, 12, 14), "shin_l": Vector3(24, 0, 0), "shin_r": Vector3(24, 0, 0),
	"foot_l": Vector3(-6, 0, 0), "foot_r": Vector3(-14, 0, 0), "hips_at": Vector3(0, -0.05, 0),
	"fist_l": Vector3(0.9, 0, 0), "fist_r": Vector3(0.9, 0, 0),
}

var model: Node3D
var poser: Poser
var stance := {}
var gait := {}
var height := 1.8
var turner := Node3D.new() ## Leans, tumbles, squashes.
var materials: Array[BaseMaterial3D] = []
var sockets := {}

var clip: Clip
var clip_t := 0.0
var clip_rate := 1.0
var clip_weight := 0.0
var phase := 0.0
var now := {} ## The pose on screen, for smoothing.

var _squash := 0.0
var _squash_v := 0.0
var _flash := 0.0
var _flash_color := Color.WHITE
var _overlay: StandardMaterial3D
var _time := randf() * 10.0
var _tumble := 0.0
var _ghost := 0.0


func setup(def: FighterDef, path := "") -> void:
	add_child(turner)
	if path == "":
		path = "res://assets/fighters/%s.glb" % def.id
	if not ResourceLoader.exists(path):
		path = _stand_in()
	if path != "":
		model = (load(path) as PackedScene).instantiate()
	else:
		model = Node3D.new()
	turner.add_child(model)
	model.rotation.y = PI
	height = def.height
	stance = STANCE.duplicate()
	stance.merge(def.stance, true)
	gait = GAIT.duplicate()
	gait.merge(def.gait, true)
	var sk := _skeleton(model)
	if sk:
		poser = Poser.new(sk)
		poser.scale = height / 1.8
		now = stance.duplicate()
		poser.apply(now)
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_overlay.albedo_color = Color(1, 1, 1, 0)
	dress(model)


## Tones down the shine of downloaded materials and adds the hit flash.
func dress(part: Node3D) -> void:
	for m: MeshInstance3D in _meshes(part):
		m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		m.extra_cull_margin = 1.0
		m.layers = 2 # Out of the reach of the maps' reflection probes, which turn skin and cloth into chrome.
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i) as BaseMaterial3D
			if src == null:
				continue
			var mat: BaseMaterial3D = src.duplicate()
			mat.roughness = maxf(mat.roughness, 0.55)
			if mat.metallic_texture:
				mat.metallic = minf(mat.metallic, 0.45) # Full metal is black without a room to mirror.
			else:
				mat.metallic = minf(mat.metallic, 0.2)
			mat.metallic_specular = 0.35
			mat.next_pass = _overlay
			if mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			m.set_surface_override_material(i, mat)
			materials.append(mat)


## Puts something into a hand or onto a bone. hold: "blade" (a held stick, points forward out of the fist) or "gun" (points
## along the forearm). Returns the node, so it can be hidden or animated.
func attach(scene: Variant, bone := "DEF-hand.R", hold := "blade", offset := Vector3.ZERO, turn_degrees := Vector3.ZERO, size := 1.0) -> Node3D:
	var node: Node3D
	if scene is Node3D:
		node = scene
	else:
		var path: String = scene if str(scene).begins_with("res://") else "res://assets/weapons/%s.glb" % scene
		if not ResourceLoader.exists(path):
			return Node3D.new()
		node = (load(path) as PackedScene).instantiate()
	dress(node)
	var s := socket(bone, hold)
	s.add_child(node)
	node.position = offset
	node.rotation_degrees = turn_degrees
	node.scale = Vector3.ONE * size
	return node


## A point that follows a bone, turned so that +Z is the way a held thing points and +Y its top side.
func socket(bone := "DEF-hand.R", hold := "blade") -> Node3D:
	var key := bone + hold
	if sockets.has(key):
		return sockets[key]
	var s := Node3D.new()
	if poser == null:
		turner.add_child(s)
		s.rotation.y = PI
		s.position.y = height * 0.6
		sockets[key] = s
		return s
	var b := poser._find(bone)
	var at := BoneAttachment3D.new()
	poser.sk.add_child(at)
	at.bone_idx = b
	var rest := poser.sk.get_bone_global_rest(b)
	var side := 1.0 if bone.ends_with("L") else -1.0
	var want := Basis.IDENTITY
	var out := Vector3.ZERO
	if bone.contains("hand"):
		out = Vector3(side * 0.085 * height / 1.8, -0.02, 0.0)
		if hold == "gun":
			want = Basis(Vector3.UP, side * PI * 0.5)
	s.transform = Transform3D(rest.basis.orthonormalized().inverse() * want, rest.affine_inverse() * (rest.origin + out))
	at.add_child(s)
	sockets[key] = s
	return s


func play(c: Clip, rate := 1.0) -> void:
	clip = c
	clip_t = 0.0
	clip_rate = rate


func stop() -> void:
	clip = null


func flash(color: Color, strength := 1.0) -> void:
	_flash = strength
	_flash_color = color


func squash(amount: float) -> void:
	_squash_v += amount * 14.0


## 0 solid, 1 gone.
func fade(amount: float) -> void:
	if is_equal_approx(amount, _ghost):
		return
	_ghost = amount
	for m: MeshInstance3D in _meshes(turner):
		m.transparency = amount


func _process(dt: float) -> void:
	if _flash > 0.0:
		_flash = move_toward(_flash, 0.0, dt * 8.0)
		_overlay.albedo_color = Color(_flash_color, _flash * _flash * 0.4)


## state: "ground", "air", "hurt", "launched", "held", "dead"
func animate(dt: float, vel: Vector3, state: String, aim_pitch: float) -> void:
	_time += dt
	_squash_v += (-_squash * 260.0 - _squash_v * 17.0) * dt
	_squash = clampf(_squash + _squash_v * dt, -0.35, 0.35)
	var local := vel * global_basis
	var speed := Vector2(vel.x, vel.z).length()
	turner.scale = Vector3(1.0 - _squash * 0.5, 1.0 + _squash, 1.0 - _squash * 0.5)
	if state == "launched" or state == "dead":
		_tumble += dt * clampf(vel.length() * 0.55, 3.0, 15.0)
		turner.basis = Basis(Vector3.RIGHT, _tumble).scaled(turner.scale)
		turner.position = Vector3(0, height * 0.5, 0) - turner.basis * Vector3(0, height * 0.5, 0)
	else:
		_tumble = 0.0
		turner.rotation = turner.rotation.lerp(Vector3.ZERO, 1.0 - exp(-dt * 20.0))
		turner.position = turner.position.lerp(Vector3.ZERO, 1.0 - exp(-dt * 20.0))
	if poser == null:
		if clip:
			clip_t += dt * clip_rate
			if clip_t > clip.length and not clip.loop:
				clip = null
		return
	var pose := stance.duplicate()
	match state:
		"ground": _ground(pose, speed, local, dt)
		"air": _air(pose, vel.y)
		"hurt": pose.merge({"spine": Vector3(-24, 14, 0), "chest": Vector3(-14, 0, 0), "head": Vector3(-26, 10, 0), "arm_l": Vector3(20, 52, 0),
			"arm_r": Vector3(8, 58, 0), "fore_l": Vector3(50, 0, 0), "fore_r": Vector3(42, 0, 0)}, true)
		"launched", "dead": _flail(pose)
		"held": _flail(pose)
	var blend := 16.0
	if clip:
		clip_t += dt * clip_rate
		if clip_t > clip.length and not clip.loop:
			clip = null
		else:
			clip.sample(clip_t, stance, pose)
			blend = 55.0
			if clip.aims:
				var lean := rad_to_deg(aim_pitch)
				pose.chest = pose.chest + Vector3(-lean * 0.45, 0, 0)
				pose.arm_l = pose.arm_l + Vector3(lean * 0.55, 0, 0)
				pose.arm_r = pose.arm_r + Vector3(lean * 0.55, 0, 0)
	var k := 1.0 - exp(-dt * blend)
	for j: String in pose:
		now[j] = (now.get(j, pose[j]) as Vector3).lerp(pose[j], k)
	poser.apply(now)


func _ground(p: Dictionary, speed: float, local: Vector3, dt: float) -> void:
	var g := gait
	var breath := sin(_time * 2.4)
	var run := clampf(speed / 7.0, 0.0, 1.15)
	if speed < 0.6 or g.kind == "float":
		p.chest += Vector3(breath * 1.6, 0, 0)
		p.arm_l += Vector3(breath * 1.5, 0, 0)
		p.arm_r += Vector3(breath * 1.5, 0, 0)
		p.hips_at += Vector3(0, breath * 0.008, 0)
		if g.kind == "float":
			p.hips_at += Vector3(0, 0.12 + sin(_time * 2.0) * 0.05, 0)
			p.hips += Vector3(run * 26.0 * signf(-local.z), 0, -local.x * 2.0)
			p.leg_l = Vector3(8.0 - run * 26.0, 4, 0)
			p.leg_r = Vector3(-4.0 - run * 34.0, 4, 0)
			p.shin_l = Vector3(20.0 + run * 24.0, 0, 0)
			p.shin_r = Vector3(34.0 + run * 24.0, 0, 0)
			p.foot_l = Vector3(35, 0, 0)
			p.foot_r = Vector3(35, 0, 0)
		return
	var back := -1.0 if local.z > 0.35 * speed else 1.0
	phase = fmod(phase + speed * dt / (g.stride * height / 1.8) * TAU * back, TAU)
	var s := sin(phase)
	var c := cos(phase)
	var w := minf(run, 1.0)
	var stiff: float = 0.25 if g.kind == "stiff" else 1.0
	p.leg_l = Vector3(s * g.leg * w + 8.0, 4, 3)
	p.leg_r = Vector3(-s * g.leg * w + 8.0, 4, 3)
	p.shin_l = Vector3((maxf(c, 0.0) * g.knee + 10.0) * w * stiff + 6.0, 0, 0)
	p.shin_r = Vector3((maxf(-c, 0.0) * g.knee + 10.0) * w * stiff + 6.0, 0, 0)
	p.foot_l = Vector3(-s * 18.0 * w + maxf(c, 0.0) * 22.0, 0, 0)
	p.foot_r = Vector3(s * 18.0 * w + maxf(-c, 0.0) * 22.0, 0, 0)
	p.hips_at = Vector3(s * 0.012 * g.sway, absf(s) * -g.lift * w * 1.6 + g.lift * 0.6 * w, 0)
	p.hips = Vector3(g.lean * 0.45 * w * back, s * g.twist * w - local.x * 2.0, -local.x * 1.3 + (s * g.sway * w))
	p.spine = Vector3(g.lean * 0.55 * w * back + 3.0, -s * g.twist * 1.4 * w, -s * g.sway * w)
	p.chest = Vector3(3, -s * g.twist * 0.8 * w, 0)
	p.head = Vector3(-g.lean * 0.7 * w + g.head, s * g.twist * 0.9 * w, 0)
	match g.kind:
		"waddle":
			p.hips.z += s * 11.0 * w
			p.spine.z -= s * 4.0 * w
		"knuckle":
			p.hips += Vector3(34.0 * w, 0, 0)
			p.head += Vector3(-34.0 * w, 0, 0)
			p.arm_l = Vector3(52.0 - s * g.arm * w, 10, 0)
			p.arm_r = Vector3(52.0 + s * g.arm * w, 10, 0)
			p.fore_l = Vector3(16.0 + maxf(-c, 0.0) * 40.0, 0, 0)
			p.fore_r = Vector3(16.0 + maxf(c, 0.0) * 40.0, 0, 0)
			return
	var arm_w := w * (0.0 if g.arm <= 0.0 else 1.0)
	if arm_w > 0.0:
		p.arm_l = p.arm_l.lerp(Vector3(-s * g.arm + 6.0, g.spread, 0), arm_w)
		p.arm_r = p.arm_r.lerp(Vector3(s * g.arm + 6.0, g.spread, 0), arm_w)
		p.fore_l = p.fore_l.lerp(Vector3(g.elbow - s * 18.0, 0, 0), arm_w)
		p.fore_r = p.fore_r.lerp(Vector3(g.elbow + s * 18.0, 0, 0), arm_w)


func _air(p: Dictionary, up: float) -> void:
	var u := clampf(up / 10.0, -1.0, 1.0) * 0.5 + 0.5
	p.leg_l = Vector3(lerpf(18.0, 62.0, u), 6, 0)
	p.leg_r = Vector3(lerpf(4.0, -14.0, u), 8, 0)
	p.shin_l = Vector3(lerpf(26.0, 84.0, u), 0, 0)
	p.shin_r = Vector3(lerpf(30.0, 46.0, u), 0, 0)
	p.foot_l = Vector3(22, 0, 0)
	p.foot_r = Vector3(32, 0, 0)
	p.arm_l = Vector3(lerpf(30.0, 14.0, u), lerpf(74.0, 34.0, u), 0)
	p.arm_r = Vector3(lerpf(20.0, -20.0, u), lerpf(80.0, 38.0, u), 0)
	p.fore_l = Vector3(48, 0, 0)
	p.fore_r = Vector3(52, 0, 0)
	p.spine = Vector3(lerpf(12.0, 2.0, u), 0, 0)


func _flail(p: Dictionary) -> void:
	var a := sin(_time * 17.0)
	var b := cos(_time * 14.0)
	p.arm_l = Vector3(60.0 + a * 60.0, 70.0 + b * 25.0, 0)
	p.arm_r = Vector3(60.0 - b * 60.0, 70.0 + a * 25.0, 0)
	p.fore_l = Vector3(35.0 + b * 25.0, 0, 0)
	p.fore_r = Vector3(35.0 + a * 25.0, 0, 0)
	p.leg_l = Vector3(25.0 + b * 38.0, 18, 0)
	p.leg_r = Vector3(25.0 - a * 38.0, 18, 0)
	p.shin_l = Vector3(45.0 + a * 30.0, 0, 0)
	p.shin_r = Vector3(45.0 + b * 30.0, 0, 0)
	p.spine = Vector3(-16, a * 10.0, 0)
	p.head = Vector3(-18, 0, b * 12.0)
	p.fist_l = Vector3(0.1, 0, 0)
	p.fist_r = Vector3(0.1, 0, 0)


static func _skeleton(n: Node) -> Skeleton3D:
	var l := n.find_children("*", "Skeleton3D", true, false)
	return l[0] if not l.is_empty() else null


static func _meshes(n: Node) -> Array:
	var l := n.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh != null)
	if n is MeshInstance3D and n.mesh:
		l.append(n)
	return l


## Until a fighter's own model exists, any finished body stands in.
static func _stand_in() -> String:
	for id: String in ["jotaro", "cruelty", "master_chief", "miku"]:
		if ResourceLoader.exists("res://assets/fighters/%s.glb" % id):
			return "res://assets/fighters/%s.glb" % id
	return ""
