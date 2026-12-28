extends RefCounted
## What Koishi's second set of moves is made of: hearts cut into the air, her cords, a thorny vine, a rosebud, a jagged string.

const Ring := preload("res://src/roster/parts/danmaku_ring.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")

const CORD := Color("4a2391")
const TIP := Color("9550e6")
const PINK := Color("e83cf2")
const BLUE := Color("5f9dff")
const ROSE := Color("f06a08")
const BLOOD := Color("ff1f3d")

const STROKE := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 tint; uniform float drawn = 0.0; uniform float left = 1.0;
void fragment() { // UV.x runs along the stroke, UV.y across it.
	float there = smoothstep(0.0, 0.06, drawn - UV.x);
	float edge = 1.0 - pow(abs(UV.y * 2.0 - 1.0), 2.5);
	ALBEDO = mix(tint, vec3(1.0), smoothstep(0.75, 1.0, edge) * 0.4) * 1.25;
	ALPHA = there * edge * left * (0.55 + 0.45 * UV.x);
}"
static var _stroke: Shader
static var _halves := {}


# --- Hearts ----------------------------------------------------------------------------------------------------------

## Half a heart as one sweep of a blade, from the notch round the outside and on past the tip. side: 1 right, -1 left.
static func _half(side: float) -> ArrayMesh:
	if _halves.has(side):
		return _halves[side]
	const N := 40
	var line := PackedVector2Array()
	for i in N + 1:
		var s := 1.3 * i / N
		var p := Ring._heart_edge(minf(s, 1.0) * 0.5)
		if s > 1.0:
			p += Vector2(-0.75, -0.8) * (s - 1.0) * 1.6
		line.append(Vector2(p.x * side, p.y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in N + 1:
		var x := float(i) / N
		var way := (line[mini(i + 1, N)] - line[maxi(i - 1, 0)]).normalized()
		var wide := way.orthogonal() * (0.02 + 0.17 * pow(sin(x * PI), 0.7))
		for e: float in [0.0, 1.0]:
			var p := line[i] + wide * (e * 2.0 - 1.0)
			st.set_uv(Vector2(x, e))
			st.add_vertex(Vector3(p.x, p.y, 0.0))
	_halves[side] = st.commit()
	return _halves[side]


## Two strokes in the air in front of her, first the pink one, then the blue one, that together are a heart.
static func heart(c: Cast, ahead: float, size: float, gap: float) -> void:
	if _stroke == null:
		_stroke = Shader.new()
		_stroke.code = STROKE
	var n := Node3D.new()
	c.fx().add_child(n)
	n.global_position = c.f.center() + c.flat() * ahead + Vector3.UP * 0.1
	n.rotation = Vector3(0, atan2(-c.flat().x, -c.flat().z), deg_to_rad(-14.0))
	n.scale = Vector3.ONE * size * c.f.size()
	var t := n.create_tween().set_parallel()
	for side: float in [1.0, -1.0]:
		var m := ShaderMaterial.new()
		m.shader = _stroke
		var col := PINK if side > 0.0 else BLUE
		m.set_shader_parameter("tint", Vector3(col.r, col.g, col.b))
		n.add_child(Kit.shape(_half(side), m))
		var wait := 0.0 if side > 0.0 else gap
		t.tween_method(func(x: float) -> void: m.set_shader_parameter("drawn", x), 0.0, 1.1, 0.09).set_delay(wait)
		t.tween_method(func(x: float) -> void: m.set_shader_parameter("left", x), 1.0, 0.0, 0.45).set_delay(gap + 0.18)
	t.chain().tween_callback(n.queue_free)


# --- Cords -----------------------------------------------------------------------------------------------------------

## A flat heart, seen from both sides, its tip toward +Y.
static func tip(size: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: float in [1.0, -1.0]:
		for i in 28:
			var a := Ring._heart_edge(i / 28.0) * -size
			var b := Ring._heart_edge((i + 1) / 28.0) * -size
			for p: Vector3 in [Vector3(0, 0, 0.3 * size * face), Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0)]:
				st.set_normal(Vector3(p.x * 0.5, p.y * 0.5, size * face).normalized())
				st.add_vertex(p)
	var m := Kit.glow(TIP, 0.7)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return Kit.shape(st.commit(), m)


## Both cords shoot out of her sleeve with a heart at the end, stay for a moment, and curl back.
static func thrust(c: Cast, way: Vector3, far: float, stay: float) -> void:
	var n := Node3D.new()
	c.f.add_child(n)
	n.position = Vector3.UP * c.f.def.height * 0.68 * c.f.size()
	n.quaternion = Quaternion(Vector3.UP, way) if way.y > -0.99 else Quaternion(Vector3.RIGHT, PI)
	var hearts := []
	var cords := []
	for side: float in [-1.0, 1.0]:
		var cord := Kit.shape(Kit2.tube(0.045, 0.045, 1.0, 8), Kit.glow(CORD, 0.5))
		var end := tip(0.24)
		n.add_child(cord)
		n.add_child(end)
		cords.append(cord)
		hearts.append(end)
	var show := func(x: float, loose: float) -> void:
		for i in 2:
			var side := i * 2.0 - 1.0
			var at := Vector3(side * (0.05 + 0.4 * loose), 0.4 + (far - 0.4) * x, 0.3 * loose * side)
			(hearts[i] as Node3D).position = at
			(hearts[i] as Node3D).rotation = Vector3(0, side * 0.25, -side * loose * 1.2)
			var from := Vector3(0, 0.35, 0)
			var d := at - from
			var cord := cords[i] as Node3D
			cord.position = (from + at) * 0.5
			cord.basis = Basis(Quaternion(Vector3.UP, d.normalized()) if d.length() > 0.05 else Quaternion.IDENTITY).scaled_local(Vector3(1, maxf(d.length(), 0.05), 1))
	show.call(0.05, 0.0)
	var t := n.create_tween()
	t.tween_method(func(x: float) -> void: show.call(x, 0.0), 0.05, 1.0, 0.05)
	t.tween_interval(stay)
	t.tween_method(func(x: float) -> void: show.call(1.0 - 0.95 * x, sin(x * PI)), 0.0, 1.0, 0.13)
	t.tween_callback(n.queue_free)


## Cords spread out round somebody like the bars of a round cage, tied together at the far end. To be scaled.
static func cage() -> Node3D:
	var n := Node3D.new()
	for i in 4:
		var hoop := Kit.shape(Kit2.hoop(0.965, 1.0), Kit.glow(CORD, 0.6))
		hoop.basis = Basis(Vector3.FORWARD, PI * i / 4.0) * Basis(Vector3.BACK, PI * 0.5)
		n.add_child(hoop)
	for i in 6:
		var p := tip(0.2)
		p.basis = Basis(Vector3.FORWARD, TAU * i / 6.0)
		p.position = Vector3(0, 0, -1.02) + p.basis.y * 0.16
		n.add_child(p)
	return n


# --- Roses -----------------------------------------------------------------------------------------------------------

## A closed rose big enough for somebody to be in: a ball, and its petals in front of it from wherever it is seen.
static func bud() -> Node3D:
	if _front == null:
		var st := SurfaceTool.new()
		st.append_from(Ring._mesh("rose"), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.45)))
		_front = st.commit()
	var n := Node3D.new()
	n.add_child(Kit.orb(0.5, Kit.glow(Color("a8101a"), 0.3)))
	var face := Kit.shape(_front, Ring._material("rose", Color("c4121e")))
	face.scale = Vector3.ONE * 1.12
	n.add_child(face)
	return n


