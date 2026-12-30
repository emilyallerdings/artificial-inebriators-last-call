extends Node3D
## THIS GAME SUCKS: the window he sets the game right in, and what is left of that on him for the rest of his life: now and then a few slices of
## him are out of place, more of them the more often he has done it.
##   Patched.on(f, "Patched")        Patched.window(f, stacks) -> the window

const Self := preload("res://src/roster/parts/patched.gd")
const Kit := preload("res://src/roster/parts/crew_kit.gd")
const STATIC := preload("res://src/fx/tv_static.gdshader")
const ROWS := ["LTG DAMAGE", "LTG SPEED", "LTG ARMOR"]
const PURPLE := Color("8f7bff")

var f: Fighter
var buff := ""
var _wait := 0.0
var _slices: Array[MeshInstance3D] = []


static func on(who: Fighter, buff_: String) -> void:
	if who.has_node("Patched"):
		return
	var n := Self.new()
	n.name = "Patched"
	n.f = who
	n.buff = buff_
	who.add_child(n)


func _ready() -> void:
	for i in 3:
		var b := BoxMesh.new()
		b.size = Vector3(0.9, 0.07, 0.5)
		var s := Kit.shape(b, snow(0.25))
		s.visible = false
		add_child(s)
		_slices.append(s)


static func snow(gone := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STATIC
	m.set_shader_parameter("tint", PURPLE)
	m.set_shader_parameter("gone", gone)
	return m


func _physics_process(dt: float) -> void:
	if not f.alive() or not f.has_buff(buff):
		queue_free()
		return
	_wait -= dt
	if _wait > 0.0:
		return
	var many := int(f.buffs[buff].fields.get("n", 1))
	var shown := _slices[0].visible
	_wait = randf_range(1.6, 3.2) / many if shown else 0.09
	for i in 3:
		_slices[i].visible = not shown and i < many and not f.flag("vanish")
		_slices[i].position = Vector3(randf_range(-0.12, 0.12), randf_range(0.3, 1.0) * f.def.height, 0)


## The window: three sliders, seen from both sides. set_to(x): how far they have got, 0-1, from where they were to where they go.
static func window(who: Fighter, stacks: int, step: Array) -> Node3D:
	var n := Node3D.new()
	var back := Kit.bar(Vector3(1.24, 0.86, 0.02), Kit.glow(Color("12131f"), 0.4, 0.88))
	var bar := Kit.bar(Vector3(1.24, 0.12, 0.026), Kit.glow(PURPLE, 0.9))
	bar.position.y = 0.37
	n.add_child(back)
	n.add_child(bar)
	_words(n, "GAME SETTINGS", Vector3(-0.58, 0.37, 0.02), 34, Color.WHITE)
	for i in ROWS.size():
		var y := 0.17 - i * 0.22
		_words(n, ROWS[i], Vector3(-0.56, y + 0.05, 0.02), 30, Color("c9cbe0"))
		var line := Kit.bar(Vector3(0.8, 0.02, 0.028), Kit.glow(Color("4a4d63"), 0.5))
		line.position = Vector3(-0.16, y - 0.05, 0)
		n.add_child(line)
		var knob := Kit.orb(0.036, Kit.glow(Color("ffe14d"), 1.8))
		n.add_child(knob)
		var number := _words(n, "", Vector3(0.3, y - 0.05, 0.02), 36, Color("ffe14d"))
		n.set_meta("row%d" % i, [knob, number, y - 0.05, (stacks - 1) * float(step[i]), stacks * float(step[i])])
	who.add_child(n)
	slide(n, 0.0)
	return n


static func slide(n: Node3D, x: float) -> void:
	for i in ROWS.size():
		var r: Array = n.get_meta("row%d" % i)
		var much := lerpf(r[3], r[4], x)
		(r[0] as Node3D).position = Vector3(-0.5 + 0.68 * clampf(0.12 + much * 2.2, 0.0, 1.0), r[2], 0.01)
		(r[1] as Label3D).text = "+%d%%" % roundi(much * 100.0)


static func _words(n: Node3D, words: String, at: Vector3, px: int, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = words
	l.font = Type.bold()
	l.font_size = px * 2
	l.outline_size = 0
	l.modulate = color
	l.pixel_size = 0.00125
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.position = at
	n.add_child(l)
	return l


## A bubble of snow that runs out of him over everything around.
static func wave(arena: Arena, at: Vector3, far: float) -> void:
	var n := Kit.orb(1.0, snow())
	arena.fx.add_child(n)
	n.global_position = at
	n.scale = Vector3.ONE * 0.4
	var m: ShaderMaterial = n.material_override
	var t := n.create_tween().set_parallel()
	t.tween_property(n, "scale", Vector3.ONE * far, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_method(func(x: float) -> void: m.set_shader_parameter("gone", x), 0.15, 0.75, 0.55)
	t.chain().tween_callback(n.queue_free)
