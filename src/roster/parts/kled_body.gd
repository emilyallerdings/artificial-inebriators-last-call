class_name KledBody
extends Body
## Kled and Skaarl. They came with a skeleton and animations of their own, so nothing here is posed by angles: moves play a piece of one of
## those (act()). Without her he stands on his own feet: his upper body goes on with the same animations, and his legs, which only ever sat in
## a saddle, are worked out here.

## A piece of an animation, played in so many seconds.
class Act extends Clip:
	var anim := ""
	var begin := 0.0
	var end := 1.0


const HIP := 0.45 ## How high his hips are when he stands, in the size of the model.
const TALL := 1.2 ## How much larger he is on foot, so that one can still see him.
const LEGS := ["L_Hip", "L_KneeUpper", "L_KneeLower", "L_Foot", "R_Hip", "R_KneeUpper", "R_KneeLower", "R_Foot"]
const LOOPS := ["Idle0", "Run_Base", "Run_Fast", "RunHaste", "Spell4"]

var on_foot := false
var grown := 1.0 ## How large he is meant to be on foot, whatever the size of the fighter does.
var sk: Skeleton3D
var player: AnimationPlayer
var skaarl: MeshInstance3D
var jug: Node3D ## In his left hand while he drinks.
var sip := 0.0 ## How far it is at his mouth, 0-1.
var _playing := ""
var _fresh := false
var _in_state := 0.0
var _state := ""
var _stand := {} ## Bone -> its place when he stands, seen from the model.
var _bones := {}


static func act(anim: String, secs: float, begin: float, end: float) -> Act:
	var a := Act.new()
	a.anim = anim
	a.length = secs
	a.begin = begin
	a.end = end
	return a


func setup(def: FighterDef, _path := "") -> void:
	add_child(turner)
	model = (load("res://assets/fighters/kled.glb") as PackedScene).instantiate()
	turner.add_child(model)
	model.rotation.y = PI
	height = def.height
	stance = STANCE.duplicate()
	gait = GAIT.duplicate()
	gait.merge(def.gait, true)
	sk = _skeleton(model)
	player = model.find_children("*", "AnimationPlayer", true, false)[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	skaarl = sk.get_node("Skaarl")
	for a: String in LOOPS:
		player.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	# In the middle of being knocked out he stands about for a moment: that is how he stands.
	player.play("Death")
	player.seek(1.24, true)
	for b: String in ["Root", "Pelvis"] + LEGS:
		_bones[b] = sk.find_bone(b)
		_stand[b] = sk.get_bone_global_pose(_bones[b])
	player.play("Idle0")
	player.seek(randf() * 6.0, true)
	_playing = "Idle0"
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_overlay.albedo_color = Color(1, 1, 1, 0)
	dress(model)


func play(c: Clip, rate := 1.0) -> void:
	super(c, rate)
	_fresh = true


func idle_act() -> void:
	play([act("Idle2", 7.4, 0.0, 7.4), act("Laugh", 4.3, 0.0, 4.3), act("Taunt", 4.4, 0.0, 4.4), act("Idle_In", 1.33, 0.0, 1.33)].pick_random())


## Somewhere on them, seen from between their feet: left, up, ahead.
func point(at: Vector3) -> Vector3:
	return model.global_transform * at


func bone(name_: String) -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(name_)).origin


