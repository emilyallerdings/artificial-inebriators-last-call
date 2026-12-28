extends Node3D
## The two purple cords of Koishi's third eye while she strikes with them: from the eye to wherever their hearts are right now, wound
## round each other, and round somebody if they have caught them. Looks only; koishi_heart.gd says where the tip is.

const Self := preload("res://src/roster/parts/heart_cords.gd")
const Shapes := preload("res://src/roster/parts/koishi_shapes.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const SIDES := 6
const THICK := 0.042
const COILS := 1.75 ## Times round whoever is caught.

var f: Fighter
var tip := Vector3.ZERO ## Where the hearts are...
var slack := 0.0 ## ...how much the cords sag and swing (0-1)...
var who: Fighter ## Whoever they are wound round: then the tip goes along with them.
var wrap := 0.0 ## ...and how much of the coil round somebody is there (0-1), whose middle is `tip` then.
var _was := Vector3.INF
var _t := 0.0
var _tube: MeshInstance3D
var _hearts: Array[MeshInstance3D] = []


## Where they are seen to come out of her: the third eye, wherever that is right now.
func _eye() -> Vector3:
	var now := f.get_global_transform_interpolated()
	var b := f.body.poser._find("third_eye") if f.body.poser else -1
	if b < 0:
		return root(f, now.origin) + Basis(Vector3.UP, f.facing) * Vector3(0, 0, -0.18)
	var sk := f.body.poser.sk
	return now * (f.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(b).origin))


## Where they start, for whom they reach.
static func root(f_: Fighter, at: Vector3) -> Vector3:
	return at + Vector3.UP * f_.def.height * 0.68 * f_.size()


static func start(f_: Fighter) -> Node3D:
	var n: Node3D = Self.new()
	n.f = f_
	n.tip = root(f_, f_.global_position)
	f_.arena.fx.add_child(n)
	return n


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if DisplayServer.get_name() == "headless":
		return
	_tube = Kit.shape(null, Kit.glow(Shapes.CORD, 0.6))
	_tube.extra_cull_margin = 5.0
	add_child(_tube)
	for i in 2:
		_hearts.append(Shapes.tip(0.27))
		add_child(_hearts[i])


func _physics_process(_dt: float) -> void:
	_was = tip


func _process(dt: float) -> void:
	_t += dt
	if _tube == null or not is_instance_valid(f):
		return
	var to := tip if _was == Vector3.INF else _was.lerp(tip, Engine.get_physics_interpolation_fraction())
	if is_instance_valid(who):
		to = who.get_global_transform_interpolated().origin + who.center() - who.global_position
	var from := _eye()
	var d := to - from
	visible = d.length() > 0.12
	if not visible:
		return
	var way := d.normalized()
	var side := way.cross(Vector3.UP).normalized() if absf(way.y) < 0.97 else Vector3.RIGHT
	var up := side.cross(way)
	var long := d.length()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first := 0
	var near := clampf(long / 1.4, 0.2, 1.0) # Small again by the time they are home.
	for i in 2:
		var s := i * 2.0 - 1.0
		var points := PackedVector3Array()
		var end := to - way * 0.55 * minf(wrap * 4.0, 1.0) + side * s * 0.15
		var n := clampi(int(long * 4.0), 18, 44)
		for k in n + 1:
			var x := float(k) / n
			var a := x * long * 1.5 - _t * 7.0 + i * PI
			var r := (0.09 + 0.22 * slack) * sin(x * PI)
			points.append(from.lerp(end, x) + (side * cos(a) + up * sin(a)) * r + side * s * 0.05 * (1.0 - x) + Vector3.DOWN * slack * 0.5 * sin(x * PI))
		if wrap > 0.0: # On round them, one cord each way.
			var turns := int(26 * wrap)
			for k in range(1, turns + 1):
				var x := k / 26.0
				var a := x * TAU * COILS * s
				points.append(to + (-way * cos(a) + side * sin(a)) * 0.56 + Vector3.UP * (0.42 * s * (x * 2.0 - 1.0)) * minf(x * 5.0, 1.0))
		first = _strand(st, points, first)
		var e := points[-1]
		var on := (e - points[points.size() - 2]).normalized()
		var flat := on.cross(up).normalized() if absf(on.dot(up)) < 0.97 else side
		_hearts[i].global_transform = Transform3D(Basis(flat, on, flat.cross(on)).scaled(Vector3.ONE * near), e + on * 0.12)
	_tube.mesh = st.commit()


static func _strand(st: SurfaceTool, points: PackedVector3Array, first: int) -> int:
	var rings := points.size() - 1
	var u := Vector3.ZERO
	for i in rings + 1:
		var d := (points[mini(i + 1, rings)] - points[maxi(i - 1, 0)]).normalized()
		u = u - d * u.dot(d) if u.length() > 0.1 else (d.cross(Vector3.UP) if absf(d.y) < 0.95 else Vector3.RIGHT)
		u = u.normalized()
		var v := d.cross(u)
		for k in SIDES:
			var a := TAU * k / SIDES
			var n := u * cos(a) + v * sin(a)
			st.set_normal(n)
			st.add_vertex(points[i] + n * THICK)
	for i in rings:
		for k in SIDES:
			var a := first + i * SIDES + k
			var b := first + i * SIDES + (k + 1) % SIDES
			for x: int in [a, a + SIDES, b, b, a + SIDES, b + SIDES]:
				st.add_index(x)
	return first + (rings + 1) * SIDES
