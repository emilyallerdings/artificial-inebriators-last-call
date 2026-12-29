class_name FilmBody
extends Body
## A body made of film instead of a model: real footage of somebody from all sides, cut out of its green screen. It always faces the camera,
## and which side of them the camera sees depends on where it stands (film_body.gdshader does that for every view by itself).
## The pictures come from assets/fighters/<id>/film.webp and film.json (tools/import/film_jerma.py). Moves play a FilmClip.

const LOOK := preload("res://src/fighter/film_body.gdshader")
const IDLE := 6.0 ## Pictures a second.
const STRIDE := 3.0 ## Metres in one round of steps.

static var _films := {}

var film := {}
var quad: MeshInstance3D
var _mat: ShaderMaterial
var _act := ""
var _picture := -1
var _state := ""
var _in_state := 0.0
var _falling := 0.0
var _stained := 0.0
var _power := 0.0


static func open(id: String) -> Dictionary:
	if not _films.has(id):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/fighters/%s/film.json" % id))
		var all: Array = d.frames
		var img := Image.create(all.size(), 2, false, Image.FORMAT_RGBAF)
		for i in all.size():
			var f: Array = all[i]
			img.set_pixel(i, 0, Color(f[0] / d.size[0], f[1] / d.size[1], f[2] / d.size[0], f[3] / d.size[1]))
			img.set_pixel(i, 1, Color(f[4], f[5], f[6], f[7]))
		_films[id] = {"acts": d.acts, "frames": ImageTexture.create_from_image(img), "sheet": load("res://assets/fighters/%s/film.webp" % id)}
	return _films[id]


## The look of one picture. Everybody who shows the same one at the same time can share it.
static func look(film_: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LOOK
	m.set_shader_parameter("film", film_.sheet)
	m.set_shader_parameter("frames", film_.frames)
	return m


static func turn_to(m: ShaderMaterial, film_: Dictionary, act: String, picture: int) -> void:
	var a: Dictionary = film_.acts[act]
	m.set_shader_parameter("start", PackedInt32Array(a.views))
	m.set_shader_parameter("step_l", picture)
	# Mirrored steps are taken with the other foot.
	m.set_shader_parameter("step_r", (picture + int(a.n) / 2) % int(a.n) if act == "run" else picture)


static func card(m: ShaderMaterial, size := 1.0) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.custom_aabb = AABB(Vector3(-1.7, -0.6, -1.7), Vector3(3.4, 3.4, 3.4))
	q.mesh = mesh
	q.material_override = m
	q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	q.layers = 2
	q.scale = Vector3.ONE * size
	return q


func setup(def: FighterDef, _path := "") -> void:
	add_child(turner)
	model = Node3D.new()
	turner.add_child(model)
	model.rotation.y = PI
	height = def.height
	stance = STANCE.duplicate()
	gait = GAIT.duplicate()
	_overlay = StandardMaterial3D.new()
	film = open(def.id)
	_mat = look(film)
	quad = card(_mat, height / 1.8)
	model.add_child(quad)
	_turn("idle", 0)


func _turn(act: String, picture: int) -> void:
	if act == _act and picture == _picture:
		return
	_act = act
	_picture = picture
	turn_to(_mat, film, act, picture)


func wear(number: int) -> void:
	alt = number
	if number > 0:
		var s: Array = AltColors.SETS[(number - 1) % AltColors.SETS.size()]
		_mat.set_shader_parameter("shirt", Color((s[1] as Color) * minf(s[4], 1.2), 0.85))


## His outline burns in this colour. 0: it doesn't.
func power(color: Color, much: float) -> void:
	if much <= 0.0 and _power <= 0.0:
		return
	_power = much
	_mat.set_shader_parameter("power", Color(color, much))


## Something red all over their clothes, which dries up after a while.
func stain(secs: float) -> void:
	_stained = secs


func idle_act() -> void:
	var one: Array = [["taunt", 2.6], ["pose", 2.0], ["wheel", 1.1], ["point", 1.0], ["kick", 0.8], ["jab", 0.45]].pick_random()
	play(FilmClip.of(one[0], one[1]))


func fade(amount: float) -> void:
	if is_equal_approx(amount, _ghost):
		return
	super(amount)
	quad.transparency = 0.0
	_mat.set_shader_parameter("gone", amount)


func _process(dt: float) -> void:
	if _flash > 0.0:
		_flash = move_toward(_flash, 0.0, dt * 8.0)
		_mat.set_shader_parameter("paint", Color(_flash_color, _flash * _flash * 0.6))


func animate(dt: float, vel: Vector3, state: String, aim_pitch: float) -> void:
	super(dt, vel, state, aim_pitch)
	_in_state = _in_state + dt if state == _state else 0.0
	_state = state
	if _stained > 0.0:
		_stained = maxf(_stained - dt, 0.0)
		_mat.set_shader_parameter("stain", minf(_stained / 2.5, 1.0))
	_falling = _falling + dt if state == "air" and vel.y < 1.0 else 0.0
	if clip and state != "limp" and state != "dead":
		var now_: Array
		if clip is FilmClip:
			now_ = (clip as FilmClip).at(clip_t, film.acts)
		else: # Something everybody does, like rolling out of the way.
			now_ = ["dodge", clampi(int(clip_t / maxf(clip.length, 0.01) * 6.0), 0, 5)]
		_turn(now_[0], now_[1])
		return
	var speed := Vector2(vel.x, vel.z).length()
	match state:
		"air":
			if _falling <= 0.0:
				_turn("rise", mini(int(_in_state * 11.0), 3))
			else:
				var i := int(_falling * 11.0)
				_turn("fall", i if i < 6 else 4 + (i / 2) % 2)
		"climb":
			phase = fposmod(phase + vel.y * dt / 1.2, 1.0)
			_swing("climb", phase * 14.0)
		"hurt": _turn("hurt", mini(int(_in_state * 18.0), 4))
		"launched", "dead", "held": _turn("fly", int(_time * 13.0) % 8)
		"limp":
			# He was filmed lying down as well, so the picture stays upright.
			var down := absf((Basis(limp_turn) * Vector3.UP).y) < 0.75
			turner.basis = Basis.IDENTITY.scaled(turner.scale) if down else turner.basis
			if down:
				turner.position = Vector3(0, limp_high - height * 0.13, 0)
			_turn("lie" if down else "fly", 0)
		_:
			if speed < 0.6:
				_swing("idle", _time * IDLE)
			else:
				var back := -1.0 if (vel * global_basis).z > 0.35 * speed else 1.0
				phase = fposmod(phase + clampf(speed / STRIDE, 1.1, 3.4) * dt * back, 1.0)
				_turn("run", int(phase * 12.0) % 12)


## To and fro through the pictures of an action.
func _swing(act: String, i: float) -> void:
	var n: int = film.acts[act].n
	var k := int(i) % (2 * n - 2)
	_turn(act, k if k < n else 2 * n - 2 - k)


func ghost(fx: Node3D, color: Color, secs := 0.24) -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var m: ShaderMaterial = _mat.duplicate()
	m.set_shader_parameter("paint", Color(color, 1.0))
	m.set_shader_parameter("gone", 0.65)
	var g := card(m)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(g)
	g.global_transform = quad.global_transform
	g.reset_physics_interpolation()
	var t := g.create_tween()
	t.tween_method(func(x: float) -> void: m.set_shader_parameter("gone", x), 0.65, 1.0, secs)
	t.tween_callback(g.queue_free)
