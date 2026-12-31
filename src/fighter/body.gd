class_name Body
extends Node3D
## What a fighter looks like: the model, its materials, how it runs, stands, attacks and gets knocked about.
## The node faces -Z like everything in the game; the model inside faces +Z and is turned round.

const Wings := preload("res://src/roster/parts/wings.gd")

signal posed(dt: float) ## Each time the body has taken a new pose. dt: seconds since the last one.

## How this fighter moves when nothing else is going on. Fighters change what they like.
const GAIT := {
	"kind": "run", ## run, float, waddle, knuckle, stiff, flow (keyed from a real run: lands, sinks, pushes off, floats),
		## skip (a step and a hop on each foot; stride covers both), swagger (long heavy steps, the shoulders rolling, hands wherever the stance has them)
	"stride": 2.3, ## Metres per step pair.
	"leg": 44.0, "knee": 78.0, "lift": 0.05, "lean": 11.0, "twist": 9.0, "sway": 3.0,
	"arm": 46.0, "elbow": 78.0, "spread": 12.0, "head": 0.0,
	"high": 0.12, ## Only for float: metres above the floor.
	"poses": false, ## Only for float: standing still, the legs are as the stance has them.
	"crisp": false, ## Quick little steps that would be smoothed away otherwise.
	"puff": 8.0, ## Only for swagger: how far the chest is stuck out, in degrees.
	"fps": 0.0, ## Above 0: the body only changes that many times a second, like an old game. Walking, hits and the camera stay smooth.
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
var leaves_ghosts := true ## Whether a dash leaves pictures of the body behind.
var hang := {} ## Joints that are held like this in the air instead of the usual fall (a jet pack).

const PRIVATE := 4 ## The first of the render layers only one seat sees, one per seat (eight).
const OTHERS := 12 ## The first of the layers that everybody sees but one seat.

var alt := 0 ## Which of the other colours they wear, 0: their own.
var _squash := 0.0
var _squash_v := 0.0
var _flash := 0.0
var _flash_color := Color.WHITE
var _overlay: StandardMaterial3D
var _time := randf() * 10.0
var _tumble := 0.0
var _ghost := 0.0
var _gone: Array = [] ## While vanished: [node, its layers, its shadow].
var _since := 0.0 ## Seconds since the last pose, for "fps".
var _at_once := true


func setup(def: FighterDef, path := "") -> void:
	add_child(turner)
	if path == "":
		path = "res://assets/fighters/%s.glb" % def.id
	if not def.placeholder and not ResourceLoader.exists(path):
		path = _stand_in()
	if def.placeholder:
		model = _capsule(def)
	elif path != "":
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
		if poser._find("DEF-wing.L") >= 0:
			Wings.grow(self)
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_overlay.albedo_color = Color(1, 1, 1, 0)
	dress(model)


## A body without will: how it is turned, how high its middle is and how its limbs hang. Worked out in parts/limp.gd.
var limp_turn := Quaternion.IDENTITY
var limp_high := 0.9
var limp_pose := {}


## Shows instead of another body of the same fighter: goes on in its pose, with everything that can be seen on it.
func take_over(old: Body) -> void:
	scale = old.scale
	rotation = old.rotation
	position = old.position
	turner.transform = old.turner.transform
	phase = old.phase
	now = old.now.duplicate()
	clip = old.clip
	clip_t = old.clip_t
	clip_rate = old.clip_rate
	limp_turn = old.limp_turn
	limp_high = old.limp_high
	limp_pose = old.limp_pose
	_tumble = old._tumble
	_flash = old._flash
	_flash_color = old._flash_color
	_overlay.albedo_color = old._overlay.albedo_color
	fade(old._ghost)
	visible = true
	old.visible = false
	old.vanish(-1)
	old.hide_from(-1)
	old.fade(0.0)


## The same place on this body as a socket on another one.
func like(old: Body, place: Node3D) -> Node3D:
	for key: String in old.sockets:
		if old.sockets[key] == place:
			for hold: String in ["blade", "gun", "milk"]:
				if key.ends_with(hold):
					return socket(key.trim_suffix(hold), hold)
	return turner


## Other colours, for the second and later ones of the same fighter. Call it once, when everything they carry is on them.
func wear(number: int) -> void:
	alt = number
	if number <= 0:
		return
	AltColors.put_on(self, number)
	for n in find_children("*", "Node3D", true, false):
		if n is Body: # Whoever stands by them.
			AltColors.put_on(n, number)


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
	_at_once = true # A strike must not wait for its turn.
	_since = 0.0


## Something they do in the menus while nobody needs them, for bodies without acts of their own (ui/idles.gd).
func idle_act() -> void:
	pass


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


## Gone for everybody but the person who plays them: moves everything on the body to a layer only their camera draws (see eyes()).
## Which one is the seat's own; -1 brings them back. Their shadow goes too, or it would give them away.
func vanish(seat: int) -> void:
	show_only(1 << (PRIVATE + seat) if seat >= 0 else 0)


## The same for any set of render layers; 0 brings them back.
func show_only(mask: int) -> void:
	if mask == _mask:
		return
	hide_from(-1) # Or it would remember those layers, and bring them back.
	if mask > 0 and _mask > 0:
		show_only(0)
	_mask = mask
	if mask <= 0:
		for g: Array in _gone:
			if is_instance_valid(g[0]):
				g[0].layers = g[1]
				g[0].cast_shadow = g[2]
		_gone.clear()
		return
	for n: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		_gone.append([n, n.layers, n.cast_shadow])
		n.layers = mask
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Something put on the body while it is gone for the others is gone as well.
func join(part: Node3D) -> void:
	if _mask <= 0:
		return
	for n: GeometryInstance3D in part.find_children("*", "GeometryInstance3D", true, false):
		_gone.append([n, n.layers, n.cast_shadow])
		n.layers = _mask
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


var _mask := 0
var hidden_from := -1 ## The seat hide_from() was last called with.
var _aside := [] ## What that moved: mesh, its layers.

## Still there for everybody but this seat, whose camera is inside the body (View). -1 ends it. Whoever has vanished stays that way.
func hide_from(seat: int) -> void:
	if (seat >= 0) == (hidden_from >= 0) or seat >= 0 and not _gone.is_empty():
		return
	hidden_from = seat
	for g: Array in _aside:
		if is_instance_valid(g[0]):
			g[0].layers = g[1]
	_aside.clear()
	if seat >= 0:
		for n: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
			_aside.append([n, n.layers])
			n.layers = 1 << (OTHERS + seat)


## What a camera may draw: everything, but of those who have vanished only the one in this seat (-1: none of them).
static func eyes(seat := -1) -> int:
	var all := (1 << PRIVATE) - 1 | 0xff << OTHERS
	return all if seat < 0 else (all | 1 << (PRIVATE + seat)) & ~(1 << (OTHERS + seat))


func _process(dt: float) -> void:
	if _flash > 0.0:
		_flash = move_toward(_flash, 0.0, dt * 8.0)
		_overlay.albedo_color = Color(_flash_color, _flash * _flash * 0.4)


## state: "ground", "air", "climb", "hurt", "launched", "held", "limp", "dying" (an act of Death: it turns the whole body by itself), "dead"
func animate(dt: float, vel: Vector3, state: String, aim_pitch: float) -> void:
	_time += dt
	_squash_v += (-_squash * 260.0 - _squash_v * 17.0) * dt
	_squash = clampf(_squash + _squash_v * dt, -0.35, 0.35)
	if gait.fps > 0.0:
		_since += dt
		var due := clip != null and clip.jumps and clip.passes(clip_t, clip_t + _since * clip_rate) # Its next picture belongs to a blow and can't be late.
		if dt <= 0.0 or (not _at_once and not due and _since < 1.0 / gait.fps):
			return
		dt = _since
		_since = 0.0
		_at_once = false
	var local := vel * global_basis
	var speed := Vector2(vel.x, vel.z).length()
	turner.scale = Vector3(1.0 - _squash * 0.5, 1.0 + _squash, 1.0 - _squash * 0.5)
	if state == "launched" or state == "dead":
		_tumble += dt * clampf(vel.length() * 0.55, 3.0, 15.0)
		turner.basis = Basis(Vector3.RIGHT, _tumble).scaled(turner.scale)
		turner.position = Vector3(0, height * 0.5, 0) - turner.basis * Vector3(0, height * 0.5, 0)
	elif state == "limp":
		_tumble = 0.0
		turner.basis = Basis(limp_turn).scaled(turner.scale)
		turner.position = Vector3(0, limp_high, 0) - turner.basis * Vector3(0, height * 0.5, 0)
	elif state == "dying":
		_tumble = 0.0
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
		"air":
			_air(pose, vel.y)
			pose.merge(hang, true)
		"climb": _climb(pose, vel.y, dt)
		"hurt": pose.merge({"spine": Vector3(-24, 14, 0), "chest": Vector3(-14, 0, 0), "head": Vector3(-26, 10, 0), "arm_l": Vector3(20, 52, 0),
			"arm_r": Vector3(8, 58, 0), "fore_l": Vector3(50, 0, 0), "fore_r": Vector3(42, 0, 0)}, true)
		"launched", "dead": _flail(pose)
		"held": _flail(pose)
		"limp": pose.merge(limp_pose, true)
	var blend := 38.0 if (gait.crisp or gait.kind in ["flow", "skip", "swagger"]) and state == "ground" and speed > 0.6 else 16.0 # Any slower and the steps lose half their swing.
	if clip:
		clip_t += dt * clip_rate
		if clip_t > clip.length and not clip.loop:
			clip = null
		else:
			clip.sample(clip_t, stance, pose)
			blend = 55.0
			if clip.aims and state != "limp":
				var lean := rad_to_deg(aim_pitch)
				pose.chest = pose.chest + Vector3(-lean * 0.45, 0, 0)
				pose.arm_l = pose.arm_l + Vector3(lean * 0.55, 0, 0)
				pose.arm_r = pose.arm_r + Vector3(lean * 0.55, 0, 0)
	for j: String in ["jaw", "two_l", "two_r", "hand_l", "hand_r"]: # Nobody stands about with their mouth open.
		if now.has(j) and not pose.has(j):
			pose[j] = Vector3.ZERO
	var k := 1.0 if clip and clip.jumps else 1.0 - exp(-dt * blend)
	for j: String in pose:
		now[j] = (now.get(j, pose[j]) as Vector3).lerp(pose[j], k)
	poser.apply(now)
	posed.emit(dt)


## Hand over hand, the foot of the other side with it.
func _climb(p: Dictionary, up: float, dt: float) -> void:
	phase = fposmod(phase + up * dt / (1.2 * height / 1.8) * TAU, TAU)
	var s := sin(phase)
	var c := cos(phase) * clampf(absf(up) / 3.0, 0.0, 1.0)
	p.merge({"hips_at": Vector3(0.03 * s, 0.02 * absf(s), 0.05), "hips": Vector3(6, 0, 5.0 * s), "spine": Vector3(4, 0, -4.0 * s), "chest": Vector3(0, 6.0 * s, 0), "head": Vector3(-16.0 * signf(up + 0.1), 0, 0),
		"arm_l": Vector3(122.0 + 34.0 * s, 8, 0), "arm_r": Vector3(122.0 - 34.0 * s, 8, 0), "fore_l": Vector3(62.0 - 42.0 * s, 0, 0), "fore_r": Vector3(62.0 + 42.0 * s, 0, 0),
		"hand_l": Vector3.ZERO, "hand_r": Vector3.ZERO, "fist_l": Vector3(0.85, 0, 0), "fist_r": Vector3(0.85, 0, 0),
		"leg_l": Vector3(44.0 - 30.0 * s, 9, 8), "leg_r": Vector3(44.0 + 30.0 * s, 9, 8), "shin_l": Vector3(66.0 - 38.0 * s + 10.0 * c, 0, 0), "shin_r": Vector3(66.0 + 38.0 * s - 10.0 * c, 0, 0),
		"foot_l": Vector3(-8, 0, 0), "foot_r": Vector3(-8, 0, 0)}, true)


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
			p.hips_at += Vector3(0, g.high + sin(_time * 2.0) * 0.05, 0)
			p.hips += Vector3(run * 26.0 * signf(-local.z), 0, -local.x * 2.0)
			p.leg_l = Vector3(8.0 - run * 26.0, 4, 0)
			p.leg_r = Vector3(-4.0 - run * 34.0, 4, 0)
			p.shin_l = Vector3(20.0 + run * 24.0, 0, 0)
			p.shin_r = Vector3(34.0 + run * 24.0, 0, 0)
			p.foot_l = Vector3(35, 0, 0)
			p.foot_r = Vector3(35, 0, 0)
			if g.high > 0.2: # Really flying: the legs trail behind, close together, one knee a little more bent.
				p.hips.x = run * 26.0 * clampf(-local.z / 3.0, -0.6, 1.0)
				p.leg_l = Vector3(8.0 - run * 6.0, 2, 0)
				p.leg_r = Vector3(2.0 - run * 8.0, 2, 0)
				p.shin_l = Vector3(16.0 + run * 8.0 + breath * 2.0, 0, 0)
				p.shin_r = Vector3(30.0 + run * 14.0 - breath * 2.0, 0, 0)
			if g.poses:
				for j: String in ["leg_l", "leg_r", "shin_l", "shin_r"]:
					p[j] = (stance[j] as Vector3).lerp(p[j], minf(run * 3.0, 1.0))
		return
	var back := -1.0 if local.z > 0.35 * speed else 1.0
	phase = fmod(phase + speed * dt / (g.stride * height / 1.8) * TAU * back, TAU)
	if g.kind == "flow":
		_flow(p, minf(run, 1.0), local, back)
		return
	if g.kind == "skip":
		_skip(p, minf(run * 1.4, 1.0), local, back)
		return
	if g.kind == "swagger":
		_swagger(p, minf(run * 1.3, 1.0), local, back)
		return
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
			if g.get("drag", false): # That hand has hold of something behind him.
				p.arm_r = Vector3(-18.0 + s * 10.0 * w, 30, 0)
				p.fore_r = Vector3(14, 0, 0)
				return
			p.fore_r = Vector3(16.0 + maxf(c, 0.0) * 40.0, 0, 0)
			return
	var arm_w := w * (0.0 if g.arm <= 0.0 else 1.0)
	if arm_w > 0.0:
		p.arm_l = p.arm_l.lerp(Vector3(-s * g.arm + 6.0, g.spread, 0), arm_w)
		p.arm_r = p.arm_r.lerp(Vector3(s * g.arm + 6.0, g.spread, 0), arm_w)
		p.fore_l = p.fore_l.lerp(Vector3(g.elbow - s * 18.0, 0, 0), arm_w)
		p.fore_r = p.fore_r.lerp(Vector3(g.elbow + s * 18.0, 0, 0), arm_w)


## One leg through a whole run: [when, thigh, knee, foot]. It lands at 0, leaves the floor at 0.38 and swings through.
const RUN := [[0.0, 34.0, 18.0, -8.0], [0.1, 22.0, 36.0, -10.0], [0.24, -6.0, 24.0, 2.0], [0.38, -32.0, 16.0, 34.0], [0.5, -26.0, 62.0, 38.0], [0.64, 12.0, 108.0, 24.0],
	[0.78, 52.0, 92.0, 8.0], [0.9, 50.0, 40.0, -6.0]]


static func _leg(at: float, keys: Array = RUN) -> Vector3:
	at = fposmod(at, 1.0)
	var n := keys.size()
	var i := n - 1
	for k in n:
		if keys[k][0] > at:
			i = k - 1
			break
	var q := []
	for k in range(-1, 3): # Smooth through the keys, round and round.
		var e: Array = keys[posmod(i + k, n)]
		q.append([float(e[0]) + floorf(float(i + k) / n), Vector3(e[1], e[2], e[3])])
	return (q[1][1] as Vector3).cubic_interpolate_in_time(q[2][1], q[0][1], q[3][1], (at - q[1][0]) / (q[2][0] - q[1][0]), q[2][0] - q[1][0], q[0][0] - q[1][0], q[3][0] - q[1][0])


## Light on her feet: sinks as a foot lands and floats between steps, hips and shoulders turn against each other, and the arms
## follow a little late.
func _flow(p: Dictionary, w: float, local: Vector3, back: float) -> void:
	var g := gait
	var at := phase / TAU
	var l := _leg(at)
	var r := _leg(at + 0.5)
	p.leg_l = p.leg_l.lerp(Vector3(l.x * g.leg / 44.0, 3, 3), w)
	p.leg_r = p.leg_r.lerp(Vector3(r.x * g.leg / 44.0, 3, 3), w)
	p.shin_l = p.shin_l.lerp(Vector3(l.y * g.knee / 78.0, 0, 0), w)
	p.shin_r = p.shin_r.lerp(Vector3(r.y * g.knee / 78.0, 0, 0), w)
	p.foot_l = p.foot_l.lerp(Vector3(l.z, 0, 0), w)
	p.foot_r = p.foot_r.lerp(Vector3(r.z, 0, 0), w)
	var step := cos(phase) # 1 as the left foot lands, -1 as the right one does.
	var late := cos(phase - 0.45)
	var later := cos(phase - 0.95)
	var bounce := cos(2.0 * phase - 1.25) # 1 when she is lowest.
	p.hips_at = Vector3(-sin(phase) * 0.008 * g.sway, (0.012 - bounce) * g.lift, 0.0)
	p.hips = Vector3(g.lean * 0.35 * back, -step * g.twist - local.x * 2.0, sin(phase - 0.2) * g.sway - local.x * 1.2)
	p.spine = Vector3(g.lean * 0.65 * back + bounce * 2.0, late * g.twist * 1.1, -sin(phase - 0.35) * g.sway * 0.9)
	p.chest = Vector3(bounce * 2.5, late * g.twist * 0.9, -sin(phase - 0.5) * g.sway * 0.5)
	p.head = Vector3(-g.lean * 0.75 * back - bounce * 3.0 + g.head, -late * g.twist * 0.85, sin(phase - 0.6) * g.sway * 0.5)
	# The arm goes with the other leg. In front the elbow closes, behind it opens.
	p.arm_l = p.arm_l.lerp(Vector3(-late * g.arm + 4.0, g.spread + 4.0 * later, 0), w)
	p.arm_r = p.arm_r.lerp(Vector3(late * g.arm + 4.0, g.spread - 4.0 * later, 0), w)
	p.fore_l = p.fore_l.lerp(Vector3(g.elbow - later * 24.0, 0, 0), w)
	p.fore_r = p.fore_r.lerp(Vector3(g.elbow + later * 24.0, 0, 0), w)
	p.hand_l = Vector3(-later * 14.0 * w, 0, 0)
	p.hand_r = Vector3(later * 8.0 * w, 0, 0)
	p.fist_l = Vector3(lerpf(p.fist_l.x, 0.35, w), 0, 0)


## One leg through a long, heavy walk: the heel comes down on a straight leg at 0, the body rolls over it, the toes leave at 0.58.
const WALK := [[0.0, 36.0, 4.0, -22.0], [0.1, 27.0, 17.0, -2.0], [0.3, 2.0, 9.0, -2.0], [0.48, -24.0, 6.0, 8.0], [0.58, -30.0, 28.0, 32.0], [0.7, -8.0, 66.0, 26.0], [0.83, 28.0, 54.0, -4.0], [0.93, 41.0, 16.0, -20.0]]


## A big man with all the time in the world: chest out, the weight thrown onto each foot, and the shoulders rolling against the hips.
func _swagger(p: Dictionary, w: float, local: Vector3, back: float) -> void:
	var g := gait
	var at := phase / TAU
	var l := _leg(at, WALK)
	var r := _leg(at + 0.5, WALK)
	p.leg_l = p.leg_l.lerp(Vector3(l.x * g.leg / 44.0, 6, 11), w)
	p.leg_r = p.leg_r.lerp(Vector3(r.x * g.leg / 44.0, 6, 11), w)
	p.shin_l = p.shin_l.lerp(Vector3(l.y * g.knee / 66.0, 0, 0), w)
	p.shin_r = p.shin_r.lerp(Vector3(r.y * g.knee / 66.0, 0, 0), w)
	p.foot_l = p.foot_l.lerp(Vector3(l.z, 0, 0), w)
	p.foot_r = p.foot_r.lerp(Vector3(r.z, 0, 0), w)
	var step := cos(phase) # 1 as the left foot lands, -1 as the right one does.
	var over := sin(phase - 0.25) # 1 with all the weight on the left foot.
	var roll := cos(phase - 0.55) # The shoulders come a little after the hips.
	var drop := cos(2.0 * phase - 0.7) # 1 when he is lowest, just after a foot has come down.
	p.hips_at = Vector3(over * 0.011 * g.sway, -drop * g.lift, 0.0) * w
	p.hips = Vector3(g.lean * 0.3 * back, -step * g.twist * 0.8 - local.x * 1.5, over * g.sway * 0.7 - local.x * 0.8) * w
	p.spine = p.spine + Vector3(g.lean * 0.7 * back + drop * 1.8, roll * g.twist * 0.9, -over * g.sway * 0.9) * w
	p.chest = p.chest * Vector3(1, 1.0 - w, 1) + Vector3(-g.puff + drop * 2.2, roll * g.twist * 1.1, -over * g.sway * 0.9) * w
	p.head = p.head * Vector3(1, 1.0 - w, 1) + Vector3(g.puff * 0.7 - drop * 2.0 + g.head, -roll * g.twist * 1.0, over * g.sway * 0.8) * w
	p.arm_l += Vector3(roll * g.arm, g.spread + over * 2.5 - drop * 1.5, 0) * w
	p.arm_r += Vector3(-roll * g.arm, g.spread - over * 2.5 - drop * 1.5, 0) * w


## One leg through a skip: it steps at 0, sinks, hops off the same foot at 0.2 and lands on it again at 0.38, stays behind, then
## swings up in front, knee high, while the other one hops at 0.7.
const SKIP := [[0.0, 24.0, 10.0, -8.0], [0.1, 10.0, 30.0, -8.0], [0.2, -12.0, 8.0, 40.0], [0.29, -14.0, 14.0, 46.0], [0.38, -14.0, 14.0, 8.0], [0.5, -34.0, 24.0, 34.0], [0.6, 10.0, 88.0, 40.0],
	[0.7, 70.0, 98.0, 44.0], [0.8, 74.0, 84.0, 44.0], [0.9, 48.0, 38.0, 20.0]]
## How high the hips are on the way from one step to the next: [when, height, nothing, nothing]
const SKIP_UP := [[0.0, -0.22, 0.0, 0.0], [0.2, -0.35, 0.0, 0.0], [0.4, 0.3, 0.0, 0.0], [0.57, 1.0, 0.0, 0.0], [0.76, 0.0, 0.0, 0.0], [0.88, -0.12, 0.0, 0.0]]


## Skipping along: a step and a hop, one knee high and the toes pointed, arms out and swinging, the head rocking with it.
func _skip(p: Dictionary, w: float, local: Vector3, back: float) -> void:
	var g := gait
	var at := phase / TAU
	var l := _leg(at, SKIP)
	var r := _leg(at + 0.5, SKIP)
	p.leg_l = p.leg_l.lerp(Vector3(l.x, 3, 2), w)
	p.leg_r = p.leg_r.lerp(Vector3(r.x, 3, 2), w)
	p.shin_l = p.shin_l.lerp(Vector3(l.y, 0, 0), w)
	p.shin_r = p.shin_r.lerp(Vector3(r.y, 0, 0), w)
	p.foot_l = p.foot_l.lerp(Vector3(l.z, 0, 0), w)
	p.foot_r = p.foot_r.lerp(Vector3(r.z, 0, 0), w)
	var up := _leg(at * 2.0, SKIP_UP).x
	var side := cos(phase - 1.75) # 1 while she hops on the left foot with the right knee up, -1 the other way round.
	var late := cos(phase - 2.15)
	p.hips_at = Vector3(side * 0.012 * g.sway, up * g.lift * w, 0.0)
	p.hips = Vector3(g.lean * 0.4 * back - up * 2.0, side * g.twist * 0.8 - local.x * 2.0, -side * g.sway * 0.7 - local.x * 1.2)
	p.spine = Vector3(g.lean * 0.6 * back - up * 3.0, -late * g.twist * 0.9, side * g.sway * 0.8)
	p.chest = Vector3(-2.0 - up * 3.0, -late * g.twist, late * g.sway * 0.5)
	p.head = Vector3(-4.0 + up * 3.0 + g.head, late * g.twist * 0.9, late * g.sway * 1.3)
	# The arm across from the high knee floats forward and up, the other one back.
	p.arm_l = p.arm_l.lerp(Vector3(late * g.arm + 6.0, g.spread + up * 9.0, 0), w)
	p.arm_r = p.arm_r.lerp(Vector3(-late * g.arm + 6.0, g.spread + up * 9.0, 0), w)
	p.fore_l = p.fore_l.lerp(Vector3(g.elbow + late * 12.0, 0, 0), w)
	p.fore_r = p.fore_r.lerp(Vector3(g.elbow - late * 12.0, 0, 0), w)
	p.hand_l = Vector3((-24.0 + up * 14.0) * w, 0, 0) # Wrists loose, palms down.
	p.fist_l = Vector3(lerpf(p.fist_l.x, 0.1, w), 0, 0)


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
	if gait.kind == "float" and gait.high > 0.2: # Up there already: no dip as she leaves the floor.
		p.hips_at += Vector3(0, gait.high, 0)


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


## A plain capsule with a block that shows which way it faces.
static func _capsule(def: FighterDef) -> Node3D:
	var root := Node3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = def.color.darkened(0.15)
	paint.roughness = 0.7
	var pill := CapsuleMesh.new()
	pill.height = def.height
	pill.radius = minf(def.radius * 0.85, def.height * 0.4)
	pill.material = paint
	var trunk := MeshInstance3D.new()
	trunk.mesh = pill
	trunk.position.y = def.height * 0.5
	root.add_child(trunk)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("25262b")
	dark.roughness = 0.5
	var block := BoxMesh.new()
	block.size = Vector3(pill.radius * 1.1, def.height * 0.08, pill.radius * 0.5)
	block.material = dark
	var front := MeshInstance3D.new()
	front.mesh = block
	front.position = Vector3(0, def.height * 0.76, pill.radius * 0.85)
	root.add_child(front)
	return root


## Until a fighter's own model exists, any finished body stands in.
static func _stand_in() -> String:
	for id: String in ["jotaro", "cruelty", "master_chief", "miku"]:
		if ResourceLoader.exists("res://assets/fighters/%s.glb" % id):
			return "res://assets/fighters/%s.glb" % id
	return ""


## Leaves a fading picture of the whole body where it is now.
func ghost(fx: Node3D, color: Color, secs := 0.24) -> void:
	if model == null or not leaves_ghosts or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var p := _double(fx)
	var g: Node3D = p.g
	var mat: StandardMaterial3D = p.mat
	mat.albedo_color = Color(color, 0.2)
	g.global_transform = model.global_transform
	g.reset_physics_interpolation()
	var t := g.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, secs)
	t.tween_callback(func() -> void:
		if p.old:
			g.queue_free()
		else:
			p.busy = false
			g.get_parent().remove_child.call_deferred(g)) # A match with many of them still in it would take long to clear away.


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for p in _doubles:
			if is_instance_valid(p.g) and not p.g.is_inside_tree():
				p.g.free()


