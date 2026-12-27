class_name HitSplats
extends Control
## Numbers on red splats where something was hit, the way old role-playing games show damage. For the attack showcase.

const LIFE := 1.15
## Quick hits go next to each other instead of on top.
const SLOTS: Array[Vector2] = [Vector2(0, 0), Vector2(-58, -30), Vector2(58, -30), Vector2(0, -64), Vector2(-58, 34), Vector2(58, 34), Vector2(0, 66)]
const BIG := 12.0

var stage: ShowcaseStage
var _list: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func add(damage: float, at: Vector3) -> void:
	var used := _list.map(func(s: Dictionary) -> int: return s.slot)
	var slot := 0
	while slot < SLOTS.size() - 1 and slot in used:
		slot += 1
	if slot in used: # All taken: the oldest makes room.
		slot = _list.pop_front().slot
	_list.append({"text": text_of(damage), "at": at, "slot": slot, "t": 0.0, "big": damage >= BIG, "turn": randf() * TAU})
	queue_redraw()


## Whole numbers as they are, the small parts of a flurry with one decimal.
static func text_of(damage: float) -> String:
	return str(roundi(damage)) if absf(damage - roundf(damage)) < 0.05 else "%.1f" % damage


func clear() -> void:
	_list.clear()
	queue_redraw()


func _process(dt: float) -> void:
	if _list.is_empty():
		return
	for s in _list:
		s.t += dt
	_list.assign(_list.filter(func(s: Dictionary) -> bool: return s.t < LIFE))
	queue_redraw()


func _draw() -> void:
	if stage == null:
		return
	for s in _list:
		if stage.cam.is_position_behind(s.at):
			continue
		var t: float = s.t
		var pop := 1.0 + 0.45 * maxf(1.0 - t / 0.12, 0.0)
		var size_ := (1.32 if s.big else 1.0) * pop
		var fade := clampf((LIFE - t) / 0.22, 0.0, 1.0)
		var p: Vector2 = stage.cam.unproject_position(s.at) * (size / get_viewport_rect().size) + SLOTS[s.slot]
		draw_set_transform(p, 0.0, Vector2.ONE * size_)
		_blot(44.0, s.turn, Color(0.16, 0.0, 0.01, 0.9 * fade))
		_blot(38.0, s.turn, Color(Color("d8161e") if s.big else Color("a80f16"), fade))
		var px := Look.fit(Type.bold(), s.text, 38, 52.0)
		var w := 80.0
		draw_string(Type.bold(), Vector2(-w * 0.5 + 2, px * 0.36 + 2), s.text, HORIZONTAL_ALIGNMENT_CENTER, w, px, Color(0, 0, 0, fade))
		draw_string(Type.bold(), Vector2(-w * 0.5, px * 0.36), s.text, HORIZONTAL_ALIGNMENT_CENTER, w, px, Color(Color("ffe14a") if s.big else Color.WHITE, fade))
	draw_set_transform(Vector2.ZERO)


func _blot(r: float, turn: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 18:
		var a := turn + i * TAU / 18.0
		points.append(Vector2.from_angle(a) * r * ((1.0 + 0.1 * sin(i * 2.6)) if i % 2 == 0 else 0.72))
	draw_colored_polygon(points, color)
