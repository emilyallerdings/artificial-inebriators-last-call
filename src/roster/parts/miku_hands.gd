extends "res://src/roster/parts/long_gun.gd"
## Miku's right hand. During `shout` it holds a microphone to her mouth; during `polka` it twirls the leek; during `beam` both hands
## hold a ball of light and push it out. Goes by the clip the
## body plays, so she has her leek back however a move ends.

const LIPS := Vector3(0, 1.405, 0.085) ## Of the model at rest.
const TURNS := 2.6 ## Of the leek, a second.
const MIC := 0.42

## The song (sfx/miku/beam): she starts to sing "beam" here, and holds it this long.
const FIRES := 5.2
const BEAM := 4.0
const FAR := 40.0

var shout: Clip
var polka: Clip
var beam: Clip
var ball: Node3D
var leek: Node3D ## The one she always carries.
var twirled: Node3D
var mic: Node3D

var _head := -1


static func give(f_: Fighter, body_: Body, shout_: Clip, polka_: Clip, leek_: Node3D, twirled_: Node3D, mic_: Node3D, beam_: Clip) -> SkeletonModifier3D:
	var g: SkeletonModifier3D = new()
	g.f = f_
	g.body = body_
	g.shout = shout_
	g.polka = polka_
	g.leek = leek_
	g.twirled = twirled_
	g.mic = mic_
	g.beam = beam_
	g.ball = _light_ball()
	g.ball.visible = false
	body_.poser.sk.add_child(g.ball)
	var sk := body_.poser.sk
	for j: String in ["upper_arm", "forearm", "hand"]:
		for s: String in ["L", "R"]:
			g._bones[j + s] = body_.poser._find("DEF-%s.%s" % [j, s])
	g._head = body_.poser._find("DEF-head")
	for n: Node3D in [twirled_, mic_]:
		n.visible = false
		body_.dress(n)
		sk.add_child(n)
	sk.add_child(g)
	return g


func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(leek):
		return
	mic.visible = body.clip == shout
	twirled.visible = body.clip == polka
	ball.visible = body.clip == beam and body.clip_t > 0.2 and body.clip_t < FIRES + BEAM
	leek.visible = not (mic.visible or twirled.visible or body.clip == beam)
	if leek.visible:
		return
	var t := body.clip_t
	if t < 0.05 or t > body.clip.length - 0.09: # The hand is still on its way: nothing hangs in the air.
		mic.visible = false
		twirled.visible = false
		leek.visible = true
	var on := clampf(minf(t / 0.11, (body.clip.length - 0.01 - t) / 0.13), 0.0, 1.0)
	if body.clip == beam:
		_push(sk, t, on)
		return
	if body.clip == shout:
		_sing(sk, on)
	else:
		_twirl(sk, t, on)


func _sing(sk: Skeleton3D, on: float) -> void:
	var head := sk.get_bone_global_pose(_head) * sk.get_bone_global_rest(_head).affine_inverse()
	var stem := (head.basis * Vector3(0.42, 0.7, -0.3)).normalized() # From the fist up to her mouth.
	var top := head * (LIPS + Vector3(-0.012, -0.012, 0.055))
	var palm := head.basis.x
	palm = (palm - stem * palm.dot(stem)).normalized()
	var foot := top - stem * 0.32 * MIC
	_reach(sk, "R", foot + stem * 0.05 + palm * 0.012 + palm.cross(stem) * 0.022, Basis(palm.cross(stem), palm, stem), Vector3(-0.9, -0.7, 0.1), on)
	mic.transform = Transform3D(Basis.looking_at(-stem, palm).scaled(Vector3.ONE * MIC), foot)


