extends Node3D
## A ring of bullets that grows out of one spot, as in the Touhou games: hearts, or round bullets of which a stretch blooms into
## roses while it sweeps round. All of a ring is drawn in one or two goes. Every machine flies its own copy; only the shooter's
## machine decides whom it hits.
## o: count, look ("heart" or "dot"), color, speed, slow (m/s it ends up at), life, size (radius of a bullet), turn (radians: where
##   the first bullet goes), swirl (radians it turns on the way out), slope (up per metre toward `ahead`), ahead (Vector3),
##   hug (true: follows the floor), hit (hit fields), rose_color, arc (radians that bloom), sweep (radians a second), start (radians),
##   rose_hit (hit fields), rose_size.

const SHADER := "shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color;
uniform vec4 heart : source_color;
uniform float bright = 1.0;
void vertex() { // Always seen from the front, its tip the way it flies.
	vec3 mid = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec2 way = (VIEW_MATRIX * vec4(normalize(MODEL_MATRIX[2].xyz), 0.0)).xy;
	vec2 u = -normalize(way + vec2(0.0, 0.0001));
	vec2 r = vec2(u.y, -u.x);
	VERTEX = mid + vec3(r * VERTEX.x + u * VERTEX.y, VERTEX.z) * length(MODEL_MATRIX[0].xyz) * smoothstep(0.8, 3.0, -mid.z); // Not in anybody's face.
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() { ALBEDO = mix(tint, heart, COLOR.r).rgb * bright; }"
const STEP := 1.5 ## Metres between two looks at the floor.

static var _meshes := {}
static var _mats := {}

var cast: Cast
var o := {}
var tag := "" ## Tells the rings of one move apart.
var age := 0.0
var _before := 0.0
var _frame := 0
var _n := 0
var _far := PackedFloat32Array() ## How far each bullet gets before it meets a wall.
var _floor: Array[PackedFloat32Array] = [] ## Height above the middle along each way.
var _dots: MultiMesh
var _roses: MultiMesh


## Lets one go. at: its middle.
static func launch(c: Cast, tag_: String, at: Vector3, fields: Dictionary) -> void:
	var r: Node3D = new()
	r.cast = c
	r.tag = tag_
	r.o = fields
	c.thing({"at": at, "look": r, "life": fields.life, "tick": func(_t: Thing, dt: float) -> void: r.fly(dt)})


## Heights of the floor and where the walls are, all round a spot. Rings from the same spot can share it.
static func survey(arena: Arena, at: Vector3, count: int, turn: float, far: float) -> Dictionary:
	var out := {"far": PackedFloat32Array(), "floor": [] as Array[PackedFloat32Array]}
	for i in count:
		var way := _way(turn + TAU * i / count)
		var high := PackedFloat32Array([0.0])
		var was := at
		var reach := far
		for k in range(1, int(ceilf(far / STEP)) + 1):
			var p := Vector3(at.x, was.y, at.z) + way * STEP * k
			var wall := arena.ray(was, p)
			if not wall.is_empty() and wall.normal.y < 0.5:
				reach = Vector2(wall.position.x - at.x, wall.position.z - at.z).length()
				break
			var down := arena.ray(p + Vector3.UP * 0.9, p + Vector3.DOWN * 3.4)
			if not down.is_empty(): # Over a drop it flies on level.
				p.y = down.position.y + 1.0
			high.append(p.y - at.y)
			was = p
		out.far.append(reach)
		out.floor.append(high)
	return out


static func _way(a: float) -> Vector3:
	return Vector3(-sin(a), 0.0, -cos(a))


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # Moves by its own clock, below.
	_n = o.count
	var turn: float = o.get("turn", 0.0)
	if o.get("hug", false):
		var s: Dictionary = o.get("ground", {})
		if s.is_empty():
			s = survey(cast.arena, global_position, _n, turn, reach_at(o.life))
		_far = s.far
		_floor = s.floor
	else:
		var last := reach_at(o.life)
		for i in _n:
			var to := global_position + _flat(i, last, last)
			var wall := cast.arena.ray(global_position, to)
			_far.append(INF if wall.is_empty() else Vector2(wall.position.x - global_position.x, wall.position.z - global_position.z).length())
	_dots = _many(o.get("look", "dot"), o.color, _n)
	if o.has("arc"):
		_roses = _many("rose", o.rose_color, _slots())
	_draw(0.0)


func _slots() -> int:
	return _n * 2


func _many(look: String, col: Color, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _mesh(look)
	mm.instance_count = count
	mm.visible_instance_count = 0
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = _material(look, col)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(m)
	return mm


## How far from the middle it is after t seconds: quick at first, then steady.
func reach_at(t: float) -> float:
	var slow: float = o.get("slow", o.speed)
	return 0.5 + slow * t + (float(o.speed) - slow) * 0.45 * (1.0 - exp(-t / 0.45))


## Seconds until it has got that far.
static func when(fields: Dictionary, far: float) -> float:
	var r: Node3D = new()
	r.o = fields
	var t := 0.0
	while t < float(fields.life) and r.reach_at(t) < far:
		t += 0.02
	r.free()
	return t


func _flat(i: int, r: float, whole := 0.0) -> Vector3:
	var a: float = float(o.get("turn", 0.0)) + TAU * i / _n
	if whole <= 0.0:
		a -= float(o.get("swirl", 0.0)) * exp(-(r - 0.5) / 2.2)
	return _lay(_way(a), r)


## A way along the floor, tipped toward where she aims.
func _lay(way: Vector3, r: float) -> Vector3:
	return way * r + Vector3.UP * way.dot(o.get("ahead", Vector3.FORWARD)) * float(o.get("slope", 0.0)) * r


func _spot(i: int, r: float) -> Vector3:
	var p := _flat(i, r)
	if not _floor.is_empty():
		p.y += _height(_floor[i], r)
	return p


static func _height(high: PackedFloat32Array, r: float) -> float:
	var x := r / STEP
	var k := mini(int(x), high.size() - 1)
	return lerpf(high[k], high[mini(k + 1, high.size() - 1)], clampf(x - k, 0.0, 1.0))


## Where the roses are now: how open the rose at this angle is, 0 to 1. The one in front has just opened, the last ones wither.
func _open(a: float, t: float) -> float:
	var sweep: float = o.sweep
	var arc: float = o.arc
	var behind := fposmod((float(o.start) + sweep * t - a) * signf(sweep), TAU) # Radians since the front came by.
	if behind > arc:
		return 0.0
	return minf(behind / 0.09, 1.0) * minf((arc - behind) / 0.16, 1.0)


func fly(dt: float) -> void:
	_before = age
	age += dt
	_frame = Engine.get_physics_frames()
	if cast.mine() and is_instance_valid(cast.f):
		_touch(reach_at(_before), reach_at(age))


func _process(_dt: float) -> void:
	var t := age
	if Engine.get_physics_frames() - _frame <= 1:
		t = lerpf(_before, age, Engine.get_physics_interpolation_fraction())
	_draw(t)


func _draw(t: float) -> void:
	var r := reach_at(t)
	var size: float = float(o.size) * minf(0.3 + t * 6.0, 1.0) * clampf((float(o.life) - t) / 0.25, 0.0, 1.0)
	var k := 0
	for i in _n:
		if r > _far[i]:
			continue
		var p := _spot(i, r)
		_dots.set_instance_transform(k, _facing(p, _spot(i, r + 0.2) - p, size))
		k += 1
	_dots.visible_instance_count = k
	if _roses == null:
		return
	k = 0
	var big: float = float(o.rose_size) * clampf((float(o.life) - t) / 0.25, 0.0, 1.0) * minf(0.35 + r / 6.0, 1.0)
	for j in _slots():
		var i := j >> 1
		if r > _far[i]:
			continue
		var a: float = float(o.get("turn", 0.0)) + TAU * j / _slots()
		var open := _open(a, t)
		if open <= 0.0:
			continue
		var rr: float = r + [-0.34, 0.3, 0.0, -0.12][j % 4] * float(o.rose_size) * 1.6
		var p := _lay(_way(a), rr)
		if not _floor.is_empty():
			p.y += _height(_floor[i], rr)
		p.y += [0.1, -0.2, 0.42, -0.36][j % 4] * float(o.rose_size)
		_roses.set_instance_transform(k, _facing(p, Vector3(sin(j * 2.4), cos(j * 2.4), sin(j * 1.3)), big * open * (1.0 + 0.25 * sin(open * PI))))
		k += 1
	_roses.visible_instance_count = k


## The shader only wants to know the size and the way it flies.
static func _facing(p: Vector3, way: Vector3, size: float) -> Transform3D:
	var z := way.normalized() if way.length_squared() > 0.000001 else Vector3.FORWARD
	var x := (Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z).scaled(Vector3.ONE * maxf(size, 0.001)), p)


func _touch(from: float, to: float) -> void:
	for v in cast.arena.targets(cast.f):
		var d := v.center() - global_position
		var far := Vector2(d.x, d.z).length()
		var wide: float = maxf(o.size, o.get("rose_size", 0.0)) + v.radius()
		if far < from - wide or far > to + wide:
			continue
		var tall := Vector3.UP * v.def.height * 0.38 * v.size()
		if o.has("arc") and _rose_on(v, d, far, tall):
			_strike(v, o.rose_hit, "rose", d)
			continue
		for i in _n:
			if to > _far[i]:
				continue
			var near := Geometry3D.get_closest_points_between_segments(_spot(i, from), _spot(i, to), d - tall, d + tall)
			if near[0].distance_to(near[1]) <= float(o.size) * 0.85 + v.radius():
				_strike(v, o.hit, "", d)
				break


## Is somebody among the roses?
func _rose_on(v: Fighter, d: Vector3, far: float, tall: Vector3) -> bool:
	var r := reach_at(age)
	if absf(far - r) > float(o.rose_size) * 0.9 + v.radius():
		return false
	var a := atan2(-d.x, -d.z)
	var spare := (float(o.rose_size) * 0.5 + v.radius()) / maxf(far, 1.0) # Their shoulders count too.
	if _open(a, age) < 0.4 and _open(a + spare, age) < 0.4 and _open(a - spare, age) < 0.4:
		return false
	var i := posmod(roundi((a - float(o.get("turn", 0.0))) / TAU * _n), _n)
	if r > _far[i]:
		return false
	var high := _spot(i, r).y
	return high > d.y - tall.y - float(o.rose_size) and high < d.y + tall.y + float(o.rose_size)


func _strike(v: Fighter, hit: Dictionary, kind: String, d: Vector3) -> void:
	var back := Vector3(d.x, 0, d.z).limit_length(1.2)
	if cast.arena.wall_between(v.center() - back, v.center()): # A wall somebody made since.
		return
	var h := hit.duplicate()
	h.merge({"melee": false, "flurry": true, "key": tag + kind, "dir": Vector3(d.x, 0, d.z)})
	cast.hit(v, h)


# --- Looks -----------------------------------------------------------------------------------------------------------

static func _material(look: String, col: Color) -> ShaderMaterial:
	var id := look + col.to_html()
	if not _mats.has(id):
		var m := ShaderMaterial.new()
		var s: Shader = _mats.get_or_add("shader", Shader.new())
		if s.code == "":
			s.code = SHADER
		m.shader = s
		m.set_shader_parameter("tint", col)
		m.set_shader_parameter("heart", Color("fff4fb") if look != "rose" else Color(minf(col.r + 0.22, 1.0), minf(col.g + 0.3, 1.0), minf(col.b + 0.12, 1.0)))
		m.set_shader_parameter("bright", 1.0)
		_mats[id] = m
	return _mats[id]


## Flat pictures, about 1 in radius. Red says how much of the light colour there is: the rim has none.
static func _mesh(look: String) -> ArrayMesh:
	if _meshes.has(look):
		return _meshes[look]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match look:
		"heart":
			_blob(st, 48, _heart_edge, [[1.0, 0.0, 0.0], [0.0, 0.0, 0.01]])
			_blob(st, 48, func(x: float) -> Vector2: # The same line all round.
				var on := _heart_edge(x + 0.004) - _heart_edge(x - 0.004)
				var p := _heart_edge(x)
				var q := p + Vector2(on.y, -on.x).normalized() * 0.11
				return Vector2(0.0 if absf(p.x) < 0.02 or p.x * q.x < 0.0 else q.x, maxf(q.y, -0.72)), [[1.0, 0.75, 0.02], [0.82, 1.0, 0.03], [0.0, 1.0, 0.04]])
		"dot":
			_blob(st, 20, func(x: float) -> Vector2: return Vector2.from_angle(x * TAU), [[1.0, 0.0, 0.0], [0.7, 0.12, 0.02], [0.52, 1.0, 0.03], [0.0, 1.0, 0.05]])
		"rose":
			var high := 0.0
			for layer: Array in [[6, 0.52, 0.5, 0.0], [5, 0.36, 0.42, 0.5], [4, 0.22, 0.32, 0.2], [3, 0.1, 0.2, 0.9]]: # Petals, how far out, how big, turned.
				for p in int(layer[0]):
					var way := Vector2.from_angle(TAU * p / float(layer[0]) + layer[3])
					high += 0.01
					var mid := Vector3(way.x * layer[1], way.y * layer[1], high)
					var across: Vector2 = way.orthogonal()
					var big: float = layer[2]
					_blob(st, 12, func(x: float) -> Vector2:
						var c := Vector2.from_angle(x * TAU)
						return (way * c.x * 0.92 + across * c.y * 1.12) * big, [[1.0, 0.75, 0.0], [0.88, 0.3, 0.002], [0.0, 0.0, 0.004]], mid)
	_meshes[look] = st.commit()
	return _meshes[look]


static func _heart_edge(x: float) -> Vector2:
	var a := x * TAU
	return Vector2(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a) + 2.0) / 16.0


