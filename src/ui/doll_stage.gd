class_name DollStage
extends SubViewportContainer
## A little lit stage of its own for showing fighters in the menus: warm key light, blue fill, pink light from behind.

var port := SubViewport.new()
var cam := Camera3D.new()
var dolls: Array[Doll] = []
var _want := ""
var _alt := 0
var _wait := 0.0
var _loading := ""
var _t := 0.0
var _sway := false


func _init() -> void:
	stretch = true
	mouse_filter = MOUSE_FILTER_IGNORE
	port.own_world_3d = true
	port.transparent_bg = true
	port.msaa_3d = Viewport.MSAA_4X
	port.positional_shadow_atlas_size = 2048
	add_child(port)
	port.add_child(cam)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("7a6a90")
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.ssao_enabled = true
	cam.environment = e
	cam.current = true
	_spot(Vector3(-2.6, 3.4, -3.4), Color("ffd2a0"), 9.0, true)
	_spot(Vector3(3.6, 2.0, -3.0), Color("6fb6ff"), 3.5, false)
	_spot(Vector3(2.4, 3.2, 3.0), Look.PINK, 14.0, false)
	_spot(Vector3(-2.8, 2.6, 3.0), Color("ff9a4a"), 9.0, false)


func _spot(from: Vector3, color: Color, energy: float, shadow: bool) -> void:
	var l := SpotLight3D.new()
	port.add_child(l)
	l.look_at_from_position(from, Vector3(0, 1.0, 0))
	l.light_color = color
	l.light_energy = energy
	l.spot_range = 12.0
	l.spot_angle = 44.0
	l.shadow_enabled = shadow


## A round bar table to stand on.
func pedestal(at: Vector3, r: float, h: float, color: Color) -> void:
	for part: Array in [[r, h, 0.0, ArenaMap.mat("Wood095", Color("6a4230"), 1.2, {"roughness": 0.45})], [r + 0.03, 0.05, 0.0, ArenaMap.paint(Color("d8a24a"), 0.28, 1.0)], [r + 0.012, 0.035, -0.1, ArenaMap.glow(color, 1.7)]]:
		var c := CylinderMesh.new()
		c.top_radius = part[0]
		c.bottom_radius = part[0]
		c.height = part[1]
		c.radial_segments = 64
		var m := MeshInstance3D.new()
		m.mesh = c
		m.material_override = part[3]
		port.add_child(m)
		m.position = at + Vector3(0, -part[1] * 0.5 + part[2] - (0.002 if part[1] == h else 0.0), 0)


func add_doll(at := Vector3.ZERO, yaw := 0.0) -> Doll:
	var d := Doll.new()
	port.add_child(d)
	d.position = at
	d.rotation_degrees.y = yaw
	dolls.append(d)
	return d


## One big fighter, swapped smoothly while somebody browses: loads in the background.
func browse(id: String, alt := 0) -> void:
	if dolls.is_empty():
		pedestal(Vector3.ZERO, 0.95, 0.5, Look.PINK)
		add_doll()
		_sway = true
	if id == _want and alt == _alt:
		return
	_want = id
	_alt = alt
	_wait = 0.09
	if id == "random":
		dolls[0].clear()


func _process(dt: float) -> void:
	_t += dt
	if _sway:
		dolls[0].rotation_degrees.y = 18.0 + sin(_t * 0.6) * 16.0
	if _wait <= 0.0:
		return
	_wait -= dt
	if _wait > 0.0:
		return
	if _want == "random" or Game.def(_want) == null:
		return
	var path := Game.looks_file(_want)
	if ResourceLoader.exists(path):
		if _loading != path:
			_loading = path
			ResourceLoader.load_threaded_request(path)
		var how := ResourceLoader.load_threaded_get_status(path)
		if how == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_wait = 0.02
			return
		if how == ResourceLoader.THREAD_LOAD_LOADED:
			var _keep := ResourceLoader.load_threaded_get(path)
			_loading = ""
			_put()
			return
	_loading = ""
	_put()


func _put() -> void:
	var d := dolls[0]
	if d.show_fighter(_want, _alt):
		frame_up(d.def.height if d.body.poser or d.body is FilmBody else 2.3) # A car is longer than it is tall.
		d.act()


## Sets the camera so a fighter this tall fills the picture, with room at the bottom for words.
func frame_up(tall: float) -> void:
	var h := clampf(tall, 1.3, 2.6)
	cam.fov = 28.0
	var far := (h * 1.62) / (2.0 * tan(deg_to_rad(14.0)))
	cam.look_at_from_position(Vector3(0, h * 0.62, -far), Vector3(0, h * 0.34, 0))
