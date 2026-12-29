extends Node3D
## Where the strongman's ultimate takes place: a red ring full of haze and stage lights, seen by nobody but him and the one he has hold of, through
## cameras of its own (frame(), called by View). For everybody else the same throw happens in the arena, and nobody can get at the two meanwhile.
## Looks only; every machine has its own.
## Places are seen from him as he stood when he caught them: x to his left, y up, z ahead, from the floor.

const LOOK := preload("res://src/fx/shaders/storm_stage.gdshader")
const FIRE := preload("res://src/fx/shaders/stage_fire.gdshader")
const LAMP := preload("res://src/fx/shaders/stage_lamp.gdshader")
const BODIES := 3 ## The render layers of everybody and everything outside.

const UP := 4.08 ## Off the floor, as in zangief.gd.

## [from, where the camera stands, where it looks, lens, where both have got to by the end of it]. "up": goes up with them that much.
const SHOTS := [
	[0.0, Vector3(0.5, 0.6, 2.6), Vector3(0, 1.45, 0), 46.0, Vector3(0.25, 0.0, 0.3), 0.0], # The roar.
	[1.1, Vector3(-2.0, 1.75, 1.7), Vector3(0, 1.5, 0.5), 36.0, Vector3(0.35, -0.1, -0.1), 0.0], # A hand on their head.
	[1.4, Vector3(-2.3, 0.6, 2.4), Vector3(0, 1.0, 0.6), 48.0, Vector3(0.1, 0, 0.1), 0.0], # Down.
	[1.98, Vector3(-0.9, 0.42, 3.7), Vector3(0, 1.25, 0), 40.0, Vector3(0.9, 0.05, -0.1), 0.0], # The house loves him.
	[2.86, Vector3(-1.5, 0.95, 2.3), Vector3(-0.1, 0.65, 0.8), 38.0, Vector3(0.15, 0, -0.2), 0.0], # And back to work.
	[3.14, Vector3(-2.7, 0.9, 1.9), Vector3(0, 1.45, 0.3), 46.0, Vector3(0.1, 0.1, -0.1), 0.0], # Up by the wrist,
	[3.42, Vector3(0.9, 0.95, 3.0), Vector3(0, 1.55, 0), 42.0, Vector3(-0.5, 0.1, -0.35), 0.0], # onto his shoulders.
	[3.86, Vector3(-2.3, 0.2, -2.1), Vector3(0, 0.6, 0), 34.0, Vector3(0.1, 0, 0.1), 0.0], # His boots.
	[UP, Vector3(1.9, 0.5, 3.6), Vector3(0, 1.3, 0), 50.0, Vector3(-0.8, 0, 0.4), 1.0], # Up they go,
	[4.78, Vector3(0, 0.5, 7.0), Vector3(0, 0.7, 0), 52.0, Vector3(0, 0, 0.3), 0.85], # under the lights,
	[5.28, Vector3(1.9, 0.4, 2.9), Vector3(0, 1.0, 0.2), 52.0, Vector3(0, 0, 0.2), 0.6], # down,
	[5.76, Vector3(0.0, 5.0, 4.4), Vector3(0, 0, 0.35), 56.0, Vector3(0, 1.0, 0.7), 0.0], # and the floor from above.
]

static var _all: Array = []

var c: Cast
var f: Fighter
var v: Fighter
var mask := 0
var high := 0.0 ## How far up they are.
var _env: Environment
var _parts: Array[ShaderMaterial] = []
var _lamps: Array[ShaderMaterial] = []
var _fires: Array[ShaderMaterial] = []
var _key := SpotLight3D.new()
var _rim := SpotLight3D.new()
var _note := Label3D.new()
var _films := {} ## The cameras that show it.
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
	var at := f.global_position
	var under := c.arena.ray(at + Vector3.UP * 0.8, at + Vector3.DOWN * 3.0)
	if not under.is_empty():
		at.y = under.position.y
	global_transform = Transform3D(Basis(Vector3.UP, f.facing + PI), at)
	f.seen_by = mask | BODIES
	v.seen_by = BODIES # Not in the way while he roars.
	_note.text = "CAN'T BE HIT"
	_note.font = Type.bold()
	_note.font_size = 72
	_note.outline_size = 20
	_note.modulate = Color("ff4a3e")
	_note.pixel_size = 0.0055
	_note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_note)
	_build()
	_all.append(self)


