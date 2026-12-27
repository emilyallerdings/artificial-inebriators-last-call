extends "res://src/roster/parts/rope.gd"
## The abyssal whip: a black cord with red pieces along it and a barbed tip, on a dark red handle. It hangs and drags like any
## rope (see rope.gd). During the basic attack it is led by hand instead: it trails behind the head, then rolls out over the top,
## from the handle to the tip, and is straight at the moment of the hit.

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")

const COUNT := 16
const GAP := 0.088
const STIFF := 0.028 ## How hard it springs back to its resting curve, 0 to 1.
const CALM := 0.08 ## How fast it stops swinging, 0 to 1.

var f: Fighter
var handle: Node3D
var out := true ## In his hand, not put away.

var _led := 0.0 ## 1 while the attack leads it.
var _end := Vector3.ZERO
var _hand := Vector3.ZERO
var _grip := Vector3.FORWARD ## Which way the handle points.


static func give(f_: Fighter, body_: Body) -> MultiMeshInstance3D:
	var red := Kit.matte(Color("641010"), 0.55)
	var dark := Kit.matte(Color("170c0c"), 0.6)
	var grip := Kit2.group([Kit2.part(Kit2.tube(0.021, 0.018, 0.3, 6), red, Vector3(0, 0, 0.1), Vector3(90, 0, 0)), Kit2.part(Kit2.tube(0.028, 0.026, 0.035, 6), dark, Vector3(0, 0, -0.06), Vector3(90, 0, 0)),
		Kit2.part(Kit2.tube(0.026, 0.022, 0.03, 6), dark, Vector3(0, 0, 0.075), Vector3(90, 0, 0)), Kit2.part(Kit2.tube(0.025, 0.012, 0.05, 6), dark, Vector3(0, 0, 0.27), Vector3(90, 0, 0))])
	body_.attach(grip)
	var link := Kit2.tube(0.011, 0.011, GAP * 1.12, 6)
	var paint := Kit.matte(Color.WHITE, 0.6)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.emission_enabled = false # It would glow white: the colours are on the links.
	var turned := SurfaceTool.new() # Links lie along z.
	turned.append_from(link, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	turned.set_material(paint)
	var w: MultiMeshInstance3D = new()
	w.top_level = true
	w.layers = 2
	w.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	w.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	w.spacing = GAP
	w.multimesh = MultiMesh.new()
	w.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	w.multimesh.use_colors = true
	w.multimesh.mesh = turned.commit()
	w.multimesh.instance_count = COUNT
	for i in COUNT:
		w.multimesh.set_instance_color(i, Color("8c1a1a") if i % 3 == 2 else Color("060404"))
	w.f = f_
	w.body = body_
	w.handle = grip
	var rest := body_.poser.sk.get_bone_global_rest(body_.poser._find("DEF-hand.R")).origin
	w.from = follow(body_, "DEF-hand.R", rest + Vector3(-0.085 * body_.height / 1.8, -0.02, 0.29))
	w.weight = _barb(red)
	for part: MeshInstance3D in w.weight.get_children():
		part.layers = 2
	w.weight.top_level = true
	w.weight.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	w.weight_size = 0.035
	body_.add_child(w)
	w.add_child(w.weight)
	return w


## The tip: a spearhead with hooks round it. Points along +Z.
static func _barb(m: Material) -> Node3D:
	var n := Kit2.group([Kit2.part(Kit2.tube(0.034, 0.0, 0.15, 4), m, Vector3(0, 0, 0.075), Vector3(90, 0, 0)), Kit2.part(Kit2.tube(0.0, 0.034, 0.05, 4), m, Vector3(0, 0, -0.025), Vector3(90, 0, 0))])
	for i in 4:
		var hook := Kit2.part(Kit2.tube(0.016, 0.0, 0.1, 4), m)
		var away := Vector3(cos(i * PI * 0.5), sin(i * PI * 0.5), 0)
		hook.transform = Transform3D(Basis(Quaternion(Vector3.UP, (away - Vector3.BACK * 0.7).normalized())), away * 0.045 - Vector3.BACK * 0.01)
		n.add_child(hook)
	return n


func show_it(yes: bool) -> void:
	if yes and not out:
		_p.clear() # Starts hanging again.
	out = yes
	handle.visible = yes


func _process(dt: float) -> void:
	var c: Cast = f.cast if is_instance_valid(f) else null
	var hit: float = c.move.get_meta("crack", 0.0) if c and c.slot == 0 else 0.0
	var a: Vector3 = from.call()
	_grip = handle.global_basis.z.normalized()
	if _p.size() != COUNT + 1 or _p[0].distance_to(a) > 2.5:
		_p = _rest(a, GAP * body.global_basis.get_scale().y) # Straight down through the floor would fling it into the air.
		_was = _p.duplicate()
		_hand = a
		_long = 1.0
	if hit <= 0.0 or c.t > hit + 0.09 or _p.size() != COUNT + 1:
		_led = 0.0
		super(dt)
		return
	_lead(c, hit, dt)
	_draw(body.global_basis.get_scale().y)


## Lays the whip along a line in one upright plane. For each link: which way it points, 0 ahead, 90 up, 180 behind, 270 down.
func _lead(c: Cast, hit: float, dt: float) -> void:
	var a: Vector3 = from.call()
	var size := body.global_basis.get_scale().y
	var ahead := Basis(Vector3.UP, f.intent.yaw) * Vector3.FORWARD
	if c.t < hit: # Straight at whoever stands there, else as far as it reaches.
		_end = f.global_position + (Vector3.UP * 1.0 + ahead * 3.6) * size
		var v := f.target
		if is_instance_valid(v) and v.alive():
			var d := v.center() - f.center()
			if d.length() < 4.2 * size and ahead.angle_to(Vector3(d.x, 0, d.z)) < 0.9:
				_end = v.center()
	var way := _end - a
	var flat := Vector3(way.x, 0, way.z)
	if flat.length() < 0.3:
		flat = ahead
	var level := flat.normalized()
	var up := Vector3.UP.rotated(level, deg_to_rad(c.move.get_meta("lean", 0.0)))
	var aim := atan2(way.y, flat.length())
	var back := smoothstep(0.0, hit * 0.4, c.t)
	var roll := clampf(inverse_lerp(hit * 0.42, hit, c.t), 0.0, 1.0)
	var full := maxf(way.length() / (GAP * COUNT * size), 1.0)
	_long = lerpf(1.0, full, roll * roll)
	_led = minf(_led + dt * 14.0, 1.0)
	var front := lerpf(-0.75, 1.0, roll)
	var at := a
	_hand = a
	for i in COUNT + 1:
		if i > 0:
			var s := float(i) / COUNT
			var trail := lerpf(PI * 0.95, PI * 1.45, s) # Out behind him, then down his back.
			var over := lerpf(aim, PI * lerpf(1.2, 0.75, roll), smoothstep(front, front + 0.75, s))
			var turn := lerpf(trail, over, smoothstep(0.0, 0.3, roll))
			at += (level * cos(turn) + up * sin(turn)) * GAP * size * _long
			at.y = maxf(at.y, _floor + 0.02)
		var was := _p[i]
		_p[i] = at if i == 0 else was.lerp(at, maxf(_led * back, smoothstep(0.0, 0.2, roll)))
		_was[i] = _p[i]


## The curve it likes to be in: on from the handle, over and down, and what is too long lies on the floor in front of him.
func _rest(a: Vector3, gap: float) -> PackedVector3Array:
	var ground := _floor if is_finite(_floor) else a.y - 50.0 # Over a pit there is none.
	var out_ := PackedVector3Array([a])
	var ahead := Vector3(_grip.x, 0, _grip.z).normalized() if Vector2(_grip.x, _grip.z).length() > 0.05 else Vector3.FORWARD
	var at := a
	for i in COUNT:
		var way := _grip.lerp(Vector3.DOWN + ahead * 0.12, smoothstep(-1.0, 6.0, i + 1.0)).normalized()
		var low := clampf(inverse_lerp(ground + 0.3, ground + 0.02, at.y), 0.0, 1.0) # Bends out along the floor.
		way = way.lerp(ahead, low).normalized()
		at += way * gap
		at.y = maxf(at.y, ground + 0.015)
		out_.append(at)
	return out_


## Stiffer than a chain: it goes along with the hand, springs back to its curve, and soon stops swinging.
func _step(a: Vector3, z: Variant, gap: float, size: float) -> void:
	var moved := a - _hand
	_hand = a
	var rest := _rest(a, gap)
	for i in range(1, COUNT + 1):
		var near := 1.0 - float(i) / COUNT
		var along := moved * lerpf(0.35, 0.95, near)
		_p[i] += along
		_was[i] += along
		_was[i] = _was[i].lerp(_p[i], CALM)
	super(a, z, gap, size)
	for i in range(1, COUNT + 1):
		var fix := (rest[i] - _p[i]) * STIFF * lerpf(2.0, 1.0, float(i) / COUNT)
		_p[i] += fix
		_was[i] += fix * 0.7
		if _p[i].y < _floor + 0.012: # Set down, not thrown up.
			_p[i].y = _floor + 0.012
			_was[i].y = _p[i].y


func _draw(size: float) -> void:
	super(size)
	for i in COUNT: # Red pieces are thick, and all of it gets thinner toward the tip.
		var fat := lerpf(1.3, 0.9, float(i) / COUNT) * (2.1 if i % 3 == 2 else 1.35)
		var t := multimesh.get_instance_transform(i)
		multimesh.set_instance_transform(i, Transform3D(t.basis.scaled_local(Vector3(fat, fat, 1.0)), t.origin))
	visible = visible and out
	weight.visible = visible