## Round and round in the fingers of a raised hand, beside her, where it can be seen from behind too.
func _twirl(sk: Skeleton3D, t: float, on: float) -> void:
	var axis := Vector3(-0.15, 0.25, 1.0).normalized()
	var turned := t * TAU * TURNS
	var side := Vector3.UP.cross(axis).normalized()
	var up := axis.cross(side)
	var at := sk.get_bone_global_pose(_bones.upper_armR).origin + Vector3(-0.17, 0.05, 0.27) + (side * cos(turned) + up * sin(turned)) * 0.025
	var palm := side.rotated(axis, 0.35 * sin(turned))
	_reach(sk, "R", at, Basis(axis, palm, axis.cross(palm)), Vector3(-0.6, -1.0, 0.0), on)
	var way := side * cos(turned) + up * sin(turned)
	twirled.transform = Transform3D(Basis.looking_at(-way, axis).scaled(Vector3.ONE * 0.8), at + axis * 0.03 - way * 0.12)


## Between her palms, in front of her: drawn in to the hip while it grows, then out at arm's length. x: 0 held, 1 let go.
func _middle(sk: Skeleton3D, x: float, t: float) -> Vector3:
	var chest := (sk.get_bone_global_pose(_bones.upper_armL).origin + sk.get_bone_global_pose(_bones.upper_armR).origin) * 0.5
	var aimed := Basis(Vector3.RIGHT, -(f.intent.pitch if is_instance_valid(f) else 0.0) * x)
	var late := smoothstep(FIRES - 0.6, FIRES - 0.15, t)
	return chest + aimed * Vector3(0, -0.12, 0.25).lerp(Vector3(-0.1, -0.2, 0.17), late).lerp(Vector3(0, 0.0, 0.33), x)


func _push(sk: Skeleton3D, t: float, on: float) -> void:
	var x := smoothstep(FIRES - 0.07, FIRES + 0.03, t)
	var at := _middle(sk, x, t)
	var grown := clampf(t / FIRES, 0.0, 1.0)
	var beat := exp(-fmod(t, 0.3125) * 9.0)
	var r := lerpf(0.03, 0.12, grown) * (1.0 + 0.25 * beat)
	ball.transform = Transform3D(Basis.from_scale(Vector3.ONE * lerpf(r, 0.2 + 0.03 * sin(t * 50.0), x)), at + Vector3(0, 0, 0.1 * x))
	var gap := lerpf(maxf(0.05, r * 0.8), 0.05, x)
	for side: String in ["L", "R"]:
		var out := 1.0 if side == "L" else -1.0
		var tremble := Vector3(sin(t * 61.0 + out), cos(t * 53.0), 0.0) * 0.004 * (grown + x)
		# Held: palms face each other round the light. Let go: palms at the enemy, fingers up and apart.
		var palm := Vector3(-out, 0.0, 0.0).lerp(Vector3(-out * 0.25, 0.0, 1.0), x).normalized()
		var fingers := Vector3(0.0, 0.45, 1.0).lerp(Vector3(out * 0.35, 1.0, 0.1), x)
		fingers = (fingers - palm * fingers.dot(palm)).normalized()
		_reach(sk, side, at + Vector3(out * gap, -0.02 * x, 0.0) + tremble, Basis(fingers, palm, fingers.cross(palm) * -out), Vector3(out * 0.8, -1.0, -0.1), on)


static func _light_ball() -> Node3D:
	var n := Node3D.new()
	for l: Array in [[1.0, Color(0.2, 0.85, 0.82, 0.45)], [0.7, Color(0.55, 1.0, 0.97, 0.8)], [0.45, Color(1.0, 1.0, 1.0, 1.0)]]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = l[1]
		m.render_priority = n.get_child_count()
		var s := SphereMesh.new()
		s.radius = l[0]
		s.height = l[0] * 2.0
		s.material = m
		var i := MeshInstance3D.new()
		i.mesh = s
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(i)
	return n


## Where the light is, in the world.
func light() -> Vector3:
	var sk := body.poser.sk
	var t := body.clip_t if body.clip == beam else 0.0
	return sk.global_transform * _middle(sk, smoothstep(FIRES - 0.07, FIRES + 0.03, t), t)


## In front of the microphone, in the world.
func voice_from() -> Vector3:
	var sk := body.poser.sk
	return sk.global_transform * (sk.get_bone_global_pose(_head) * sk.get_bone_global_rest(_head).affine_inverse() * (LIPS + Vector3(0, 0, 0.15)))
