extends Node3D
## Somebody Star Finger has touched: a purple line round their whole body and a star over the head, for as long as Star Finger is Time Skip.

const Self := preload("res://src/roster/parts/star_mark.gd")
const Fists := preload("res://src/roster/parts/star_fists.gd")
const SECS := 8.0

var who: Fighter
var by: Fighter
var left := SECS
var _line: StandardMaterial3D
var _on: Body ## Who wears the line.
var _star: MeshInstance3D


## A second touch only makes it last longer.
static func put(by_: Fighter, who_: Fighter) -> void:
	var all: Dictionary = by_.mem.get_or_add("marks", {})
	if is_instance_valid(all.get(who_.seat)):
		all[who_.seat].left = SECS
		return
	var n: Node3D = Self.new()
	n.by = by_
	n.who = who_
	all[who_.seat] = n
	who_.add_child(n)


## Everybody this fighter can skip to.
static func of(f: Fighter) -> Array[Fighter]:
	var out: Array[Fighter] = []
	for n: Variant in f.mem.get("marks", {}).values():
		if is_instance_valid(n) and n.left > 0.0 and is_instance_valid(n.who) and n.who.alive():
			out.append(n.who)
	return out


static func wipe(f: Fighter, seat: int) -> void:
	var n: Variant = f.mem.get("marks", {}).get(seat)
	if is_instance_valid(n):
		n.left = 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_line = StandardMaterial3D.new()
	_line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line.cull_mode = BaseMaterial3D.CULL_FRONT
	_line.grow = true
	_line.grow_amount = 0.03
	_line.albedo_color = Color(1.5, 0.45, 3.0)
	_draw_round(who.body)
	_star = MeshInstance3D.new()
	_star.mesh = Fists._quad(1.0)
	_star.material_override = Fists._paint("star")
	_star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_star)
	_star.position.y = who.def.height + 0.45


## The line round them.
func _draw_round(b: Body) -> void:
	if is_instance_valid(_on) and _on._overlay.next_pass == _line:
		_on._overlay.next_pass = null
	_on = b
	if b and b._overlay.next_pass == null: # Every part of them already ends with the overlay.
		b._overlay.next_pass = _line


func _process(dt: float) -> void:
	left -= dt * (0.0 if who.flag("stopped") else 1.0)
	if left <= 0.0 or not who.alive() or not is_instance_valid(by) or not by.alive():
		queue_free()
		return
	if _star:
		if _on != who.body: # They turned into somebody else.
			_draw_round(who.body)
		var blink := 1.0 if left > 2.0 else 0.5 + 0.5 * signf(sin(left * 22.0)) # About to go.
		var beat := 1.0 + 0.12 * sin(left * 7.0)
		_line.albedo_color = Color(1.5, 0.45, 3.0) * beat if blink > 0.0 else Color(0.35, 0.12, 0.6)
		_star.scale = Vector3.ONE * 0.2 * beat
		_star.material_override.set_shader_parameter("lone", Vector2(0.37, blink))


func _exit_tree() -> void:
	if _line:
		_draw_round(null)
