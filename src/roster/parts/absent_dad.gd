extends Node3D
## Deny Child Support: a whole childhood without him in five and a half seconds, seen by nobody but him and the one it is about, through cameras of its
## own (frame(), called by View). He walks out of the maternity ward before they are born; then they lie in their crib, blow out their candles, win
## their game and get their diploma next to a chair that stays empty; and then it goes to court. Looks only; every machine has its own.
## Meanwhile both really stand in the arena, where nobody can get at them. The people in here are dolls.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")

const BORN := 2.0 ## When each scene begins, on the clock of the move.
const PARTY := 2.75
const GAME := 3.55
const SCHOOL := 4.35
const COURT := 5.15
const STAMP := 5.55
const OVER := 6.3

## [from, which set, where the camera stands, where it looks, lens, where it has got to by the end]
const SHOTS := [
	[0.0, 0, Vector3(1.9, 1.5, 3.9), Vector3(0.2, 1.05, 0), 44.0, Vector3(0.5, 0, -0.2)],
	[1.35, 0, Vector3(2.6, 1.35, 3.0), Vector3(2.6, 1.05, 0), 40.0, Vector3(0, 0, 0.35)],
	[BORN, 1, Vector3(0.7, 1.75, 2.3), Vector3(0.05, 0.75, 0), 42.0, Vector3(-0.15, -0.1, -0.3)],
	[PARTY, 2, Vector3(0.9, 1.35, 3.0), Vector3(0.15, 0.95, 0), 42.0, Vector3(-0.2, 0, -0.35)],
	[GAME, 3, Vector3(-0.9, 1.1, 3.4), Vector3(0.15, 0.95, 0), 44.0, Vector3(0.3, 0.05, -0.35)],
	[SCHOOL, 4, Vector3(0.9, 1.5, 3.5), Vector3(0.1, 1.15, 0), 42.0, Vector3(-0.25, 0, -0.4)],
	[COURT, 5, Vector3(0.0, 1.85, 2.1), Vector3(0.05, 1.12, 0.0), 47.0, Vector3(0, -0.02, -0.2)],
]
const SAD := {"spine": [12, 0], "chest": [10, 0], "head": [22, 0], "arm_l": [6, 6], "arm_r": [6, 6], "fore_l": 12, "fore_r": 12, "fist_l": 0.3, "fist_r": 0.3}
const LYING := {"arm_l": [150, 30], "arm_r": [150, 30], "fore_l": 60, "fore_r": 60, "leg_l": [50, 20], "leg_r": [30, 20], "shin_l": 70, "shin_r": 60}


## Somebody on one of the sets. They only move the way they are told to.
class Actor extends Doll:
	var walk := Vector3.ZERO

	func _process(dt: float) -> void:
		if body:
			position += walk * dt
			body.animate(minf(dt, 0.05), walk, "ground", 0.0)


static var _all: Array = []

var c: Cast
var f: Fighter
var v: Fighter
var mask := 0
var _sets: Array[Node3D] = []
var _env: Environment
var _key := SpotLight3D.new()
var _rim := SpotLight3D.new()
var _dad: Actor
var _stamp: Node3D
var _gavel: Node3D
var _door: Node3D
var _hats: Array = [] ## [whose, the hat, how far over the crown]
var _films := {}
var _shut := false


static func open(c_: Cast, v_: Fighter) -> Node3D:
	var s: Node3D = new()
	s.c = c_
	s.f = c_.f
	s.v = v_
	c_.arena.add_child(s)
	return s


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for one: Fighter in [f, v]:
		mask |= 1 << (Body.PRIVATE + mini(one.seat, 7))
	global_transform = Transform3D(Basis.IDENTITY, f.global_position)
	for i in 6:
		var n := Node3D.new()
		add_child(n)
		_sets.append(n)
	_ward(_sets[0])
	_crib(_sets[1])
	_party(_sets[2])
	_match(_sets[3])
	_school(_sets[4])
	_court(_sets[5])
	for l: SpotLight3D in [_key, _rim]:
		l.spot_range = 14.0
		l.spot_angle = 55.0
		l.shadow_enabled = false
		add_child(l)
	_key.position = Vector3(2.0, 4.0, 4.5)
	_key.light_energy = 7.0
	_rim.position = Vector3(-3.0, 3.6, 1.0)
	_rim.light_energy = 4.0
	_rim.light_color = Color(0.75, 0.85, 1.0)
	_env = Environment.new()
	var now := get_world_3d().environment
	if now:
		_env = now.duplicate()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.02, 0.02, 0.03)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.9, 0.92, 1.0)
	_env.ambient_light_energy = 0.5
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	for off: String in ["fog_enabled", "volumetric_fog_enabled", "sdfgi_enabled", "ssr_enabled"]:
		_env.set(off, false)
	for n: Node in find_children("*", "VisualInstance3D", true, false):
		(n as VisualInstance3D).layers = mask
	_show_set(0)
	_all.append(self)


