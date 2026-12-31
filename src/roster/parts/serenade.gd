extends Node3D
## The sound of the recorder, to be seen: lines of music that spread over the floor in front of him, and notes that drift along above them.
## Only looks; frank.gd decides who hears it. Goes with him until hush().

const Kit := preload("res://src/roster/parts/crew_kit.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const NOTES := 14

var far := 13.0
var arc := 80.0 ## Degrees.
var _t := 0.0
var _quiet := -1.0
var _floor: ShaderMaterial
var _notes: Array = [] ## [node, angle, age, wobble]
const PAINT_CODE := "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform float half_arc; uniform float t; uniform float power; uniform vec3 tint : source_color; uniform float far;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.x, -p.y);
	float edge = smoothstep(half_arc, half_arc - 0.16, abs(a)) * smoothstep(1.0, 0.8, r) * smoothstep(0.05, 0.13, r) * step(r, t * 1.6);
	float x = r * far + 0.22 * sin(a * 9.0 + t * 3.0) - t * 6.5; // Metres, on the way out.
	float bar = fract(x / 3.4);
	float line = 0.0;
	for (int i = 0; i < 5; i++) { line += smoothstep(0.016, 0.004, abs(bar - 0.16 - 0.085 * float(i))); } // Five lines and a gap.
	ALBEDO = tint * (line * 1.5 + 0.09 * smoothstep(0.75, 0.0, abs(bar - 0.33) * 2.0)) * power * edge;
}"
static var _paint: Shader


static func play(f: Fighter, far_: float, arc_: float, note: Callable) -> Node3D:
	var n: Node3D = new()
	n.far = far_
	n.arc = arc_
	for i in NOTES:
		var one: Node3D = note.call()
		one.visible = false
		n.add_child(one)
		n._notes.append([one, deg_to_rad(arc_) * (fposmod(i * 0.618, 1.0) - 0.5) * 0.92, -0.11 * i, i * 1.9])
	f.arena.add_child(n)
	n.follow(f)
	return n


func _ready() -> void:
	if _paint == null:
		_paint = Shader.new()
		_paint.code = PAINT_CODE
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * far * 2.0
	m.mesh = q
	_floor = ShaderMaterial.new()
	_floor.shader = _paint
	_floor.set_shader_parameter("half_arc", deg_to_rad(arc) * 0.5)
	_floor.set_shader_parameter("tint", Color("79e23c"))
	_floor.set_shader_parameter("far", far)
	m.material_override = _floor
	m.position.y = 0.09
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(m)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func follow(f: Fighter) -> void:
	global_position = f.global_position
	rotation.y = f.intent.yaw


func hush() -> void:
	if _quiet < 0.0:
		_quiet = 0.0


func _process(dt: float) -> void:
	_t += dt
	if _quiet >= 0.0:
		_quiet += dt
		if _quiet > 0.8:
			queue_free()
			return
	var left := 1.0 - smoothstep(0.0, 0.55, _quiet)
	_floor.set_shader_parameter("t", _t)
	_floor.set_shader_parameter("power", smoothstep(0.0, 0.15, _t) * left)
	for n: Array in _notes:
		n[2] += dt
		if n[2] > 1.5 and _quiet < 0.0:
			n[2] = 0.0
		var x: float = n[2] / 1.5
		n[0].visible = x > 0.0 and x < 1.0
		if not n[0].visible:
			continue
		var a: float = n[1] + sin(_t * 3.0 + n[3]) * 0.07
		n[0].position = Vector3(sin(a), 0, -cos(a)) * (0.7 + far * 0.9 * x) + Vector3.UP * (1.35 + 0.35 * sin(_t * 5.0 + n[3]))
		n[0].rotation = Vector3(0, -a, sin(_t * 6.0 + n[3]) * 0.35)
		n[0].scale = Vector3.ONE * (0.9 + 0.5 * x) * smoothstep(0.0, 0.12, x) * smoothstep(1.0, 0.8, x) * maxf(left, 0.01)
