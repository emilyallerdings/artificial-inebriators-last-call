extends Node3D
## What a parried heart attack looks like: eyes that burn white, two yellow beams out of them that nobody steers, lightning all over,
## a red face, and one long scream. The beams hit on the owner's machine. Lives on the fighter until it is over.

const HOT := Color(3.2, 2.5, 0.7)
const YELLOW := Color("ffd21e")
const FAR := 45.0
const EVERY := 0.2 ## Seconds between hits.
const DAMAGE := 2.6
const EYE := Vector3(0.043, 1.65, 0.185) ## In his model, for the left one.

var f: Fighter
var secs := 10.0
var t := 0.0
var _core: Array[MeshInstance3D] = []
var _glow: Array[MeshInstance3D] = []
var _flare: Array[MeshInstance3D] = []
var _bolts: MeshInstance3D
var _lamp := OmniLight3D.new()
var _head: Node3D
var _offset := Vector3.ZERO
var _wait := 0.0
var _flick := 0.0
var _skin: Array[BaseMaterial3D] = []
var _scream := AudioStreamPlayer3D.new()
var _line := AudioStreamPlayer3D.new() ## The flat one, at the very end.
var _beat := 0.25


static func on(who: Fighter, secs_: float) -> Node3D:
	var n: Node3D = (load("res://src/roster/parts/heart_attack.gd") as GDScript).new()
	n.f = who
	n.secs = secs_
	who.add_child(n)
	return n


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY
	_head = f.body.socket("DEF-head")
	_offset = f.body.poser.sk.get_bone_global_rest(f.body.poser._find("DEF-head")).origin
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 1.0
	tube.radial_segments = 10
	tube.cap_top = false
	tube.cap_bottom = false
	for i in 2:
		_core.append(_part(tube, _paint(Color(2.2, 1.8, 0.55, 1.0))))
		_glow.append(_part(tube, _paint(Color(1.0, 0.62, 0.03, 0.4))))
		var q := QuadMesh.new()
		var m := _paint(HOT)
		m.albedo_texture = Fx.dot()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		_flare.append(_part(q, m))
	var live := _paint(Color(1.9, 1.6, 0.55))
	live.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bolts = _part(ImmediateMesh.new(), live)
	_lamp.light_color = YELLOW
	_lamp.omni_range = 11.0
	add_child(_lamp)
	for m: BaseMaterial3D in f.body.materials:
		if "Skin" in m.resource_name:
			_skin.append(m)
	_scream.stream = Sfx.clip("voice/epic_gamer/heart_attack")
	_scream.bus = &"Voice"
	_scream.unit_size = 22.0
	_scream.max_distance = 120.0
	add_child(_scream)
	_scream.play()
	_line.stream = Sfx.clip("sfx/epic_gamer/flatline")
	_line.bus = &"Sfx"
	_line.unit_size = 14.0
	_line.max_distance = 90.0
	add_child(_line)


func _exit_tree() -> void:
	for m in _skin:
		m.albedo_color = Color.WHITE