# --- Building --------------------------------------------------------------------------------------------------------

func _box(to: Node3D, size: Vector3, at: Vector3, color: Color, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := Kit.bar(size, Kit.matte(color, 0.75))
	b.position = at
	b.rotation_degrees = turn
	to.add_child(b)
	return b


func _tube(to: Node3D, low: float, top: float, tall: float, at: Vector3, color: Color, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := Kit.shape(Kit2.tube(low, top, tall), Kit.matte(color, 0.6))
	b.position = at
	b.rotation_degrees = turn
	to.add_child(b)
	return b


func _write(to: Node3D, words: String, at: Vector3, high: float, color: Color, turn := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = words
	l.font = Type.bold()
	l.font_size = 96
	l.outline_size = 0
	l.modulate = color
	l.pixel_size = high / 96.0
	l.position = at
	l.rotation_degrees = turn
	to.add_child(l)
	return l


func _room(to: Node3D, wall: Color, ground: Color) -> void:
	_box(to, Vector3(30, 0.1, 9), Vector3(0, -0.05, 0), ground)
	_box(to, Vector3(30, 7, 0.1), Vector3(0, 2.5, -1.7), wall)
	_box(to, Vector3(30, 0.14, 0.05), Vector3(0, 0.07, -1.63), wall.darkened(0.35))


## Where he should be.
func _chair(to: Node3D, at: Vector3, turn := 0.0, size := 1.0) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = turn
	n.scale = Vector3.ONE * size
	to.add_child(n)
	var wood := Color("8a5a34")
	_box(n, Vector3(0.46, 0.05, 0.44), Vector3(0, 0.46, 0), wood)
	for x: float in [-0.2, 0.2]:
		_box(n, Vector3(0.05, 0.46, 0.05), Vector3(x, 0.23, 0.19), wood)
		_box(n, Vector3(0.05, 1.0, 0.05), Vector3(x, 0.5, -0.2), wood)
	_box(n, Vector3(0.46, 0.34, 0.04), Vector3(0, 0.84, -0.2), wood)
	_box(n, Vector3(0.36, 0.2, 0.01), Vector3(0, 0.84, -0.172), Color("f7f4ea"))
	_write(n, "DAD", Vector3(0, 0.84, -0.16), 0.15, Color("2b2b33"))


## The one it is about, this tall.
func _child(to: Node3D, tall: float, at: Vector3, yaw: float, pose: Dictionary, wobble := 0.0) -> Actor:
	var a := _actor(to, v.def.id, v.body.alt)
	a.scale = Vector3.ONE * tall / maxf(v.def.height, 0.5)
	a.position = at
	a.rotation_degrees.y = yaw
	_hold(a, pose, wobble)
	return a


func _actor(to: Node3D, id: String, alt: int) -> Actor:
	var a := Actor.new()
	a.rests = false
	to.add_child(a)
	a.show_fighter(id, alt)
	return a


static func _hold(a: Actor, pose: Dictionary, wobble := 0.0) -> void:
	if a.body == null:
		return
	var other := pose.duplicate()
	if wobble > 0.0:
		for j: String in ["arm_l", "arm_r", "leg_l", "leg_r"]:
			if other.has(j):
				other[j] = [other[j][0] + (wobble if j.ends_with("l") else -wobble), other[j][1]]
	var clip := Clip.make(0.4, [[0.0, pose], [0.2, other], [0.4, pose]], {"aims": false})
	clip.loop = true
	a.body.play(clip)


func _on_head(a: Actor, what: Node3D, high: float) -> void:
	a.add_child(what)
	what.position = Vector3(0, a.def.height * 1.03, 0)
	_hats.append([a, what, high])


## Wherever the head is right now. Whoever has none, like a car, wears it over the middle.
func _wear_hats() -> void:
	for h: Array in _hats:
		var a: Actor = h[0]
		var b := a.body.poser._find("DEF-head") if a.body and a.body.poser else -1
		if b < 0 or not a.is_visible_in_tree():
			continue
		var g := a.body.poser.sk.global_transform * a.body.poser.sk.get_bone_global_pose(b)
		var crown := g.basis.y.normalized()
		var up := (crown + Vector3.UP * 1.5).normalized() # It stays up, however low the head hangs.
		(h[1] as Node3D).global_position = g.origin + (crown * 0.115 + up * float(h[2])) * a.def.height * a.scale.y
		(h[1] as Node3D).global_basis = Basis(Quaternion(Vector3.UP, up)).scaled(a.scale)


# --- The sets --------------------------------------------------------------------------------------------------------

## A corridor: the ward on the left, the way out on the right.
func _ward(n: Node3D) -> void:
	_room(n, Color("b9d6d4"), Color("8d979c"))
	_box(n, Vector3(30, 0.5, 0.06), Vector3(0, 0.95, -1.63), Color("7fb0ad"))
	for x: float in [-0.52, 0.52]:
		_box(n, Vector3(1.0, 2.2, 0.08), Vector3(-0.9 + x, 1.1, -1.6), Color("e9efe9"))
		_box(n, Vector3(0.34, 0.5, 0.02), Vector3(-0.9 + x, 1.6, -1.55), Color("ffe9b0"))
	_box(n, Vector3(1.9, 0.36, 0.06), Vector3(-0.9, 2.5, -1.6), Color("f08fb0"))
	_write(n, "MATERNITY WARD", Vector3(-0.9, 2.5, -1.55), 0.19, Color.WHITE)
	_box(n, Vector3(1.06, 2.3, 0.04), Vector3(3.3, 1.15, -1.57), Color("0d0f16"))
	_door = Node3D.new()
	_door.position = Vector3(3.82, 0, -1.5)
	n.add_child(_door)
	_box(_door, Vector3(1.04, 2.24, 0.07), Vector3(-0.52, 1.12, 0), Color("b8443c"))
	_box(_door, Vector3(0.2, 0.05, 0.1), Vector3(-0.92, 1.0, 0.05), Color("d9d9d9"))
	var sign_ := Kit.bar(Vector3(0.7, 0.28, 0.06), Kit.glow(Color("1f9c4b"), 0.8))
	sign_.position = Vector3(3.3, 2.52, -1.6)
	n.add_child(sign_)
	_write(n, "EXIT", Vector3(3.3, 2.52, -1.55), 0.2, Color.WHITE)
	_dad = _actor(n, f.def.id, f.body.alt)
	_dad.position = Vector3(-0.1, 0, -0.55)
	_dad.rotation_degrees.y = 200.0


func _crib(n: Node3D) -> void:
	_room(n, Color("c9d9ee"), Color("b79a7a"))
	var white := Color("f3efe6")
	_box(n, Vector3(1.25, 0.06, 0.75), Vector3(0, 0.42, 0), white)
	_box(n, Vector3(1.2, 0.12, 0.7), Vector3(0, 0.5, 0), Color("bfe0ff"))
	for x: float in [-0.62, 0.62]:
		_box(n, Vector3(0.05, 1.0, 0.78), Vector3(x, 0.5, 0), white)
	for z: float in [-0.38, 0.38]:
		_box(n, Vector3(1.25, 0.05, 0.05), Vector3(0, 0.98 if z < 0.0 else 0.74, z), white)
		for i in 9:
			_box(n, Vector3(0.03, 0.56 if z < 0.0 else 0.32, 0.03), Vector3(-0.52 + i * 0.13, 0.7 if z < 0.0 else 0.58, z), white)
	var a := _child(n, 0.72, Vector3(-0.36, 0.6, 0.0), 0.0, LYING, 25.0)
	a.rotation_degrees = Vector3(90, 90, 0) # On their back, the head to the right.
	a.position = Vector3(-0.36, 0.66, 0.0)
	_box(n, Vector3(0.5, 0.2, 0.02), Vector3(0, 0.3, 0.41), Color("fff6d8"))
	_write(n, v.def.name.capitalize(), Vector3(0, 0.3, 0.425), minf(0.13, 0.9 / maxi(v.def.name.length(), 1)), Color("3c5a8a"))
	_chair(n, Vector3(-1.3, 0, -0.5), 35.0)


func _party(n: Node3D) -> void:
	_room(n, Color("f2d9a8"), Color("9c6f4d"))
	_box(n, Vector3(2.9, 0.5, 0.02), Vector3(0.1, 2.0, -1.62), Color("e0584f"))
	_write(n, "HAPPY 5TH BIRTHDAY", Vector3(0.1, 2.0, -1.6), 0.26, Color("fff3c4"))
	for i in 5:
		var b := Kit.orb(0.17, Kit.matte([Color("e0584f"), Color("4a8cf0"), Color("4fc46a"), Color("f3c43c"), Color("b56be0")][i], 0.3))
		b.scale.y = 1.2
		b.position = Vector3([-2.0, -1.7, 1.9, 2.25, 2.0][i], [1.7, 2.05, 1.65, 1.95, 2.3][i], -1.35)
		n.add_child(b)
	_box(n, Vector3(1.5, 0.06, 0.8), Vector3(0.15, 0.6, 0.35), Color("f4f4f4"))
	for x: float in [-0.5, 0.8]:
		_box(n, Vector3(0.06, 0.6, 0.06), Vector3(x, 0.3, 0.35), Color("caa27a"))
	_tube(n, 0.2, 0.2, 0.16, Vector3(-0.3, 0.71, 0.35), Color("f7a6c1"))
	_tube(n, 0.21, 0.21, 0.04, Vector3(-0.3, 0.8, 0.35), Color("fff4f8"))
	for i in 5:
		var at := Vector3(-0.3, 0.87, 0.35) + Vector3(sin(i * TAU / 5.0), 0, cos(i * TAU / 5.0)) * 0.12
		_tube(n, 0.011, 0.011, 0.1, at, Color("6fb7ff"))
		var flame := Kit.orb(0.018, Kit.glow(Color("ffb43c"), 4.0))
		flame.scale.y = 1.7
		flame.position = at + Vector3.UP * 0.075
		n.add_child(flame)
	var a := _child(n, 1.1, Vector3(0.25, 0, -0.35), 180.0, SAD)
	_on_head(a, _party_hat(a.def.height), 0.085)
	_chair(n, Vector3(1.15, 0, -0.35), -14.0)


static func _party_hat(tall: float) -> Node3D:
	var k := tall / 1.8
	var hat := Kit2.part(Kit2.tube(0.13 * k, 0.005, 0.32 * k), Kit.matte(Color("4a8cf0"), 0.5))
	var top := Kit.orb(0.04 * k, Kit.matte(Color("f3c43c")))
	top.position.y = 0.17 * k
	return Kit2.group([hat, top])


func _match(n: Node3D) -> void:
	_box(n, Vector3(20, 0.1, 9), Vector3(0, -0.05, 0), Color("4f9a45"))
	_box(n, Vector3(20, 8, 0.1), Vector3(0, 4, -3.2), Color("8cc6f2"))
	for i in 3: # The stand, and nobody on it.
		_box(n, Vector3(6.5, 0.1, 0.5), Vector3(0.6, 0.5 + i * 0.42, -1.6 - i * 0.5), Color("a9adb5"))
		_box(n, Vector3(6.5, 0.42, 0.06), Vector3(0.6, 0.28 + i * 0.42, -1.85 - i * 0.5), Color("6d727c"))
	_box(n, Vector3(2.4, 0.7, 0.08), Vector3(-0.4, 2.35, -2.9), Color("1c2a20"))
	_write(n, "HOME 3 : 0 AWAY", Vector3(-0.4, 2.35, -2.84), 0.24, Color("ffd84a"))
	var ball := Kit.orb(0.15, Kit.matte(Color("f5f5f5"), 0.5))
	ball.position = Vector3(-0.75, 0.15, 0.35)
	n.add_child(ball)
	for i in 5:
		var spot := Kit.orb(0.05, Kit.matte(Color("22242a")))
		spot.position = ball.position + Vector3(sin(i * 1.3) * 0.11, 0.02 + 0.09 * cos(i * 2.1), 0.075 + 0.02 * (i % 2))
		n.add_child(spot)
	_child(n, 1.45, Vector3(0.05, 0, 0.0), 180.0, SAD.merged({"arm_r": [96, 4], "fore_r": 50, "head": [14, -34]}, true))
	for part: Array in [[0.05, 0.09, 0.05, 0.0], [0.02, 0.02, 0.1, 0.06], [0.05, 0.11, 0.16, 0.18]]: # The cup.
		_tube(n, part[0], part[1], part[2], Vector3(0.2, 0.95 + part[3], 0.42), Color("f3c43c"))
	_chair(n, Vector3(1.2, 0, -0.3), -16.0)


func _school(n: Node3D) -> void:
	_room(n, Color("5a2f3a"), Color("7b5a3e"))
	_box(n, Vector3(3.4, 0.55, 0.02), Vector3(0.1, 2.35, -1.62), Color("f3e6c0"))
	_write(n, "CLASS OF 2026", Vector3(0.1, 2.35, -1.6), 0.34, Color("5a2f3a"))
	for x: float in [-2.4, 2.6]:
		_box(n, Vector3(0.9, 3.6, 0.2), Vector3(x, 1.8, -1.5), Color("a8323a"))
	var a := _child(n, 1.75, Vector3(-0.2, 0, -0.1), 176.0, SAD.merged({"arm_l": [58, -6], "fore_l": 52, "head": [16, -30]}, true))
	var k := a.def.height / 1.8
	_on_head(a, Kit2.group([Kit2.part(Kit2.tube(0.12 * k, 0.12 * k, 0.08 * k), Kit.matte(Color("191b26"))), Kit2.part(_plate(0.42 * k), Kit.matte(Color("191b26")), Vector3(0, 0.05 * k, 0), Vector3(0, 40, 0)),
		Kit2.part(Kit2.tube(0.012 * k, 0.012 * k, 0.2 * k), Kit.matte(Color("f3c43c")), Vector3(0.2 * k, -0.04 * k, -0.18 * k))]), 0.01)
	_tube(n, 0.03, 0.03, 0.34, Vector3(-0.42, 1.08, 0.4), Color("fbf7e6"), Vector3(0, 0, 80))
	_tube(n, 0.034, 0.034, 0.04, Vector3(-0.42, 1.08, 0.4), Color("c0392b"), Vector3(0, 0, 80))
	_chair(n, Vector3(1.0, 0, -0.3), -14.0)


static func _plate(wide: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(wide, 0.012, wide)
	return b


## The bench, the petition on it, and him behind it, sorry about nothing.
func _court(n: Node3D) -> void:
	_box(n, Vector3(14, 5, 0.1), Vector3(0, 2.5, -2.2), Color("4a2e1d"))
	for i in 7:
		_box(n, Vector3(0.12, 5, 0.1), Vector3(-3.6 + i * 1.2, 2.5, -2.12), Color("5d3b26"))
	_box(n, Vector3(4.4, 0.9, 1.6), Vector3(0, 0.43, 0.25), Color("6b4128"))
	_box(n, Vector3(4.6, 0.07, 1.7), Vector3(0, 0.9, 0.25), Color("83523a"))
	var paper := Node3D.new()
	paper.position = Vector3(-0.22, 0.955, 0.5)
	paper.rotation_degrees = Vector3(-62, 4, 0)
	n.add_child(paper)
	_box(paper, Vector3(0.94, 0.72, 0.012), Vector3.ZERO, Color("fbf9f0"))
	paper.position.y += 0.18
	_write(paper, "CHILD SUPPORT", Vector3(0, 0.27, 0.012), 0.1, Color("22242c"))
	_line(paper, "CHILD:  " + v.def.name, 0.13)
	_line(paper, "FATHER:  " + f.def.name, 0.04)
	for i in 3:
		_box(paper, Vector3(0.78, 0.01, 0.004), Vector3(0, -0.08 - i * 0.075, 0.008), Color("b9b8b0"))
	_stamp = Node3D.new()
	_stamp.position = Vector3(0.02, -0.1, 0.03)
	_stamp.rotation_degrees.z = 14.0
	paper.add_child(_stamp)
	var red := Color("d0222a")
	for y: float in [-0.13, 0.13]:
		_box(_stamp, Vector3(0.76, 0.022, 0.004), Vector3(0, y, 0), red)
	for x: float in [-0.37, 0.37]:
		_box(_stamp, Vector3(0.022, 0.28, 0.004), Vector3(x, 0, 0), red)
	_write(_stamp, "DENIED", Vector3(0, 0, 0.004), 0.2, red)
	_stamp.visible = false
	var block := _tube(n, 0.17, 0.17, 0.06, Vector3(0.82, 0.96, 0.5), Color("3c2416"))
	block.name = "Block"
	_gavel = Node3D.new()
	_gavel.position = Vector3(1.25, 1.02, 0.66)
	_gavel.rotation_degrees.y = 20.0
	n.add_child(_gavel)
	_tube(_gavel, 0.02, 0.026, 0.52, Vector3(-0.24, 0.05, 0), Color("6e4426"), Vector3(0, 0, 90))
	_tube(_gavel, 0.075, 0.075, 0.26, Vector3(-0.46, 0.05, 0), Color("7d4e2c"))
	for y: float in [-0.06, 0.16]:
		_tube(_gavel, 0.082, 0.082, 0.03, Vector3(-0.46, y, 0), Color("d8a94c"))
	var dad := _actor(n, f.def.id, f.body.alt)
	dad.position = Vector3(0.45, -0.32, -1.15)
	dad.rotation_degrees.y = 180.0
	_hold(dad, {"chest": [-6, 0], "head": [-4, 0, 10], "arm_l": [34, 40], "arm_r": [34, 40], "fore_l": 92, "fore_r": 92, "hand_l": [-30, 0], "hand_r": [-30, 0], "fist_l": 0.1, "fist_r": 0.1})


func _line(to: Node3D, words: String, y: float) -> void:
	_write(to, words, Vector3(0, y, 0.012), minf(0.075, 1.5 / maxi(words.length(), 1)), Color("22242c"))


# --- Showing it ------------------------------------------------------------------------------------------------------

func _show_set(which: int) -> void:
	for i in _sets.size():
		_sets[i].visible = i == which
		_sets[i].process_mode = Node.PROCESS_MODE_INHERIT if i == which else Node.PROCESS_MODE_DISABLED


func _process(dt: float) -> void:
	if _shut:
		return
	if not is_instance_valid(f) or not is_instance_valid(v) or f.cast != c or not f.alive() or not v.alive():
		close()
		return
	var t := c.t
	_show_set(SHOTS[_shot()][1])
	if t < BORN and _dad: # Off he goes.
		var go := t > 0.75 and _dad.position.x < 3.1
		_dad.walk = Vector3(3.5, 0, -1.1 if _dad.position.x > 2.3 else 0.0) if go else Vector3.ZERO
		_dad.rotation.y = lerp_angle(_dad.rotation.y, -PI * 0.5 if t > 0.62 else PI * 1.1, 1.0 - exp(-dt * 14.0))
		if _dad.position.x >= 3.1:
			_dad.visible = false
		_door.rotation.y = -1.7 * smoothstep(0.7, 1.0, t) * smoothstep(1.88, 1.74, t)
	_wear_hats()
	var x := clampf((t - STAMP + 0.07) / 0.07, 0.0, 1.0)
	_stamp.visible = x > 0.0
	_stamp.scale = Vector3.ONE * lerpf(2.6, 1.0, x)
	_gavel.rotation.z = -1.1 * smoothstep(COURT, COURT + 0.2, t) * (1.0 - x)
	_key.light_color = Color(1.0, 0.95, 0.88)


func _shot() -> int:
	var i := SHOTS.size() - 1
	while i > 0 and float(SHOTS[i][0]) > c.t:
		i -= 1
	return i


## Every picture of one view: true if it shows a childhood now.
static func frame(view: View, _dt: float) -> bool:
	for s: Variant in _all:
		if is_instance_valid(s) and not s._shut and is_instance_valid(view.own) and view.own in [s.f, s.v]:
			s._film(view)
			return true
	return false


func _film(view: View) -> void:
	var i := _shot()
	var shot: Array = SHOTS[i]
	var ends: float = SHOTS[i + 1][0] if i + 1 < SHOTS.size() else OVER
	var from: float = maxf(shot[0], 0.3)
	var x := clampf((c.t - from) / (ends - from), 0.0, 1.0)
	view._shake = move_toward(view._shake, 0.0, get_process_delta_time() * 1.9)
	var s := view._shake * view._shake * 0.1
	view.cam.global_position = to_global((shot[2] as Vector3) + (shot[5] as Vector3) * x + Vector3(sin(view._t * 71.0), sin(view._t * 83.0 + 1.0), 0) * s)
	view.cam.look_at(to_global(shot[3]), Vector3.UP)
	view.cam.fov = shot[4]
	view.cam.cull_mask = 1 << (Body.PRIVATE + mini(view.own.seat, 7))
	view.cam.environment = _env
	_films[view.cam] = true


func close() -> void:
	if _shut:
		return
	_shut = true
	_all.erase(self)
	for one: Variant in [f, v]:
		if is_instance_valid(one):
			one.unbuff("denied")
	for cam: Variant in _films:
		if is_instance_valid(cam):
			cam.environment = null
	queue_free()


func _exit_tree() -> void:
	close()