func _build() -> void:
	var haze := SphereMesh.new()
	haze.radius = 15.0
	haze.height = 30.0
	_piece(haze, 0.0)
	var deck := CylinderMesh.new()
	deck.top_radius = 14.0
	deck.bottom_radius = 14.0
	deck.height = 0.02
	deck.radial_segments = 48
	_piece(deck, 1.0).position.y = -0.02
	for i in 30: # All the way round, and two rows that run together behind him.
		var a := TAU * i / 18.0
		var place := Vector3(sin(a) * 11.5, 5.6 + 0.5 * sin(i * 2.4), cos(a) * 11.5) if i < 18 else Vector3((1.6 + (i - 18) / 2 * 1.0) * (1.0 if i % 2 else -1.0), 5.0 + (i - 18) / 2 * 1.15, -9.5)
		_lamp(place, 2.3)
	for x: float in [-1.0, 1.0]:
		_lamp(Vector3(x * 1.7, 5.2, -9.0), 7.0)
	for i in 6:
		var q := QuadMesh.new()
		q.size = Vector2(1.7 + 0.35 * (i % 3), 2.6 + 0.6 * (i % 3))
		var m := ShaderMaterial.new()
		m.shader = FIRE
		m.set_shader_parameter("dust", preload("res://assets/fx/quake/dust_a.png"))
		m.set_shader_parameter("shift", i * 0.37)
		_fires.append(m)
		_add(q, m).position = Vector3((1.25 + 0.75 * (i / 2)) * (1.0 if i % 2 else -1.0), q.size.y * 0.5 - 0.1, [-0.7, -1.3, 0.3][i / 2])
	for l: SpotLight3D in [_key, _rim]:
		l.layers = mask
		l.spot_range = 16.0
		l.spot_angle = 50.0
		l.shadow_enabled = false
		add_child(l)
	_key.position = Vector3(2.5, 4.5, 5.0)
	_key.light_color = Color(1.0, 0.86, 0.76)
	_key.light_energy = 6.0
	_rim.position = Vector3(-1.5, 5.0, -5.0)
	_rim.light_color = Color(1.0, 0.5, 0.25)
	_rim.light_energy = 16.0
	_env = Environment.new()
	var now := get_world_3d().environment
	if now:
		_env = now.duplicate()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.03, 0.0, 0.0)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(1.0, 0.62, 0.56)
	_env.ambient_light_energy = 0.45
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	for off: String in ["fog_enabled", "volumetric_fog_enabled", "sdfgi_enabled", "ssr_enabled"]:
		_env.set(off, false)


func _piece(mesh: Mesh, ground: float) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = LOOK
	m.set_shader_parameter("dust", preload("res://assets/fx/quake/dust_a.png"))
	m.set_shader_parameter("cracks", preload("res://assets/fx/quake/cracks.png"))
	m.set_shader_parameter("ground", ground)
	_parts.append(m)
	return _add(mesh, m)


func _lamp(at: Vector3, size: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := ShaderMaterial.new()
	m.shader = LAMP
	_lamps.append(m)
	_add(q, m).position = at


func _add(mesh: Mesh, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.layers = mask
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(n)
	return n


## Makes something both the ring and the arena can see: whatever this adds to the effects.
func put(what: Callable, only_here := false) -> void:
	var fx := c.arena.fx
	var before := fx.get_child_count()
	what.call()
	for i in range(before, fx.get_child_count()):
		show_here(fx.get_child(i), only_here)


func show_here(n: Node, only_here := false) -> void:
	for g: Node in [n] + n.find_children("*", "VisualInstance3D", true, false):
		if g is VisualInstance3D:
			g.layers = mask | (0 if only_here else 1)


func _process(_dt: float) -> void:
	if _shut:
		return
	if not is_instance_valid(f) or not is_instance_valid(v) or f.cast != c or not f.alive() or not v.alive():
		close()
		return
	var t := c.t
	v.seen_by = BODIES if t < 1.06 else mask | BODIES
	_note.position = Vector3(0, high + 3.1, 0)
	var fire := smoothstep(1.12, 1.06, t)
	var after := maxf(t - 5.55, 0.0)
	for m in _parts:
		m.set_shader_parameter("fire", fire)
		m.set_shader_parameter("dark", 1.0 if t > 5.76 else 0.0)
		m.set_shader_parameter("burst", after * 1.9)
	for m in _fires:
		m.set_shader_parameter("power", fire * smoothstep(0.3, 0.55, t))
	var power := 0.5 + 0.5 * smoothstep(0.35, 0.6, t)
	if t > 4.78 and t < 5.28: # Right into the lens.
		power = 2.2
	elif t > 5.76:
		power = 0.0
	for m in _lamps:
		m.set_shader_parameter("power", power)
	_key.light_color = Color(1.0, 0.86, 0.76).lerp(Color(1.0, 0.42, 0.08), maxf(fire, smoothstep(5.5, 5.56, t)))
	_key.light_energy = 6.0 + 9.0 * fire + 16.0 * smoothstep(0.35, 0.0, after) * float(after > 0.0)
	for l: SpotLight3D in [_key, _rim]:
		l.look_at(to_global(Vector3(0, 1.1 + high, 0.4)))


## Every picture of one view: true if it shows the ring now.
static func frame(view: View, _dt: float) -> bool:
	for s: Variant in _all:
		if is_instance_valid(s) and not s._shut and is_instance_valid(view.own) and view.own in [s.f, s.v]:
			s._film(view)
			return true
	return false


func _film(view: View) -> void:
	var t := c.t
	var i := SHOTS.size() - 1
	while i > 0 and float(SHOTS[i][0]) > t:
		i -= 1
	var shot: Array = SHOTS[i]
	var ends: float = SHOTS[i + 1][0] if i + 1 < SHOTS.size() else 6.2
	var from: float = maxf(shot[0], 0.34)
	var x := clampf((t - from) / (ends - from), 0.0, 1.0)
	x = 1.0 - (1.0 - x) * (1.0 - x) # Quick at first, then it creeps.
	var up := Vector3.UP * high
	var at: Vector3 = shot[1] + (shot[4] as Vector3) * x
	if SHOTS[i][0] == UP:
		at += up * 0.45
	view._shake = move_toward(view._shake, 0.0, get_process_delta_time() * 1.9)
	var s := view._shake * view._shake * 0.12
	var clock := view._t
	at += Vector3(sin(clock * 71.0), sin(clock * 83.0 + 1.0), 0) * s
	view.cam.global_position = to_global(at)
	view.cam.look_at(to_global((shot[2] as Vector3) + up * float(shot[5])), Vector3.UP)
	view.cam.fov = shot[3]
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
			one.seen_by = 0
			one.unbuff("ring")
	for cam: Variant in _films:
		if is_instance_valid(cam):
			cam.environment = null
	queue_free()


func _exit_tree() -> void:
	close()
