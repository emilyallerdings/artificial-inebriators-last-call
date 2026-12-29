class_name Doll
extends Node3D
## A fighter outside a match: stands, breathes, now and then does something that is like them (idles.gd), and shows off a move. For the menus.

const Idles := preload("res://src/ui/idles.gd")

var id := ""
var def: FighterDef
var body: Body
var idles: Idles
var rests := true ## Does something of their own now and then.
var calm := 1.0 ## How many times longer than usual they wait in between.
var _wait := 3.0
var _holder: Fighter
var _clips: Array = []


func show_fighter(id_: String, alt := 0) -> bool:
	clear()
	def = Game.def(id_)
	if def == null:
		return false
	id = id_
	body = def.make_body()
	add_child(body)
	body.setup(def)
	# Weapons are put in hands by the fighter's script, which expects somebody to hold them.
	_holder = Fighter.new()
	_holder.def = def
	_holder.body = body
	def.dress(_holder, body)
	idles = Idles.new(body, id_)
	body.wear(alt)
	_wait = randf_range(2.5, 5.0)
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
	idles = null
	if body:
		remove_child(body)
		body.queue_free()
		body = null
	_drop_holder()


func pose() -> void:
	if body and not _clips.is_empty():
		body.play(_clips.pick_random())


## Something only they would do: this one, or any but the last.
func act(i := -1) -> void:
	if idles:
		if idles.acts.is_empty():
			body.idle_act()
		else:
			idles.play(i)
		_wait = randf_range(3.0, 6.0) * calm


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
		idles.step()
		if rests and body.clip == null:
			_wait -= dt
			if _wait <= 0.0:
				act()
