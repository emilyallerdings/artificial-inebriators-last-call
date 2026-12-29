extends "res://src/roster/parts/long_gun.gd"
## Everything the 360 noscoper holds. A machine pistol in each hand, unless a move wants something else there: the sniper rifle (1), the M16
## with its launcher (5), a tomahawk (2), a can (4), a radio or a remote control (3), or the lightning gun once a crate had one in it.
## Which one it is and how the hands move is read off the move that runs, so it is the same on every machine and nothing stays behind.

const Arsenal := preload("res://src/roster/parts/arsenal.gd")
const KNOB := Vector3(-0.078, 0.048, 0.002)
const BACK := 0.1 ## How far the bolt slides.
const BIG := 1.2 ## The machine pistols are small.

var zoom := 1.5 ## When the sniper rifle goes off, on the clock of its move.
var draw := 1.0 ## When the launcher does.
var sniper: Node3D
var m16: Node3D
var wonder: Node3D
var pistols := {} ## "R", "L"
var kick := {"R": 0.0, "L": 0.0}
var bolt: Array[Node3D] = [] ## Lever and knob.
var can: Node3D
var radio: Node3D
var remote: Node3D
var hawk: Node3D

var _rest: Array[Vector3] = []
var _out := {"R": 0.0, "L": 0.0}
var _high := 0.0
var _busy := 0.0 ## Both hands on the remote control.
var _shoulder := Vector3.ZERO


## Like LongGun.hold(), which can only make the plain kind.
func put_on(f_: Fighter, body_: Body) -> void:
	f = f_
	body = body_
	for j: String in ["upper_arm", "forearm", "hand"]:
		for s: String in ["L", "R"]:
			_bones[j + s] = body.poser._find("DEF-%s.%s" % [j, s])
	pistols = {"R": Arsenal.scorpion(), "L": Arsenal.scorpion()}
	for n: Node3D in [sniper, m16, wonder, pistols.R, pistols.L]:
		body.dress(n)
		body.poser.sk.add_child(n)
	body.poser.sk.add_child(self)
	piece = sniper
	for n: Node3D in bolt:
		_rest.append(n.position)
	free_left = []


## The end of a barrel in the world: "R" or "L" for the pistols, "gun" for whatever he has at his shoulder.
func muzzle(what: String) -> Vector3:
	var sk := body.poser.sk
	if what == "gun":
		return sk.global_transform * (piece.transform * {m16: Arsenal.TUBE_TIP, wonder: Arsenal.WONDER_TIP}.get(piece, Vector3(0, 0.12, 1.25)))
	return sk.global_transform * (_pistol(sk, what, 1.0) * Arsenal.SCORPION_TIP)


