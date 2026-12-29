extends "res://src/roster/parts/kid.gd"
## The same kid on his own two feet, for Gorilla World (src/maps/parts/zoo_child.gd): he runs, hops with his arms in the air, or sits on the floor
## crying. The poses are worked out here, seen from his feet, face to -z.

enum Do {RUN, HOP, CRY, STARE}

var doing := Do.RUN
var at := Vector3.ZERO ## His feet.
var yaw := 0.0
var speed := 5.0 ## m/s, for the length of his steps.
var grown := 1.0 ## 0-1, for coming out of the door and going back in.
var _pose := PackedVector3Array()
var _phase := 0.0
var _drip := 0.0
var _mouth: Node3D
var _coals: Array[MeshInstance3D] = [] ## His eyes when he stares.


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_build()
	_mouth = _head.get_node("Mouth")
	for s: float in [-1.0, 1.0]:
		var hole := Kit2.part(Kit2.ball(0.043), Kit.matte(Color(0.004, 0.0, 0.0), 1.0), Vector3(0.056 * s, 0.0, 0.126))
		var coal := Kit2.part(Kit2.ball(0.016), Kit2.light_mat(Color(1.0, 0.08, 0.02), 7.0, 1.0), Vector3(0.054 * s, 0.0, 0.163))
		for m: MeshInstance3D in [hole, coal]:
			m.layers = 2
			m.visible = false
			_head.add_child(m)
			_coals.append(m)
	super()


## Somewhere else at once.
func place(there: Vector3, yaw_: float) -> void:
	at = there
	yaw = yaw_
	_pose = _want()
	_p = _world()
	_drawn = _p.duplicate()


func _physics_process(dt: float) -> void:
	if _p.size() != COUNT:
		return
	_drawn = _p.duplicate()
	if dt > 0.0 and speed >= 0.0:
		_phase += dt * (speed * 2.6 if doing == Do.RUN else 11.0 if doing == Do.HOP else 9.0)
		var want := _want()
		var near := 1.0 - exp(-dt * (30.0 if doing != Do.CRY else 9.0))
		for i in COUNT:
			_pose[i] = _pose[i].lerp(want[i], near)
	_p = _world()
	_mouth.scale = Vector3(1.5, 2.1 + sin(_phase) * 0.5, 0.6) if doing == Do.CRY else Vector3(2.6, 0.55, 0.5) if doing == Do.STARE else Vector3(1.25, 0.8, 0.5)
	for m in _coals:
		m.visible = doing == Do.STARE
	if doing == Do.CRY:
		_drip -= dt
		if _drip <= 0.0:
			_drip = 0.07
			var face := Basis(Vector3.UP, yaw)
			for s: float in [-1.0, 1.0]:
				Arena.current.fx.burst(_p[HEAD] + face * Vector3(0.07 * s, 0.03, -0.16), {"count": 2, "dir": face * Vector3(s * 0.7, 0.8, -0.8), "spread": 16.0, "speed": 2.6, "color": Color(0.55, 0.8, 1.0, 0.9), "add": false,
					"size": 0.07, "life": 0.55, "gravity": 9.0})


func _world() -> PackedVector3Array:
	var b := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * grown)
	var out := PackedVector3Array()
	for p in _pose:
		out.append(at + b * p)
	return out


