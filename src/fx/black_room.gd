class_name BlackRoom
extends Node3D
## A place with nothing in it but whoever was taken there. Their own screens are black except for each other (View asks look()). Everybody else
## sees a black ball with a red rim where each of them was, and can't get at them: the buff "black" has the field "only" (see Fighter.shut_in).
## Every machine has its own. Whoever is knocked out or loses the buff is out of it at once.

const BALL := "shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform float open = 0.0;
varying vec3 at;
void vertex() { at = VERTEX; VERTEX *= 1.0 + 0.035 * sin(VERTEX.y * 7.0 + TIME * 5.0) + 0.03 * sin(VERTEX.x * 6.0 - TIME * 4.0); }
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float pulse = 0.75 + 0.25 * sin(TIME * 6.0);
	ALBEDO = vec3(1.0, 0.04, 0.12) * (rim * 2.2 * pulse + open * 3.0);
}"
const BODIES := 3 ## The render layers of everybody and everything outside.

static var _shader: Shader

var by: Fighter
var mask := 0 ## The render layers of those inside.
var inside: Array[Fighter] = []
var _balls := {} ## seat -> what the others see
var _quiet := false


static func open(by_: Fighter, secs: float) -> BlackRoom:
	var r := BlackRoom.new()
	r.by = by_
	by_.arena.add_child(r)
	r._add(by_, secs)
	r.arena_smoke(by_)
	return r


func arena_smoke(f: Fighter) -> void:
	f.arena.fx.smoke(f.center(), 1.2, Color(0.02, 0.0, 0.02, 0.9), 16, 0.6)


func take_in(v: Fighter, secs: float) -> void:
	_add(v, secs)
	for f in inside:
		if f != by:
			f.seen_by = mask
	var n := Node3D.new()
	add_child(n)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = BALL
	var m := ShaderMaterial.new()
	m.shader = _shader
	var s := SphereMesh.new()
	var wide := maxf(v.def.height * v.size() * 0.72, 1.2)
	s.radius = wide
	s.height = wide * 2.0
	var ball := MeshInstance3D.new()
	ball.mesh = s
	ball.material_override = m
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(ball)
	var l := Label3D.new()
	l.text = "CAN'T BE HIT"
	l.font = Type.bold()
	l.font_size = 72
	l.outline_size = 20
	l.modulate = Color("ff4a5e")
	l.outline_modulate = Color(0.04, 0.0, 0.02, 0.95)
	l.pixel_size = 0.0055
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position.y = wide + 0.4
	n.add_child(l)
	for other: Node3D in _balls.values(): # Not two of them through each other.
		if is_instance_valid(other) and other.global_position.distance_to(v.center()) < 3.0:
			l.visible = false
	n.global_position = v.center()
	ball.scale = Vector3.ONE * 0.05
	ball.create_tween().tween_property(ball, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_balls[v.seat] = n


func _add(f: Fighter, secs: float) -> void:
	inside.append(f)
	if f.seat < 8:
		mask |= 1 << (Body.PRIVATE + f.seat)
	f.buff("black", secs, {"only": by.seat})
	f.seen_by = 1 << (Body.PRIVATE + mini(f.seat, 7))
	if not _quiet and f.pad:
		_quiet = true
		Sfx.step_back(true)
		var hum := AudioStreamPlayer.new() # Only in there, and gone with it.
		hum.stream = Sfx.clip("sfx/koishi/aocf_dark")
		hum.bus = &"Sfx"
		add_child(hum)
		hum.play()


## Who took them there stands among them now.
func step_in() -> void:
	if by in inside:
		by.seen_by = mask


## Makes something in there: whatever this adds to the effects is only for those inside (or for everybody).
func put(what: Callable, everybody := false) -> void:
	var fx := by.arena.fx
	var before := fx.get_child_count()
	what.call()
	for i in range(before, fx.get_child_count()):
		var n := fx.get_child(i)
		for g: Node in [n] + n.find_children("*", "GeometryInstance3D", true, false):
			if g is GeometryInstance3D:
				g.layers = mask | (1 if everybody else 0)


## The others see it burst, and everybody in it.
func burst() -> void:
	for f in inside:
		if is_instance_valid(f) and f.has_buff("black"):
			f.seen_by = mask | BODIES
	for n: Node3D in _balls.values():
		if is_instance_valid(n):
			var ball := n.get_child(0) as MeshInstance3D
			var t := n.create_tween()
			t.tween_method(func(x: float) -> void: (ball.material_override as ShaderMaterial).set_shader_parameter("open", x), 0.0, 1.0, 0.06)
			t.tween_property(n, "scale", Vector3(1.5, 0.02, 1.5), 0.09)
			t.tween_callback(n.queue_free)
	_balls.clear()


func close() -> void:
	if is_queued_for_deletion():
		return
	for f in inside:
		_out(f)
	inside.clear()
	queue_free()


func _out(f: Fighter) -> void:
	if is_instance_valid(f):
		f.unbuff("black")
		f.seen_by = 0


func _exit_tree() -> void:
	if _quiet:
		_quiet = false
		Sfx.step_back(false)


func _physics_process(_dt: float) -> void:
	if not is_instance_valid(by):
		close()
		return
	for f: Variant in inside.duplicate():
		if is_instance_valid(f) and f.alive() and f.has_buff("black"):
			if _balls.has(f.seat) and is_instance_valid(_balls[f.seat]):
				_balls[f.seat].global_position = f.center()
			continue
		inside.erase(f)
		if is_instance_valid(f):
			f.seen_by = 0
			if _balls.has(f.seat) and is_instance_valid(_balls[f.seat]):
				_balls[f.seat].queue_free()
			_balls.erase(f.seat)


## Every frame, for one camera: only those inside, and black behind them, while the person whose screen it is is in there.
static func look(cam: Camera3D, own: Fighter) -> void:
	if not is_instance_valid(own) or not own.has_buff("black"):
		if cam.has_meta("black"):
			cam.remove_meta("black")
			cam.environment = null
		return
	cam.cull_mask = 1 << (Body.PRIVATE + mini(own.seat, 7))
	if cam.has_meta("black"):
		return
	cam.set_meta("black", true)
	var now := cam.get_world_3d().environment
	var e: Environment = now.duplicate() if now else Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1.0, 0.86, 0.88)
	e.ambient_light_energy = 0.7
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.fog_enabled = false
	e.volumetric_fog_enabled = false
	e.sdfgi_enabled = false
	e.ssr_enabled = false
	cam.environment = e
