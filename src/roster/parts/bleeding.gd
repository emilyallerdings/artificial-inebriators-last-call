extends Node3D
## Somebody who has just lost a lot of blood, so that nobody can miss who it was: it bursts out of them, runs down all over them, keeps
## spurting while they walk about and leaves a trail on the floor. Hangs on the fighter and goes on when it knocks them out, but not into
## their next life. Only looks.
##   Bleeding.on(f)

const Self := preload("res://src/roster/parts/bleeding.gd")
const Kit2 := preload("res://src/roster/parts/roster2_kit.gd")
const DARK := Color("7d0410")
const RED := Color("c40818")
const LASTS := 3.5 ## Seconds it spurts.
const DRIES := 6.0 ## Seconds it can be seen on them and on the floor.

## Over their own skin and clothes, from the head down.
const COAT := "shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_back;
uniform float level = 0.0;
uniform float age = 0.0;
varying vec3 at;
void vertex() {
	at = VERTEX * length(MODEL_MATRIX[0].xyz); // In metres, whatever size the model was made in.
}
void fragment() {
	vec3 p = at * vec3(1.0, 0.45, 1.0);
	float n = sin(p.x * 19.0 + sin(p.y * 13.0) * 1.7) * sin(p.y * 15.0 + sin(p.z * 17.0) * 2.0) * 0.5 + sin(p.z * 23.0 + p.x * 9.0) * sin(p.x * 37.0 - p.y * 29.0) * 0.35;
	float wet = smoothstep(0.85 - level * 0.42, 0.9 - level * 0.42, n * 0.5 + 0.5);
	ALBEDO = mix(vec3(0.2, 0.0, 0.008), vec3(0.085, 0.0, 0.003), wet);
	EMISSION = vec3(0.35, 0.0, 0.01) * exp(-age * 1.5);
	ROUGHNESS = 0.15;
	ALPHA = wet * min(level * 3.0, 1.0) * 0.94;
}"
static var _shader: Shader
static var _pool: ShaderMaterial

var f: Fighter
var _age := 0.0
var _beat := 0
var _died := false
var _last := Vector3.INF
var _coat := ShaderMaterial.new()
var _sign := Label3D.new() ## Stays over their head. Fx.word would make room for everybody's HAs and end up in the sky.
var _worn: Array[MeshInstance3D] = []


static func on(who: Fighter) -> void:
	for n in who.get_children():
		if n is Self:
			n.free()
	var one := Self.new()
	one.f = who
	one.name = "Bleeding"
	who.add_child(one)


func _ready() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = COAT
		_pool = ShaderMaterial.new()
		_pool.shader = preload("res://src/fx/shaders/puddle.gdshader")
	_coat.shader = _shader
	if f.body is FilmBody:
		(f.body as FilmBody).stain(DRIES)
	else:
		for n: MeshInstance3D in f.body.find_children("*", "MeshInstance3D", true, false):
			if n.material_overlay == null:
				n.material_overlay = _coat
				_worn.append(n)
	var fx := f.arena.fx
	var at := f.center()
	fx.burst(at, {"count": 130, "speed": 13.0, "dir": Vector3.UP, "spread": 80.0, "color": DARK, "add": false, "size": 0.26, "life": 1.1, "gravity": 22.0, "grow": 0.5})
	fx.burst(at, {"count": 70, "speed": 18.0, "dir": Vector3.UP, "spread": 65.0, "color": RED, "add": false, "size": 0.12, "stretch": 5.0, "life": 0.9, "gravity": 24.0})
	fx.burst(at, {"count": 14, "speed": 3.5, "color": Color(RED, 0.75), "add": false, "size": 1.1, "life": 0.55, "gravity": 1.0, "grow": 1.6})
	fx.light(at, Color("ff1020"), 3.0, 5.0, 0.4)
	_sign.text = "-50"
	_sign.font = Type.bold()
	_sign.font_size = 96
	_sign.outline_size = 26
	_sign.outline_modulate = Color(0.05, 0.0, 0.01, 0.9)
	_sign.modulate = Color("ff1626")
	_sign.pixel_size = 0.0105
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.no_depth_test = true
	_sign.render_priority = 12
	_sign.outline_render_priority = 11
	add_child(_sign)
	for w: Variant in f.arena.views:
		w.shake_at(at, 0.6)
	for i in 11:
		_drop(f.global_position + Vector3.FORWARD.rotated(Vector3.UP, i * 2.4) * (0.15 + 0.17 * i), 1.9 - 0.11 * i, i)


## A puddle on the floor below, which dries up by itself.
func _drop(at: Vector3, wide: float, i: int) -> void:
	var from := at + Vector3.UP * 0.8
	var down := f.arena.ray(from, from + Vector3.DOWN * 6.0)
	if down.is_empty():
		return
	var pool := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * wide
	pool.mesh = sheet
	pool.material_override = _pool
	pool.set_instance_shader_parameter("seed", i * 1.9)
	f.arena.fx.add_child(pool)
	pool.global_position = (down.position as Vector3) + Vector3.UP * (0.013 + (i % 40) * 0.0006)
	pool.rotation.y = i * 1.3
	var full := Vector3(1.0, 1.0, 0.65 + 0.35 * absf(sin(i * 5.1)))
	pool.scale = Vector3(0.05, 1.0, 0.05)
	var t := pool.create_tween()
	t.tween_property(pool, "scale", full, 0.25).set_delay(0.12).set_ease(Tween.EASE_OUT)
	t.tween_property(pool, "scale", Vector3(0.02, 1.0, 0.02), 0.8).set_delay(DRIES - 1.2)
	t.tween_callback(pool.queue_free)


func _physics_process(dt: float) -> void:
	_age += dt
	_died = _died or not f.alive()
	if _age > DRIES or (_died and f.alive()) or not f.visible: # Clean again in the next life.
		queue_free()
		return
	_sign.visible = _age < 1.6 and not f.flag("unseen")
	_sign.position.y = f.def.height * f.size() + 0.55 + 0.25 * _age
	_sign.scale = Vector3.ONE * (1.0 + 0.9 * exp(-_age * 10.0)) * clampf((1.6 - _age) / 0.2, 0.01, 1.0)
	_coat.set_shader_parameter("age", _age)
	_coat.set_shader_parameter("level", minf(_age / 0.12, 1.0) * clampf((DRIES - _age) / 1.5, 0.0, 1.0))
	if _age > LASTS or _age < _beat * 0.13 or f.flag("unseen"):
		return
	_beat += 1
	var much := 1.0 - _age / LASTS * 0.6
	var way := (Vector3.FORWARD.rotated(Vector3.UP, _beat * 2.4) + Vector3.UP * 0.9).normalized()
	f.arena.fx.burst(f.center() + Vector3.UP * 0.2, {"count": int(16 * much), "speed": 8.0 * much, "dir": way, "spread": 16.0, "color": RED if _beat % 2 else DARK, "add": false, "size": 0.15, "stretch": 2.5, "life": 0.75, "gravity": 17.0})
	if _beat % 4 == 1:
		f.body.flash(Color("ff0a1a"), much * 0.7)
	if f.grounded() and f.global_position.distance_to(_last) > 0.7:
		_last = f.global_position
		_drop(_last, 0.9 * much, 11 + _beat)


func _exit_tree() -> void:
	for n in _worn:
		if is_instance_valid(n) and n.material_overlay == _coat:
			n.material_overlay = null
