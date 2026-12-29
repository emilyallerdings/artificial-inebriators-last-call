extends Control
## What was in the 360 noscoper's care package, at the top of his screen: it pops up twice as big and shrinks into place. One for each View that
## follows him, over the interface.

const Streaks := preload("res://src/roster/parts/trickshot_streaks.gd")
const COLOR := Color("dad77c")
const EDGE := Color("77702f") ## The side of the letters that is turned away from the light.
const PX := 60.0 ## On a screen 1080 high.
const AT := 152.0 ## The middle of it, from the top: under the clock, over the big words.
const BIG := 2.0
const SHRINKS := 0.3 ## Seconds.
const STAYS := 2.8
const FADES := 0.4

var view: View
var words := "" ## What it says, or nothing.
var _t := 0.0


static func keep(v: View) -> void:
	if v.has_node("StreakName"):
		return
	var s := new()
	s.name = "StreakName"
	s.view = v
	v.add_child(s)


## On every screen that follows him.
static func show_(f: Fighter, what: int) -> void:
	for v: Node in f.arena.views: # The attack showcase is one too, but no View.
		if v is View and v.f == f:
			keep(v)
			v.get_node("StreakName").start(Streaks.NAMES[what])


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func start(what: String) -> void:
	words = what
	_t = 0.0
	queue_redraw()


## How big it is now: 2 at first, then 1.
func grown() -> float:
	return 1.0 + (BIG - 1.0) * pow(1.0 - minf(_t / SHRINKS, 1.0), 2.0)


func _process(dt: float) -> void:
	if words == "":
		return
	_t += dt / maxf(Engine.time_scale, 0.01)
	if _t > STAYS + FADES or not is_instance_valid(view.f) or view.f.def.id != "trickshot":
		words = ""
	queue_redraw()


func _draw() -> void:
	if words == "":
		return
	var font := Type.streak()
	var px := view.hud._u(PX)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0
	px = minf(px, size.x * 0.94 / (wide * BIG)) # The biggest it gets still fits on a narrow screen.
	var k := grown()
	# While it moves, the biggest letters made smaller: letters of a new size in every picture would tremble.
	var drawn := int(px * BIG) if k > 1.0 else int(px)
	var by := px * k / drawn
	var a := clampf((STAYS + FADES - _t) / FADES, 0.0, 1.0)
	draw_set_transform(Vector2(size.x * 0.5, view.hud._u(AT)), 0.0, Vector2(by, by))
	var at := Vector2(-font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, drawn).x * 0.5, drawn * 0.36)
	var one := drawn / PX
	for i in 3: # Soft: wider and thinner each time.
		draw_string_outline(font, at + Vector2(2.5, 3.0) * one, words, HORIZONTAL_ALIGNMENT_LEFT, -1, drawn, maxi(int((1.0 + i * 3.0) * one), 1), Color(0.06, 0.05, 0.02, 0.16 * a))
	draw_string(font, at + Vector2(1.6, 1.8) * one, words, HORIZONTAL_ALIGNMENT_LEFT, -1, drawn, Color(EDGE, a))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, drawn, Color(COLOR, a))