func _part(mesh: Mesh, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


static func _paint(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = c
	return m


func _eye(i: int) -> Vector3:
	return _head.global_transform * (EYE * Vector3(1 if i == 0 else -1, 1, 1) - _offset)


## Where a beam goes: roughly ahead, thrown about by the pain. The same on every machine, give or take.
func _way(i: int) -> Vector3:
	var k := t * 1.15 + i * 0.35
	var around := 0.62 * sin(k * 2.9) + 0.42 * sin(k * 6.7 + 1.0) + (0.12 if i == 0 else -0.12)
	var up := 0.02 + 0.2 * sin(k * 3.7 + 2.0) + 0.16 * sin(k * 8.3)
	return Basis(Vector3.UP, f.intent.yaw + around) * Basis(Vector3.RIGHT, up) * Vector3.FORWARD


func _reach(from: Vector3, way: Vector3) -> Dictionary:
	return f.arena.ray(from, from + way * FAR)


func _physics_process(dt: float) -> void:
	if not f.alive():
		queue_free()
		return
	if f.flag("stopped"):
		return
	t += dt
	_wait -= dt
	_heart(dt)
	if _wait > 0.0 or not f.arena.running():
		return
	_wait = EVERY
	for i in 2:
		var from := _eye(i)
		var way := _way(i)
		var wall := _reach(from, way)
		var end: Vector3 = wall.position if not wall.is_empty() else from + way * FAR
		if not wall.is_empty():
			f.arena.fx.sparks(end, wall.normal, YELLOW, 7, 9.0)
			f.arena.fx.smoke(end + wall.normal * 0.15, 0.35, Color(0.12, 0.1, 0.08, 0.5), 3, 0.8)
		if not f.is_local:
			continue
		for v in f.arena.enemies(f):
			var near := Geometry3D.get_closest_point_to_segment(v.center(), from, end)
			if near.distance_to(v.center()) < v.radius() + 0.45 and not v.untouchable():
				f.arena.report_hit(f, v, {"dmg": DAMAGE, "knock": 4.0, "lift": 0.2, "stun": 0.12, "melee": false, "flurry": true, "sound": "sfx/epic_gamer/zap", "tag": "eyes"}, way)
	if int(t / EVERY) % 4 == 0:
		Sfx.at("sfx/epic_gamer/zap", f.head_point(), -7.0, randf_range(0.7, 1.2))


## Beats faster and faster, and in the last second not at all.
func _heart(dt: float) -> void:
	if t > secs - 1.0:
		if not _line.playing:
			_line.play()
		_line.global_position = f.center()
		return
	_beat -= dt
	if _beat <= 0.0:
		var late := t / secs
		_beat = lerpf(0.62, 0.3, late)
		Sfx.at("sfx/epic_gamer/heart", f.center(), 5.0, lerpf(1.0, 1.5, late))


func _process(dt: float) -> void:
	if not is_instance_valid(f) or not f.alive():
		return
	var late := clampf(t / secs, 0.0, 1.0)
	_flick -= dt
	var anew := _flick <= 0.0
	if anew:
		_flick = 0.045
	var im := _bolts.mesh as ImmediateMesh
	if anew:
		im.clear_surfaces()
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var from := _eye(i)
		var way := _way(i)
		var wall := _reach(from, way)
		var end: Vector3 = wall.position if not wall.is_empty() else from + way * FAR
		var fat := 0.022 + 0.009 * sin(t * 61.0 + i) + 0.012 * late
		_tube(_core[i], from, end, fat)
		_tube(_glow[i], from, end, fat * 3.0)
		_flare[i].global_position = from + way * 0.03
		_flare[i].scale = Vector3.ONE * (0.13 + 0.04 * sin(t * 47.0 + i * 2.0) + 0.05 * late)
		if anew:
			var long := from.distance_to(end)
			_bolt(im, from, end, minf(0.1 + 0.012 * long, 0.32), 0.012, clampi(int(long * 2.2), 6, 70)) # Round the beam.
			var out := (way.cross(Vector3.UP) * (1.0 if i == 1 else -1.0) + Vector3(randf_range(-0.5, 0.5), randf_range(-0.3, 0.9), randf_range(-0.5, 0.5))).normalized()
			_bolt(im, from, from + out * randf_range(0.6, 1.5), 0.12, 0.013, 7) # Out of the corner of the eye.
	if anew:
		for k in 2 + int(3.0 * late): # Over his body and into the floor.
			var a := randf() * TAU
			var side := Vector3(cos(a), 0, sin(a)) * f.radius()
			_bolt(im, f.head_point() + side * 0.4, f.global_position + side * randf_range(1.2, 3.0), 0.2, 0.01, 11)
		im.surface_end()
		_lamp.light_energy = randf_range(0.8, 2.2) * (1.0 + late)
	_scream.global_position = f.head_point() # This node stays at the middle of the map.
	_lamp.global_position = f.head_point() + _way(0) * 0.6
	for m in _skin:
		m.albedo_color = Color.WHITE.lerp(Color(1.0, 0.36, 0.3), (0.5 + 0.3 * late) * (0.75 + 0.25 * sin(t * (7.0 + 14.0 * late))))


static func _tube(m: MeshInstance3D, a: Vector3, b: Vector3, r: float) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	m.global_transform = Transform3D(Basis(x * r, y * a.distance_to(b), x.cross(y) * r), (a + b) * 0.5)


## Two crossed ribbons along a jagged line, so it has a width from everywhere.
static func _bolt(im: ImmediateMesh, a: Vector3, b: Vector3, wild: float, wide: float, bits: int) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	var last := a
	for i in range(1, bits + 1):
		var u := i / float(bits)
		var p := a.lerp(b, u)
		if i < bits:
			p += (x * randf_range(-1, 1) + z * randf_range(-1, 1)) * wild
		var w := wide * (1.0 - 0.6 * u)
		for s: Vector3 in [x * w, z * w]:
			for v: Vector3 in [last - s, last + s, p + s, last - s, p + s, p - s]:
				im.surface_add_vertex(v)
		last = p
