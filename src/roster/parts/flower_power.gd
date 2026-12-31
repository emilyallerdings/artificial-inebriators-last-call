extends Node3D
## Flowery's ultimate, everything that is only for show: seven flower souls circle him and go into him one by one, and after that he
## floats and shines in their colours for as long as the "flower_power" buff lasts, with Flower Man playing.

const Self := preload("res://src/roster/parts/flower_power.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")

## Flowery, Aqua, Seth, Orange, Green, Yellow, Blue.
const COLORS: Array[Color] = [Color("ffb01e"), Color("3df0ff"), Color("b048ff"), Color("ff6a14"), Color("2fe04a"), Color("fff23c"), Color("2f6bff")]
const FIRST := 0.75 ## When the first soul leaves the circle, how long until the next one, and how long each is on its way in.
const NEXT := 0.2
const DIVE := 0.4
const HIGH := 0.85 ## Metres off the floor while they gather, and afterwards.
const AFTER := 0.45

const SHINE := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform vec3 colors[7] : source_color;
uniform float strength = 0.0;
varying float high;
void vertex() {
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float x = fract(high * 0.42 - TIME * 0.75) * 7.0;
	int i = int(x) % 7;
	vec3 c = mix(colors[i], colors[(i + 1) % 7], smoothstep(0.25, 1.0, fract(x)));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = c * (0.2 + 1.5 * rim) * strength;
}"

static var _heart: ArrayMesh

var f: Fighter
var body: Body
var level := 0.0 ## How much he shines.
var _souls: Array[Node3D] = []
var _cast: Cast ## While they gather.
var _t := 0.0
var _in := 0 ## Souls inside.
var _age := 0.0
static var _shader: Shader
var _glow := ShaderMaterial.new()
var _worn := true
var _light := OmniLight3D.new()
var _song: AudioStreamPlayer3D


static func on(who: Fighter, b: Body) -> Node3D:
	var n: Node3D = Self.new()
	n.f = who
	n.body = b
	n.top_level = true
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHINE
	n._glow.shader = _shader
	n._glow.set_shader_parameter("colors", PackedColorArray(COLORS))
	for m in b.materials: # Worn for the first second, so that it is ready when he needs it.
		n._glow.next_pass = m.next_pass
		m.next_pass = n._glow
	n._light.omni_range = 6.0
	n._light.visible = false
	n.add_child(n._light)
	who.add_child(n)
	return n


## One of the seven after the other, softly. t: 1 is one colour further.
static func hue(t: float) -> Color:
	var i := posmod(floori(t), 7)
	return COLORS[i].lerp(COLORS[(i + 1) % 7], smoothstep(0.4, 1.0, t - floorf(t)))


## The colour he has right now.
func now() -> Color:
	return hue(_age * 7.0)


func gather(c: Cast) -> void:
	_clear()
	_cast = c
	_t = 0.0
	_in = 0
	for i in 7:
		var s := soul(COLORS[i])
		s.scale = Vector3.ONE * 0.01
		s.add_child(Fx.trail(COLORS[i], 0.16))
		add_child(s)
		_souls.append(s)
	_place()
	_play()


## All of them are in, also those that were still on their way.
func full() -> void:
	_cast = null
	_clear()


func _clear() -> void:
	for s in _souls:
		if is_instance_valid(s):
			s.queue_free()
	_souls.clear()


## A small flower with a heart in the middle.
static func soul(color: Color) -> Node3D:
	var n := Node3D.new()
	var petal := Kit.glow(color.darkened(0.25), 0.75)
	for i in 6:
		var way := Vector3.UP.rotated(Vector3.BACK, TAU * i / 6.0)
		var p := Kit.orb(0.15, petal)
		p.scale = Vector3(0.7, 1.05, 0.3)
		p.rotation.z = TAU * i / 6.0
		p.position = way * 0.19
		n.add_child(p)
	if _heart == null:
		_heart = _make_heart()
	n.add_child(Kit.shape(_heart, Kit.glow(color.lerp(Color.WHITE, 0.8), 1.3)))
	return n


static func _make_heart() -> ArrayMesh:
	var line := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		line.append(Vector2(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a) + 2.0) * 0.0095)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in line.size(): # Two shallow roofs, back to back.
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		for z: float in [0.12, -0.12]:
			var three := [Vector3(0, 0, z), Vector3(b.x, b.y, 0), Vector3(a.x, a.y, 0)]
			if z > 0.0:
				three.reverse()
			var n: Vector3 = (three[2] - three[0]).cross(three[1] - three[0]).normalized()
			for v: Vector3 in three:
				st.set_normal(n)
				st.add_vertex(v)
	return st.commit()


