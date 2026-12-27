class_name Doll
extends Node3D
## A fighter outside a match: stands, breathes, and shows off a move. For the menus.

var id := ""
var def: FighterDef
var body: Body
var _holder: Fighter
var _clips: Array = []


func show_fighter(id_: String, alt := 0) -> bool:
	clear()
	def = Game.def(id_)
	if def == null:
		return false
	id = id_
	body = Body.new()
	add_child(body)
	body.setup(def)
	# Weapons are put in hands by the fighter's script, which expects somebody to hold them.
	_holder = Fighter.new()
	_holder.def = def
	_holder.body = body
	def.dress(_holder, body)
	body.wear(alt)
	for m: Move in [def.special, def.ult, def.trick, def.power, def.gadget]:
		if m and m.anim and not m.anim.loop:
			_clips.append(m.anim)
	for m in def.attack:
		if m and m.anim and not m.anim.loop:
			_clips.append(m.anim)
	return true


func clear() -> void:
	id = ""
	_clips.clear()
	if body:
		remove_child(body)
		body.queue_free()
		body = null
	_drop_holder()


func pose() -> void:
	if body and not _clips.is_empty():
		body.play(_clips.pick_random())


func _drop_holder() -> void:
	if is_instance_valid(_holder):
		_holder._shape.free()
		_holder.free()
	_holder = null


func _exit_tree() -> void:
	if is_queued_for_deletion() or get_parent() == null or get_parent().is_queued_for_deletion():
		_drop_holder()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_drop_holder()


func _process(dt: float) -> void:
	if body:
		body.animate(minf(dt, 0.05), Vector3.ZERO, "ground", 0.0)
