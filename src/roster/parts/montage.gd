extends Control
## The screen of somebody who drank the Dew: everything green, and a logo that bounces from edge to edge and will not leave him alone. After a
## 360 headshot that kills: rainbow light, chips and cans from above, and Fizzbang, a ginger cat who rides a shaken can like a rocket. One for each View, over everything,
## only there while it is needed. The celebration also plays the overlay out of the
## sniper minigame of the owner's own game The Amazing Digital Gangbang 2, as it is; the rest is drawn here.

const FUEL := "Dew and Doritos"
const PARTY := 3.8
const RAINBOW := [Color("ff3b3b"), Color("ff9a2e"), Color("ffe93b"), Color("4be04b"), Color("3ba4ff"), Color("9a4bff")]
## Fizzbang, one letter a pixel: o outline, f fur, d stripes, m muzzle, e eye, n nose, r scarf, c can, l its light side, y band, h tin.
const CAT := [
	"..............oo.....oo...",
	".............offo...offo..",
	".............offfooofffo..",
	"..o..........offdfdfdffo..",
	".ofo.........offfffffffo..",
	".ofo........offeofffeoffo.",
	".odo........offeoffneofmo.",
	".offo.oooooorrffmmmmmmmo..",
	"..offoffdffdfrrrmmmoommo..",
	"...offffdffdffrrrooooo....",
	"....offfdffdfffffffo......",
	".oooooffoooooooffooooooo..",
	"ohlllloollllyyyoolllllhho.",
	"ohccccccccccyyycccccccchho",
	"ohccccccccccyyycccccccchho",
	"ohccccccccccyyycccccccchho",
	".oooooooooooooooooooooooo."]
const INKS := {"o": Color("1d1410"), "f": Color("f08a32"), "d": Color("b4521a"), "m": Color("fff0d8"), "e": Color("3fd0a0"), "n": Color("e8607a"),
	"r": Color("7a3bd8"), "c": Color("16909a"), "l": Color("54ccd0"), "y": Color("ffd23a"), "h": Color("c4ccd4")}

const OVERLAY := "res://assets/ui/mlg_overlay.webp" ## Its first 40 pictures, five in a row.
const OVERLAY_FPS := 10.0

var view: View
var _t := 0.0
var _green := 0.0
var _at := Vector2(0.3, 0.3) ## Of the logo, in shares of the free room.
var _go := Vector2(0.37, 0.29)
var _hue := 0
var _rain: Array = [] ## Each: x, y, speed, turn, spin, size, can or chip
var _party := 0.0


static func keep(f: Fighter, v: View) -> void:
	if (f.has_buff(FUEL) or f.mem.get("party", 0.0) > 0.0) and not v.has_node("Montage"):
		var g := new()
		g.name = "Montage"
		g.view = v
		v.add_child(g)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST


func _process(dt: float) -> void:
	_t += dt
	var f := view.f
	var on := is_instance_valid(f) and f.alive() and f.has_buff(FUEL)
	var left: float = f.mem.get("party", 0.0) if is_instance_valid(f) else 0.0
	if left > _party + 0.1:
		_rain.clear()
		for i in 46:
			_rain.append([randf(), -randf() * 1.5 - 0.1, randf_range(0.65, 1.15), randf() * TAU, randf_range(-5.0, 5.0), randf_range(0.7, 1.5), i % 3 == 0])
	_party = left
	_green = move_toward(_green, 1.0 if on else 0.0, dt * 4.0)
	if _green <= 0.0 and _party <= 0.0:
		queue_free()
		return
	_at += _go * dt
	for i in 2:
		if _at[i] < 0.0 or _at[i] > 1.0:
			_at[i] = clampf(_at[i], 0.0, 1.0)
			_go[i] = -_go[i]
			_hue += 1
	for r: Array in _rain:
		r[1] += r[2] * dt * 0.8
		r[3] += r[4] * dt
	queue_redraw()


func _draw() -> void:
	if _green > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 1.0, 0.1, 0.17 * _green))
		var u := size.y / 1080.0
		var s := Vector2(330, 170) * u
		_logo(_at * (size - s), s, _green)
	if _party > 0.0:
		_celebrate()