static var _front: ArrayMesh


static func petals(c: Cast, at: Vector3, count: int, speed: float) -> void:
	c.fx().burst(at, {"count": count, "speed": speed, "color": Color("ff8a1a"), "add": false, "size": 0.34, "life": 0.9, "gravity": 5.0, "drag": 3.0})
	c.fx().burst(at, {"count": count / 2, "speed": speed * 0.7, "color": Color("ffc24a"), "add": false, "size": 0.2, "life": 0.7, "gravity": 4.0, "drag": 3.0})


static func rose(size: float) -> MeshInstance3D:
	var m := Kit.shape(Ring._mesh("rose"), Ring._material("rose", ROSE))
	m.scale = Vector3.ONE * size
	return m


## Where the middle of the vine is, that far along: it runs toward -Z.
static func on_vine(z: float) -> Vector3:
	return Vector3(sin(z * 2.1) * 0.13 + sin(z * 5.3) * 0.05, cos(z * 1.7) * 0.14 + sin(z * 4.1) * 0.05, -z)


static func vine(length: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 5
	var n := maxi(int(length * 4.0), 2)
	var rim := func(i: int, k: int) -> Vector3:
		return on_vine(length * i / n) + (Vector3.RIGHT * cos(TAU * k / SIDES) + Vector3.UP * sin(TAU * k / SIDES)) * 0.055 * (1.0 - 0.6 * i / n)
	for i in n:
		for k in SIDES:
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.add_vertex(rim.call(i + q[0], k + q[1]))
		var out := Vector3.RIGHT.rotated(Vector3.FORWARD, i * 2.4)
		var mid := on_vine(length * (i + 0.5) / n)
		for turned: Vector3 in [Vector3.FORWARD, out.cross(Vector3.FORWARD)]: # A thorn: two crossed blades.
			for p: Vector3 in [mid - turned * 0.05, mid + turned * 0.05, mid + out * 0.21]:
				st.add_vertex(p)
	st.generate_normals()
	var m := Kit.matte(Color("44661f"))
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return Kit.shape(st.commit(), m)


# --- The string ------------------------------------------------------------------------------------------------------

## A red line that jumps about. Drawn anew every tick with zigzag().
static func string() -> MeshInstance3D:
	var n := Kit.shape(ImmediateMesh.new(), Kit2.light_mat(BLOOD, 2.2, 1.0))
	n.top_level = true
	n.extra_cull_margin = 20.0
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return n


static func zigzag(n: MeshInstance3D, from: Vector3, to: Vector3, wide: float, wild: float) -> void:
	n.global_transform = Transform3D.IDENTITY
	var mesh := n.mesh as ImmediateMesh
	mesh.clear_surfaces()
	var d := to - from
	if d.length() < 0.1:
		return
	var side := d.cross(Vector3.UP).normalized() if absf(d.normalized().y) < 0.98 else Vector3.RIGHT
	var up := side.cross(d).normalized()
	var steps := maxi(int(d.length() / 0.55), 3)
	var line := []
	for i in steps + 1:
		var x := float(i) / steps
		var off := (side * randf_range(-1, 1) + up * randf_range(-1, 1)) * wild * sin(minf(x * 1.3, 1.0) * PI * 0.5) * (0.0 if i == steps else 1.0)
		line.append(from + d * x + off)
	for flat: Vector3 in [side, up]:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for p: Vector3 in line:
			mesh.surface_add_vertex(p - flat * wide)
			mesh.surface_add_vertex(p + flat * wide)
		mesh.surface_end()


## The tilted green ring round her, with something bright running along it.
static func halo() -> Node3D:
	var n := Node3D.new()
	var green := Color("4dff7a")
	n.add_child(Kit.shape(Kit2.hoop(1.27, 1.3), Kit2.light_mat(green, 1.4, 0.9)))
	var comet := Kit.shape(Ring._mesh("heart"), Ring._material("heart", Color("28d85a")))
	comet.name = "comet"
	comet.scale = Vector3.ONE * 0.24
	n.add_child(comet)
	comet.add_child(Fx.trail(green, 0.12))
	n.rotation = Vector3(0.12, 0, -0.3)
	return n


static func run_round(n: Node3D, a: float) -> void:
	(n.get_node("comet") as Node3D).position = Vector3(sin(a), 0, cos(a)) * 1.29