func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or not is_instance_valid(f):
		return
	if f.empty_handed:
		for n: Node3D in [sniper, m16, wonder, can, hawk, radio, remote, pistols.R, pistols.L]:
			n.visible = false
		return
	var cast := f.cast
	var slot := cast.slot if cast else -1
	var t := cast.t if cast else 0.0
	var calls: String = cast.data.get("hands", "radio") if slot == 3 else "" # "radio", "remote", "sentry"
	var has_wonder: bool = f.mem.get("wonder", 0) > 0
	# What is out.
	var gun: Node3D = null
	if slot == 1:
		gun = sniper
	elif slot == 5 and t > 0.16:
		gun = m16
	elif has_wonder and slot in [-1, 0]:
		gun = wonder
	for n: Node3D in [sniper, m16, wonder]:
		n.visible = n == gun
	can.visible = slot == 4 and t > 0.03 and t < 0.41
	hawk.visible = slot == 2 and t < 0.17
	radio.visible = calls == "radio" and t > 0.05 and t < 0.6
	remote.visible = calls == "remote" and t > 0.15
	for side: String in ["R", "L"]:
		var free := gun == null and not has_wonder and slot not in [1, 5] and calls not in ["remote", "sentry"] and (side == "R" or slot not in [2, 3, 4])
		_out[side] = move_toward(_out[side], 1.0 if free else 0.0, dt * 11.0)
		kick[side] = maxf(kick[side] - dt * 11.0, 0.0)
		_hold_pistol(sk, side, dt)
	_high = move_toward(_high, 1.0 if slot == 0 or f._face_aim > 0.0 and slot == -1 else 0.0, dt * 12.0)
	if gun:
		_shoulder_it(sk, gun, slot, t, dt)
	else:
		_hold = 0.0
		_up = 0.0
	if slot == 2 or (slot == 3 and calls == "radio") or slot == 4:
		_left_hand(sk, slot, t)
	_busy = move_toward(_busy, 1.0 if calls in ["remote", "sentry"] and t > 0.1 else 0.0, dt * 7.0)
	if _busy > 0.0: # In front of the belt, or on the handles of what he carries.
		var chest := (sk.get_bone_global_pose(_bones.upper_armL).origin + sk.get_bone_global_pose(_bones.upper_armR).origin) * 0.5
		var s := body.height / 1.8
		var low := Vector3(0, -0.34, 0.33) if calls != "sentry" else Vector3(0, -0.42, 0.42)
		for side: String in ["R", "L"]:
			var sg := 1.0 if side == "L" else -1.0
			var ahead := Vector3(-0.3 * sg, 0.15, 1.0).normalized()
			var palm := Vector3(-sg, 0.25, 0.0)
			palm = (palm - ahead * palm.dot(ahead)).normalized()
			_reach(sk, side, chest + (low + Vector3(0.09 * sg, 0, 0)) * s, Basis(ahead, palm, ahead.cross(palm) * -sg), Vector3(0.6 * sg, -1.0, -0.2), smoothstep(0.0, 1.0, _busy))


func _hold_pistol(sk: Skeleton3D, side: String, _dt: float) -> void:
	var gun: Node3D = pistols[side]
	gun.visible = _out[side] > 0.25
	if _out[side] <= 0.0:
		return
	var at := _pistol(sk, side, _high)
	var lean := at.basis.orthonormalized() * Basis(Vector3.RIGHT, 0.25)
	var sg := 1.0 if side == "L" else -1.0
	var bones := [_bones["upper_arm" + side], _bones["forearm" + side], _bones["hand" + side]]
	_reach(sk, side, at.origin + lean * Vector3(0, -0.015, -0.01), Basis(lean.z, -lean.x * sg, lean.y), Vector3(0.8 * sg, -1.0, -0.1), smoothstep(0.0, 1.0, _out[side]))
	var hand := sk.get_bone_global_pose(bones[2])
	gun.transform = at if _out[side] >= 1.0 else Transform3D(at.basis, hand.origin + (at.origin - hand.origin).limit_length(0.12))


## high: 0 at the hip, 1 in front of the eye.
func _pistol(sk: Skeleton3D, side: String, high: float) -> Transform3D:
	var s := body.height / 1.8
	var sg := 1.0 if side == "L" else -1.0
	var shoulder := sk.get_bone_global_pose(_bones["upper_arm" + side]).origin
	var x := smoothstep(0.0, 1.0, high)
	var k: float = kick[side]
	var full: float = f.mem.get("reload", 0.0)
	var pitch := lerpf(-0.45, f.intent.pitch, x) + k * 0.12
	var spot := Vector3(0.08 * sg, -0.36, 0.2).lerp(Vector3(-0.03 * sg, 0.0, 0.42 - k * 0.05), x)
	var roll := 0.14 * sg
	if full > 0.0: # Both muzzles up, a shake for the empty clips, a push for the full ones.
		var y := 1.0 - full / maxf(f.mem.get("reload_full", 1.0), 0.01)
		var up := smoothstep(0.0, 0.15, y) * (1.0 - smoothstep(0.86, 1.0, y))
		pitch = lerpf(pitch, 0.75, up) + 0.3 * sin(clampf((y - 0.2) / 0.16, 0.0, 1.0) * PI) - 0.35 * sin(clampf((y - 0.62) / 0.18, 0.0, 1.0) * PI)
		spot = spot.lerp(Vector3(-0.05 * sg, -0.2, 0.3), up)
		roll = lerpf(roll, 0.7 * sg, up)
	var g := Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, roll)
	return Transform3D(g.scaled(Vector3.ONE * BIG), shoulder + (Basis(Vector3.RIGHT, -pitch * x) * spot if x > 0.0 else spot) * s)


