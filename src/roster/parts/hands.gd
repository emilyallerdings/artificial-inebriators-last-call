extends Control
## The 360 noscoper's left hand in the corner of his screen: his opinion of whoever he has just knocked out, and what he does for Smonk. One for each
## View that follows him, under the interface. The pictures are made by tools/import/hand_films.py.

const ACROSS := 9 ## Pictures in a row, in every sheet.
const FILMS := {
	"salute": {"sheet": "res://assets/ui/salute.webp", "pictures": 54, "fps": 15.0},
	"smonk": {"sheet": "res://assets/ui/smonk.webp", "pictures": 50, "fps": 20.0}}
const TALL := 0.56 ## Of the screen.
const UP := 1.0 ## Seconds. Another kill after this starts the salute over; before, the hand is still on its way.

var view: View
var film := "" ## What is on, or nothing.
var _t := 0.0


static func keep(v: View) -> void:
	if v.has_node("Hands"):
		return
	var s := new()
	s.name = "Hands"
	s.view = v
	v.add_child(s)
	v.move_child(s, v.hud.get_index())


## On every screen that follows him, instead of whatever is on there.
static func play(f: Fighter, what: String) -> void:
	for v: Node in f.arena.views: # The attack showcase is one too, but no View.
		if v is View and v.f == f and v.has_node("Hands"):
			v.get_node("Hands").start(what)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for what: String in FILMS:
		Keep.file(FILMS[what].sheet) # Now, not in the moment it is needed.
	view.arena.knocked_out.connect(_somebody_fell)


func start(what: String) -> void:
	film = what
	_t = 0.0
	queue_redraw()


func _somebody_fell(v: Fighter, by: Fighter, _how: String) -> void:
	if by != null and by == view.f and v != by and _his(by) and (film != "salute" or _t > UP):
		start("salute")


func _his(f: Fighter) -> bool:
	return is_instance_valid(f) and f.def.id == "trickshot"


func _process(dt: float) -> void:
	if film == "":
		return
	_t += dt / maxf(Engine.time_scale, 0.01) # Also at full speed when a kill slows everything down.
	if _t * float(FILMS[film].fps) >= int(FILMS[film].pictures) or not _his(view.f):
		film = ""
	queue_redraw()


func _draw() -> void:
	if film == "":
		return
	var d: Dictionary = FILMS[film]
	var sheet: Texture2D = Keep.file(d.sheet)
	if sheet == null:
		return
	var one := Vector2(sheet.get_size()) / Vector2(ACROSS, ceilf(int(d.pictures) / float(ACROSS)))
	var n := mini(int(_t * float(d.fps)), int(d.pictures) - 1)
	var tall := size.y * TALL
	var s := Vector2(tall * one.x / one.y, tall)
	draw_texture_rect_region(sheet, Rect2(Vector2(0, size.y - tall), s), Rect2(Vector2(n % ACROSS, floori(n / float(ACROSS))) * one, one))