func _want() -> PackedVector3Array:
	var p := PackedVector3Array()
	p.resize(COUNT)
	var up := 0.46
	var lean := 0.0
	var foot := 9.0
	if doing == Do.CRY or doing == Do.STARE:
		var sob := sin(_phase) * 0.02
		p[HIP_R] = Vector3(0.075, 0.12, 0)
		p[HIP_L] = Vector3(-0.075, 0.12, 0)
		p[KNEE_R] = Vector3(0.15, 0.13, -0.19)
		p[KNEE_L] = Vector3(-0.15, 0.13, -0.19)
		p[FOOT_R] = Vector3(0.21, 0.07, -0.39)
		p[FOOT_L] = Vector3(-0.21, 0.07, -0.39)
		p[SHOULDER_R] = Vector3(0.11, 0.44 + sob, 0.02)
		p[SHOULDER_L] = Vector3(-0.11, 0.44 + sob, 0.02)
		p[HEAD] = Vector3(sin(_phase * 0.31) * 0.03, 0.69 + sob * 1.5, 0.05)
		p[ELBOW_R] = Vector3(0.24, 0.48 + sob, -0.1) # Fists at his eyes.
		p[ELBOW_L] = Vector3(-0.24, 0.48 + sob, -0.1)
		p[HAND_R] = Vector3(0.13, 0.62 + sob * 2.0, -0.15)
		p[HAND_L] = Vector3(-0.13, 0.62 - sob * 2.0, -0.15)
		if doing == Do.STARE: # All at once quite still, but for a twitch.
			p[HEAD] = Vector3(0.035 * signf(sin(_phase * 2.0)) * float(sin(_phase * 0.7) > 0.8), 0.71, 0.0)
			for s: float in [1.0, -1.0]:
				p[ELBOW_R if s > 0 else ELBOW_L] = Vector3(0.2 * s, 0.28, 0.0)
				p[HAND_R if s > 0 else HAND_L] = Vector3(0.2 * s, 0.11, -0.06)
		return p
	var hop := 0.0
	if doing == Do.RUN:
		lean = 0.09
		for s: float in [1.0, -1.0]:
			var swing := sin(_phase) * s
			var a := swing * 0.95
			var bend := a - 0.25 - 1.25 * maxf(cos(_phase) * s, 0.0) # Folded while it comes forward.
			var knee := Vector3(0.075 * s, up, 0) + Vector3(0, -cos(a), -sin(a)) * 0.21
			var end := knee + Vector3(0, -cos(bend), -sin(bend)) * 0.21
			p[KNEE_R if s > 0 else KNEE_L] = knee
			p[FOOT_R if s > 0 else FOOT_L] = end
			foot = minf(foot, end.y)
			var elbow := Vector3(0.17 * s, up + 0.21, swing * 0.13 - lean * 0.6)
			p[ELBOW_R if s > 0 else ELBOW_L] = elbow
			p[HAND_R if s > 0 else HAND_L] = elbow + Vector3(-0.02 * s, 0.07 - swing * 0.06, -0.14)
		hop = 0.05 * absf(cos(_phase))
	else:
		hop = maxf(sin(_phase), 0.0) * 0.28
		for s: float in [1.0, -1.0]:
			var tuck := minf(hop * 0.5, 0.08)
			p[KNEE_R if s > 0 else KNEE_L] = Vector3(0.095 * s, up - 0.21 + tuck * 0.5, -tuck)
			p[FOOT_R if s > 0 else FOOT_L] = Vector3(0.1 * s, up - 0.41 + tuck, tuck)
			var wave := sin(_phase * 1.5 + s) * 0.06
			p[ELBOW_R if s > 0 else ELBOW_L] = Vector3(0.22 * s, up + 0.42, -0.02)
			p[HAND_R if s > 0 else HAND_L] = Vector3(0.24 * s + wave, up + 0.58, -0.04)
		foot = up - 0.41
	p[HIP_R] = Vector3(0.075, up, 0)
	p[HIP_L] = Vector3(-0.075, up, 0)
	p[SHOULDER_R] = Vector3(0.11, up + 0.33, -lean)
	p[SHOULDER_L] = Vector3(-0.11, up + 0.33, -lean)
	p[HEAD] = Vector3(0, up + 0.565, -lean * 1.7)
	for i in COUNT: # Whichever foot is lower stands on the floor.
		p[i].y += 0.06 - foot + hop
	return p


func _process(_dt: float) -> void:
	if _p.size() != COUNT or not visible:
		return
	var q := PackedVector3Array()
	var x := Engine.get_physics_interpolation_fraction()
	for i in COUNT:
		q.append(_drawn[i].lerp(_p[i], x))
	_show(q, maxf(grown, 0.02))