func _shoulder_it(sk: Skeleton3D, gun: Node3D, slot: int, t: float, dt: float) -> void:
	if piece != gun:
		piece = gun
		_hold = 0.35
	var shot := 9.0
	var since := 0.0
	if gun == sniper:
		_shoulder = Vector3(0, 0.07, -0.29)
		fore = Vector3(0, -0.02, 0.4)
		fire = [1]
		shot = zoom + 0.03
		since = t if f.cast and f.cast.data.has("shot") else 0.0
		if t > 0.0:
			_up = maxf(_up, minf(t / 0.12, 1.0))
	elif gun == m16: # Comes out from behind his hip, and is at his shoulder just in time.
		_shoulder = Vector3(0, 0.04, -0.36)
		fore = Vector3(0, -0.03, 0.31)
		fire = [5] if t > draw * 0.62 else []
		shot = draw
		since = t
	else:
		_shoulder = Vector3(0, 0.03, -0.28)
		fore = Vector3(0.02, -0.05, 0.36)
		fire = [0, -1] # Up between two shots, too.
		shot = 0.05
		since = t if slot == 0 else 0.0
		if slot == 0:
			_up = maxf(_up, minf(t / 0.05, 1.0))
	butt = _shoulder + Vector3(0, 0, 0.06 * _bump(since, shot, shot + 0.02, shot + 0.03, shot + 0.2))
	super._process_modification_with_delta(dt)
	var g := piece.transform.basis.orthonormalized()
	var at := piece.transform.origin
	if gun == sniper:
		var x := since - zoom
		var slid := _bump(x, 0.42, 0.53, 0.62, 0.73)
		for i in bolt.size():
			bolt[i].position = _rest[i] + Vector3(0, 0, -BACK * slid)
		var palm := (g.x - g.y).normalized()
		_reach(sk, "R", at + g * (KNOB + Vector3(-0.01, 0.01, -BACK * slid)), Basis(g.z, palm, g.z.cross(palm)), Vector3(-1.0, -0.6, -0.4), _bump(x, 0.26, 0.41, 0.76, 0.92))


func _left_hand(sk: Skeleton3D, slot: int, t: float) -> void:
	if slot == 2:
		return # The throw is told by the clip.
	var head := sk.get_bone_global_pose(body.poser._find("DEF-head"))
	var s := body.height / 1.8
	var tip := _bump(t, 0.08, 0.18, 0.32, 0.4) if slot == 4 else 0.0
	var goal := head.origin + (Vector3(0.09, -0.07, 0.21).lerp(Vector3(0.05, -0.02, 0.23), tip) if slot == 4 else Vector3(0.12, -0.03, 0.17)) * s
	# Thumb up, and with the can tipped back over the mouth.
	var thumb := Vector3(0.0, 1.0, 0.0).lerp(Vector3(0.0, 0.45, -0.9), tip).normalized()
	var fingers := Vector3(-0.85, 0.0, 0.1)
	fingers = (fingers - thumb * fingers.dot(thumb)).normalized()
	var w := _bump(t, 0.0, 0.09, 0.37, 0.45) if slot == 4 else _bump(t, 0.02, 0.14, 0.52, 0.68)
	_reach(sk, "L", goal, Basis(fingers, fingers.cross(thumb), thumb), Vector3(1.0, -0.7, 0.1), w)


## 0, up to 1 between a and b, back to 0 between c and d.
static func _bump(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))
