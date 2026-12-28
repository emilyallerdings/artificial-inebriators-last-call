extends Node3D
## A spinning axe that has bounced off somebody and comes down again, and the golden mark on the floor where it will land.
## Standing on the mark catches it. Every machine shows it; only the thrower's machine decides whether it was caught.

const Self := preload("res://src/roster/parts/draven_axe.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")

const GOLD := Color("ffc93a")
const AIR := 1.15 ## Seconds until it is down...
const LATE := 0.35 ## ...and how long it can still be picked up then.
const REACH := 1.6
const HIGH := 4.2

const MARK := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float fill = 0.0; // 0 when it bounces, 1 when it is down
uniform float strength = 1.0;
float band(float r, float at, float wide) { return smoothstep(wide, wide * 0.35, abs(r - at)); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float turn = a + TIME * 1.6;
	float o = band(r, 0.93, 0.05);
	o += band(r, 0.8, 0.035) * step(0.35, fract(turn * 12.0 / 6.28318)); // dashes that go round
	float tooth = abs(fract((a - TIME * 0.9) * 4.0 / 6.28318) - 0.5) * 2.0; // four blades pointing in
	o += smoothstep(0.04, 0.0, abs(r - 0.6) - 0.13 * smoothstep(0.62, 1.0, tooth)) * smoothstep(0.55, 0.75, tooth) * 0.9;
	o += band(r, mix(0.92, 0.12, fill), 0.045) * 1.3; // closes in as the axe comes down
	o += smoothstep(1.0, 0.0, r) * (0.2 + 0.25 * fill);
	ALBEDO = mix(vec3(0.8, 0.34, 0.0), vec3(1.15, 0.66, 0.02), clamp(o, 0.0, 1.0)) * (1.0 + 0.4 * fill);
	ALPHA = clamp(o, 0.0, 1.0) * strength * step(r, 1.0);
}"

static var _shader: Shader

var f: Fighter
var from := Vector3.ZERO
var to := Vector3.ZERO
var age := 0.0
var over := false
var _axe: Node3D
var _mark: MeshInstance3D
var _mat := ShaderMaterial.new()


static func of(who: Fighter) -> Array:
	var all: Array = who.get_meta("falling", []).filter(func(n: Variant) -> bool: return is_instance_valid(n) and not n.over)
	who.set_meta("falling", all)
	return all


static func drop(who: Fighter, from_: Vector3, to_: Vector3) -> void:
	var n: Node3D = Self.new()
	n.f = who
	n.from = from_
	n.to = to_
	who.arena.fx.add_child(n)
	of(who).append(n)


func _ready() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = MARK
	_mat.shader = _shader
	_mat.set_shader_parameter("fill", 0.0)
	_mat.set_shader_parameter("strength", 1.0)
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * REACH * 2.0
	_mark = Kit.shape(q, _mat)
	add_child(_mark)
	_mark.global_position = to + Vector3.UP * 0.07
	_axe = Kit.model("throwing_axe")
	_axe.scale = Vector3.ONE * 1.7
	add_child(_axe)
	_axe.add_child(Fx.trail(GOLD, 0.16))
	_axe.global_position = from


func _physics_process(dt: float) -> void:
	if over:
		return
	if not is_instance_valid(f) or not f.alive():
		end(false)
		return
	age += dt
	var k := minf(age / AIR, 1.0)
	_axe.global_position = from.lerp(to + Vector3.UP * 0.55, k) + Vector3.UP * HIGH * 4.0 * k * (1.0 - k)
	if k < 1.0:
		_axe.global_basis = (Basis(Vector3.UP, f.facing) * Basis(Vector3.RIGHT, -age * 24.0)).scaled(Vector3.ONE * 1.7)
	_mat.set_shader_parameter("fill", k * k)
	if age >= AIR and f.is_local and age < AIR + LATE and stands_in(f):
		f.arena.tell.rpc(f.seat, "caught", to, Vector3.ZERO)
	elif age > AIR + LATE + (0.0 if f.is_local else 0.5): # Elsewhere the word that it was caught may still be on its way.
		end(false)


func stands_in(who: Fighter) -> bool:
	var d := who.global_position - to
	return Vector2(d.x, d.z).length() < REACH and absf(d.y) < 2.2 and who.state != Fighter.S.LAUNCHED


func end(caught: bool) -> void:
	if over:
		return
	over = true
	var tw := create_tween()
	if caught:
		_axe.visible = false
		tw.tween_property(_mark, "scale", Vector3.ONE * 1.5, 0.18)
	tw.parallel().tween_method(func(x: float) -> void: _mat.set_shader_parameter("strength", x), 1.0, 0.0, 0.18 if caught else 0.3)
	if not caught:
		tw.parallel().tween_property(_axe, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(queue_free)
