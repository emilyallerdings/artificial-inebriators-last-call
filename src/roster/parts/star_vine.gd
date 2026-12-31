extends Node3D
## Star Platinum's arm as a vine: the hand goes wherever its owner is looking right now, and the arm stays lying where the hand has been.
## Holds the path (the same work on every machine, also without a screen) and draws it.

const Self := preload("res://src/roster/parts/star_vine.gd")
const Fists := preload("res://src/roster/parts/star_fists.gd")
const SPEED := 21.0
const TURN := 5.2 ## Radians a second it can bend.
const SIDES := 10
const THICK := 0.1

const SHADER_CODE := "shader_type spatial; render_mode cull_back;
void fragment() { float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2); float twist = fract(UV.x * 2.0 + UV.y * 1.3); float vein = smoothstep(0.0, 0.12, twist) * (1.0 - smoothstep(0.28, 0.4, twist)); float band = 0.5 + 0.5 * sin(UV.y * 9.0);
	vec3 c = mix(vec3(0.17, 0.07, 0.5), vec3(0.42, 0.26, 0.85), vein) * (0.8 + 0.25 * band); ALBEDO = c; ROUGHNESS = 0.6; SPECULAR = 0.3; EMISSION = c * 0.3 + vec3(0.6, 0.3, 1.0) * rim * 0.9; }"
static var _shader: Shader

var speed := SPEED
var bend := TURN
var arena: Arena
var stand: Body
var path := PackedVector3Array()
var along := PackedFloat32Array() ## Metres from the shoulder to each point.
var way := Vector3.FORWARD
var shown := 0.0 ## Metres of it that are out.
var closed := false ## The hand has hold of something.
var _tube: MeshInstance3D
var _hand: MeshInstance3D
var _t := 0.0


static func start(f: Fighter, stand_: Body, from: Vector3, way_: Vector3) -> Node3D:
	var n: Node3D = Self.new()
	n.arena = f.arena
	n.stand = stand_
	n.way = way_
	n.path.append(from)
	n.along.append(0.0)
	f.arena.fx.add_child(n)
	return n


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if DisplayServer.get_name() == "headless":
		return
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	Fists.prepare()
	_tube = MeshInstance3D.new()
	_tube.material_override = ShaderMaterial.new()
	_tube.material_override.shader = _shader
	_tube.extra_cull_margin = 5.0
	add_child(_tube)
	_hand = MeshInstance3D.new()
	_hand.mesh = Fists._open
	_hand.material_override = Fists._paint("fist", stand)
	_hand.material_override.set_shader_parameter("lone", Vector2(1.0, 0.25))
	add_child(_hand)


func length() -> float:
	return along[-1]


func tip() -> Vector3:
	return path[-1]


## One tick further, bending toward `want`. It slides along walls and floors.
func grow(dt: float, want: Vector3) -> void:
	var off := way.angle_to(want)
	if off > 3.1: # Straight back: some way round has to be chosen.
		want = want.rotated(Vector3.UP, 0.2)
	if off > 0.001:
		way = way.slerp(want, minf(bend * dt / off, 1.0)).normalized()
	var step := speed * dt
	var go := way
	for i in 3:
		var hit := arena.ray(tip(), tip() + go * (step + 0.3))
		if hit.is_empty():
			path.append(tip() + go * step)
			along.append(length() + step)
			shown = length()
			return
		go = go.slide(hit.normal) + (hit.normal as Vector3) * 0.08
		if go.length() < 0.12:
			return
		go = go.normalized()


## The place on it that is nearest to a point: [how far away, metres along it]
func nearest(p: Vector3, first := 0) -> Array:
	var best := [INF, 0.0]
	for i in range(maxi(first, 0), path.size() - 1):
		var q := Geometry3D.get_closest_point_to_segment(p, path[i], path[i + 1])
		var d := q.distance_to(p)
		if d < best[0]:
			best = [d, along[i] + q.distance_to(path[i])]
	return best


func at(s: float) -> Vector3:
	for i in range(1, path.size()):
		if along[i] >= s:
			return path[i - 1].lerp(path[i], clampf((s - along[i - 1]) / maxf(along[i] - along[i - 1], 0.001), 0.0, 1.0))
	return tip()


func _process(dt: float) -> void:
	_t += dt
	if _tube == null or not is_instance_valid(stand) or not stand.is_inside_tree():
		return
	var sk := stand.poser.sk
	var root := sk.global_transform * sk.get_bone_global_pose(stand.poser._find("DEF-hand.R")).origin
	var move := root - path[0]
	var points := PackedVector3Array()
	var rings := clampi(int(shown / 0.3), 4, 90)
	for i in rings + 1:
		var s := shown * i / rings
		var p := at(s) + move * (1.0 - smoothstep(0.0, minf(3.0, maxf(shown, 0.1)), s))
		var ahead := (at(s + 0.15) - at(s - 0.15)).normalized()
		var side := ahead.cross(Vector3.UP).normalized() if absf(ahead.y) < 0.97 else Vector3.RIGHT
		var loose := 0.12 * smoothstep(0.0, 1.5, s) * smoothstep(0.0, 1.0, shown - s) # It never lies quite still.
		points.append(p + (side * sin(s * 2.1 - _t * 9.0) + side.cross(ahead) * cos(s * 1.7 - _t * 8.0)) * loose)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_strand(st, points, 0, THICK, 0.0)
	_strand(st, points, 1, THICK * 0.42, THICK * 1.15) # A thinner one winds round it.
	_tube.mesh = st.commit()
	var d := (points[rings] - points[rings - 1]).normalized()
	_hand.mesh = Fists._fist if closed else Fists._open
	_hand.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT).scaled_local(Vector3.ONE * 1.9), points[rings])


func _strand(st: SurfaceTool, points: PackedVector3Array, number: int, thick: float, out: float) -> void:
	var rings := points.size() - 1
	var u := Vector3.ZERO
	for i in rings + 1:
		var d := (points[mini(i + 1, rings)] - points[maxi(i - 1, 0)]).normalized()
		u = (u - d * u.dot(d)) if u.length() > 0.1 else (d.cross(Vector3.UP) if absf(d.y) < 0.95 else Vector3.RIGHT)
		u = u.normalized()
		var v := d.cross(u)
		var turn := i * 0.95
		var mid := points[i] + (u * cos(turn) + v * sin(turn)) * out
		var r := thick * (1.0 + 0.12 * sin(i * 0.9)) * lerpf(1.0, 0.85, float(i) / rings)
		for k in SIDES + 1:
			var a := TAU * k / SIDES
			var n := u * cos(a) + v * sin(a)
			st.set_normal(n)
			st.set_uv(Vector2(float(k) / SIDES, shown * i / rings))
			st.add_vertex(mid + n * r)
	for i in rings:
		for k in SIDES:
			var a := (number * (rings + 1) + i) * (SIDES + 1) + k
			for x: int in [a, a + SIDES + 1, a + 1, a + 1, a + SIDES + 1, a + SIDES + 2]:
				st.add_index(x)