## An outline filled from the rim in. rings: [how big, how light, how high].
static func _blob(st: SurfaceTool, sides: int, edge: Callable, rings: Array, mid := Vector3.ZERO) -> void:
	for k in rings.size() - 1:
		for i in sides:
			var e := [edge.call(float(i) / sides), edge.call(float(i + 1) / sides)]
			for q: Array in [[0, k], [1, k], [1, k + 1], [0, k], [1, k + 1], [0, k + 1]]:
				var ring: Array = rings[q[1]]
				var p: Vector2 = e[q[0]] * float(ring[0])
				st.set_color(Color(maxf(ring[1], 0.0), 0, 0))
				st.add_vertex(mid + Vector3(p.x, p.y, ring[2]))


## The red circle with a star that lies under her while she casts. Turns by itself.
static func circle(radius: float, col: Color) -> Node3D:
	const Kit := preload("res://src/roster/parts/crew_kit.gd")
	var n := Node3D.new()
	var line := Kit.glow(col, 1.4, 0.85)
	line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for r: Array in [[1.0, 0.035], [0.9, 0.018], [0.52, 0.018]]:
		var t := TorusMesh.new()
		t.outer_radius = radius * r[0]
		t.inner_radius = radius * (r[0] - r[1])
		t.rings = 56
		t.ring_segments = 4
		var m := Kit.shape(t, line)
		m.scale.y = 0.15
		n.add_child(m)
	var side := radius * 0.9 * sqrt(3.0)
	for i in 6: # Two triangles make the star.
		var b := Kit.bar(Vector3(side, 0.012, radius * 0.022), line)
		var a := TAU * (i / 3) / 6.0 + TAU * (i % 3) / 3.0
		b.position = Vector3(sin(a), 0, cos(a)) * radius * 0.45
		b.rotation.y = a
		n.add_child(b)
	n.add_child(Kit.disc(radius, 0.006, Kit.glow(col.darkened(0.8), 0.15, 0.45)))
	return n