func _place() -> void:
	var mid := Vector3(0, 1.0 + body.position.y, 0)
	for i in _souls.size():
		var s := _souls[i]
		if not is_instance_valid(s):
			continue
		var dive := clampf((_t - FIRST - NEXT * i) / DIVE, 0.0, 1.0)
		if dive >= 1.0:
			s.queue_free()
			_enter(i)
			continue
		var a := TAU * i / 7.0 + _t * 2.6 + dive * dive * 2.5
		var far := lerpf(4.6, 2.3, smoothstep(0.0, 0.7, _t)) * (1.0 - dive * dive)
		s.position = mid + Vector3(sin(a) * far, (0.35 * sin(_t * 4.0 + i * 1.8) + 0.3) * (1.0 - dive), cos(a) * far)
		s.rotation.y = a
		s.scale = Vector3.ONE * smoothstep(0.0, 0.3, _t - i * 0.03 + 0.01) * lerpf(1.25, 0.6, dive)


func _enter(i: int) -> void:
	_in += 1
	var fx := f.arena.fx
	var at := global_position + Vector3.UP * (1.0 + body.position.y)
	fx.light(at, COLORS[i], 7.0, 7.0, 0.25)
	fx.ring(at, 1.7, COLORS[i], 0.28)
	fx.burst(at, {"count": 14, "dir": Vector3.UP, "spread": 180.0, "speed": 5.0, "color": COLORS[i], "size": 0.11, "life": 0.45, "gravity": 1.0})
	Sfx.at("sfx/flowery/soul", at, 0.0, 0.8 + 0.12 * i)
	body.squash(0.12)
	body.flash(COLORS[i], 0.8)


func _process(dt: float) -> void:
	_age += dt
	global_position = f.global_position
	if _cast:
		if _cast.done or f.cast != _cast or not f.alive():
			full()
		else:
			_t += dt
			_place()
	var on_ := f.alive() and f.has_buff("flower_power")
	var free := f.state == Fighter.S.FREE
	var up := HIGH if _cast else (AFTER if on_ and free else 0.0)
	body.position.y = lerpf(body.position.y, up + (0.07 * sin(_age * 3.2) if up > 0.0 else 0.0), 1.0 - exp(-dt * 6.0))
	if up == 0.0 and body.position.y < 0.005:
		body.position.y = 0.0
	body.gait.kind = "float" if up > 0.0 else str(f.def.gait.get("kind", "run"))
	body.gait.high = 0.21 if up > 0.0 else 0.12 # Just enough for the flying legs; the rest of the height is above.
	var want := 1.0 if on_ else (_in / 7.0 * 0.7 if _cast else 0.0)
	level = move_toward(level, want, dt * 4.0)
	var k := level
	if on_ and f.buffs.flower_power.left < 1.3: # Flickers before it goes out.
		k *= 0.4 + 0.6 * float(sin(f.buffs.flower_power.left * 27.0) > -0.2)
	if _age > 1.0 or level > 0.0:
		if _worn != (level > 0.0):
			_worn = level > 0.0
			for m in body.materials:
				m.next_pass = _glow if _worn else _glow.next_pass
	if _worn:
		_glow.set_shader_parameter("strength", k)
	_light.visible = level > 0.0
	_light.position.y = 1.2 + body.position.y
	_light.light_color = now()
	_light.light_energy = 3.5 * k
	if _song and not (_cast or on_):
		_quiet()


func _play() -> void:
	_quiet()
	var s := Sfx.clip("music/ult_flowery")
	if s == null:
		return
	_song = AudioStreamPlayer3D.new()
	_song.stream = s
	_song.bus = &"MusicLoud" # Louder than most ults, by request (AE86's and the Roaring Knight's too, see Kit2.jam).
	_song.unit_size = 30.0
	_song.max_distance = 160.0
	_song.volume_db = 7.0
	_song.max_db = 6.0
	f.add_child(_song)
	_song.play()
	Sfx.step_back(true)


func _quiet() -> void:
	if _song == null:
		return
	Sfx.step_back(false)
	if is_instance_valid(_song) and _song.is_inside_tree():
		var t := _song.create_tween()
		t.tween_property(_song, "volume_db", -40.0, 0.7)
		t.tween_callback(_song.queue_free)
	_song = null


func _exit_tree() -> void:
	_quiet()