var _doubles: Array[Dictionary] = [] ## The ones ghost() has made: copying a whole body takes long, putting a copy into the same pose doesn't.


## A copy of the body the way it is now, that nobody uses. {g, mat, all: what the body was made of,
## from, to: what is a copy of what, busy, old: no longer like the body}
func _double(fx: Node3D) -> Dictionary:
	var parts := model.find_children("*", "", true, false)
	for i in range(_doubles.size() - 1, -1, -1):
		var p := _doubles[i]
		if not is_instance_valid(p.g):
			_doubles.remove_at(i)
		elif p.model != model or p.all != parts: # Something was put on the body or taken off it since.
			p.old = true
			if not p.busy:
				p.g.queue_free()
			_doubles.remove_at(i)
	for p in _doubles:
		if not p.busy and p.g.get_parent() == null:
			p.busy = true
			_repeat_pose(p)
			fx.add_child(p.g)
			return p
	var g := model.duplicate(0) as Node3D
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var copies := g.find_children("*", "", true, false)
	for n in copies:
		if n is MeshInstance3D:
			n.material_override = mat
			n.material_overlay = null
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif n is VisualInstance3D or n is AudioStreamPlayer3D: # Lights, sparks and noises belong to the real one.
			if n is VisualInstance3D:
				n.visible = false
			else:
				n.stream = null
	var mine := parts.filter(func(n: Node) -> bool: return not n is PhysicalBoneSimulator3D) # The skeleton makes that one itself; it isn't copied.
	fx.add_child(g)
	var made := {"g": g, "mat": mat, "model": model, "all": parts, "from": mine, "to": copies, "busy": true, "old": copies.size() != mine.size()}
	if not made.old:
		_doubles.append(made)
	return made


func _repeat_pose(p: Dictionary) -> void:
	var from: Array = p.from
	var to: Array = p.to
	for i in from.size():
		var a: Node = from[i]
		var b: Node = to[i]
		if a is MeshInstance3D:
			b.transform = a.transform
			b.visible = a.visible
			b.layers = a.layers
			b.transparency = a.transparency
			if b.mesh != a.mesh:
				b.mesh = a.mesh
			for k in a.get_blend_shape_count():
				b.set_blend_shape_value(k, a.get_blend_shape_value(k))
		elif a is VisualInstance3D or not a is Node3D:
			continue
		else:
			b.transform = a.transform
			b.visible = a.visible
			if a is Skeleton3D:
				for k in a.get_bone_count():
					b.set_bone_pose(k, a.get_bone_pose(k))
