extends Node3D
## Somebody who can't stop laughing, so that everybody sees who it is: a spotlight from above as on a stage, HAs flying off
## their head that can be seen through walls, and a ring on the floor that closes as the time runs out.
## Hangs on the fighter and goes by itself once they are over it.
##   Laughing.on(f, "Laughing")

const Self := preload("res://src/roster/parts/laughing.gd")
const YELLOW := Color("ffd23a")
const HIGH := 5.5

const LIGHT := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float level = 0.0;
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	ALBEDO = vec3(1.0, 0.82, 0.4) * edge * mix(0.34, 0.07, UV.y * 2.0) * level;
}"
const FLOOR := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float level = 0.0;
uniform float left = 1.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.x, -p.y) / TAU + 0.5;
	float ring = smoothstep(0.07, 0.03, abs(r - 0.88));
	ALBEDO = vec3(1.0, 0.75, 0.2) * (ring * (step(a, left) * 1.5 + 0.15) + smoothstep(0.9, 0.6, r) * 0.3) * level;
}"

static var _shaders := {}

var f: Fighter
var buff := ""
var _age := 0.0
var _ha := 0
var _paints: Array[ShaderMaterial] = []


static func on(who: Fighter, buff_: String) -> void:
	var name_ := "Laughing_" + buff_
	if who.has_node(name_):
		return
	var n := Self.new()
	n.name = name_
	n.f = who
	n.buff = buff_
	who.add_child(n)


func _ready() -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.22
	cone.bottom_radius = 1.25
	cone.height = HIGH
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 40
	var beam := MeshInstance3D.new()
	beam.mesh = cone
	beam.material_override = _paint(LIGHT)
	beam.position.y = HIGH * 0.5
	var pool := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.9, 2.9)
	pool.mesh = plane
	pool.material_override = _paint(FLOOR)
	pool.position.y = 0.05
	for n: MeshInstance3D in [beam, pool]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)


func _paint(code: String) -> ShaderMaterial:
	if not _shaders.has(code):
		_shaders[code] = Shader.new()
		_shaders[code].code = code
	var m := ShaderMaterial.new()
	m.shader = _shaders[code]
	_paints.append(m)
	return m


func _physics_process(dt: float) -> void:
	if not f.alive() or not f.has_buff(buff) or f.has_node("Bleeding"): # Nothing to laugh about any more.
		queue_free()
		return
	_age += dt
	var b: Dictionary = f.buffs[buff]
	var level := minf(_age / 0.12, 1.0) * clampf(float(b.left) / 0.15, 0.0, 1.0)
	for m in _paints:
		m.set_shader_parameter("level", level)
	_paints[1].set_shader_parameter("left", float(b.left) / maxf(float(b.full), 0.01))
	if _age >= _ha * 0.24: # HA. HA. HA. To the left and to the right.
		var side := -1.0 if _ha % 2 else 1.0
		var at := f.top() + Vector3(0, 0.15, 0) + (Vector3.RIGHT if _ha % 4 < 2 else Vector3.BACK) * side * 0.85
		f.arena.fx.word("HA", at, YELLOW if _ha % 3 else Color.WHITE, 0.95, 0.4)
		f.body.flash(YELLOW, 0.75)
		_ha += 1