func animate(dt: float, vel: Vector3, state: String, aim_pitch: float) -> void:
	super(dt, vel, state, aim_pitch)
	_in_state = _in_state + dt if state == _state else 0.0
	_state = state
	skaarl.visible = not on_foot
	model.scale = Vector3.ONE * (TALL * grown / maxf(scale.y, 0.05) if on_foot else 1.0)
	if on_foot and turner.position != Vector3.ZERO and state in ["launched", "dead"]: # Turns over round his own middle, not hers.
		var mid := 0.62 * TALL * grown / maxf(scale.y, 0.05)
		turner.position = Vector3(0, mid, 0) - turner.basis * Vector3(0, mid, 0)
	if dt <= 0.0:
		return
	var speed := Vector2(vel.x, vel.z).length()
	if clip and state not in ["limp", "launched", "dead"]:
		var a: Act = clip if clip is Act else act("Spell3", clip.length, 0.32, 0.62) # What everybody does, like getting out of the way: a leap.
		if _fresh:
			player.play(a.anim, 0.06)
			player.seek(a.begin)
			_playing = ""
			_fresh = false
		player.advance(dt * clip_rate * (a.end - a.begin) / maxf(clip.length, 0.01))
	else:
		var back := -1.0 if (vel * global_basis).z > 0.35 * speed else 1.0
		match state:
			"ground":
				if speed < 0.6:
					_go("Idle0", dt)
				elif speed < 6.5 or on_foot:
					_go("Run_Base", dt * clampf(speed / 4.2, 0.6, 2.4) * back)
				else:
					_go("Run_Fast", dt * clampf(speed / 7.5, 0.8, 1.9) * back)
			"air": _hold("Spell3", 0.4 if vel.y > 0.0 else 0.62, 0.55 if vel.y > 0.0 else 0.84, dt)
			"climb": _go("Run_Base", dt * vel.y / 3.0)
			"hurt": _hold("Idle_In", 0.08, 0.5, dt * 1.4)
			"launched", "dead", "held": _go("RunHaste", dt * 1.7)
			_: _go("Idle0", dt)
	if on_foot:
		_walk(speed, vel, state, dt)
	if sip > 0.0 and jug:
		_drink()


## Bends his left arm until the jug is at his mouth.
func _drink() -> void:
	var head := sk.get_bone_global_pose(sk.find_bone("Head")).origin
	var goal := head + Vector3(0.1, 0.02, 0.3)
	var a := sk.find_bone("L_Shoulder")
	var b := sk.find_bone("L_Elbow")
	var c := sk.find_bone("L_Hand")
	var from := sk.get_bone_global_pose(a).origin
	var upper := from.distance_to(sk.get_bone_global_pose(b).origin)
	var lower := sk.get_bone_global_pose(b).origin.distance_to(sk.get_bone_global_pose(c).origin)
	goal = sk.get_bone_global_pose(c).origin.lerp(goal, sip)
	var way := goal - from
	var far := clampf(way.length(), 0.02, (upper + lower) * 0.995)
	way = way.normalized()
	var along := (upper * upper - lower * lower + far * far) / (2.0 * far)
	var out := Vector3(1.0, -0.6, 0.0)
	out = (out - way * out.dot(way)).normalized()
	var elbow := from + way * along + out * sqrt(maxf(upper * upper - along * along, 0.0))
	_point_at(a, b, elbow)
	_point_at(b, c, from + way * far)
	var hand := sk.global_transform * sk.get_bone_global_pose(c)
	var up := (Vector3.UP * (1.0 - sip) + (sk.global_basis * Vector3(-0.1, -0.35, -1.0)).normalized() * sip).normalized() # Bottom up.
	var side := up.cross(sk.global_basis.x.normalized()).normalized()
	jug.global_transform = Transform3D(Basis(up.cross(side), up, side).scaled(Vector3.ONE * sk.global_basis.get_scale().y * 1.25), hand.origin)


## Turns a bone until the next one along the arm lies in this direction, seen from the skeleton.
func _point_at(bone_: int, next: int, to: Vector3) -> void:
	var g := sk.get_bone_global_pose(bone_)
	var have := (sk.get_bone_global_pose(next).origin - g.origin).normalized()
	var want := (to - g.origin).normalized()
	var turned := Basis(Quaternion(have, want)) * g.basis
	sk.set_bone_pose_rotation(bone_, (sk.get_bone_global_pose(sk.get_bone_parent(bone_)).basis.inverse() * turned).get_rotation_quaternion())


func _go(anim: String, dt: float) -> void:
	if _playing != anim:
		player.play(anim, 0.14)
		_playing = anim
	player.advance(dt)


## From one moment of an animation to another, and stays there.
func _hold(anim: String, from: float, to: float, dt: float) -> void:
	var key := "%s%.2f" % [anim, from]
	if _playing != key:
		player.play(anim, 0.1)
		player.seek(from)
		_playing = key
	player.advance(minf(dt, maxf(to - player.current_animation_position, 0.0)) if player.current_animation == anim else 0.0)