## Three letters across two halves, a pad between them. Changes its colours at every wall.
func _logo(at: Vector2, s: Vector2, a: float) -> void:
	var left := Color.from_hsv(fposmod(0.78 + _hue * 0.13, 1.0), 0.85, 0.85, a)
	var right := Color.from_hsv(fposmod(0.42 + _hue * 0.13, 1.0), 0.85, 0.9, a)
	var white := Color(1, 1, 1, a)
	draw_style_box(_card(white, s.y * 0.16), Rect2(at - s * 0.02, s * 1.04))
	draw_style_box(_card(left, s.y * 0.13), Rect2(at + s * Vector2(0.01, 0.02), s * Vector2(0.55, 0.96)))
	draw_style_box(_card(right, s.y * 0.13), Rect2(at + s * Vector2(0.44, 0.02), s * Vector2(0.55, 0.96)))
	draw_colored_polygon(PackedVector2Array([at + s * Vector2(0.47, 0.02), at + s * Vector2(0.6, 0.02), at + s * Vector2(0.53, 0.98), at + s * Vector2(0.4, 0.98)]), white)
	var font := Type.bold()
	var px := int(s.y * 0.78)
	for i in 3:
		var w := font.get_string_size("MLG"[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var where := at + Vector2(s.x * [0.2, 0.52, 0.81][i] - w * 0.5, s.y * 0.77)
		draw_string_outline(font, where, "MLG"[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(s.y * 0.1), Color(0.05, 0.03, 0.08, a))
		draw_string(font, where, "MLG"[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, white)


func _card(c: Color, r: float) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(int(r))
	return b


func _celebrate() -> void:
	var a := clampf(_party / 0.6, 0.0, 1.0) * clampf((PARTY - _party) / 0.15, 0.0, 1.0)
	# Bands of colour that run across; they swell twice a second, no faster, so that it stays easy on the eyes.
	var strong := a * (0.15 + 0.11 * sin(_t * TAU * 2.0))
	var wide := size.x / 9.0
	for i in 22:
		var x := fposmod(i * wide + _t * size.x * 0.55, wide * 22.0) - wide * 6.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + wide, 0), Vector2(x + wide - size.y * 0.4, size.y), Vector2(x - size.y * 0.4, size.y)]), Color(RAINBOW[i % 6], strong))
	var u := size.y / 1080.0
	for r: Array in _rain:
		if r[1] < -0.12 or r[1] > 1.12:
			continue
		draw_set_transform(Vector2(r[0] * size.x, r[1] * size.y), r[3], Vector2.ONE * r[5] * u)
		if r[6]:
			_can(a)
		else:
			_chip(a)
	draw_set_transform(Vector2.ZERO)
	var film: Texture2D = Keep.file(OVERLAY)
	if film:
		var one := Vector2(film.get_size()) / Vector2(5, 8)
		var n := int((PARTY - _party) * OVERLAY_FPS) % 40
		draw_texture_rect_region(film, Rect2(Vector2.ZERO, size), Rect2(Vector2(n % 5, floori(n / 5.0)) * one, one), Color(1, 1, 1, a))
	# The cat needs a second and three quarters from one side to the other.
	var k := (PARTY - _party - 0.5) / 1.75
	if k > 0.0 and k < 1.15:
		_cat(k, u)


func _chip(a: float) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(0, -52), Vector2(50, 38), Vector2(-50, 38)]), Color(0.62, 0.27, 0.03, a))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -44), Vector2(43, 34), Vector2(-43, 34)]), Color(1.0, 0.6, 0.1, a))
	for p: Vector2 in [Vector2(0, -20), Vector2(-14, 6), Vector2(12, 0), Vector2(-24, 25), Vector2(3, 22), Vector2(26, 24)]:
		draw_circle(p, 3.6, Color(0.85, 0.28, 0.04, a))


func _can(a: float) -> void:
	draw_rect(Rect2(-29, -58, 58, 116), Color(0.78, 0.81, 0.84, a))
	draw_rect(Rect2(-34, -49, 68, 98), Color(0.09, 0.56, 0.6, a))
	draw_rect(Rect2(-34, -49, 13, 98), Color(0.33, 0.8, 0.82, a))
	draw_colored_polygon(PackedVector2Array([Vector2(-34, 18), Vector2(34, -14), Vector2(34, 8), Vector2(-34, 40)]), Color(1.0, 0.82, 0.23, a))
	var font := Type.bold()
	draw_string_outline(font, Vector2(-29, 14), "FIZZ", HORIZONTAL_ALIGNMENT_CENTER, 58, 30, 8, Color(0.03, 0.14, 0.2, a))
	draw_string(font, Vector2(-29, 14), "FIZZ", HORIZONTAL_ALIGNMENT_CENTER, 58, 30, Color(1, 1, 1, a))


func _cat(k: float, u: float) -> void:
	var p := 7.0 * u
	var step := int(_t * 8.0) % 2
	var x := lerpf(-CAT[0].length() * p, size.x + size.x * 0.2, k)
	var y := size.y * 0.36 + (p if step else 0.0) + sin(_t * 5.0) * 4.0 * p
	for i in 70: # Foam out of the back of the can: it swells, wobbles and thins out.
		var back := i / 70.0
		var at := Vector2(x - back * size.x * 0.5, y + (14.0 + sin(i * 2.4 + _t * 6.0) * (1.5 + back * 7.0)) * p)
		var wide := (1.0 + fposmod(i * 0.37, 1.0) * 1.6 + back * 2.0) * p
		draw_circle(at, wide, Color(0.8, 1.0, 0.93, 0.75 * (1.0 - back)))
		draw_circle(at - Vector2(wide, wide) * 0.3, wide * 0.3, Color(1, 1, 1, 0.8 * (1.0 - back)))
	for row in CAT.size():
		var line: String = CAT[row]
		for col in line.length():
			if INKS.has(line[col]):
				draw_rect(Rect2(x + col * p, y + row * p, p + 0.5, p + 0.5), INKS[line[col]])