## His own two legs, over whatever the animation did with them.
func _walk(speed: float, vel: Vector3, state: String, dt: float) -> void:
	var run := clampf(speed / 6.0, 0.0, 1.0) if state == "ground" else 0.0
	var way := -1.0 if (vel * global_basis).z > 0.35 * speed else 1.0
	phase = fposmod(phase + speed * dt / 1.7 * TAU * way, TAU)
	var s := sin(phase)
	var c := cos(phase)
	var lean := 16.0 * run * way
	var hips := HIP + 0.05 * absf(c) * run - 0.02 * run
	var left := [s * 52.0 * run, (maxf(c, 0.0) * 82.0 + 8.0) * run]
	var right := [-s * 52.0 * run, (maxf(-c, 0.0) * 82.0 + 8.0) * run]
	if state != "ground": # Kicks about in the air.
		var k := sin(_time * 15.0) if state in ["launched", "dead", "held"] else 0.3
		left = [30.0 + 26.0 * k, 55.0]
		right = [8.0 - 26.0 * k, 40.0]
	var turn := Basis(Vector3.RIGHT, deg_to_rad(lean))
	var stand: Transform3D = _stand.Root
	sk.set_bone_pose_position(_bones.Root, Vector3(0, hips, 0))
	sk.set_bone_pose_rotation(_bones.Root, (turn * stand.basis).get_rotation_quaternion())
	var root := Transform3D(turn * stand.basis, Vector3(0, hips, 0))
	var pelvis := root * (stand.affine_inverse() * (_stand.Pelvis as Transform3D))
	_put("Pelvis", root, pelvis.basis)
	for i in 2:
		var side: String = ["L_", "R_"][i]
		var a: Array = [left, right][i]
		var over := pelvis
		for j: Array in [["Hip", -a[0]], ["KneeUpper", -a[0] + a[1] * 0.5], ["KneeLower", -a[0] + a[1]], ["Foot", -a[0] * 0.4 + a[1] * 0.75]]:
			var b := side + str(j[0])
			var g := Basis(Vector3.RIGHT, deg_to_rad(j[1])) * (_stand[b] as Transform3D).basis
			_put(b, over, g)
			over = over * sk.get_bone_pose(_bones[b])


## Turns a bone so that it stands like this, seen from the model.
func _put(b: String, over: Transform3D, want: Basis) -> void:
	sk.set_bone_pose_rotation(_bones[b], (over.basis.inverse() * want).get_rotation_quaternion())


# --- Skaarl by herself -----------------------------------------------------------------------------------------------

## She runs off without him, or comes back to him. Only looks.
static func lizard(f: Fighter, way: Vector3, coming: bool, secs: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var her := (load("res://assets/fighters/kled.glb") as PackedScene).instantiate() as Node3D
	var skeleton := _skeleton(her)
	skeleton.get_node("Kled").queue_free()
	var mesh: MeshInstance3D = skeleton.get_node("Skaarl")
	mesh.layers = 2
	mesh.set_surface_override_material(0, (f.body as KledBody).skaarl.get_surface_override_material(0))
	f.arena.fx.add_child(her)
	var anims: AnimationPlayer = her.find_children("*", "AnimationPlayer", true, false)[0]
	anims.get_animation("Run_Fast").loop_mode = Animation.LOOP_LINEAR
	anims.play("Run_Fast", -1, 1.9)
	way = (way * Vector3(1, 0, 1)).normalized() if (way * Vector3(1, 0, 1)).length() > 0.1 else Vector3.BACK
	var from := f.global_position
	var far := 13.0 * secs
	var run := func(x: float) -> void:
		if not is_instance_valid(f) or not is_instance_valid(her) or not her.is_inside_tree():
			return
		var at := f.global_position - way * far * (1.0 - x) if coming else from + way * far * x
		var under := f.arena.ray(at + Vector3.UP * 1.6, at + Vector3.DOWN * 5.0)
		if not under.is_empty():
			at.y = under.position.y
		her.global_position = at
		her.rotation.y = atan2(way.x, way.z)
		mesh.transparency = smoothstep(0.75, 0.0, x) if coming else smoothstep(0.55, 1.0, x)
		if Engine.get_process_frames() % 7 == 0:
			f.arena.fx.dust(at, 3, -way)
	run.call(0.0)
	her.reset_physics_interpolation()
	var t := her.create_tween()
	t.tween_method(run, 0.0, 1.0, secs)
	t.tween_callback(her.queue_free)
